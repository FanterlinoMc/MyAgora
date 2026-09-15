import '../../../../helpers/app_logger.dart';
import '../../../../helpers/media_url_resolver.dart';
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

  /// Deletes the `posts` row [postId] and returns only once the database says
  /// a row went.
  ///
  /// Goes to the client directly, with `.select()`: `SupabaseDBService.delete`
  /// returns nothing, and Postgres row security does not refuse an UPDATE or
  /// DELETE it filters out: it affects 0 rows and reports success. The
  /// returned rows are the only way to tell "deleted" from "not allowed" or
  /// "already gone", so an empty list throws [PostWriteRefused].
  ///
  /// Who may delete: `20260914_scope_post_writes.sql` policy
  /// `posts_delete_author_or_store_owner` (the author, or the owner of the
  /// post's store). Before that migration, `20260317_add_posts_policies.sql`
  /// "Allow users to delete their own posts" lets any signed-in account
  /// delete any post, so an owner's delete succeeds on either database.
  Future<void> deleteOwnPost(String postId) async {
    try {
      final rows = await _dbService.client
          .from(_postsTable)
          .delete()
          .eq('id', postId)
          .select('id');
      if (rows.isEmpty) {
        throw PostWriteRefused('delete of post $postId affected 0 rows');
      }
    } catch (e) {
      AppLogger.error('Failed to delete post $postId: $e');
      rethrow;
    }
  }

  /// Writes [caption] to `posts.content` of [postId], and nothing else, and
  /// returns the row as saved. An empty result throws [PostWriteRefused] (see
  /// [deleteOwnPost]).
  ///
  /// Who may update: `posts_update_author_or_store_owner` in
  /// `20260914_scope_post_writes.sql`; before it, "Allow users to update their
  /// own posts" in `20260317_add_posts_policies.sql` allows any signed-in
  /// account.
  Future<ShoppingFeedModel> updatePostCaption(
    String postId,
    String caption,
  ) async {
    try {
      final rows = await _dbService.client
          .from(_postsTable)
          .update(<String, dynamic>{'content': caption})
          .eq('id', postId)
          .select();
      if (rows.isEmpty) {
        throw PostWriteRefused('caption update of post $postId affected 0 rows');
      }
      return ShoppingFeedModel.fromMap(rows.first);
    } catch (e) {
      AppLogger.error('Failed to update the caption of post $postId: $e');
      rethrow;
    }
  }

  /// Removes a deleted post's photo and video files from storage. Never
  /// throws: the row is already gone, so a file left behind is logged for
  /// cleanup rather than reported to the owner as a failed delete.
  ///
  /// The object path cannot be rebuilt from the post: the composer uploads to
  /// `<storeId>/<uuid>/<file>` with a uuid of its own, not `posts.id`
  /// (`post_from.dart` `_handlePost`). So each path is read back out of the
  /// stored public URL. Only a file under this post's store folder in a post
  /// media bucket of this project is removed: before
  /// `20260914_scope_storage_objects.sql`, "Authenticated Delete" lets any
  /// signed-in account delete any object, and a post row pointing at someone
  /// else's file must not become a way to delete it. After that migration,
  /// `post_media_delete_store_owner` allows the uploader, or the owner of the
  /// store named by the path's first folder.
  ///
  /// Storage answers a removal it refused, or of a path that does not exist,
  /// with a shorter list rather than an error, so the count is compared.
  Future<void> removePostMedia(ShoppingFeedModel post) async {
    final urls = <String>[...post.photos, post.postVideo]
        .where((url) => url.trim().isNotEmpty);
    final byBucket = <String, Set<String>>{};
    for (final url in urls) {
      final object = _postMediaObject(url, post.storeId);
      if (object == null) {
        AppLogger.warning(
            'Post ${post.id}: media not removed, not a file under its store folder: $url');
        continue;
      }
      byBucket.putIfAbsent(object.bucket, () => <String>{}).add(object.path);
    }

    for (final entry in byBucket.entries) {
      final paths = entry.value.toList();
      try {
        final removed =
            await _dbService.client.storage.from(entry.key).remove(paths);
        if (removed.length < paths.length) {
          AppLogger.warning(
              'Post ${post.id}: storage removed ${removed.length} of ${paths.length} files in ${entry.key}: $paths');
        }
      } catch (e) {
        AppLogger.error(
            'Post ${post.id}: storage removal failed in ${entry.key} for $paths: $e');
      }
    }
  }

  /// The bucket and object path of [url], when it is a public URL of this
  /// project's post media and sits under [storeId]'s folder; null otherwise.
  ({String bucket, String path})? _postMediaObject(String url, String storeId) {
    final store = storeId.trim();
    if (store.isEmpty) return null;

    for (final bucket in postMediaBuckets) {
      // `getPublicUrl` of a one-letter path, minus that letter, is exactly
      // the prefix every public URL of this bucket in this project starts
      // with: host and bucket are checked in one comparison.
      final probe = _dbService.client.storage.from(bucket).getPublicUrl('x');
      final prefix = probe.substring(0, probe.length - 1);
      if (!url.startsWith(prefix)) continue;

      var rest = url.substring(prefix.length);
      final queryAt = rest.indexOf(RegExp(r'[?#]'));
      if (queryAt >= 0) rest = rest.substring(0, queryAt);

      final String path;
      try {
        path = Uri.decodeComponent(rest);
      } catch (_) {
        return null;
      }
      final segments = path.split('/');
      if (segments.length < 2 ||
          segments.first != store ||
          segments.any((s) => s.isEmpty || s == '..')) {
        return null;
      }
      return (bucket: bucket, path: path);
    }
    return null;
  }
}

/// A post write the database accepted but applied to no row: row security
/// filtered it out, or the post no longer exists.
class PostWriteRefused implements Exception {
  final String message;

  const PostWriteRefused(this.message);

  @override
  String toString() => 'PostWriteRefused: $message';
}
