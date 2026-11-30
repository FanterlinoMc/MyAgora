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

/// The business's public reply to one review (`public.review_replies`, one
/// row per review, written only by the store's owner). Display only: nothing
/// in the ranking reads it.
class ReviewReply {
  final String reviewId;
  final String storeId;
  final String authorId;
  final String body;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const ReviewReply({
    required this.reviewId,
    required this.storeId,
    required this.authorId,
    required this.body,
    this.createdAt,
    this.updatedAt,
  });

  factory ReviewReply.fromMap(Map<String, dynamic> m) {
    return ReviewReply(
      reviewId: m['review_id']?.toString() ?? '',
      storeId: m['store_id']?.toString() ?? '',
      authorId: m['author_id']?.toString() ?? '',
      body: m['body']?.toString() ?? '',
      createdAt: DateTime.tryParse(m['created_at']?.toString() ?? ''),
      updatedAt: DateTime.tryParse(m['updated_at']?.toString() ?? ''),
    );
  }
}

/// Every reply to a store's reviews, keyed by review id.
///
/// [available] is false when the replies table is missing (an unmigrated
/// database) or could not be read. Screens then draw no reply and offer no
/// Reply button: never an error state.
class ReviewRepliesSnapshot {
  final bool available;
  final Map<String, ReviewReply> byReviewId;

  const ReviewRepliesSnapshot({
    required this.available,
    required this.byReviewId,
  });

  static const ReviewRepliesSnapshot unavailable = ReviewRepliesSnapshot(
    available: false,
    byReviewId: <String, ReviewReply>{},
  );
}

/// Most a reply may hold, matching the table's `char_length(body)` check.
/// `char_length` counts code points, so callers measure with `runes`.
const int kMaxReplyLength = 1000;

/// The answers that mean "this database has no `review_replies` yet".
///   PGRST205  the table is not in PostgREST's schema cache
///   42P01     undefined_table
///   404       a non-JSON 404 body, where the client puts the status in `code`
bool isMissingRepliesTable(Object error) {
  if (error is! PostgrestException) return false;
  final code = (error.code ?? '').trim();
  if (code == 'PGRST205' || code == '42P01' || code == '404') return true;
  final message = error.message.toLowerCase();
  return message.contains('could not find the table') ||
      (message.contains('review_replies') &&
          message.contains('does not exist'));
}

class ReviewRepository {
  final supabase.ReviewRepository _supabaseRepo = supabase.ReviewRepository();

  static const String _repliesTable = 'review_replies';

  /// Replies to every review of [storeId], in one query.
  ///
  /// A plain select, not a realtime stream: a channel on a missing table does
  /// not fail as a `PostgrestException`, so it could not be told apart from a
  /// quiet store. Any failure answers [ReviewRepliesSnapshot.unavailable].
  Future<ReviewRepliesSnapshot> getStoreReplies(String storeId) async {
    if (storeId.trim().isEmpty) return ReviewRepliesSnapshot.unavailable;
    try {
      final rows = await Supabase.instance.client
          .from(_repliesTable)
          .select('review_id,store_id,author_id,body,created_at,updated_at')
          .eq('store_id', storeId);
      final byReviewId = <String, ReviewReply>{};
      for (final row in rows) {
        final reply = ReviewReply.fromMap(Map<String, dynamic>.from(row));
        if (reply.reviewId.isNotEmpty && reply.body.trim().isNotEmpty) {
          byReviewId[reply.reviewId] = reply;
        }
      }
      return ReviewRepliesSnapshot(available: true, byReviewId: byReviewId);
    } catch (e) {
      if (isMissingRepliesTable(e)) {
        AppLogger.debug('review_replies not deployed; replies hidden.');
      } else {
        AppLogger.debug('Could not read review replies for $storeId: $e');
      }
      return ReviewRepliesSnapshot.unavailable;
    }
  }

  /// Creates or replaces the reply to [reviewId] (one per review). Throws on
  /// any failure, so the composer can say the reply was not saved: 42501 (a
  /// non-owner insert, or a changed review/author id), 23514 (blank or too
  /// long body, or a product-only review), 23503 (no such review), or an
  /// empty result (a non-owner update). The server's btrim strips only
  /// spaces, so the Dart `trim()` here is the real empty guard.
  Future<void> upsertReply({
    required String reviewId,
    required String storeId,
    required String authorId,
    required String body,
  }) async {
    final text = body.trim();
    if (text.isEmpty || text.runes.length > kMaxReplyLength) {
      throw ArgumentError('A reply must be 1 to $kMaxReplyLength characters.');
    }
    // `.select()` so a refusal is visible: a non-owner INSERT fails with
    // 42501, but a non-owner UPDATE (the conflict branch) changes 0 rows
    // without an error, which comes back as an empty list.
    final rows = await Supabase.instance.client
        .from(_repliesTable)
        .upsert(
          <String, dynamic>{
            'review_id': reviewId,
            'store_id': storeId,
            'author_id': authorId,
            'body': text,
            'updated_at': DateTime.now().toUtc().toIso8601String(),
          },
          onConflict: 'review_id',
        )
        .select('review_id');
    if (rows.isEmpty) {
      throw StateError('The reply was refused (no row written).');
    }
  }

  /// Removes the reply to [reviewId]. Throws on failure, including a refusal:
  /// RLS turns a non-owner DELETE into 0 rows rather than an error.
  Future<void> deleteReply(String reviewId) async {
    final rows = await Supabase.instance.client
        .from(_repliesTable)
        .delete()
        .eq('review_id', reviewId)
        .select('review_id');
    if (rows.isEmpty) {
      throw StateError('The reply was not deleted (no row removed).');
    }
  }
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
