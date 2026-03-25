import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:myagoraz/services/event_bus/app_event_bus.dart';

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
  final String name;
  final String? photoUrl;
  final double rankingScore;
  final double averageRating;
  final int reviewCount;
  final int currentRank;
  final int? previousRank;
  final int rankDelta;
  final String rankDirection; // 'up', 'down', or 'stable'
  final DateTime? updatedAt;

  RankedStoreWithMovement({
    required this.id,
    required this.name,
    this.photoUrl,
    required this.rankingScore,
    required this.averageRating,
    required this.reviewCount,
    required this.currentRank,
    this.previousRank,
    required this.rankDelta,
    required this.rankDirection,
    this.updatedAt,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'photoUrl': photoUrl,
        'rankingScore': rankingScore,
        'averageRating': averageRating,
        'reviewCount': reviewCount,
        'currentRank': currentRank,
        'previousRank': previousRank,
        'rankDelta': rankDelta,
        'rankDirection': rankDirection,
        'updatedAt': updatedAt?.toIso8601String(),
      };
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

  void emit() {
    if (controller.isClosed) return;

    try {
      final keyLower = category.toLowerCase();
      final chosenDocs = <Map<String, dynamic>>[];

      if (category == 'All') {
        final Map<String, Map<String, dynamic>> bestByStore = {};
        for (final data in topRanksMap.values) {
          final sid = data['store_id']?.toString() ?? data['id']?.toString() ?? '';
          if (sid.isEmpty) continue;
          
          final rs = (data['ranking_score'] ?? 0) as num;
          final existing = bestByStore[sid];
          if (existing == null || rs.toDouble() > (existing['ranking_score'] as num).toDouble()) {
            bestByStore[sid] = data;
          }
        }
        chosenDocs.addAll(bestByStore.values);
      } else {
        for (final data in topRanksMap.values) {
          final cat = (data['category'] ?? '').toString();
          if (cat.toLowerCase() == keyLower) {
            chosenDocs.add(data);
          }
        }
      }

      final stores = <RankedStoreWithMovement>[];
      for (final data in chosenDocs) {
        final sid = data['store_id']?.toString() ?? data['id']?.toString() ?? '';
        final store = storesMap[sid];
        
        final score = (data['ranking_score'] ?? 0.0) as num;
        final rating = (data['average_rating'] ?? store?.rating ?? 0.0) as num;
        final count = (data['review_count'] ?? store?.reviewCount ?? 0) as num;

        stores.add(RankedStoreWithMovement(
          id: sid,
          name: store?.businessName ?? data['store_name'] ?? 'Unknown',
          photoUrl: store?.photoUrl ?? data['photo_url'],
          rankingScore: score.toDouble(),
          averageRating: rating.toDouble(),
          reviewCount: count.toInt(),
          currentRank: 0,
          previousRank: previousRanks[sid],
          rankDelta: 0,
          rankDirection: 'stable',
          updatedAt: data['updated_at'] != null ? DateTime.parse(data['updated_at']) : null,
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
          name: s.name,
          photoUrl: s.photoUrl,
          rankingScore: s.rankingScore,
          averageRating: s.averageRating,
          reviewCount: s.reviewCount,
          currentRank: newRank,
          previousRank: prevRank,
          rankDelta: delta,
          rankDirection: direction,
          updatedAt: s.updatedAt,
        );
      }

      previousRanks = { for (var s in stores) s.id: s.currentRank };
      if (!controller.isClosed) controller.add(stores);
    } catch (e, st) {
      AppLogger.error('Error in ranking stream emit: $e', st);
    }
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
  });
  
  // Listen for local events to trigger updates
  final eventBus = ref.watch(eventBusProvider);
  subEvents = eventBus.stream.listen((event) {
    if (event is ProductUpdatedEvent || 
        event is StoreUpdatedEvent || 
        event is ReviewCreatedEvent) {
      if (event is StoreUpdatedEvent) {
        storesMap.remove(event.storeId);
      }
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

/// Provider to initialize rankings (legacy trigger for main.dart)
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
