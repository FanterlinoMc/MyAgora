import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:myagoraz/Models/review.dart';
import 'package:myagoraz/Models/review_reaction.dart';
import 'package:myagoraz/Models/store.dart';
import 'package:myagoraz/helpers/streams_providers.dart'
    show selectedStoreStream;
import 'package:myagoraz/services/event_bus/app_event_bus.dart';
import 'package:myagoraz/ui/reviews/review_repository.dart';

import 'auth_user_state.dart';
import 'repository_providers.dart';
import 'supabase_auth_providers.dart';
import 'package:myagoraz/helpers/app_logger.dart';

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

/// Whether the signed-in user owns a store, as far as the app can tell yet.
enum StoreOwnership {
  /// The store row has not arrived. Hide both "Write a review" and Reply, so
  /// neither flashes and then vanishes.
  unknown,

  /// The signed-in user owns this store: no review of it, Reply instead.
  owner,

  /// Anyone else, signed-out shoppers included (the write sheet asks them to
  /// sign in). Also the answer when the store could not be read: the
  /// `reviews_reject_self` trigger is the real rule, so the UI fails open.
  notOwner,
}

/// True when [userId] is the owner of [store].
///
/// `stores.owner_id` is TEXT and may still hold a legacy Firebase UID while
/// [userId] is a Supabase UUID, so on older stores this can miss. That is the
/// safe direction: the owner sees the button, and the trigger refuses the
/// review. Shared by the screens, `WriteReviewSheet.show` and
/// [ReviewActionNotifier.submitReview], so the rule is answered once.
bool storeOwnedByUser(StoreModel? store, String? userId) {
  final uid = userId?.trim() ?? '';
  final ownerId = store?.ownerId.trim() ?? '';
  return uid.isNotEmpty && ownerId.isNotEmpty && ownerId == uid;
}

/// Ownership of [storeId] for the signed-in user, synchronously.
///
/// Built on `selectedStoreStream`, which the review screens already watch, so
/// it costs no extra read. Not `orderOwnStoreIdProvider`: that reads only the
/// first store an owner has, so an owner of two would be offered a review of
/// the second.
final storeOwnershipProvider =
    Provider.autoDispose.family<StoreOwnership, String>((ref, storeId) {
  final userId = ref.watch(currentUserIdProvider)?.trim() ?? '';
  if (userId.isEmpty || storeId.trim().isEmpty) return StoreOwnership.notOwner;
  final storeAsync = ref.watch(selectedStoreStream(storeId));
  if (!storeAsync.hasValue) {
    // `selectedStoreStream` turns its own failures into null, so an error
    // here is unexpected; fail open like a missing row.
    return storeAsync.hasError
        ? StoreOwnership.notOwner
        : StoreOwnership.unknown;
  }
  return storeOwnedByUser(storeAsync.valueOrNull, userId)
      ? StoreOwnership.owner
      : StoreOwnership.notOwner;
});

/// Owner replies for every review of a store, in one read.
///
/// `available` is false while `review_replies` does not exist (the normal case
/// until `20261130_review_replies.sql` is applied) or could not be read: the
/// rows then show no reply and the owner is offered no Reply button. Replies
/// are never read by the ranking.
final storeReviewRepliesProvider =
    FutureProvider.autoDispose.family<ReviewRepliesSnapshot, String>(
        (ref, storeId) {
  return ref.read(reviewRepositoryProvider).getStoreReplies(storeId);
});

/// Watch reactions for a specific review (family parameter: storeId+reviewId)
final reviewReactionsProvider =
    StreamProvider.family<List<ReviewReaction>, (String, String)>(
        (ref, params) {
  final (storeId, reviewId) = params;
  return ref
      .read(reviewRepositoryProvider)
      .watchReviewReactions(storeId, reviewId);
});

/// The order screen 2c opens on.
///
/// Was 'best' — highest rating first — which buried every negative review
/// under the fives. Spec 4g is explicit that this is the wrong default here:
/// "Mixed and negative reviews stay in place: the ranking is only trustworthy
/// if the downside is visible." 2c draws "MOST HELPFUL" as the opening state.
/// Valid values are in `kReviewSorts` (`lib/ui/reviews/reviews_list.dart`).
final reviewSortProvider = StateProvider.family<String, String>((ref, storeId) {
  return 'helpful';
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
    if (review.userId.isEmpty || review.storeId.isEmpty) {
      final error = StateError('Review is missing a user or store.');
      state = AsyncValue.error(error, StackTrace.current);
      throw error;
    }

    // Self-review check. This previously blocked every store owner from
    // reviewing *any* store, which is broader than the rule it was meant to
    // enforce — an owner is still a shopper elsewhere. The actual constraint
    // is that you cannot review a store you own.
    if (await _ownsStore(review.userId, review.storeId)) {
      final error = StateError('You cannot review your own store.');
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

  /// True when [userId] owns [storeId].
  ///
  /// This is the *friendly* path only — it turns a self-review into a clear
  /// message instead of a database error. It deliberately fails open, because a
  /// transient lookup failure must not block a genuine shopper.
  ///
  /// The rule itself is enforced by the `reviews_reject_self` trigger. That
  /// matters here because `stores.owner_id` is TEXT and may hold a legacy
  /// Firebase UID while [userId] is a Supabase UUID, so this comparison can
  /// legitimately miss on older stores. The trigger casts and cannot fail open.
  Future<bool> _ownsStore(String userId, String storeId) async {
    try {
      final store =
          await _ref.read(storeRepositoryProvider).getStoreById(storeId);
      return storeOwnedByUser(store, userId);
    } catch (e) {
      AppLogger.error('Could not verify store ownership for review: $e');
      return false;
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

/// DEAD CODE — has no watchers, and its formula is NOT the shipped one.
///
/// This six-factor weighted score (Bayesian-adjusted rating 0.30, volume 0.20,
/// verified ratio 0.15, recency 0.15, sentiment stability 0.10, community trust
/// 0.10) is an alternative design that was never wired up.
///
/// The ranking the app actually shows comes from
/// `RealtimeRankingService.calculateRankingScore`
/// (`lib/ui/reviews/realtime_ranking_service.dart`):
///
///     (averageRating * confidence) + helpfulnessBoost + freshnessBoost
///                                  + sentimentModifier
///
/// Notably, the live formula has **no verified-purchase term** — so this
/// provider is not a safe source for statements about how stores are ranked.
/// Reconcile the two before reviving this.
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
