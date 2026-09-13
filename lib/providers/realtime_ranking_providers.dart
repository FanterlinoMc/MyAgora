import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:myagoraz/services/event_bus/app_event_bus.dart';

import '../ui/pages/explore/category_theme.dart' show normalizeDiscoverCategory;
import '../ui/reviews/realtime_ranking_service.dart';
import 'repository_providers.dart';
import '../Models/store.dart';
import '../helpers/app_logger.dart';

/// Provider for ranking calculator service
final storeRankingCalculatorProvider =
    Provider<RealtimeRankingService>((ref) => RealtimeRankingService());

/// Ranked store with movement tracking
class RankedStoreWithMovement {
  final String id;
  final String profileId;
  final String name;
  final String? photoUrl;
  final String? category;
  final String? city;
  final String? address;
  final String? description;
  final String? productType;
  final String? workingHours;
  final double? latitude;
  final double? longitude;
  final double rankingScore;
  final double averageRating;
  final int reviewCount;
  final int currentRank;
  final int? previousRank;
  final int rankDelta;
  final String rankDirection; // 'up', 'down', or 'stable'
  final DateTime? createdAt;
  final DateTime? updatedAt;

  /// Helpful marks across this store's reviews, and reviews written in the
  /// last 30 days. Both are already computed by `_LiveRankingMetrics` to feed
  /// `calculateRankingScore`; they are carried on the model so a screen can
  /// show *what the score is made of* rather than only the total.
  ///
  /// Added for screen 3a, whose hero prints the two bonus terms as tiles.
  /// They default to 0 rather than being required: a store whose metrics have
  /// not been refreshed yet has earned nothing measurable, and 0 is the
  /// truthful reading of that — not a placeholder.
  ///
  /// [helpfulCount] is `reviews.likes_count`, recounted from
  /// `review_reactions` by the trigger in `20260910_wire_review_helpful.sql`
  /// (applied 2026-09-12). Whether a signed-in vote reaches it is still
  /// untested.
  final int helpfulCount;
  final int reviewsLast30Days;

  RankedStoreWithMovement({
    required this.id,
    required this.profileId,
    required this.name,
    this.photoUrl,
    this.category,
    this.city,
    this.address,
    this.description,
    this.productType,
    this.workingHours,
    this.latitude,
    this.longitude,
    required this.rankingScore,
    required this.averageRating,
    required this.reviewCount,
    required this.currentRank,
    this.previousRank,
    required this.rankDelta,
    required this.rankDirection,
    this.createdAt,
    this.updatedAt,
    this.helpfulCount = 0,
    this.reviewsLast30Days = 0,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'profileId': profileId,
        'name': name,
        'photoUrl': photoUrl,
        'category': category,
        'city': city,
        'address': address,
        'description': description,
        'productType': productType,
        'workingHours': workingHours,
        'latitude': latitude,
        'longitude': longitude,
        'rankingScore': rankingScore,
        'averageRating': averageRating,
        'reviewCount': reviewCount,
        'currentRank': currentRank,
        'previousRank': previousRank,
        'rankDelta': rankDelta,
        'rankDirection': rankDirection,
        'createdAt': createdAt?.toIso8601String(),
        'updatedAt': updatedAt?.toIso8601String(),
        'helpfulCount': helpfulCount,
        'reviewsLast30Days': reviewsLast30Days,
      };
}

class _LiveRankingMetrics {
  final double rankingScore;
  final double averageRating;
  final int reviewCount;
  final int helpfulCount;
  final int reviewsLast30Days;
  final DateTime updatedAt;

  const _LiveRankingMetrics({
    required this.rankingScore,
    required this.averageRating,
    required this.reviewCount,
    required this.helpfulCount,
    required this.reviewsLast30Days,
    required this.updatedAt,
  });
}

/// Real-time ranking stream provider by category
/// Streams stores ordered by rankingScore DESC with movement tracking
final rankingStreamProvider =
    StreamProvider.autoDispose.family<List<RankedStoreWithMovement>, String>(
        (ref, category) {
  final controller =
      StreamController<List<RankedStoreWithMovement>>.broadcast();

  // Track previous ranks to detect movement
  Map<String, int> previousRanks = {};
  final storesMap = <String, StoreModel>{};
  final topRanksMap = <String, Map<String, dynamic>>{};
  final metricsByStore = <String, _LiveRankingMetrics>{};
  StreamSubscription? subTopRanks;
  StreamSubscription? subEvents;

  Future<void> syncStoreDetails(List<String> ids) async {
    if (ids.isEmpty) return;
    try {
      final rankingRepo = ref.read(rankingRepositoryProvider);
      final response = await rankingRepo.getStoreDetailsBatch(ids);
      
      for (final m in response) {
        final store = StoreModel.fromMap(m);
        storesMap[store.id] = store;
      }
    } catch (e) {
      AppLogger.error('Error syncing store details for ranking: $e');
    }
  }

  String rowStoreId(Map<String, dynamic> data) {
    return data['store_id']?.toString() ?? data['id']?.toString() ?? '';
  }

  String rowCategory(Map<String, dynamic> data) {
    return (data['category'] ?? '').toString().trim().toLowerCase();
  }

  /// The key a category board is matched on, for both the requested board and
  /// each `top_ranks.category`.
  ///
  /// Two kinds of string reach this provider: discovery's canonical pill keys
  /// (`selectedDiscoverCategoryProvider`, e.g. 'Local & Flavor'), and a
  /// store's raw first category (store profile, merchant dashboard, e.g.
  /// 'Restaurants'). `top_ranks.category` holds each store's own spelling,
  /// because `refresh_top_ranks()` explodes `stores.category` verbatim. Running
  /// both sides through discovery's alias table and then lowercasing makes all
  /// three agree. Lowercasing after is required: the alias table returns
  /// non-alias values with their casing intact.
  String boardCategoryKey(String? value) {
    return normalizeDiscoverCategory(value).toLowerCase();
  }

  double storedRankingScore(Map<String, dynamic> data) {
    return (data['ranking_score'] as num?)?.toDouble() ?? 0.0;
  }

  double effectiveRankingScore(String storeId, Map<String, dynamic> data) {
    return metricsByStore[storeId]?.rankingScore ?? storedRankingScore(data);
  }

  List<Map<String, dynamic>> chosenDocsForCategory() {
    final chosenDocs = <Map<String, dynamic>>[];

    if (category == 'All') {
      final globalByStore = <String, Map<String, dynamic>>{};
      final bestByStore = <String, Map<String, dynamic>>{};

      for (final data in topRanksMap.values) {
        final sid = rowStoreId(data);
        if (sid.isEmpty) continue;

        final normalizedCategory = rowCategory(data);
        if (normalizedCategory == 'all') {
          final existing = globalByStore[sid];
          if (existing == null ||
              effectiveRankingScore(sid, data) >
                  effectiveRankingScore(sid, existing)) {
            globalByStore[sid] = data;
          }
          continue;
        }

        final existing = bestByStore[sid];
        if (existing == null ||
            effectiveRankingScore(sid, data) >
                effectiveRankingScore(sid, existing)) {
          bestByStore[sid] = data;
        }
      }

      final seen = <String>{};
      for (final entry in globalByStore.entries) {
        chosenDocs.add(entry.value);
        seen.add(entry.key);
      }
      for (final entry in bestByStore.entries) {
        if (seen.add(entry.key)) {
          chosenDocs.add(entry.value);
        }
      }
      return chosenDocs;
    }

    // One row per store. With aliases merged, a store that lists both
    // 'Restaurants' and 'Local & Flavor' has two `top_ranks` rows (the unique
    // key is store_id + category) that land on the same board; without this
    // it would appear twice, at two ranks. Same best-score rule as 'All'.
    final boardKey = boardCategoryKey(category);
    final bestByStore = <String, Map<String, dynamic>>{};
    for (final data in topRanksMap.values) {
      if (boardCategoryKey(data['category']?.toString()) != boardKey) continue;
      final sid = rowStoreId(data);
      if (sid.isEmpty) continue;
      final existing = bestByStore[sid];
      if (existing == null ||
          effectiveRankingScore(sid, data) >
              effectiveRankingScore(sid, existing)) {
        bestByStore[sid] = data;
      }
    }
    chosenDocs.addAll(bestByStore.values);

    return chosenDocs;
  }

  _LiveRankingMetrics buildMetrics(List<Map<String, dynamic>> reviews) {
    if (reviews.isEmpty) {
      return _LiveRankingMetrics(
        rankingScore: 0,
        averageRating: 0,
        reviewCount: 0,
        helpfulCount: 0,
        reviewsLast30Days: 0,
        updatedAt: DateTime.now(),
      );
    }

    final cutoff = DateTime.now().subtract(const Duration(days: 30));
    var totalRating = 0.0;
    var helpfulCount = 0;
    var reviewsLast30Days = 0;
    DateTime latestTimestamp = DateTime.fromMillisecondsSinceEpoch(0);

    for (final review in reviews) {
      totalRating += (review['rating'] as num?)?.toDouble() ?? 0.0;
      helpfulCount += ((review['likes_count'] ??
                      review['helpful_count'] ??
                      review['helpfulCount']) as num?)
                  ?.toInt() ??
              0;

      final timestamp = DateTime.tryParse(
            review['updated_at']?.toString() ??
                review['created_at']?.toString() ??
                '',
          ) ??
          DateTime.now();

      if (timestamp.isAfter(cutoff)) {
        reviewsLast30Days++;
      }
      if (timestamp.isAfter(latestTimestamp)) {
        latestTimestamp = timestamp;
      }
    }

    final averageRating = totalRating / reviews.length;
    final rankingScore = RealtimeRankingService.calculateRankingScore(
      averageRating: averageRating,
      reviewCount: reviews.length,
      helpfulCount: helpfulCount,
      reviewsLast30Days: reviewsLast30Days,
    );

    return _LiveRankingMetrics(
      rankingScore: rankingScore,
      averageRating: averageRating,
      reviewCount: reviews.length,
      helpfulCount: helpfulCount,
      reviewsLast30Days: reviewsLast30Days,
      updatedAt: latestTimestamp == DateTime.fromMillisecondsSinceEpoch(0)
          ? DateTime.now()
          : latestTimestamp,
    );
  }

  void emit() {
    if (controller.isClosed) return;

    try {
      final chosenDocs = chosenDocsForCategory();

      final stores = <RankedStoreWithMovement>[];
      for (final data in chosenDocs) {
        final sid = rowStoreId(data);
        final store = storesMap[sid];
        final liveMetrics = metricsByStore[sid];

        final score = liveMetrics?.rankingScore ??
            (data['ranking_score'] ?? 0.0) as num;
        final rating = liveMetrics?.averageRating ??
            (data['average_rating'] ?? store?.rating ?? 0.0) as num;
        final count = liveMetrics?.reviewCount ??
            (data['review_count'] ?? store?.reviewCount ?? 0) as num;

        stores.add(RankedStoreWithMovement(
          id: sid,
          profileId:
              store?.ownerId ?? data['owner_id']?.toString() ?? sid,
          name: store?.businessName ?? data['store_name'] ?? 'Unknown',
          photoUrl: store?.photoUrl ?? data['photo_url'],
          category:
              store?.categories.isNotEmpty == true ? store!.categories : data['category']?.toString(),
          city: store?.city,
          address: store?.address,
          description: store?.description,
          productType: store?.productType,
          workingHours: store?.workingHours,
          latitude: store?.latitude,
          longitude: store?.longitude,
          rankingScore: score.toDouble(),
          averageRating: rating.toDouble(),
          reviewCount: count.toInt(),
          currentRank: 0,
          previousRank: previousRanks[sid],
          rankDelta: 0,
          rankDirection: 'stable',
          createdAt: store?.createdAt,
          updatedAt: liveMetrics?.updatedAt ??
              (data['updated_at'] != null
                  ? DateTime.tryParse(data['updated_at'].toString())
                  : null),
          // Live metrics where this store has been refreshed, otherwise the
          // values `refreshMetricsForStores` stashed back onto the top_ranks
          // row. Both paths are real; only the fallthrough to 0 means "not
          // measured yet".
          helpfulCount: liveMetrics?.helpfulCount ??
              (data['helpful_count'] as num?)?.toInt() ??
              0,
          reviewsLast30Days: liveMetrics?.reviewsLast30Days ??
              (data['reviews_last_30_days'] as num?)?.toInt() ??
              0,
        ));
      }

      stores.sort((a, b) {
        final cmp = b.rankingScore.compareTo(a.rankingScore);
        if (cmp != 0) return cmp;
        return b.reviewCount.compareTo(a.reviewCount);
      });

      for (var i = 0; i < stores.length; i++) {
        final s = stores[i];
        final newRank = i + 1;
        final prevRank = previousRanks[s.id];
        final delta = prevRank != null ? prevRank - newRank : 0;
        final direction = RealtimeRankingService.calculateRankDirection(prevRank, newRank);

        stores[i] = RankedStoreWithMovement(
          id: s.id,
          profileId: s.profileId,
          name: s.name,
          photoUrl: s.photoUrl,
          category: s.category,
          city: s.city,
          address: s.address,
          description: s.description,
          productType: s.productType,
          workingHours: s.workingHours,
          latitude: s.latitude,
          longitude: s.longitude,
          rankingScore: s.rankingScore,
          averageRating: s.averageRating,
          reviewCount: s.reviewCount,
          currentRank: newRank,
          previousRank: prevRank,
          rankDelta: delta,
          rankDirection: direction,
          createdAt: s.createdAt,
          updatedAt: s.updatedAt,
          // This loop rebuilds every store field-by-field to stamp the rank
          // on it. A field left out here silently resets to its default on
          // every emission — which for these two would read as an honest
          // "nothing earned" and never look like a bug. Carry them through.
          helpfulCount: s.helpfulCount,
          reviewsLast30Days: s.reviewsLast30Days,
        );
      }

      previousRanks = { for (var s in stores) s.id: s.currentRank };
      if (!controller.isClosed) controller.add(stores);
    } catch (e, st) {
      AppLogger.error('Error in ranking stream emit: $e', st);
    }
  }

  Future<void> refreshMetricsForStores(
    Iterable<String> ids, {
    bool forceStoreSync = false,
  }) async {
    final uniqueIds = ids
        .map((id) => id.trim())
        .where((id) => id.isNotEmpty)
        .toSet()
        .toList(growable: false);
    if (uniqueIds.isEmpty) return;

    final reviewRepo = ref.read(reviewRepositoryProvider);
    final storeRepo = ref.read(storeRepositoryProvider);

    await Future.wait(uniqueIds.map((storeId) async {
      try {
        if (forceStoreSync || !storesMap.containsKey(storeId)) {
          final store = await storeRepo.getStoreById(storeId);
          if (store != null) {
            storesMap[storeId] = store;
          }
        }

        final reviews = await reviewRepo.getStoreReviews(storeId);
        final metrics = buildMetrics(reviews);
        metricsByStore[storeId] = metrics;

        for (final data in topRanksMap.values) {
          if (rowStoreId(data) != storeId) continue;
          data['ranking_score'] = metrics.rankingScore;
          data['average_rating'] = metrics.averageRating;
          data['review_count'] = metrics.reviewCount;
          data['helpful_count'] = metrics.helpfulCount;
          data['reviews_last_30_days'] = metrics.reviewsLast30Days;
          data['updated_at'] = metrics.updatedAt.toIso8601String();
        }
      } catch (e) {
        AppLogger.error('Error refreshing ranking metrics for $storeId: $e');
      }
    }));

    emit();
  }

  // Listen to Top Ranks using optimized repository stream
  final rankingRepo = ref.read(rankingRepositoryProvider);
  subTopRanks = rankingRepo.getRankingStream(category: category).listen((data) async {
    topRanksMap.clear();
    final newIds = <String>[];
    for (final m in data) {
      final id = m['id'].toString();
      topRanksMap[id] = m;
      final sid = m['store_id']?.toString() ?? id;
      if (!storesMap.containsKey(sid)) {
        newIds.add(sid);
      }
    }
    
    // Sync details for any new stores we haven't seen before
    if (newIds.isNotEmpty) {
      await syncStoreDetails(newIds);
    }
    emit();
    final idsToRefresh = chosenDocsForCategory()
        .map(rowStoreId)
        .where((id) => id.isNotEmpty)
        .take(category == 'All' ? 24 : 16)
        .toList(growable: false);
    unawaited(refreshMetricsForStores(idsToRefresh));
  }, onError: (Object error, StackTrace stackTrace) {
    // Without this a refused or dropped `top_ranks` subscription never
    // reached the board: the provider sat in loading forever. `addError`
    // surfaces it as AsyncError, whose Retry invalidates this provider.
    AppLogger.error('Ranking stream failed for $category: $error', stackTrace);
    if (!controller.isClosed) controller.addError(error, stackTrace);
  });
  
  // Listen for local events to trigger updates
  final eventBus = ref.watch(eventBusProvider);
  subEvents = eventBus.stream.listen((event) async {
    if (event is StoreUpdatedEvent) {
      storesMap.remove(event.storeId);
      await refreshMetricsForStores([event.storeId], forceStoreSync: true);
      return;
    }
    if (event is ReviewCreatedEvent) {
      await refreshMetricsForStores([event.storeId]);
      return;
    }
    if (event is GenericTableChangeEvent && event.tableName == 'reviews') {
      final storeId = event.record['store_id']?.toString() ?? '';
      if (storeId.isNotEmpty) {
        await refreshMetricsForStores([storeId]);
        return;
      }
    }
    if (event is ProductUpdatedEvent) {
      emit();
    }
  });

  ref.onDispose(() {
    subTopRanks?.cancel();
    subEvents?.cancel();
    controller.close();
  });

  return controller.stream;
});

/// Provider to initialize rankings (legacy trigger for main.dart).
///
/// Nothing reads it since 2026-09-14 (main.dart's read was dropped with the
/// retired `SupabaseTopRanksWriter`). Left for the dead-code pass.
final initializeRankingsProvider = FutureProvider.autoDispose<void>((ref) async {
  // Logic moved to streaming, this is just to prevent main.dart from breaking
  AppLogger.debug('Rankings system initialized');
});

/// Provider to get rank state for a specific store - more targeted
final storeRankStateProvider =
    StreamProvider.autoDispose.family<RankedStoreWithMovement?, String>((ref, storeId) {
  // We still watch the ranking stream but now it's much smaller and more efficient
  final rankingStreamAsync = ref.watch(rankingStreamProvider('All'));

  return rankingStreamAsync.when(
    data: (stores) async* {
      final matching = stores.where((store) => store.id == storeId);
      yield matching.isEmpty ? null : matching.first;
    },
    loading: () async* {
      yield null;
    },
    error: (_, __) async* {
      yield null;
    },
  );
});

/// Refresh ranking state
class RefreshRankingState {
  final bool isRefreshing;
  final DateTime? lastRefreshedAt;
  final DateTime? lastRequestAt;

  RefreshRankingState({
    this.isRefreshing = false,
    this.lastRefreshedAt,
    this.lastRequestAt,
  });

  RefreshRankingState copyWith({
    bool? isRefreshing,
    DateTime? lastRefreshedAt,
    DateTime? lastRequestAt,
  }) {
    return RefreshRankingState(
      isRefreshing: isRefreshing ?? this.isRefreshing,
      lastRefreshedAt: lastRefreshedAt ?? this.lastRefreshedAt,
      lastRequestAt: lastRequestAt ?? this.lastRequestAt,
    );
  }

  bool canRefresh() {
    if (lastRequestAt == null) return true;
    return DateTime.now().difference(lastRequestAt!).inSeconds >= 2;
  }
}

class RefreshRankingNotifier extends StateNotifier<RefreshRankingState> {
  final Ref ref;

  RefreshRankingNotifier(this.ref)
      : super(RefreshRankingState(lastRefreshedAt: DateTime.now()));

  Future<void> requestRefresh(String category) async {
    if (!state.canRefresh()) return;

    state = state.copyWith(isRefreshing: true, lastRequestAt: DateTime.now());

    try {
      ref.invalidate(rankingStreamProvider(category));
      await Future.delayed(const Duration(milliseconds: 300));
      state = state.copyWith(isRefreshing: false, lastRefreshedAt: DateTime.now());
    } catch (e, st) {
      state = state.copyWith(isRefreshing: false);
      AppLogger.error('Error refreshing rankings', st);
    }
  }

  void reset() {
    state = RefreshRankingState(lastRefreshedAt: DateTime.now());
  }
}

final refreshRankingProvider =
    StateNotifierProvider<RefreshRankingNotifier, RefreshRankingState>((ref) {
  return RefreshRankingNotifier(ref);
});

/// Rank Movement Tracking Helpers
class PositionSwapEvent {
  final String storeId;
  final int fromIndex;
  final int toIndex;
  final String direction;
  final int steps;
  final DateTime timestamp;

  PositionSwapEvent({
    required this.storeId,
    required this.fromIndex,
    required this.toIndex,
    required this.direction,
    required this.steps,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();
}

class RankingListDiff {
  final List<RankedStoreWithMovement> currentList;
  final List<RankedStoreWithMovement> previousList;
  final List<PositionSwapEvent> swaps;
  final Map<String, int> oldIndexMap;
  final Map<String, int> newIndexMap;

  RankingListDiff({
    required this.currentList,
    required this.previousList,
    required this.swaps,
    required this.oldIndexMap,
    required this.newIndexMap,
  });

  bool get hasChanges => swaps.isNotEmpty;

  PositionSwapEvent? getSwapForStore(String storeId) {
    try {
      return swaps.firstWhere((s) => s.storeId == storeId);
    } catch (_) {
      return null;
    }
  }
}

RankingListDiff _calculateRankingDiff(
  List<RankedStoreWithMovement> currentList,
  List<RankedStoreWithMovement> previousList,
) {
  final oldIndexMap = <String, int>{};
  for (var i = 0; i < previousList.length; i++) {
    oldIndexMap[previousList[i].id] = i;
  }

  final newIndexMap = <String, int>{};
  for (var i = 0; i < currentList.length; i++) {
    newIndexMap[currentList[i].id] = i;
  }

  final swaps = <PositionSwapEvent>[];
  for (var currentIdx = 0; currentIdx < currentList.length; currentIdx++) {
    final currentStore = currentList[currentIdx];
    final oldIdx = oldIndexMap[currentStore.id];

    if (oldIdx != null && oldIdx != currentIdx) {
      swaps.add(PositionSwapEvent(
        storeId: currentStore.id,
        fromIndex: oldIdx,
        toIndex: currentIdx,
        direction: currentIdx < oldIdx ? 'up' : 'down',
        steps: (oldIdx - currentIdx).abs(),
      ));
    }
  }

  return RankingListDiff(
    currentList: currentList,
    previousList: previousList,
    swaps: swaps,
    oldIndexMap: oldIndexMap,
    newIndexMap: newIndexMap,
  );
}

class PreviousRankingNotifier
    extends StateNotifier<Map<String, List<RankedStoreWithMovement>>> {
  PreviousRankingNotifier() : super({});

  void updatePrevious(String category, List<RankedStoreWithMovement> ranking) {
    state = {...state, category: ranking};
  }

  List<RankedStoreWithMovement> getPrevious(String category) => state[category] ?? [];
}

final previousRankingStateProvider = StateNotifierProvider<
    PreviousRankingNotifier, Map<String, List<RankedStoreWithMovement>>>((ref) {
  return PreviousRankingNotifier();
});

final rankingDiffStreamProvider =
    StreamProvider.family<RankingListDiff, String>((ref, category) {
  final rankingStream = ref.watch(rankingStreamProvider(category));
  final previousRankingNotifier = ref.watch(previousRankingStateProvider.notifier);

  return rankingStream.when(
    data: (current) async* {
      final previous = previousRankingNotifier.getPrevious(category);
      final diff = _calculateRankingDiff(current, previous);
      previousRankingNotifier.updatePrevious(category, current);
      yield diff;
    },
    loading: () async* {
      yield RankingListDiff(
          currentList: [],
          previousList: [],
          swaps: [],
          oldIndexMap: {},
          newIndexMap: {});
    },
    error: (e, __) async* {
       yield RankingListDiff(
          currentList: [],
          previousList: [],
          swaps: [],
          oldIndexMap: {},
          newIndexMap: {});
    },
  );
});
