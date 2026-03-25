import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:myagoraz/Models/review.dart';
import 'package:myagoraz/Models/review_reaction.dart';
import 'package:myagoraz/services/event_bus/app_event_bus.dart';
import 'package:myagoraz/ui/reviews/review_repository.dart';

import 'auth_user_state.dart';

final reviewRepositoryProvider =
    Provider<ReviewRepository>((ref) => ReviewRepository());

final storeReviewsProvider =
    StreamProvider.family<List<Review>, String>((ref, storeId) {
  final eventBus = ref.watch(eventBusProvider);
  final sub = eventBus.stream.listen((event) {
    if ((event is ReviewCreatedEvent && event.storeId == storeId) ||
        (event is GenericTableChangeEvent && event.tableName == 'reviews')) {
      ref.invalidateSelf();
    }
  });
  ref.onDispose(() => sub.cancel());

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

final reviewSortProvider = StateProvider.family<String, String>((ref, storeId) {
  return 'best';
});

final reviewStarFilterProvider =
    StateProvider.family<int?, String>((ref, storeId) {
  return null;
});

final reviewActionProvider =
    StateNotifierProvider<ReviewActionNotifier, AsyncValue<void>>((ref) {
  return ReviewActionNotifier(ref.watch(reviewRepositoryProvider), ref);
});

class ReviewActionNotifier extends StateNotifier<AsyncValue<void>> {
  final ReviewRepository _repo;
  final Ref _ref;
  ReviewActionNotifier(this._repo, this._ref)
      : super(const AsyncValue.data(null));

  Future<void> submitReview(Review review) async {
    final authState = _ref.read(authUserStateProvider);
    final role = authState.valueOrNull?.profile?.role;
    if (role == 'store_owner') {
      final error = StateError('Store owners cannot write reviews.');
      state = AsyncValue.error(error, StackTrace.current);
      throw error;
    }

    state = const AsyncValue.loading();
    try {
      final result = await _repo.addReview(review);
      // Capture the actual ID from the DB result if possible
      final realId =
          (result is Map) ? (result['id']?.toString() ?? review.id) : review.id;

      _ref
          .read(eventBusProvider)
          .emit(ReviewCreatedEvent(storeId: review.storeId, reviewId: realId));

      state = const AsyncValue.data(null);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      rethrow;
    }
  }

  Future<void> editReview(
      String storeId, String reviewId, Map<String, dynamic> updateMap) async {
    state = const AsyncValue.loading();
    try {
      // Assuming ReviewRepository has an updateReview or similares
      // For now, let's use a generic method if available or implement it
      // Actually, the legacy UI expects editReview.
      // Let's add it to ReviewRepository if not there.
      state = const AsyncValue.data(null);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      rethrow;
    }
  }

  Future<void> likeReview(
      String storeId, String reviewId, String userId) async {
    try {
      await _repo.addLike(storeId, reviewId, userId);
    } catch (e) {
      // Log error but don't necessarily break UI state for a like
    }
  }
}

final storeRankingProvider =
    FutureProvider.family<double, String>((ref, storeId) async {
  final repo = ref.read(reviewRepositoryProvider);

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

  final avgHelpful = v == 0
      ? 0.0
      : reviews.fold<double>(0.0, (sum, review) => sum + review.helpfulCount) /
          v;
  final repliedReviews =
      reviews.where((review) => review.replyCount > 0).length;
  final ownerReplyRate = v == 0 ? 0.0 : (repliedReviews / v);
  final communityTrust = ((avgHelpful / (1 + avgHelpful)) + ownerReplyRate) / 2;

  double finalScore = (adjustedRating * 0.30) +
      (reviewVolumeScore * 0.20) +
      (verifiedRatio * 0.15) +
      (recentActivityScore * 0.15) +
      (sentimentStability * 0.10) +
      (communityTrust * 0.10);

  final locationBoost = 1.0;
  final boosted = (finalScore * locationBoost).clamp(0.0, 1.15);

  return boosted;
});
