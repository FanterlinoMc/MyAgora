// Folding text so a shopper's query matches a shop's name in Arabic too.
//
// `toLowerCase().contains` is enough for Latin names and fails for Arabic,
// where one word is routinely written several ways: alef with or without a
// hamza or madda, a final ta marbuta written as ha, a final ya written as
// alef maqsura, optional short-vowel marks, the tatweel stretch, and digits
// typed as Arabic-Indic numerals. A shop saved as "اورجينال" was invisible to
// a shopper typing "أورجينال".
//
// Code points are written as integers on purpose: escaped string literals have
// arrived in this repo as the raw characters (see CLAUDE.md).
//
// Pure Dart, no Flutter import, so it can be run standalone.

/// [text] folded for matching: lower-cased, Arabic letter variants unified,
/// diacritics and tatweel removed, Arabic-Indic digits made Western, and runs
/// of whitespace collapsed to one space.
String foldForSearch(String text) {
  final out = StringBuffer();
  var lastWasSpace = false;
  for (final rune in text.toLowerCase().runes) {
    // Short vowels, shadda, sukun, tanween (U+064B–U+065F) and the superscript
    // alef (U+0670): optional marks a shopper rarely types.
    if ((rune >= 0x064B && rune <= 0x065F) || rune == 0x0670) continue;
    // Tatweel, a stretch with no meaning.
    if (rune == 0x0640) continue;

    final folded = _fold[rune] ?? _digit(rune) ?? rune;

    final isSpace = folded == 0x20 || folded == 0x09 || folded == 0x0A ||
        folded == 0x0D || folded == 0xA0;
    if (isSpace) {
      if (!lastWasSpace && out.isNotEmpty) out.writeCharCode(0x20);
      lastWasSpace = true;
      continue;
    }
    lastWasSpace = false;
    out.writeCharCode(folded);
  }
  return out.toString().trimRight();
}

/// True when [haystack] contains [query] once both are folded. An empty
/// query matches everything.
bool searchMatches(String haystack, String query) {
  final needle = foldForSearch(query);
  if (needle.isEmpty) return true;
  return foldForSearch(haystack).contains(needle);
}

/// [text] with Arabic-Indic and Extended Arabic-Indic digits made Western and
/// every other character left as it is. For display: the app prints numbers
/// in Western digits in both languages.
String latinDigits(String text) {
  final out = StringBuffer();
  for (final rune in text.runes) {
    out.writeCharCode(_digit(rune) ?? rune);
  }
  return out.toString();
}

const Map<int, int> _fold = <int, int>{
  0x0622: 0x0627, // alef with madda above  -> alef
  0x0623: 0x0627, // alef with hamza above  -> alef
  0x0625: 0x0627, // alef with hamza below  -> alef
  0x0671: 0x0627, // alef wasla             -> alef
  0x0649: 0x064A, // alef maqsura           -> ya
  0x0626: 0x064A, // ya with hamza above    -> ya
  0x0624: 0x0648, // waw with hamza above   -> waw
  0x0629: 0x0647, // ta marbuta             -> ha
  0x06CC: 0x064A, // Farsi ya               -> ya
  0x06A9: 0x0643, // keheh                  -> kaf
};

/// Arabic-Indic (U+0660–U+0669) and Extended Arabic-Indic (U+06F0–U+06F9)
/// digits as Western digits, or null.
int? _digit(int rune) {
  if (rune >= 0x0660 && rune <= 0x0669) return 0x30 + (rune - 0x0660);
  if (rune >= 0x06F0 && rune <= 0x06F9) return 0x30 + (rune - 0x06F0);
  return null;
}
