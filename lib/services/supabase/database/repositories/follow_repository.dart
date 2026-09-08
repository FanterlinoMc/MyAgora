import '../../../../helpers/app_logger.dart';
import '../db_service.dart';

/// Repository for store follows — the subscription that fills the feed's
/// "Following" tab.
///
/// Backed by `public.store_follows`
/// (`supabase/migrations/20260908_add_store_follows.sql`).
///
/// Deliberately separate from [FavoriteRepository]. A favourite is a private
/// bookmark ("come back to this store"); a follow is a subscription to a
/// store's posts. They are set by different controls, mean different things to
/// the user, and only one of them filters the feed.
class FollowRepository {
  final SupabaseDBService _dbService = SupabaseDBService();

  static const String _followsTable = 'store_follows';

  /// Realtime view of one user's follows.
  ///
  /// Filtered server-side. `FavoriteRepository.observeFavorites` filters in
  /// Dart instead, which is only harmless there because `favorites` RLS is
  /// `USING (auth.uid() = user_id)` and the server has already narrowed the
  /// rows. `store_follows` is deliberately world-readable so a store can be
  /// shown a follower count, so an unfiltered stream here would push every
  /// user's follows to every client.
  Stream<List<Map<String, dynamic>>> observeFollows(String userId) {
    return _dbService.client
        .from(_followsTable)
        .stream(primaryKey: const ['id']).eq('user_id', userId);
  }

  /// Store ids this user follows.
  Future<List<String>> getFollowedStoreIds(String userId) async {
    try {
      final rows = await _dbService.select(
        table: _followsTable,
        columns: 'store_id',
        filters: {'user_id': userId},
      );

      return rows
          .map((row) => row['store_id']?.toString() ?? '')
          .where((id) => id.isNotEmpty)
          .toList();
    } catch (e) {
      AppLogger.error('Failed to fetch followed stores for $userId: $e');
      rethrow;
    }
  }

  /// Follows [storeId].
  ///
  /// `UNIQUE(user_id, store_id)` makes a duplicate follow a conflict rather
  /// than a second row, so a double-tap cannot inflate a follower count. The
  /// conflict is swallowed here because "already following" is the state the
  /// caller asked for — surfacing it as an error would roll back an optimistic
  /// UI that is, in fact, correct.
  Future<void> follow({
    required String userId,
    required String storeId,
  }) async {
    try {
      await _dbService.client.from(_followsTable).insert({
        'user_id': userId,
        'store_id': storeId,
      });
      AppLogger.info('User $userId followed store $storeId');
    } catch (e) {
      if (_isUniqueViolation(e)) {
        AppLogger.debug('Store $storeId already followed by $userId');
        return;
      }
      AppLogger.error('Failed to follow store $storeId: $e');
      rethrow;
    }
  }

  /// Unfollows [storeId]. Deleting a row that is not there is a no-op, so this
  /// needs no "is following" pre-check.
  Future<void> unfollow({
    required String userId,
    required String storeId,
  }) async {
    try {
      await _dbService.delete(
        table: _followsTable,
        filters: {'user_id': userId, 'store_id': storeId},
      );
      AppLogger.info('User $userId unfollowed store $storeId');
    } catch (e) {
      AppLogger.error('Failed to unfollow store $storeId: $e');
      rethrow;
    }
  }

  /// How many users follow [storeId]. Used by the store profile, not the feed.
  Future<int> getFollowerCount(String storeId) async {
    try {
      return await _dbService.count(
        table: _followsTable,
        filters: {'store_id': storeId},
      );
    } catch (e) {
      AppLogger.error('Failed to count followers for $storeId: $e');
      rethrow;
    }
  }

  /// Postgres `23505`. Reached through PostgrestException, which this layer
  /// does not import, so the code is matched on the formatted error rather
  /// than by type.
  bool _isUniqueViolation(Object error) {
    final text = error.toString();
    return text.contains('23505') || text.contains('duplicate key value');
  }
}
