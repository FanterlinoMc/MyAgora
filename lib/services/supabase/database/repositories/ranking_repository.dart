import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../helpers/app_logger.dart';
import '../db_service.dart';

/// Repository for ranking and leaderboard functionality
class RankingRepository {
  final SupabaseDBService _dbService = SupabaseDBService();

  static const String _rankingsTable = 'rankings';
  static const String _leaderboardsTable = 'leaderboards';
  static const String _topRanksView =
      'top_ranks'; // View used for discovery rankings

  /// Stream of rankings from a specific table/view
  Stream<List<Map<String, dynamic>>> getRankingStream({
    String table = 'top_ranks',
    String? category,
  }) {
    late Stream<List<Map<String, dynamic>>> query;
    final baseQuery =
        Supabase.instance.client.from(table).stream(primaryKey: ['id']);

    if (category != null && category != 'All') {
      query = baseQuery.eq('category', category);
    } else {
      query = baseQuery;
    }

    return query;
  }

  /// Fetch store details for a set of IDs
  Future<List<Map<String, dynamic>>> getStoreDetailsBatch(
      List<String> ids) async {
    if (ids.isEmpty) return [];
    try {
      final response = await Supabase.instance.client
          .from('stores')
          .select()
          .filter('id', 'in', '(${ids.join(",")})');
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      AppLogger.error('Failed to fetch store details batch: $e');
      return [];
    }
  }

  /// Create or update ranking entry
  Future<Map<String, dynamic>> upsertRanking({
    required String rankingId,
    required String userId,
    required String leaderboardId,
    required int score,
    Map<String, dynamic>? metadata,
  }) async {
    try {
      AppLogger.info('Upserting ranking for user: $userId');

      final data = {
        'id': rankingId,
        'user_id': userId,
        'leaderboard_id': leaderboardId,
        'score': score,
        'metadata': metadata,
        'updated_at': DateTime.now().toIso8601String(),
        'created_at': DateTime.now().toIso8601String(),
      };

      // Try to find existing ranking
      final existing = await _dbService.select(
        table: _rankingsTable,
        filters: {
          'user_id': userId,
          'leaderboard_id': leaderboardId,
        },
        limit: 1,
      );

      if (existing.isNotEmpty) {
        // Update existing
        await _dbService.update(
          table: _rankingsTable,
          data: {
            'score': score,
            'metadata': metadata,
            'updated_at': DateTime.now().toIso8601String(),
          },
          filters: {'id': rankingId},
          returnData: false,
        );
        AppLogger.info('Ranking updated');
        return existing.first;
      }

      // Create new
      final result = await _dbService.insert(table: _rankingsTable, data: data);
      AppLogger.info('Ranking created');
      return result ?? data;
    } catch (e) {
      AppLogger.error('Failed to upsert ranking: $e');
      rethrow;
    }
  }

  /// Get user's ranking in leaderboard
  Future<Map<String, dynamic>?> getUserRanking({
    required String userId,
    required String leaderboardId,
  }) async {
    try {
      AppLogger.debug('Fetching ranking for user: $userId');

      final result = await _dbService.select(
        table: _rankingsTable,
        filters: {
          'user_id': userId,
          'leaderboard_id': leaderboardId,
        },
        limit: 1,
      );

      return result.isNotEmpty ? result.first : null;
    } catch (e) {
      AppLogger.error('Failed to fetch user ranking: $e');
      rethrow;
    }
  }

  /// Get leaderboard with rankings
  Future<List<Map<String, dynamic>>> getLeaderboard({
    required String leaderboardId,
    int limit = 100,
  }) async {
    try {
      AppLogger.debug('Fetching leaderboard: $leaderboardId');

      final results = await _dbService.select(
        table: _rankingsTable,
        filters: {'leaderboard_id': leaderboardId},
      );

      // Sort by score descending
      results.sort((a, b) => (b['score'] as num).compareTo(a['score'] as num));

      return results.take(limit).toList();
    } catch (e) {
      AppLogger.error('Failed to fetch leaderboard: $e');
      rethrow;
    }
  }

  /// Get user's rank in leaderboard
  Future<int?> getUserRank({
    required String userId,
    required String leaderboardId,
  }) async {
    try {
      AppLogger.debug('Computing rank for user: $userId');

      final leaderboard = await getLeaderboard(leaderboardId: leaderboardId);

      for (int i = 0; i < leaderboard.length; i++) {
        if (leaderboard[i]['user_id'] == userId) {
          return i + 1; // 1-indexed rank
        }
      }

      return null;
    } catch (e) {
      AppLogger.error('Failed to get user rank: $e');
      rethrow;
    }
  }

  /// Get top N users in leaderboard
  Future<List<Map<String, dynamic>>> getTopUsers({
    required String leaderboardId,
    int limit = 10,
  }) async {
    try {
      AppLogger.debug('Fetching top $limit users from leaderboard');

      final leaderboard = await getLeaderboard(
        leaderboardId: leaderboardId,
        limit: limit,
      );

      return leaderboard;
    } catch (e) {
      AppLogger.error('Failed to fetch top users: $e');
      rethrow;
    }
  }

  /// Get user's percentile in leaderboard
  Future<double?> getUserPercentile({
    required String userId,
    required String leaderboardId,
  }) async {
    try {
      AppLogger.debug('Computing percentile for user: $userId');

      final rank =
          await getUserRank(userId: userId, leaderboardId: leaderboardId);
      final leaderboard = await getLeaderboard(leaderboardId: leaderboardId);

      if (rank == null || leaderboard.isEmpty) return null;

      return (1 - (rank - 1) / leaderboard.length) * 100;
    } catch (e) {
      AppLogger.error('Failed to compute percentile: $e');
      rethrow;
    }
  }

  /// Increment score for user
  Future<void> incrementScore({
    required String userId,
    required String leaderboardId,
    required int increment,
  }) async {
    try {
      AppLogger.info('Incrementing score for user: $userId by $increment');

      final ranking = await getUserRanking(
        userId: userId,
        leaderboardId: leaderboardId,
      );

      if (ranking == null) {
        throw Exception('Ranking not found for user');
      }

      final newScore = (ranking['score'] as num).toInt() + increment;

      await _dbService.update(
        table: _rankingsTable,
        data: {
          'score': newScore,
          'updated_at': DateTime.now().toIso8601String(),
        },
        filters: {
          'user_id': userId,
          'leaderboard_id': leaderboardId,
        },
        returnData: false,
      );

      AppLogger.info('Score incremented');
    } catch (e) {
      AppLogger.error('Failed to increment score: $e');
      rethrow;
    }
  }

  /// Create leaderboard
  Future<Map<String, dynamic>> createLeaderboard({
    required String leaderboardId,
    required String name,
    String? description,
    DateTime? resetDate,
  }) async {
    try {
      AppLogger.info('Creating leaderboard: $name');

      final data = {
        'id': leaderboardId,
        'name': name,
        'description': description,
        'reset_date': resetDate?.toIso8601String(),
        'created_at': DateTime.now().toIso8601String(),
        'updated_at': DateTime.now().toIso8601String(),
      };

      final result = await _dbService.insert(
        table: _leaderboardsTable,
        data: data,
      );

      AppLogger.info('Leaderboard created');
      return result ?? data;
    } catch (e) {
      AppLogger.error('Failed to create leaderboard: $e');
      rethrow;
    }
  }

  /// Get leaderboard info
  Future<Map<String, dynamic>?> getLeaderboardInfo(String leaderboardId) async {
    try {
      AppLogger.debug('Fetching leaderboard info: $leaderboardId');

      final result = await _dbService.selectOne(
        table: _leaderboardsTable,
        id: leaderboardId,
      );

      return result;
    } catch (e) {
      AppLogger.error('Failed to fetch leaderboard info: $e');
      rethrow;
    }
  }

  /// Get all leaderboards
  Future<List<Map<String, dynamic>>> getAllLeaderboards() async {
    try {
      AppLogger.debug('Fetching all leaderboards');

      final results = await _dbService.select(table: _leaderboardsTable);

      return results;
    } catch (e) {
      AppLogger.error('Failed to fetch leaderboards: $e');
      rethrow;
    }
  }

  /// Reset leaderboard (clear all rankings)
  Future<void> resetLeaderboard(String leaderboardId) async {
    try {
      AppLogger.info('Resetting leaderboard: $leaderboardId');

      final rankings = await _dbService.select(
        table: _rankingsTable,
        filters: {'leaderboard_id': leaderboardId},
      );

      for (var ranking in rankings) {
        await _dbService.delete(
          table: _rankingsTable,
          filters: {'id': ranking['id']},
        );
      }

      AppLogger.info('Leaderboard reset');
    } catch (e) {
      AppLogger.error('Failed to reset leaderboard: $e');
      rethrow;
    }
  }

  Stream<List<Map<String, dynamic>>> onUserRankingChange(String userId) {
    try {
      AppLogger.debug('Subscribing to ranking changes for user: $userId');

      return _dbService.client
          .from(_rankingsTable)
          .stream(primaryKey: const ['id']).map(
        (rows) => rows
            .where((row) => row['user_id']?.toString() == userId)
            .map((row) => Map<String, dynamic>.from(row))
            .toList(),
      );
    } catch (e) {
      AppLogger.error('Failed to subscribe to ranking changes: $e');
      rethrow;
    }
  }

  /// Stream leaderboard changes
  Stream<List<Map<String, dynamic>>> onLeaderboardChange(String leaderboardId) {
    try {
      AppLogger.debug('Subscribing to leaderboard changes: $leaderboardId');

      return _dbService.client
          .from(_rankingsTable)
          .stream(primaryKey: const ['id']).map(
        (rows) => rows
            .where(
              (row) => row['leaderboard_id']?.toString() == leaderboardId,
            )
            .map((row) => Map<String, dynamic>.from(row))
            .toList(),
      );
    } catch (e) {
      AppLogger.error('Failed to subscribe to leaderboard changes: $e');
      rethrow;
    }
  }

  /// Get ranking distribution (how many stores at each rank level)
  Future<Map<String, int>> getRankingDistribution() async {
    try {
      final rankings = await getAllRankings();

      final distribution = <String, int>{};
      for (var ranking in rankings) {
        final rank = ranking['rank'] as int;
        final tier = _getRankTier(rank);

        distribution[tier] = (distribution[tier] ?? 0) + 1;
      }

      return distribution;
    } catch (e) {
      AppLogger.error('Failed to get ranking distribution: $e');
      rethrow;
    }
  }

  /// Get all rankings
  Future<List<Map<String, dynamic>>> getAllRankings() async {
    try {
      AppLogger.debug('Fetching all rankings');

      final results = await _dbService.select(table: _rankingsTable);

      AppLogger.debug('Retrieved ${results.length} rankings');
      return results;
    } catch (e) {
      AppLogger.error('Failed to fetch all rankings: $e');
      rethrow;
    }
  }

  /// Get rank tier (from rank number)
  String _getRankTier(int rank) {
    if (rank <= 10) return 'Top 10';
    if (rank <= 50) return '11-50';
    if (rank <= 100) return '51-100';
    return '101+';
  }
}
