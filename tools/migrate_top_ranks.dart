import 'dart:io';

import 'package:Myagoraz/services/top_ranks_writer.dart';

Future<void> main(List<String> args) async {
  final apply = args.contains('--apply');
  final delete = args.contains('--delete');
  final dryRun = !apply;

  final writer = TopRanksWriter();

  print('Starting top_ranks migration (dryRun=$dryRun, deleteAfter=$delete)');
  try {
    final res =
        await writer.migrateLegacyTopRanks(dryRun: dryRun, deleteAfter: delete);
    print('Migration summary: total legacy docs: ${res['totalDocs']}');
    print('Per-store counts:');
    (res['byStore'] as Map<String, dynamic>)
        .forEach((k, v) => print('  $k: $v'));
    print('Per-category counts:');
    (res['byCategory'] as Map<String, dynamic>)
        .forEach((k, v) => print('  $k: $v'));
    if (!dryRun) print('Migration applied successfully.');
  } catch (e, st) {
    print('Migration failed: $e');
    stderr.writeln(st);
    exitCode = 2;
  }
}
