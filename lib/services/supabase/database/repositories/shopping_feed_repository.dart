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
  ///
  /// Ordered newest-first. Without an explicit order Postgres returns rows in
  /// whatever order it finds them, which made the feed's ordering arbitrary
  /// and every post timestamp meaningless.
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
        ordering: [OrderOption(column: 'created_at', ascending: false)],
        limit: limit,
      );

      return results.map((m) => ShoppingFeedModel.fromMap(m)).toList();
    } catch (e) {
      AppLogger.error('Failed to fetch feed posts: $e');
      rethrow;
    }
  }

  /// Posts from a specific set of stores — the feed's "Following" tab.
  ///
  /// Goes to the Supabase client directly rather than through
  /// `SupabaseDBService.select`, whose `filters` map only builds `eq`
  /// predicates and so cannot express "store_id IN (...)".
  ///
  /// An empty [storeIds] short-circuits: `IN ()` is not valid SQL, and a user
  /// who follows nobody has an answer that needs no round trip.
  Future<List<ShoppingFeedModel>> getPostsForStores(
    List<String> storeIds, {
    int limit = 50,
  }) async {
    final ids = storeIds.where((id) => id.trim().isNotEmpty).toList();
    if (ids.isEmpty) return const <ShoppingFeedModel>[];

    try {
      AppLogger.debug('Fetching feed posts for ${ids.length} followed stores');

      final results = await _dbService.client
          .from(_postsTable)
          .select()
          .inFilter('store_id', ids)
          .order('created_at', ascending: false)
          .limit(limit);

      return List<Map<String, dynamic>>.from(results)
          .map(ShoppingFeedModel.fromMap)
          .toList();
    } catch (e) {
      AppLogger.error('Failed to fetch posts for followed stores: $e');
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
