// Server-side text matching that folds Arabic spelling variants.
//
// Supabase's `ilike` compares letters exactly, so a product saved as
// "اورجينال" was invisible to a shopper typing "أورجينال", and SQL cannot be
// taught otherwise without a migration. PostgREST's `imatch` (Postgres `~*`)
// can do it from the client: the query is folded with [foldForSearch], each
// letter that has spelling variants becomes a character class of all of them,
// and the optional marks (short vowels, tatweel) are allowed after every
// character. Checked on the live project on 2026-09-13 with the anon key: the
// hamza spelling found the store through `imatch` and nothing through `ilike`.
//
// The value is double-quoted inside `or=(...)`. Unquoted, a comma or
// parenthesis in the query broke PostgREST's filter syntax (PGRST100) and the
// repositories' catch blocks turned the error into an empty result.
//
// Code points are written as integers on purpose: escaped string literals have
// arrived in this repo as the raw characters (see CLAUDE.md).
//
// Pure Dart, no Flutter import, so it can be run standalone.

import 'search_text.dart';

/// Query characters turned into a pattern. Every character becomes a class
/// plus a marks run, so a long query would otherwise become a URL of several
/// kilobytes.
const int _maxPatternRunes = 32;

/// The body of an `or=(...)` filter that matches [query] against any of
/// [columns] with Arabic spelling variants folded, or null when the query
/// folds to nothing (search everything).
String? foldedMatchOrFilter(List<String> columns, String query) {
  final pattern = foldedMatchPattern(query);
  if (pattern == null) return null;
  return columns.map((column) => '$column.imatch."$pattern"').join(',');
}

/// A case-insensitive Postgres regular expression that finds [query] inside a
/// value however its Arabic letters are spelled, or null when the query folds
/// to nothing.
///
/// Only letters, digits and whitespace are kept as themselves. Any other
/// ASCII character becomes `.` (any character), which removes every regex
/// metacharacter and every character PostgREST treats specially in a quoted
/// value (`"` and `\`), at the cost of matching punctuation loosely.
String? foldedMatchPattern(String query) {
  final folded = foldForSearch(query);
  if (folded.isEmpty) return null;

  final marks = '[${String.fromCharCode(0x064B)}-'
      '${String.fromCharCode(0x065F)}'
      '${String.fromCharCodes(const <int>[0x0670, 0x0640])}]*';

  final out = StringBuffer();
  var written = 0;
  for (final rune in folded.runes) {
    if (written++ == _maxPatternRunes) break;

    if (rune == 0x20) {
      out.write('[[:space:]]+');
      continue;
    }

    final variants = _variantsOf(rune);
    if (variants != null) {
      out
        ..write('[')
        ..write(String.fromCharCodes(variants))
        ..write(']');
    } else if (rune >= 0x80 || _isAsciiLetterOrDigit(rune)) {
      out.writeCharCode(rune);
    } else {
      out.write('.');
    }
    out.write(marks);
  }
  return out.toString();
}

bool _isAsciiLetterOrDigit(int rune) =>
    (rune >= 0x30 && rune <= 0x39) ||
    (rune >= 0x41 && rune <= 0x5A) ||
    (rune >= 0x61 && rune <= 0x7A);

/// Every spelling [foldForSearch] folds into [rune], including [rune] itself,
/// or null when the character has no variants.
List<int>? _variantsOf(int rune) {
  // A Western digit also matches its Arabic-Indic and Extended forms.
  if (rune >= 0x30 && rune <= 0x39) {
    final d = rune - 0x30;
    return <int>[rune, 0x0660 + d, 0x06F0 + d];
  }
  return _letterVariants[rune];
}

const Map<int, List<int>> _letterVariants = <int, List<int>>{
  // alef: bare, hamza above, hamza below, madda, wasla
  0x0627: <int>[0x0627, 0x0623, 0x0625, 0x0622, 0x0671],
  // ya: ya, alef maqsura, ya with hamza, Farsi ya
  0x064A: <int>[0x064A, 0x0649, 0x0626, 0x06CC],
  // waw: waw, waw with hamza
  0x0648: <int>[0x0648, 0x0624],
  // ha: ha, ta marbuta
  0x0647: <int>[0x0647, 0x0629],
  // kaf: kaf, keheh
  0x0643: <int>[0x0643, 0x06A9],
};
