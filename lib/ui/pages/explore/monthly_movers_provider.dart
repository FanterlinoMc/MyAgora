import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../providers/repository_providers.dart';

/// A store whose rank changed against the previous month's snapshot.
class MonthlyMover {
  final String storeId;

  /// `stores.owner_id`. The app opens a store through the `profile_direct`
  /// route keyed on profile, not store id — navigation needs this, not
  /// [storeId].
  final String profileId;

  final String name;
  final String? photoUrl;
  final String? category;
  final int currentRank;
  final int previousRank;

  /// Positive => climbed (rank number went down). Negative => fell.
  /// Never zero: the query only returns stores that actually moved.
  final int delta;

  final double rankingScore;
  final double averageRating;
  final int reviewCount;

  const MonthlyMover({
    required this.storeId,
    required this.profileId,
    required this.name,
    this.photoUrl,
    this.category,
    required this.currentRank,
    required this.previousRank,
    required this.delta,
    required this.rankingScore,
    required this.averageRating,
    required this.reviewCount,
  });

  bool get isClimbing => delta > 0;

  factory MonthlyMover.fromMap(Map<String, dynamic> map) {
    int asInt(Object? v) =>
        v is int ? v : int.tryParse(v?.toString() ?? '') ?? 0;
    double asDouble(Object? v) =>
        v is num ? v.toDouble() : double.tryParse(v?.toString() ?? '') ?? 0.0;

    return MonthlyMover(
      storeId: map['store_id']?.toString() ?? '',
      profileId: map['profile_id']?.toString() ?? '',
      // The snapshot carries a denormalised name; fall back rather than
      // rendering an empty tile if it was never populated.
      name: (map['store_name']?.toString().trim().isNotEmpty ?? false)
          ? map['store_name'].toString()
          : 'Unknown store',
      photoUrl: map['photo_url']?.toString(),
      category: map['category']?.toString(),
      currentRank: asInt(map['current_rank']),
      previousRank: asInt(map['previous_rank']),
      delta: asInt(map['delta']),
      rankingScore: asDouble(map['ranking_score']),
      averageRating: asDouble(map['average_rating']),
      reviewCount: asInt(map['review_count']),
    );
  }
}

/// Month-over-month movers for a category.
///
/// An empty list is a normal, expected result — there is no baseline month
/// until a snapshot has been captured in a *previous* calendar month, and the
/// query also suppresses categories with too few stores for movement to mean
/// anything. The UI distinguishes "nothing to show yet" from "failed".
///
/// Triggering capture from here (rather than at app start) keeps the write on
/// the path that actually needs the data, and it is safe: the RPC is
/// idempotent per month and concurrency-bounded by a UNIQUE constraint.
final monthlyMoversProvider =
    FutureProvider.autoDispose.family<List<MonthlyMover>, String>(
  (ref, category) async {
    final repo = ref.watch(rankingRepositoryProvider);

    // Fire-and-forget: a capture failure must not block the read. If this
    // month is already captured the RPC is a no-op returning 0.
    unawaited(repo.captureMonthlySnapshot());

    final rows = await repo.getMonthlyMovers(category: category);
    return rows.map(MonthlyMover.fromMap).toList(growable: false);
  },
);
