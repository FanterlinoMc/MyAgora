// Re-scores stored review sentiment with the current lexicon, as SQL the CTO
// runs. Team `ranking`; see docs/engineering/reports/ranking.md, 2026-09-17.
//
// Why: the ranking server reads `reviews.metadata.sentiment.score`, which the
// reviewer's device wrote with whatever lexicon it had then. A lexicon change
// leaves every stored score on the old rules until it is re-analysed, and SQL
// cannot run the Dart lexicon.
//
// How, and why this shape:
//   1. READ. Reviews are world-readable (`reviews_select_all USING (true)`),
//      so the public anon key the app already ships is enough. No service key,
//      no secret anywhere. Or read a JSON export instead (`--input`).
//   2. ANALYSE with `lib/ui/reviews/sentiment_service.dart` itself, imported
//      by path, never a copy that can drift.
//   3. WRITE nothing. Emit SQL files (default `build/rescore_sentiment/`,
//      gitignored). The CTO reads them and runs them in the Supabase SQL
//      editor. Each file is ONE UPDATE statement, so the statement-level
//      ranking trigger (`reviews_live_ranking_update`) rescores each touched
//      store once per file, not once per review.
//
// Safe to re-run: a row is updated only if its comment is still the text the
// script analysed (a review edited in between is skipped and keeps the score
// its own edit stored), and rows whose stored result already equals the new
// one are left out, so a second run after applying emits nothing. Only
// `metadata.sentiment` is replaced; the rest of `metadata` is kept.
//
// Run (Git Bash, repo root; dart is not on PATH here):
//   SUPABASE_URL=https://asafsxkxrogbzjkmajxq.supabase.co \
//   SUPABASE_ANON_KEY=<anonKey in lib/config/supabase_config.dart> \
//   /c/src/flutter/bin/dart.bat run tool/rescore_review_sentiment.dart
// Options:
//   --input <file.json>   read rows from a JSON array of
//                         {id, store_id, comment, metadata} instead of REST
//   --out <dir>           where the .sql files go (build/rescore_sentiment)
//   --chunk <n>           rows per SQL file / UPDATE statement (500)
//   --include-unscored    also fill reviews that have no stored sentiment
//                         (written before 2026-09-07). Off by default: today
//                         those count 0 on the server. A CTO decision.
//
// Pure Dart (dart:io, dart:convert and the analyser); no Flutter import.

import 'dart:convert';
import 'dart:io';

import '../lib/ui/reviews/sentiment_service.dart';

Future<void> main(List<String> args) async {
  final options = _Options.parse(args);
  if (options == null) {
    stderr.writeln(_usage);
    exitCode = 64;
    return;
  }

  final rows = options.input != null
      ? _readJsonFile(options.input!)
      : await _readRest();
  if (rows == null) {
    exitCode = 1;
    return;
  }

  final plan = _Plan.build(rows, includeUnscored: options.includeUnscored);
  plan.printSummary(stdout);

  if (plan.changes.isEmpty) {
    stdout.writeln('\nNothing to write: every stored result already matches.');
    return;
  }

  final dir = Directory(options.outDir)..createSync(recursive: true);
  for (final old in dir.listSync()) {
    if (old is File && old.path.endsWith('.sql')) old.deleteSync();
  }
  final parts = <List<_Change>>[];
  for (var i = 0; i < plan.changes.length; i += options.chunk) {
    final end = (i + options.chunk).clamp(0, plan.changes.length);
    parts.add(plan.changes.sublist(i, end));
  }
  final stamp = DateTime.now().toUtc().toIso8601String();
  for (var p = 0; p < parts.length; p++) {
    final name =
        'rescore_sentiment_${(p + 1).toString().padLeft(3, '0')}_of_${parts.length.toString().padLeft(3, '0')}.sql';
    final file = File('${dir.path}${Platform.pathSeparator}$name');
    file.writeAsStringSync(_sql(parts[p], p + 1, parts.length, stamp));
    stdout.writeln('wrote ${file.path} (${parts[p].length} rows)');
  }
  stdout.writeln(
      '\nRun each file in the Supabase SQL editor, in order. Each returns one '
      'row: expected vs updated. updated < expected means some reviews were '
      'edited since this run; re-run the script to pick them up.');
}

const _usage = '''
Usage: dart run tool/rescore_review_sentiment.dart [--input rows.json]
         [--out build/rescore_sentiment] [--chunk 500] [--include-unscored]
Without --input, set SUPABASE_URL and SUPABASE_ANON_KEY (the public anon key).''';

class _Options {
  final String? input;
  final String outDir;
  final int chunk;
  final bool includeUnscored;
  _Options(this.input, this.outDir, this.chunk, this.includeUnscored);

  static _Options? parse(List<String> args) {
    String? input;
    var out = 'build/rescore_sentiment';
    var chunk = 500;
    var includeUnscored = false;
    for (var i = 0; i < args.length; i++) {
      switch (args[i]) {
        case '--input':
          if (++i >= args.length) return null;
          input = args[i];
        case '--out':
          if (++i >= args.length) return null;
          out = args[i];
        case '--chunk':
          if (++i >= args.length) return null;
          final n = int.tryParse(args[i]);
          if (n == null || n < 1) return null;
          chunk = n;
        case '--include-unscored':
          includeUnscored = true;
        default:
          return null;
      }
    }
    return _Options(input, out, chunk, includeUnscored);
  }
}

List<Map<String, dynamic>>? _readJsonFile(String path) {
  try {
    final decoded = jsonDecode(File(path).readAsStringSync());
    if (decoded is! List) {
      stderr.writeln('$path: expected a JSON array of review rows');
      return null;
    }
    return decoded.whereType<Map>().map(Map<String, dynamic>.from).toList();
  } catch (e) {
    stderr.writeln('$path: $e');
    return null;
  }
}

/// Every review, keyset-paged by id so PostgREST's max-rows cap cannot
/// silently truncate the read.
Future<List<Map<String, dynamic>>?> _readRest() async {
  final url = Platform.environment['SUPABASE_URL'];
  final key = Platform.environment['SUPABASE_ANON_KEY'];
  if (url == null || url.isEmpty || key == null || key.isEmpty) {
    stderr.writeln('Set SUPABASE_URL and SUPABASE_ANON_KEY, or pass --input.');
    return null;
  }
  final client = HttpClient();
  final rows = <Map<String, dynamic>>[];
  String? lastId;
  const page = 1000;
  try {
    while (true) {
      final query = <String, String>{
        'select': 'id,store_id,comment,metadata',
        'order': 'id.asc',
        'limit': '$page',
        if (lastId != null) 'id': 'gt.$lastId',
      };
      final uri = Uri.parse('$url/rest/v1/reviews').replace(queryParameters: query);
      final request = await client.getUrl(uri);
      request.headers
        ..set('apikey', key)
        ..set('Authorization', 'Bearer $key')
        ..set('Accept', 'application/json');
      final response = await request.close();
      final body = await response.transform(utf8.decoder).join();
      if (response.statusCode != 200) {
        stderr.writeln('GET reviews failed: HTTP ${response.statusCode}: $body');
        return null;
      }
      final batch = (jsonDecode(body) as List)
          .whereType<Map>()
          .map(Map<String, dynamic>.from)
          .toList();
      rows.addAll(batch);
      if (batch.length < page) break;
      lastId = batch.last['id'].toString();
    }
  } finally {
    client.close();
  }
  return rows;
}

class _Change {
  final String id;
  final String comment;
  final Map<String, dynamic> sentiment;
  _Change(this.id, this.comment, this.sentiment);
}

class _Plan {
  final changes = <_Change>[];
  var read = 0, blank = 0, unscoredSkipped = 0, unchanged = 0, invalidId = 0;
  var arabic = 0, latin = 0;

  /// "old label -> new label" -> reviews.
  final transitions = <String, int>{};

  /// store id -> (old stored mean label, new mean label), as the server
  /// computes them (`ranking_upsert_stores`): mean over non-blank comments of
  /// the stored score clamped to -1..1, 0 where there is none.
  final storeOld = <String, List<double>>{};
  final storeNew = <String, List<double>>{};

  static final _uuid = RegExp(
      r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$');
  static final _arabicLetter = RegExp(r'[؀-ۿ]');

  static _Plan build(List<Map<String, dynamic>> rows,
      {required bool includeUnscored}) {
    final plan = _Plan();
    for (final row in rows) {
      plan.read++;
      final id = row['id']?.toString() ?? '';
      final comment = row['comment'] is String ? row['comment'] as String : '';
      if (comment.trim().isEmpty) {
        plan.blank++;
        continue;
      }
      if (!_uuid.hasMatch(id)) {
        plan.invalidId++;
        continue;
      }
      if (_arabicLetter.hasMatch(comment)) {
        plan.arabic++;
      } else {
        plan.latin++;
      }

      final metadata = row['metadata'] is Map
          ? Map<String, dynamic>.from(row['metadata'] as Map)
          : const <String, dynamic>{};
      final stored = metadata['sentiment'] is Map
          ? Map<String, dynamic>.from(metadata['sentiment'] as Map)
          : null;
      final storedScore = stored?['score'] is num
          ? (stored!['score'] as num).toDouble().clamp(-1.0, 1.0)
          : null;

      final fresh = SentimentService.analyzeSync(comment);
      final store = row['store_id']?.toString() ?? '?';
      plan.storeOld.putIfAbsent(store, () => []).add(storedScore ?? 0.0);

      if (stored == null && !includeUnscored) {
        plan.unscoredSkipped++;
        plan.storeNew.putIfAbsent(store, () => []).add(0.0);
        continue;
      }
      plan.storeNew.putIfAbsent(store, () => []).add(fresh.score);

      if (_same(stored, fresh)) {
        plan.unchanged++;
        continue;
      }
      final oldLabel = stored?['label']?.toString() ?? '(none)';
      final key = '$oldLabel -> ${fresh.label}';
      plan.transitions[key] = (plan.transitions[key] ?? 0) + 1;
      plan.changes.add(_Change(id, comment, fresh.toMap()));
    }
    return plan;
  }

  static bool _same(Map<String, dynamic>? stored, SentimentResult fresh) {
    if (stored == null) return false;
    final score = stored['score'];
    if (score is! num || (score.toDouble() - fresh.score).abs() > 1e-9) {
      return false;
    }
    if (stored['label'] != fresh.label) return false;
    final phrases = stored['keyPhrases'];
    if (phrases is! List || phrases.length != fresh.keyPhrases.length) {
      return false;
    }
    for (var i = 0; i < phrases.length; i++) {
      if (phrases[i].toString() != fresh.keyPhrases[i]) return false;
    }
    return true;
  }

  static String _label(List<double> scores) {
    if (scores.isEmpty) return 'none';
    final mean = scores.reduce((a, b) => a + b) / scores.length;
    return mean > 0.1 ? 'positive' : (mean < -0.1 ? 'negative' : 'neutral');
  }

  void printSummary(IOSink out) {
    out
      ..writeln('reviews read:                 $read')
      ..writeln('  blank comment (not scored): $blank')
      ..writeln('  invalid id (skipped):       $invalidId')
      ..writeln('  with text: Arabic $arabic, other $latin')
      ..writeln('  no stored sentiment, left:  $unscoredSkipped')
      ..writeln('  already current:            $unchanged')
      ..writeln('  to update:                  ${changes.length}');
    if (transitions.isNotEmpty) {
      out.writeln('label changes (stored -> new):');
      final keys = transitions.keys.toList()..sort();
      for (final k in keys) {
        out.writeln('  ${k.padRight(24)} ${transitions[k]}');
      }
    }
    var moved = 0;
    final lines = <String>[];
    for (final store in storeOld.keys) {
      final before = _label(storeOld[store]!);
      final after = _label(storeNew[store] ?? const []);
      if (before != after) {
        moved++;
        lines.add('  $store  $before -> $after');
      }
    }
    out.writeln(
        'stores whose wording label changes (what the modifier reads): $moved');
    for (final line in lines) {
      out.writeln(line);
    }
  }
}

String _literal(String text) => "'${text.replaceAll("'", "''")}'";

String _sql(List<_Change> rows, int part, int parts, String stamp) {
  final b = StringBuffer()
    ..writeln('-- Re-score stored review sentiment: part $part of $parts, '
        '${rows.length} rows.')
    ..writeln('-- Generated $stamp by tool/rescore_review_sentiment.dart '
        '(team ranking).')
    ..writeln('-- Run in the Supabase SQL editor. Replaces only '
        "metadata->'sentiment'; skips any review whose")
    ..writeln('-- comment changed since the script read it. Fires the ranking '
        'trigger once for this statement.')
    ..writeln('BEGIN;')
    // Review text is escaped by doubling quotes, which is complete only with
    // standard strings (a backslash is then an ordinary character).
    ..writeln('SET LOCAL standard_conforming_strings = on;')
    ..writeln('WITH v(id, comment, sentiment) AS (')
    ..writeln('  VALUES');
  for (var i = 0; i < rows.length; i++) {
    final r = rows[i];
    b.write('    (${_literal(r.id)}::uuid, ${_literal(r.comment)}::text, '
        '${_literal(jsonEncode(r.sentiment))}::jsonb)');
    b.writeln(i == rows.length - 1 ? '' : ',');
  }
  b
    ..writeln('), upd AS (')
    ..writeln('  UPDATE public.reviews AS r')
    ..writeln("     SET metadata = jsonb_set(COALESCE(r.metadata, '{}'::jsonb), "
        "'{sentiment}', v.sentiment, true)")
    ..writeln('    FROM v')
    ..writeln('   WHERE r.id = v.id')
    ..writeln('     AND r.comment = v.comment')
    ..writeln('  RETURNING r.id')
    ..writeln(')')
    ..writeln('SELECT ${rows.length} AS expected, count(*) AS updated FROM upd;')
    ..writeln('COMMIT;');
  return b.toString();
}
