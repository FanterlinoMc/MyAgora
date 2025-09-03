import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/firestore_stats_repository.dart';
import 'order_stats_provider.dart';

final totalUsersProvider =
    StreamProvider<int>((ref) => ref.read(statsRepoProvider).totalUsers());
final activeUsersTodayProvider = StreamProvider<int>((ref) {
  final now = DateTime.now();
  return ref
      .read(statsRepoProvider)
      .activeUsersSince(DateTime(now.year, now.month, now.day));
});
final activeUsersThisWeekProvider = StreamProvider<int>((ref) {
  return ref
      .read(statsRepoProvider)
      .activeUsersSince(DateTime.now().subtract(const Duration(days: 7)));
});
final activeUsersThisMonthProvider = StreamProvider<int>((ref) {
  final now = DateTime.now();
  return ref
      .read(statsRepoProvider)
      .activeUsersSince(DateTime(now.year, now.month, 1));
});
final userSplitProvider = StreamProvider<Map<String, int>>(
    (ref) => ref.read(statsRepoProvider).userSplit());
