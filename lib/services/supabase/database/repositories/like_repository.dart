import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../helpers/app_logger.dart';
import '../db_service.dart';

/// Repository for managing likes on posts and reviews
class LikeRepository {
  final SupabaseDBService _dbService = SupabaseDBService();

  static const String _likesTable = 'likes';
  static const String _postsTable = 'posts';
  static const String _reviewsTable = 'reviews';

  /// Like a post
  Future<Map<String, dynamic>> likePost({
    required String likeId,
    required String userId,
    required String postId,
  }) async {
    try {
      AppLogger.info('User $userId liking post: $postId');

      // Check if already liked
      final existing = await _dbService.select(
        table: _likesTable,
        filters: {
          'user_id': userId,
          'post_id': postId,
          'type': 'post',
        },
      );

      if (existing.isNotEmpty) {
        AppLogger.debug('Post already liked by user');
        return existing.first;
      }

      final data = {
        'id': likeId,
        'user_id': userId,
        'post_id': postId,
        'type': 'post',
        'created_at': DateTime.now().toIso8601String(),
      };

      final result = await _dbService.insert(table: _likesTable, data: data);
      AppLogger.info('Post liked successfully');

      return result ?? data;
    } catch (e) {
      AppLogger.error('Failed to like post: $e');
      rethrow;
    }
  }

  /// Unlike a post
  Future<void> unlikePost({
    required String userId,
    required String postId,
  }) async {
    try {
      AppLogger.info('User $userId unliking post: $postId');

      await _dbService.delete(
        table: _likesTable,
        filters: {
          'user_id': userId,
          'post_id': postId,
          'type': 'post',
        },
      );

      AppLogger.info('Post unliked successfully');
    } catch (e) {
      AppLogger.error('Failed to unlike post: $e');
      rethrow;
    }
  }

  /// Like a review
  Future<Map<String, dynamic>> likeReview({
    required String likeId,
    required String userId,
    required String reviewId,
  }) async {
    try {
      AppLogger.info('User $userId liking review: $reviewId');

      // Check if already liked
      final existing = await _dbService.select(
        table: _likesTable,
        filters: {
          'user_id': userId,
          'review_id': reviewId,
          'type': 'review',
        },
      );

      if (existing.isNotEmpty) {
        AppLogger.debug('Review already liked by user');
        return existing.first;
      }

      final data = {
        'id': likeId,
        'user_id': userId,
        'review_id': reviewId,
        'type': 'review',
        'created_at': DateTime.now().toIso8601String(),
      };

      final result = await _dbService.insert(table: _likesTable, data: data);
      AppLogger.info('Review liked successfully');

      return result ?? data;
    } catch (e) {
      AppLogger.error('Failed to like review: $e');
      rethrow;
    }
  }

  /// Unlike a review
  Future<void> unlikeReview({
    required String userId,
    required String reviewId,
  }) async {
    try {
      AppLogger.info('User $userId unliking review: $reviewId');

      await _dbService.delete(
        table: _likesTable,
        filters: {
          'user_id': userId,
          'review_id': reviewId,
          'type': 'review',
        },
      );

      AppLogger.info('Review unliked successfully');
    } catch (e) {
      AppLogger.error('Failed to unlike review: $e');
      rethrow;
    }
  }

  /// Get like count for a post
  Future<int> getPostLikeCount(String postId) async {
    try {
      AppLogger.debug('Fetching like count for post: $postId');

      final count = await _dbService.count(
        table: _likesTable,
        filters: {'post_id': postId, 'type': 'post'},
      );

      return count;
    } catch (e) {
      AppLogger.error('Failed to get post like count: $e');
      rethrow;
    }
  }

  /// Get like count for a review
  Future<int> getReviewLikeCount(String reviewId) async {
    try {
      AppLogger.debug('Fetching like count for review: $reviewId');

      final count = await _dbService.count(
        table: _likesTable,
        filters: {'review_id': reviewId, 'type': 'review'},
      );

      return count;
    } catch (e) {
      AppLogger.error('Failed to get review like count: $e');
      rethrow;
    }
  }

  /// Check if user likes a post
  Future<bool> userLikesPost({
    required String userId,
    required String postId,
  }) async {
    try {
      AppLogger.debug('Checking if user $userId likes post: $postId');

      final result = await _dbService.select(
        table: _likesTable,
        filters: {
          'user_id': userId,
          'post_id': postId,
          'type': 'post',
        },
      );

      return result.isNotEmpty;
    } catch (e) {
      AppLogger.error('Failed to check post like status: $e');
      rethrow;
    }
  }

  /// Check if user likes a review
  Future<bool> userLikesReview({
    required String userId,
    required String reviewId,
  }) async {
    try {
      AppLogger.debug('Checking if user $userId likes review: $reviewId');

      final result = await _dbService.select(
        table: _likesTable,
        filters: {
          'user_id': userId,
          'review_id': reviewId,
          'type': 'review',
        },
      );

      return result.isNotEmpty;
    } catch (e) {
      AppLogger.error('Failed to check review like status: $e');
      rethrow;
    }
  }

  /// Get likes for a post (returns user IDs)
  Future<List<String>> getPostLikes(String postId) async {
    try {
      AppLogger.debug('Fetching likes for post: $postId');

      final results = await _dbService.select(
        table: _likesTable,
        filters: {'post_id': postId, 'type': 'post'},
      );

      return results.map((like) => like['user_id'] as String).toList();
    } catch (e) {
      AppLogger.error('Failed to fetch post likes: $e');
      rethrow;
    }
  }

  /// Get likes for a review (returns user IDs)
  Future<List<String>> getReviewLikes(String reviewId) async {
    try {
      AppLogger.debug('Fetching likes for review: $reviewId');

      final results = await _dbService.select(
        table: _likesTable,
        filters: {'review_id': reviewId, 'type': 'review'},
      );

      return results.map((like) => like['user_id'] as String).toList();
    } catch (e) {
      AppLogger.error('Failed to fetch review likes: $e');
      rethrow;
    }
  }

  /// Get user's liked posts
  Future<List<String>> getUserLikedPosts(String userId) async {
    try {
      AppLogger.debug('Fetching posts liked by user: $userId');

      final results = await _dbService.select(
        table: _likesTable,
        filters: {'user_id': userId, 'type': 'post'},
      );

      return results.map((like) => like['post_id'] as String).toList();
    } catch (e) {
      AppLogger.error('Failed to fetch user liked posts: $e');
      rethrow;
    }
  }

  /// Get user's liked reviews
  Future<List<String>> getUserLikedReviews(String userId) async {
    try {
      AppLogger.debug('Fetching reviews liked by user: $userId');

      final results = await _dbService.select(
        table: _likesTable,
        filters: {'user_id': userId, 'type': 'review'},
      );

      return results.map((like) => like['review_id'] as String).toList();
    } catch (e) {
      AppLogger.error('Failed to fetch user liked reviews: $e');
      rethrow;
    }
  }

  Stream<List<Map<String, dynamic>>> onPostLikesChange(String postId) {
    try {
      AppLogger.debug('Subscribing to post likes changes: $postId');

      return _dbService.client
          .from(_likesTable)
          .stream(primaryKey: const ['id']).map(
        (rows) => rows
            .where(
              (row) =>
                  row['post_id']?.toString() == postId &&
                  row['type']?.toString() == 'post',
            )
            .map((row) => Map<String, dynamic>.from(row))
            .toList(),
      );
    } catch (e) {
      AppLogger.error('Failed to subscribe to post likes: $e');
      rethrow;
    }
  }

  /// Stream likes for a review
  Stream<List<Map<String, dynamic>>> onReviewLikesChange(String reviewId) {
    try {
      AppLogger.debug('Subscribing to review likes changes: $reviewId');

      return _dbService.client
          .from(_likesTable)
          .stream(primaryKey: const ['id']).map(
        (rows) => rows
            .where(
              (row) =>
                  row['review_id']?.toString() == reviewId &&
                  row['type']?.toString() == 'review',
            )
            .map((row) => Map<String, dynamic>.from(row))
            .toList(),
      );
    } catch (e) {
      AppLogger.error('Failed to subscribe to review likes: $e');
      rethrow;
    }
  }

  /// Get user's like activity
  Future<List<Map<String, dynamic>>> getUserLikeActivity(String userId) async {
    try {
      AppLogger.debug('Fetching like activity for user: $userId');

      final results = await _dbService.select(
        table: _likesTable,
        filters: {'user_id': userId},
      );

      return results;
    } catch (e) {
      AppLogger.error('Failed to fetch user like activity: $e');
      rethrow;
    }
  }
}
