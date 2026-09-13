// RETIRED 2026-09-14. Nothing starts this writer; do not start it again.
//
// It was a dev-only, non-web client writer of `top_ranks`, started from
// `main.dart` behind `AppConfig.enableTopRanksWriter`. Why it was retired:
//
//   * The server writes the ranking. `public.refresh_top_ranks()`
//     (`supabase/migrations/20260912_refresh_top_ranks.sql`) runs from pg_cron
//     every 15 minutes, so this writer only competed with it on dev machines.
//   * It disagreed with the server. It applied the sentiment term (which no
//     production scorer applies), ranked by raw category case, stamped
//     `rank_updated_at` on every pass and never deleted stale rows; the next
//     cron run overwrote all of it.
//   * Its writes will be refused. `20260914_restrict_ranking_writes.sql` drops
//     `top_ranks_write_auth`, after which its upsert and rank update fail
//     with 42501 and it disables itself (`_disableWriterForRls`).
//
// The file is kept for reference only; it is not imported by any live path.
// Delete it in a dead-code pass.

import 'dart:async';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../event_bus/app_event_bus.dart';
import '../../../helpers/app_logger.dart';
import '../database/repositories/store_repository.dart';
import '../database/repositories/review_repository.dart';
import '../../../ui/reviews/realtime_ranking_service.dart';
import '../../../ui/reviews/sentiment_service.dart';

/// Supabase-based ranking writer that listens to review changes and updates the `top_ranks` table.
class SupabaseTopRanksWriter {
  final SupabaseClient _client;
  final EventBus _eventBus;
  final StoreRepository _storeRepo = StoreRepository();
  final ReviewRepository _reviewRepo = ReviewRepository();

  StreamSubscription? _eventSub;
  Timer? _periodicTimer;
  final Map<String, Timer> _debounceTimers = {};
  bool _disabledByRls = false;
  bool _loggedRlsDisable = false;

  SupabaseTopRanksWriter(this._client, this._eventBus);

  void start() {
    if (_disabledByRls) {
      return;
    }

    AppLogger.info('🚀 Starting SupabaseTopRanksWriter...');

    // 1. Listen to local event bus for immediate triggers
    _eventSub = _eventBus.stream.listen((event) {
      if (event is ReviewCreatedEvent) {
        _debounceRecalculate(event.storeId);
      }
      if (event is StoreUpdatedEvent) {
        _debounceRecalculate(event.storeId);
      }
    });

    // 2. Periodic full refresh (every 30 minutes in dev)
    _periodicTimer = Timer.periodic(const Duration(minutes: 30), (_) {
      _recalculateAll();
    });

    // Initial run
    _recalculateAll();
  }

  void _debounceRecalculate(String storeId) {
    if (_disabledByRls) {
      return;
    }

    _debounceTimers[storeId]?.cancel();
    _debounceTimers[storeId] = Timer(const Duration(seconds: 5), () {
      _recalculateStore(storeId);
      _debounceTimers.remove(storeId);
    });
  }

  Future<void> _recalculateAll() async {
    if (_disabledByRls) {
      return;
    }

    try {
      final stores = await _storeRepo.getAllStores();
      for (final store in stores) {
        if (_disabledByRls) {
          return;
        }
        await _recalculateStore(store.id);
      }
      await _assignRanks();
    } catch (e) {
      AppLogger.error('SupabaseTopRanksWriter: recalculateAll failed: $e');
    }
  }

  Future<void> _recalculateStore(String storeId) async {
    if (_disabledByRls) {
      return;
    }

    try {
      // 1. Get store details
      final store = await _storeRepo.getStoreById(storeId);
      if (store == null) return;

      // 2. Get review stats
      final reviews = await _reviewRepo.getStoreReviews(storeId);
      final avgRating = await _reviewRepo.getStoreAverageRating(storeId);

      final int reviewCount = reviews.length;
      final int helpfulCount = reviews.fold(
          0, (sum, r) => sum + ((r['likes_count'] as num?)?.toInt() ?? 0));

      // Calculate reviews in last 30 days
      final cutoff = DateTime.now().subtract(const Duration(days: 30));
      final int reviewsLast30Days = reviews.where((r) {
        final createdAt =
            DateTime.tryParse(r['created_at']?.toString() ?? '') ??
                DateTime.now();
        return createdAt.isAfter(cutoff);
      }).length;

      // Aggregate review text sentiment. Returns null when no review carries
      // scoreable text, in which case the scorer omits the modifier entirely
      // rather than assuming neutral.
      final overallSentiment = SentimentService.overallSentiment(
        reviews.map((r) => r['comment']?.toString() ?? ''),
      );

      // 3. Compute score
      final score = RealtimeRankingService.calculateRankingScore(
        averageRating: avgRating,
        reviewCount: reviewCount,
        helpfulCount: helpfulCount,
        reviewsLast30Days: reviewsLast30Days,
        overallSentiment: overallSentiment,
      );

      // 4. Upsert into top_ranks
      final categories = _extractCategories(store.categories);
      // ALWAYS include 'All' category for global rankings
      if (!categories.contains('All')) {
        categories.add('All');
      }

      for (final cat in categories) {
        if (_disabledByRls) {
          return;
        }

        try {
          await _client.from('top_ranks').upsert({
            'store_id': storeId,
            'category': cat,
            'store_category': store.categories,
            'store_name': store.businessName,
            'photo_url': store.photoUrl,
            'ranking_score': score,
            'average_rating': avgRating,
            'review_count': reviewCount,
            'helpful_count': helpfulCount,
            'reviews_last_30_days': reviewsLast30Days,
            'updated_at': DateTime.now().toIso8601String(),
          }, onConflict: 'store_id,category');

          AppLogger.debug(
              '✓ Updated ranking: $storeId in category "$cat" (Score: ${score.toStringAsFixed(3)})');
        } catch (e) {
          if (_isRlsWriteError(e)) {
            _disableWriterForRls(e);
            return;
          }
          AppLogger.warning(
              '! Failed to upsert ranking for $storeId in "$cat": $e');
        }
      }
    } catch (e) {
      AppLogger.error(
          'SupabaseTopRanksWriter: Failed to recalculate $storeId: $e');
    }
  }

  List<String> _extractCategories(String catString) {
    if (catString.isEmpty) return [];
    return catString
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
  }

  Future<void> _assignRanks() async {
    if (_disabledByRls) {
      return;
    }

    try {
      // Simple rank assignment per category
      final response = await _client.from('top_ranks').select();
      final allRanks = List<Map<String, dynamic>>.from(response);

      final grouped = <String, List<Map<String, dynamic>>>{};
      for (final r in allRanks) {
        final cat = r['category'] ?? 'All';
        grouped.putIfAbsent(cat, () => []).add(r);
      }

      for (final cat in grouped.keys) {
        final list = grouped[cat]!;
        list.sort((a, b) =>
            (b['ranking_score'] as num).compareTo(a['ranking_score'] as num));

        for (int i = 0; i < list.length; i++) {
          if (_disabledByRls) {
            return;
          }

          final id = list[i]['id'];
          final newRank = i + 1;
          try {
            await _client.from('top_ranks').update({
              'rank': newRank,
              'last_rank': list[i]['rank'] ?? newRank,
              'rank_updated_at': DateTime.now().toIso8601String(),
            }).eq('id', id);
          } catch (e) {
            if (_isRlsWriteError(e)) {
              _disableWriterForRls(e);
              return;
            }
            rethrow;
          }
        }
      }
    } catch (e) {
      AppLogger.error('SupabaseTopRanksWriter: assignRanks failed: $e');
    }
  }

  bool _isRlsWriteError(Object error) =>
      error is PostgrestException &&
      (error.code == '42501' ||
          error.message.toLowerCase().contains('row-level security'));

  void _disableWriterForRls(Object error) {
    if (_disabledByRls) {
      return;
    }

    _disabledByRls = true;
    stop();

    if (_loggedRlsDisable) {
      return;
    }
    _loggedRlsDisable = true;

    AppLogger.warning(
      'SupabaseTopRanksWriter disabled: client-side writes to top_ranks are blocked by RLS. Move ranking writes to a backend/service-role path or relax the policy intentionally for development. Error: $error',
    );
  }

  void stop() {
    _eventSub?.cancel();
    _eventSub = null;
    _periodicTimer?.cancel();
    _periodicTimer = null;
    for (final t in _debounceTimers.values) t.cancel();
    _debounceTimers.clear();
  }
}
