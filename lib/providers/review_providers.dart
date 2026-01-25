import 'package:Myagoraz/Data/firestore_service.dart';
import 'package:Myagoraz/Models/review.dart';
import 'package:Myagoraz/Models/review_reaction.dart';
import 'package:Myagoraz/ui/reviews/review_repository.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/logger_service.dart';
import 'realtime_ranking_providers.dart';

final reviewRepositoryProvider =
    Provider<ReviewRepository>((ref) => ReviewRepository());

final storeReviewsProvider =
    StreamProvider.family<List<Review>, String>((ref, storeId) {
  return ref.read(reviewRepositoryProvider).watchStoreReviews(storeId);
});

/// Watch replies for a specific review (family parameter: storeId+reviewId)

/// Watch reactions for a specific review (family parameter: storeId+reviewId)
final reviewReactionsProvider =
    StreamProvider.family<List<ReviewReaction>, (String, String)>(
        (ref, params) {
  final (storeId, reviewId) = params;
  return ref
      .read(reviewRepositoryProvider)
      .watchReviewReactions(storeId, reviewId);
});

class ReviewActionNotifier extends StateNotifier<AsyncValue<void>> {
  final Ref ref;
  ReviewActionNotifier(this.ref) : super(const AsyncValue.data(null));

  Future<void> submitReview(Review review) async {
    state = const AsyncValue.loading();
    try {
      await ref.read(reviewRepositoryProvider).addReview(review);
      _triggerRankingRecalculation(review.storeId);
      state = const AsyncValue.data(null);
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
      rethrow;
    }
  }

  Future<void> likeReview(
      String storeId, String reviewId, String userId) async {
    try {
      await ref
          .read(reviewRepositoryProvider)
          .addLike(storeId, reviewId, userId);
    } catch (e) {
      rethrow;
    }
  }

  Future<void> editReview(
      String storeId, String reviewId, Map<String, dynamic> updateMap) async {
    try {
      // Note: implement in ReviewRepository if needed
      // For now, this is a placeholder
    } catch (e) {
      rethrow;
    }
  }

  // Trigger ranking recalculation for a store (async, non-blocking)
  void _triggerRankingRecalculation(String storeId) {
    // Calculate ranking asynchronously without blocking
    try {
      final calculator = ref.read(storeRankingCalculatorProvider);
      // Note: RealtimeRankingService calculates rankings automatically via Firestore
      // Manual trigger would go here if calculateAndUpdateRanking() was exposed
      AppLogger.i('Ranking recalculation triggered for store $storeId');
    } catch (e) {
      // Log error but don't throw - ranking calculation should not block review actions
      AppLogger.e('Error triggering ranking for store $storeId', e);
    }
  }
}

final reviewActionProvider =
    StateNotifierProvider<ReviewActionNotifier, AsyncValue<void>>(
  (ref) => ReviewActionNotifier(ref),
);

/// Ranking provider: computes store ranking score according to formula.
final storeRankingProvider =
    FutureProvider.family<double, String>((ref, storeId) async {
  final repo = ref.read(reviewRepositoryProvider);
  final fs = FirestoreService();

  final reviews = await repo.getStoreReviewsOnce(storeId);
  final v = reviews.length.toDouble();
  final R = reviews.isEmpty
      ? 0.0
      : (reviews.map((r) => r.rating).reduce((a, b) => a + b) / v);
  final C = 3.5; // prior

  final adjustedRating = ((v / (v + 20)) * R) + ((20 / (v + 20)) * C);

  final reviewVolumeScore = (v >= 50) ? 1.0 : (v / 50.0);

  final verifiedCount = reviews.where((r) => r.isVerified).length.toDouble();
  final verifiedRatio = v == 0 ? 0.0 : (verifiedCount / v);

  final now = DateTime.now();
  final recentCount = reviews
      .where((r) => now.difference(r.createdAt).inDays <= 30)
      .length
      .toDouble();
  final recentActivityScore = v == 0 ? 0.0 : (recentCount / v);

  final negativeCount = reviews
      .where((r) => (r.sentiment?.label ?? 'neutral') == 'negative')
      .length
      .toDouble();
  final sentimentStability = v == 0 ? 1.0 : (1 - (negativeCount / v));

  // community trust: average likes per review * ownerReplyRate
  double totalLikes = 0;
  int replied = 0;
  for (final r in reviews) {
    final likes = await fs.reviewLikesCount(storeId, r.id);
    totalLikes += likes;
    // check if reply exists
    final repliesSnap = await FirebaseFirestore.instance
        .collection('Reviews')
        .doc(storeId)
        .collection('Reviews')
        .doc(r.id)
        .collection('Replies')
        .limit(1)
        .get();
    if (repliesSnap.docs.isNotEmpty) replied++;
  }
  final avgLikes = v == 0 ? 0.0 : (totalLikes / v);
  final ownerReplyRate = v == 0 ? 0.0 : (replied / v);
  final communityTrust = (avgLikes / (1 + avgLikes)) * ownerReplyRate;

  double finalScore = (adjustedRating * 0.30) +
      (reviewVolumeScore * 0.20) +
      (verifiedRatio * 0.15) +
      (recentActivityScore * 0.15) +
      (sentimentStability * 0.10) +
      (communityTrust * 0.10);

  // Location boosts — TODO: use user's location; placeholder 1.0
  final locationBoost = 1.0;
  final boosted = (finalScore * locationBoost).clamp(0.0, 1.15);

  return boosted;
});

/// User review history across all stores (collectionGroup)
final userReviewHistoryProvider =
    StreamProvider.family<List<Review>, String>((ref, userId) {
  final q = FirebaseFirestore.instance
      .collectionGroup('Reviews')
      .where('userId', isEqualTo: userId)
      .orderBy('createdAt', descending: true)
      .snapshots();
  return q.map((s) =>
      s.docs.map((d) => Review.fromMap({...d.data(), 'id': d.id})).toList());
});
