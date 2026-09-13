import 'package:myagoraz/Models/review.dart';
import 'package:myagoraz/ui/reviews/sentiment_service.dart';
import 'package:myagoraz/compat/firestore_adapter.dart';

import '../../Models/review_reaction.dart';

import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';
import '../../services/supabase/database/repositories/review_repository.dart'
    as supabase;
import '../../services/supabase/database/repositories/user_repository.dart';
import '../../helpers/app_logger.dart';

class ReviewRepository {
  final supabase.ReviewRepository _supabaseRepo = supabase.ReviewRepository();
  final UserRepository _userRepository = UserRepository();

  Stream<List<Review>> watchStoreReviews(String storeId) {
    return Supabase.instance.client
        .from('reviews')
        .stream(primaryKey: ['id'])
        .eq('store_id', storeId)
        .order('created_at', ascending: false)
        .asyncMap((list) async {
          final reviews = list
              .map((m) => Review.fromMap(Map<String, dynamic>.from(m)))
              .toList();
          return _hydrateReviewAuthors(reviews);
        });
  }

  /// This user's existing review of [storeId], or null. Used by the write
  /// sheet to preload the form so an edit shows what is already there.
  Future<Map<String, dynamic>?> getUserReviewForStore({
    required String userId,
    required String storeId,
  }) {
    return _supabaseRepo.getUserReviewForStore(
      userId: userId,
      storeId: storeId,
    );
  }

  /// Creates the user's review of a store, or updates it if one already exists.
  ///
  /// A user may hold only one store review (`reviews_user_store_uniq`), so a
  /// resubmission is an edit, not a second row — without this, the second
  /// submit would fail on the unique index with an opaque database error.
  Future addReview(Review review) async {
    // Previously this result was computed and then dropped, so sentiment was
    // never stored despite the analysis running on every write. It is now
    // persisted into `reviews.metadata`.
    final sentiment = await SentimentService().analyze(review.text);
    final sentimentMap = sentiment.toMap();

    final existing = await _supabaseRepo.getUserReviewForStore(
      userId: review.userId,
      storeId: review.storeId,
    );

    if (existing != null) {
      await _supabaseRepo.updateReview(
        reviewId: existing['id'].toString(),
        rating: review.rating.toInt(),
        comment: review.text,
        title: review.title,
        sentiment: sentimentMap,
        existingMetadata: existing['metadata'] is Map
            ? Map<String, dynamic>.from(existing['metadata'] as Map)
            : null,
      );
      // Return the row shape callers expect, carrying the real id so the
      // ReviewCreatedEvent still identifies the right review.
      return <String, dynamic>{...existing, 'id': existing['id']};
    }

    return _supabaseRepo.createReview(
      reviewId: const Uuid().v4(), // Generate proper UUID
      userId: review.userId,
      storeId: review.storeId,
      rating: review.rating.toInt(),
      comment: review.text,
      photoUrl: review.photoUrl,
      displayName: review.displayName,
      title: review.title,
      sentiment: sentimentMap,
    );
  }

  Future addLike(String storeId, String reviewId, String userId) async {
    return _supabaseRepo.addReviewLike(storeId, reviewId, userId);
  }

  Future removeLike(String storeId, String reviewId, String userId) async {
    return _supabaseRepo.removeReviewLike(storeId, reviewId, userId);
  }

  Future addReaction(
      String storeId, String reviewId, String userId, String type) async {
    return _supabaseRepo.addReviewReaction(storeId, reviewId, userId, type);
  }

  Future removeReaction(String storeId, String reviewId, String userId) async {
    return _supabaseRepo.removeReviewReaction(storeId, reviewId, userId);
  }

  Stream<List<ReviewReaction>> watchReviewReactions(
      String storeId, String reviewId) {
    return _supabaseRepo.watchReviewReactions(reviewId).map(
          (list) => list
              .map((m) => ReviewReaction.fromMap(Map<String, dynamic>.from(m)))
              .toList(),
        );
  }

  Future<List<Review>> getStoreReviewsOnce(String storeId) async {
    final list = await _supabaseRepo.getStoreReviews(storeId);
    return list.map((m) => Review.fromMap(m)).toList();
  }

  /// Anti-fraud: limit reviews per account in 24 hours
  Future<bool> canSubmitReview(String userId, {int limitPerDay = 5}) async {
    final since = DateTime.now().subtract(const Duration(hours: 24));
    try {
      // Avoid composite index requirement by querying only on userId
      // and filtering createdAt client-side.
      final list = await _supabaseRepo.getUserReviews(userId);

      int recent = 0;
      for (final d in list) {
        final raw = d['created_at'];
        DateTime dt;
        if (raw is Timestamp) {
          dt = raw.toDate();
        } else if (raw is DateTime) {
          dt = raw;
        } else {
          dt = DateTime.tryParse(raw?.toString() ?? '') ?? DateTime.now();
        }
        if (dt.isAfter(since)) recent++;
      }
      return recent < limitPerDay;
    } catch (e) {
      // If anything unexpected happens, be conservative and allow submission
      return true;
    }
  }

  /// Update an existing review map
  Future updateReview(
      String storeId, String reviewId, Map<String, dynamic> updateMap) async {
    return _supabaseRepo.updateReview(
      reviewId: reviewId,
      rating: updateMap['rating']?.toInt(),
      comment: updateMap['comment'],
      photoUrl: updateMap['photo_url'],
    );
  }

  // Adapter for legacy ReviewModel maps
  Map<String, dynamic> _wrapLegacyMap(Map<String, dynamic> m) {
    // ensure required fields exist
    m['createdAt'] = m['createdAt'] ?? DateTime.now();
    return m;
  }

  Future<List<Review>> _hydrateReviewAuthors(List<Review> reviews) async {
    final missingUserIds = reviews
        .where((review) => (review.displayName ?? '').trim().isEmpty)
        .map((review) => review.userId)
        .where((userId) => userId.trim().isNotEmpty)
        .toSet()
        .toList();

    if (missingUserIds.isEmpty) {
      return reviews;
    }

    // Authors are read from `public_profiles` (id, name, photo_url), not
    // `users`. `20260912_protect_user_contact.sql` limits `users` to the
    // caller's own row (plus shoppers who ordered from the caller's store), so
    // other people's reviews lost their name. The view carries name and photo
    // for everyone and no contact details.
    //
    // Falls back to `users` only when the view read THROWS, which is what a
    // database without that migration does; there `users` is still readable.
    // A view that answers without a row means there is no such profile, and
    // the review keeps what its own metadata says.
    final resolvedUsers = <String, Map<String, dynamic>?>{};
    try {
      final rows = await Supabase.instance.client
          .from('public_profiles')
          .select('id,name,photo_url')
          .inFilter('id', missingUserIds);
      for (final row in rows) {
        final id = row['id']?.toString() ?? '';
        if (id.isNotEmpty) {
          resolvedUsers[id] = Map<String, dynamic>.from(row);
        }
      }
    } catch (viewError) {
      AppLogger.debug(
          'public_profiles unavailable, reading review authors from users: $viewError');
      await Future.wait(
        missingUserIds.map((userId) async {
          try {
            resolvedUsers[userId] = await _userRepository.getUserById(userId);
          } catch (error) {
            AppLogger.debug('Failed to load review author $userId: $error');
            resolvedUsers[userId] = null;
          }
        }),
      );
    }

    return reviews.map((review) {
      final user = resolvedUsers[review.userId];
      if (user == null) {
        return review;
      }

      final resolvedName =
          (user['name'] ?? user['display_name'] ?? '').toString().trim();
      final resolvedPhoto =
          (user['photo_url'] ?? user['photoUrl'] ?? '').toString().trim();

      if (resolvedName.isEmpty && resolvedPhoto.isEmpty) {
        return review;
      }

      return review.copyWith(
        displayName:
            resolvedName.isNotEmpty ? resolvedName : review.displayName,
        photoUrl: resolvedPhoto.isNotEmpty ? resolvedPhoto : review.photoUrl,
      );
    }).toList();
  }
}
