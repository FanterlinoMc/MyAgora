import '../../../../helpers/app_logger.dart';
import '../../../../Models/shopping_feed_model.dart';
import '../db_service.dart';

/// Where the next feed page starts: the last row of the previous page, with
/// `created_at` exactly as PostgREST returned it.
class FeedCursor {
  final String createdAt;
  final String id;

  const FeedCursor({required this.createdAt, required this.id});
}

/// One page of posts, plus what the caller needs to ask for the next one.
class FeedPage {
  final List<ShoppingFeedModel> posts;

  /// Null when the page was empty.
  final FeedCursor? nextCursor;

  /// True when the page came back shorter than asked for: there is nothing
  /// older to fetch.
  final bool isLastPage;

  const FeedPage({
    required this.posts,
    required this.nextCursor,
    required this.isLastPage,
  });

  static const FeedPage empty = FeedPage(
    posts: <ShoppingFeedModel>[],
    nextCursor: null,
    isLastPage: true,
  );
}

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

  /// One page of every store's posts — the feed's "For you" tab.
  ///
  /// Keyset paging, newest first: [after] is the last row of the previous
  /// page, and the next page is every row strictly older than it in
  /// `(created_at desc, id desc)` order. An offset would shift under the
  /// shopper as posts arrive, duplicating or skipping rows; a keyset does not.
  ///
  /// Goes to the Supabase client directly: `SupabaseDBService.select` builds
  /// only `eq` filters and a single order column.
  Future<FeedPage> getFeedPage({FeedCursor? after, int limit = 50}) async {
    try {
      AppLogger.debug('Fetching a feed page (after: ${after?.id})');

      var query = _dbService.client.from(_postsTable).select();
      if (after != null) query = query.or(_olderThan(after));

      final results = await query
          .order('created_at', ascending: false)
          .order('id', ascending: false)
          .limit(limit);

      return _toPage(results, limit);
    } catch (e) {
      AppLogger.error('Failed to fetch a feed page: $e');
      rethrow;
    }
  }

  /// One page of posts from a set of stores — the feed's "Following" tab.
  /// Same keyset as [getFeedPage].
  ///
  /// An empty [storeIds] short-circuits: `IN ()` is not valid SQL, and a user
  /// who follows nobody has an answer that needs no round trip.
  Future<FeedPage> getPostsForStoresPage(
    List<String> storeIds, {
    FeedCursor? after,
    int limit = 50,
  }) async {
    final ids = storeIds.where((id) => id.trim().isNotEmpty).toList();
    if (ids.isEmpty) return FeedPage.empty;

    try {
      AppLogger.debug(
          'Fetching a feed page for ${ids.length} followed stores (after: ${after?.id})');

      var query =
          _dbService.client.from(_postsTable).select().inFilter('store_id', ids);
      if (after != null) query = query.or(_olderThan(after));

      final results = await query
          .order('created_at', ascending: false)
          .order('id', ascending: false)
          .limit(limit);

      return _toPage(results, limit);
    } catch (e) {
      AppLogger.error('Failed to fetch a feed page for followed stores: $e');
      rethrow;
    }
  }

  /// `created_at < c OR (created_at = c AND id < i)`, as a PostgREST `or`.
  ///
  /// Both values are double-quoted: a timestamp carries `:`, `.` and `+`,
  /// and an unquoted reserved character inside `or=(...)` fails the whole
  /// request with PGRST100.
  static String _olderThan(FeedCursor after) {
    final createdAt = after.createdAt.replaceAll('"', '');
    final id = after.id.replaceAll('"', '');
    return 'created_at.lt."$createdAt",'
        'and(created_at.eq."$createdAt",id.lt."$id")';
  }

  /// The cursor is read from the raw row, never from the parsed model:
  /// `DateTime` on the web holds milliseconds while Postgres stores
  /// microseconds, so a cursor rebuilt from `createdAt` would sit before the
  /// row it came from and skip every post in that sub-millisecond gap.
  static FeedPage _toPage(List<dynamic> results, int limit) {
    final rows = List<Map<String, dynamic>>.from(results);

    FeedCursor? cursor;
    if (rows.isNotEmpty) {
      final createdAt = rows.last['created_at']?.toString() ?? '';
      final id = rows.last['id']?.toString() ?? '';
      if (createdAt.isNotEmpty && id.isNotEmpty) {
        cursor = FeedCursor(createdAt: createdAt, id: id);
      }
    }

    return FeedPage(
      posts: rows.map(ShoppingFeedModel.fromMap).toList(),
      nextCursor: cursor,
      // A short page is the end. So is a page whose last row cannot be
      // turned into a cursor: asking again without one would return page 1.
      isLastPage: rows.length < limit || cursor == null,
    );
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
