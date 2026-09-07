import '../../../../helpers/app_logger.dart';
import '../../../../Models/shopping_feed_model.dart';
import '../db_service.dart';

/// Repository for shopping feed/posts operations
class ShoppingFeedRepository {
  final SupabaseDBService _dbService = SupabaseDBService();

  static const String _postsTable = 'posts';
  static const String _storesTable = 'stores';

  /// Create a new post
  Future<ShoppingFeedModel> createPost(ShoppingFeedModel post) async {
    try {
      AppLogger.info('Creating feed post for store: ${post.storeId}');
      
      final data = post.toMap();
      final result = await _dbService.insert(table: _postsTable, data: data);
      AppLogger.info('Post created successfully: ${post.id}');

      return result != null ? ShoppingFeedModel.fromMap(result) : post;
    } catch (e) {
      AppLogger.error('Failed to create post: $e');
      rethrow;
    }
  }

  /// Get feed posts (optionally filtered by store or category)
  Future<List<ShoppingFeedModel>> getFeedPosts({
    String? storeId,
    String? category,
    int limit = 50,
  }) async {
    try {
      AppLogger.debug('Fetching feed posts');

      final filters = <String, dynamic>{};
      if (storeId != null) filters['store_id'] = storeId;
      if (category != null) filters['category'] = category;
      
      final results = await _dbService.select(
        table: _postsTable,
        filters: filters.isNotEmpty ? filters : null,
        limit: limit,
      );

      return results.map((m) => ShoppingFeedModel.fromMap(m)).toList();
    } catch (e) {
      AppLogger.error('Failed to fetch feed posts: $e');
      rethrow;
    }
  }

  // `likePost` was removed on 2026-09-07. It incremented `posts.likes_count`
  // with a read-modify-write, never decremented, and was disconnected from the
  // `likes` table — a second source of truth that could only drift.
  //
  // Likes now go through `LikeRepository` (which writes the `likes` table), and
  // `posts.likes_count` is derived by the `likes_sync_post_count` trigger added
  // in `supabase/migrations/20260907_wire_post_likes.sql`. Use
  // `postLikesProvider` from the UI.

  /// Delete a post
  Future<void> deletePost(String postId) async {
    try {
      await _dbService.delete(
        table: _postsTable,
        filters: {'id': postId},
      );
    } catch (e) {
      AppLogger.error('Failed to delete post: $e');
      rethrow;
    }
  }


  /// Helper to convert DB map to Model (DEPRECATED: Use ShoppingFeedModel.fromMap instead)
  ShoppingFeedModel _fromMap(Map<String, dynamic> map) {
    return ShoppingFeedModel.fromMap(map);
  }


  Future<Map<String, dynamic>?> _getPostData(String postId) async {
    final results = await _dbService.select(
      table: _postsTable,
      filters: {'id': postId},
      limit: 1,
    );
    return results.isNotEmpty ? results.first : null;
  }
}
