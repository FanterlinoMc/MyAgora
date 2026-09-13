import '../../../../helpers/app_logger.dart';
import '../db_service.dart';

/// Repository for review operations
class ReviewRepository {
  final SupabaseDBService _dbService = SupabaseDBService();

  static const String _reviewsTable = 'reviews';

  /// Create a new review
  Future<Map<String, dynamic>> createReview({
    required String reviewId,
    required String userId,
    String? storeId,
    String? productId,
    required int rating,
    String? comment,
    String? photoUrl,
    String? displayName,
    String? title,
    Map<String, dynamic>? sentiment,
  }) async {
    // Validate UUIDs to prevent PGRST202 or 22P02 errors
    if (!_isValidUuid(reviewId)) {
      AppLogger.warning('createReview: "$reviewId" is not a valid UUID.');
      return {};
    }
    if (!_isValidUuid(userId)) {
      AppLogger.warning('createReview: "$userId" is not a valid UUID.');
      return {};
    }
    if (storeId != null && storeId.isNotEmpty && !_isValidUuid(storeId)) {
      AppLogger.warning(
          'createReview: storeId "$storeId" is not a valid UUID.');
      return {};
    }
    if (productId != null && productId.isNotEmpty && !_isValidUuid(productId)) {
      AppLogger.warning(
          'createReview: productId "$productId" is not a valid UUID.');
      return {};
    }

    try {
      AppLogger.info('Creating review: $reviewId');

      final data = {
        'id': reviewId,
        'user_id': userId,
        'store_id': storeId,
        'product_id': productId,
        'rating': rating,
        'comment': comment ?? '',
        'photo_url': photoUrl,
        'title': title?.trim() ?? '',
        // `is_verified` is deliberately not sent: it is derived by the
        // `reviews_set_verified` trigger from the user's delivered orders, so
        // a client cannot claim a verified purchase it does not have.
        'metadata': {
          if (displayName != null && displayName.trim().isNotEmpty)
            'display_name': displayName.trim(),
          if (photoUrl != null && photoUrl.trim().isNotEmpty)
            'photo_url': photoUrl.trim(),
          // Persisted at write time so the ranking writer can read it instead
          // of re-analysing every review's text on every scoring pass.
          if (sentiment != null) 'sentiment': sentiment,
        },
        // UTC with its offset. A bare `DateTime.now().toIso8601String()` has
        // no offset, so the TIMESTAMPTZ column read Cairo local time as UTC
        // and stamped reviews 2-3 hours in the future.
        'created_at': DateTime.now().toUtc().toIso8601String(),
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      };

      final result = await _dbService.insert(table: _reviewsTable, data: data);
      AppLogger.info('Review created successfully: $reviewId');

      return result ?? data;
    } catch (e) {
      AppLogger.error('Failed to create review: $e');
      rethrow;
    }
  }

  /// This user's existing review of [storeId], or null.
  ///
  /// A user may hold only one store review (enforced by the
  /// `reviews_user_store_uniq` index), so the edit flow needs to find it before
  /// deciding between insert and update.
  Future<Map<String, dynamic>?> getUserReviewForStore({
    required String userId,
    required String storeId,
  }) async {
    // Only `storeId` is validated. Gating on `userId` too would return null for
    // any non-UUID (legacy) user id, and a null here means the write sheet
    // shows a blank form and then hits the unique index on submit — the user
    // would retype a review only to get a raw constraint error.
    if (storeId.isEmpty || !_isValidUuid(storeId) || userId.isEmpty) {
      return null;
    }
    try {
      final results = await _dbService.select(
        table: _reviewsTable,
        filters: {'user_id': userId, 'store_id': storeId},
        limit: 1,
      );
      return results.isEmpty ? null : results.first;
    } catch (e) {
      AppLogger.error('Failed to load existing review: $e');
      return null;
    }
  }

  /// Returns true if [value] is a valid UUID
  bool _isValidUuid(String value) {
    const uuidPattern =
        r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$';
    return RegExp(uuidPattern).hasMatch(value);
  }

  /// Get reviews for a store
  Future<List<Map<String, dynamic>>> getStoreReviews(String storeId) async {
    if (!_isValidUuid(storeId)) {
      AppLogger.debug(
          'getStoreReviews: "$storeId" is not a valid UUID — skipping query.');
      return [];
    }
    try {
      AppLogger.debug('Fetching reviews for store: $storeId');

      final results = await _dbService.select(
        table: _reviewsTable,
        filters: {'store_id': storeId},
        ordering: [OrderOption(column: 'created_at', ascending: false)],
      );

      return results;
    } catch (e) {
      AppLogger.error('Failed to fetch store reviews: $e');
      return [];
    }
  }

  /// Get reviews for a product
  Future<List<Map<String, dynamic>>> getProductReviews(String productId) async {
    try {
      AppLogger.debug('Fetching reviews for product: $productId');

      final results = await _dbService.select(
        table: _reviewsTable,
        filters: {'product_id': productId},
        ordering: [OrderOption(column: 'created_at', ascending: false)],
      );

      return results;
    } catch (e) {
      AppLogger.error('Failed to fetch product reviews: $e');
      rethrow;
    }
  }

  /// Get user's reviews
  Future<List<Map<String, dynamic>>> getUserReviews(String userId) async {
    try {
      AppLogger.debug('Fetching reviews by user: $userId');

      final results = await _dbService.select(
        table: _reviewsTable,
        filters: {'user_id': userId},
        ordering: [OrderOption(column: 'created_at', ascending: false)],
      );

      return results;
    } catch (e) {
      AppLogger.error('Failed to fetch user reviews: $e');
      rethrow;
    }
  }

  /// Update a review.
  ///
  /// [existingMetadata] is merged rather than replaced, so rewriting a review
  /// cannot drop the author's stored display name.
  Future<void> updateReview({
    required String reviewId,
    int? rating,
    String? comment,
    String? photoUrl,
    String? title,
    Map<String, dynamic>? sentiment,
    Map<String, dynamic>? existingMetadata,
  }) async {
    try {
      AppLogger.info('Updating review: $reviewId');

      final updates = <String, dynamic>{
        if (rating != null) 'rating': rating,
        if (comment != null) 'comment': comment,
        if (photoUrl != null) 'photo_url': photoUrl,
        if (title != null) 'title': title.trim(),
        if (sentiment != null)
          'metadata': <String, dynamic>{
            ...?existingMetadata,
            'sentiment': sentiment,
          },
        // UTC with its offset (see createReview). No trigger sets this column
        // on `reviews`, so it must be sent.
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      };

      await _dbService.update(
        table: _reviewsTable,
        data: updates,
        filters: {'id': reviewId},
        returnData: false,
      );

      AppLogger.info('Review updated: $reviewId');
    } catch (e) {
      AppLogger.error('Failed to update review: $e');
      rethrow;
    }
  }

  /// Delete a review
  Future<void> deleteReview(String reviewId) async {
    try {
      AppLogger.info('Deleting review: $reviewId');

      await _dbService.delete(
        table: _reviewsTable,
        filters: {'id': reviewId},
      );

      AppLogger.info('Review deleted: $reviewId');
    } catch (e) {
      AppLogger.error('Failed to delete review: $e');
      rethrow;
    }
  }

  /// Get average rating for a store
  Future<double> getStoreAverageRating(String storeId) async {
    try {
      final reviews = await getStoreReviews(storeId);
      if (reviews.isEmpty) return 0.0;

      final avgRating = reviews.fold<double>(
            0,
            (sum, review) => sum + (review['rating'] as num).toDouble(),
          ) /
          reviews.length;

      return avgRating;
    } catch (e) {
      AppLogger.error('Failed to get store average rating: $e');
      rethrow;
    }
  }

  /// Get average rating for a product
  Future<double> getProductAverageRating(String productId) async {
    try {
      final reviews = await getProductReviews(productId);
      if (reviews.isEmpty) return 0.0;

      final avgRating = reviews.fold<double>(
            0,
            (sum, review) => sum + (review['rating'] as num).toDouble(),
          ) /
          reviews.length;

      return avgRating;
    } catch (e) {
      AppLogger.error('Failed to get product average rating: $e');
      rethrow;
    }
  }

  /// Add a like to a review
  Future<void> addReviewLike(
      String storeId, String reviewId, String userId) async {
    await _dbService.insert(
      table: 'review_likes',
      data: {
        'review_id': reviewId,
        'user_id': userId,
        'created_at': DateTime.now().toIso8601String(),
      },
    );
  }

  /// Remove a like from a review
  Future<void> removeReviewLike(
      String storeId, String reviewId, String userId) async {
    await _dbService.delete(
      table: 'review_likes',
      filters: {'review_id': reviewId, 'user_id': userId},
    );
  }

  /// Add a reaction to a review
  Future<void> addReviewReaction(
      String storeId, String reviewId, String userId, String type) async {
    await _dbService.upsert(
      table: 'review_reactions',
      data: {
        'review_id': reviewId,
        'user_id': userId,
        'reaction_type': type,
        'created_at': DateTime.now().toIso8601String(),
      },
      onConflict: 'review_id,user_id',
    );
  }

  /// Remove a reaction from a review
  Future<void> removeReviewReaction(
      String storeId, String reviewId, String userId) async {
    await _dbService.delete(
      table: 'review_reactions',
      filters: {'review_id': reviewId, 'user_id': userId},
    );
  }

  Stream<List<Map<String, dynamic>>> watchReviewReactions(String reviewId) {
    return _dbService.client
        .from('review_reactions')
        .stream(primaryKey: const ['review_id', 'user_id'])
        .eq('review_id', reviewId)
        .order('created_at')
        .map((rows) =>
            rows.map((row) => Map<String, dynamic>.from(row)).toList());
  }

  /// Get reactions for a review
  Future<List<Map<String, dynamic>>> getReviewReactions(String reviewId) async {
    return await _dbService.select(
      table: 'review_reactions',
      filters: {'review_id': reviewId},
    );
  }
}
