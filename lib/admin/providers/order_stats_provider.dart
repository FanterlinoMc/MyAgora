import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/firestore_stats_repository.dart';
import 'date_filter_provider.dart';

final statsRepoProvider = Provider((ref) => FirestoreStatsRepository());

final totalOrdersProvider = StreamProvider<int>((ref) {
  return ref.read(statsRepoProvider).totalOrders();
});

final ordersTodayProvider = StreamProvider<int>((ref) {
  final now = DateTime.now();
  final start = DateTime(now.year, now.month, now.day);
  return ref.read(statsRepoProvider).ordersSince(start);
});
final ordersThisWeekProvider = StreamProvider<int>((ref) {
  final now = DateTime.now();
  return ref
      .read(statsRepoProvider)
      .ordersSince(now.subtract(const Duration(days: 7)));
});
final ordersThisMonthProvider = StreamProvider<int>((ref) {
  final now = DateTime.now();
  final start = DateTime(now.year, now.month, 1);
  return ref.read(statsRepoProvider).ordersSince(start);
});

final ordersByStatusProvider =
    StreamProvider((ref) => ref.read(statsRepoProvider).ordersByStatus());
final revenueForFilterProvider = StreamProvider<double>((ref) {
  final filter = ref.watch(dateFilterProvider);
  return ref.read(statsRepoProvider).revenueSince(
      filter.start ?? DateTime.now().subtract(const Duration(days: 7)));
});
final aovForFilterProvider = StreamProvider<double>((ref) {
  final filter = ref.watch(dateFilterProvider);
  return ref.read(statsRepoProvider).averageOrderValueSince(
      filter.start ?? DateTime.now().subtract(const Duration(days: 7)));
});
final ordersByCityProvider =
    StreamProvider((ref) => ref.read(statsRepoProvider).ordersByCity());
