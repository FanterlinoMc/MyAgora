import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../helpers/app_logger.dart';
import '../services/supabase/supabase_client.dart';

/// DEAD CODE — every method here is a stub that logs and returns a fixed
/// value. It never touched the database, which is why the feed's like button
/// appeared to work and persisted nothing.
///
/// Post likes now go through `postLikesProvider`
/// (`lib/providers/post_likes_provider.dart`), backed by the real
/// `LikeRepository`. This class has no remaining callers; delete it once the
/// commented-out blocks in `lib/ui/pages/shopping_feed.dart` that reference the
/// old `LikeProvider` are cleared out.
@Deprecated('Use postLikesProvider instead; these methods are no-op stubs.')
class LikeManager {
  final SupabaseClientManager _supabase = SupabaseClientManager();

  Future<bool> addLike(String postId) async {
    try {
      final userId = _supabase.userId;
      if (userId == null) return false;
      AppLogger.debug('Adding like to post: $postId');
      return true;
    } catch (e) {
      AppLogger.error('Failed to add like: $e');
      return false;
    }
  }

  Future<bool> removeLike(String postId) async {
    try {
      final userId = _supabase.userId;
      if (userId == null) return false;
      AppLogger.debug('Removing like from post: $postId');
      return true;
    } catch (e) {
      AppLogger.error('Failed to remove like: $e');
      return false;
    }
  }

  Future<int> getLikeCount(String postId) async {
    try {
      AppLogger.debug('Fetching like count for post: $postId');
      return 0;
    } catch (e) {
      AppLogger.error('Failed to fetch like count: $e');
      return 0;
    }
  }
}

final likeProvider = Provider((ref) => LikeManager());
