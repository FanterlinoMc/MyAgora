import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/logger_service.dart';
import '../ui/reviews/realtime_ranking_service.dart';
import '../helpers/firestore_utils.dart';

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
    StreamProvider.family<List<RankedStoreWithMovement>, String>(
        (ref, category) {
  final controller =
      StreamController<List<RankedStoreWithMovement>>.broadcast();

  // Track previous ranks to detect movement
  Map<String, int> previousRanks = {};
  List<RankedStoreWithMovement> previousRankedStores = [];

  StreamSubscription? subscription;

  void processDocs(List<dynamic> docs) {
    try {
      final stores = <RankedStoreWithMovement>[];

      final keyName = category.trim();
      final keyNameLower = keyName.toLowerCase();

      for (final doc in docs) {
        // Support QueryDocumentSnapshot/DocumentSnapshot or plain Map on web
        Map<String, dynamic> data;
        String id = '';
        if (doc is QueryDocumentSnapshot || doc is DocumentSnapshot) {
          data = (doc as dynamic).data() as Map<String, dynamic>;
          id = (doc as dynamic).id?.toString() ?? '';
        } else if (doc is Map<String, dynamic>) {
          data = doc;
          id = (data['id']?.toString() ?? '');
        } else if (doc is Map) {
          data = Map<String, dynamic>.from(doc);
          id = (data['id']?.toString() ?? '');
        } else {
          continue;
        }

        final topRanks = data['topRanks'] as Map<String, dynamic>?;
        if (topRanks == null) continue;

        Map<String, dynamic>? chosen;
        if (category == 'All') {
          double best = -double.maxFinite;
          topRanks.forEach((k, v) {
            try {
              final val = Map<String, dynamic>.from(v as Map);
              final rs = (val['rankingScore'] ?? 0) as num;
              final rscore = rs.toDouble();
              if (rscore > best) {
                best = rscore;
                chosen = val;
              }
            } catch (_) {}
          });
        } else {
          String? matchedKey;
          if (topRanks.containsKey(keyName)) {
            matchedKey = keyName;
          } else {
            final found = topRanks.keys.firstWhere(
              (k) => k.toString().toLowerCase() == keyNameLower,
              orElse: () => '',
            );
            if (found.isNotEmpty) matchedKey = found;
          }

          if (matchedKey != null) {
            chosen = Map<String, dynamic>.from(topRanks[matchedKey] as Map);
          } else {
            topRanks.forEach((k, v) {
              try {
                final val = Map<String, dynamic>.from(v as Map);
                final cat = (val['category'] ?? '').toString().trim();
                if (cat == category || cat.toLowerCase() == keyNameLower)
                  chosen = val;
              } catch (_) {}
            });
          }
        }

        if (chosen == null) continue;

        final chosenMap = Map<String, dynamic>.from(chosen as Map);

        final dynamic rs = chosenMap['rankingScore'] ?? 0.0;
        final double score = rs is num
            ? rs.toDouble()
            : double.tryParse(rs?.toString() ?? '') ?? 0.0;
        final dynamic rc = chosenMap['reviewCount'] ?? 0;
        final int parsedReviewCount =
            rc is num ? rc.toInt() : int.tryParse(rc?.toString() ?? '') ?? 0;
        final dynamic ar = chosenMap['averageRating'] ?? 0.0;
        final double parsedAverageRating = ar is num
            ? ar.toDouble()
            : double.tryParse(ar?.toString() ?? '') ?? 0.0;
        DateTime? updatedAt;
        final updatedAtField = chosenMap['updatedAt'];
        if (updatedAtField is Timestamp) updatedAt = updatedAtField.toDate();

        // Extract photoUrl with proper null safety
        String? photoUrl;
        final photoUrlField = data['photoUrl'] ??
            data['imageUrl'] ??
            data['photo'] ??
            data['profilePhoto'] ??
            data['logo'] ??
            data['storeLogo'];
        if (photoUrlField is String && photoUrlField.isNotEmpty) {
          photoUrl = photoUrlField;
        }

        stores.add(RankedStoreWithMovement(
          id: id,
          name: data['storeName'] ??
              data['businessName'] ??
              data['name'] ??
              'Unknown',
          photoUrl: photoUrl,
          rankingScore: score,
          averageRating: parsedAverageRating,
          reviewCount: parsedReviewCount,
          currentRank: 0,
          previousRank: previousRanks[doc.id],
          rankDelta: 0,
          rankDirection: 'stable',
          updatedAt: updatedAt,
        ));
      }

      // Sort by rankingScore DESC then reviewCount
      stores.sort((a, b) {
        final scoreCompare = b.rankingScore.compareTo(a.rankingScore);
        if (scoreCompare != 0) return scoreCompare;
        return b.reviewCount.compareTo(a.reviewCount);
      });

      for (var i = 0; i < stores.length; i++) {
        final store = stores[i];
        final newRank = i + 1;
        final previousRank = previousRanks[store.id];
        final rankDelta = previousRank != null ? previousRank - newRank : 0;
        final rankDirection = RealtimeRankingService.calculateRankDirection(
            previousRank, newRank);

        stores[i] = RankedStoreWithMovement(
          id: store.id,
          name: store.name,
          photoUrl: store.photoUrl,
          rankingScore: store.rankingScore,
          averageRating: store.averageRating,
          reviewCount: store.reviewCount,
          currentRank: newRank,
          previousRank: previousRank,
          rankDelta: rankDelta,
          rankDirection: rankDirection,
          updatedAt: store.updatedAt,
        );
      }

      previousRanks = {
        for (var i = 0; i < stores.length; i++) stores[i].id: i + 1
      };
      previousRankedStores = stores;

      if (!controller.isClosed) controller.add(stores);
    } catch (e, st) {
      AppLogger.e('Error building ranking list', e, st);
      if (!controller.isClosed) controller.add([]);
    }
  }

  void processSnapshot(dynamic snapshot) {
    final docs = snapshotToDocsList(snapshot);
    processDocs(docs);
  }

  // We'll listen to the `top_ranks` collection for per-category ranking entries
  // and also keep an in-memory map of store documents from `Stores`/`stores`
  // so we can enrich top_ranks entries with store metadata (name, photo).
  final storesMap = <String, dynamic>{};
  final topRanksMap = <String, dynamic>{};

  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? subStores;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? subStoresLower;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? subTopRanks;

  bool isDisposed = false;

  void emitFromTopRanksAndStores() {
    // Guard against calls after disposal
    if (isDisposed || controller.isClosed) return;

    // Build list of chosen top_ranks docs depending on category
    final chosenDocs = <dynamic>[];

    // If topRanksMap is empty, fall back to using store data directly
    if (topRanksMap.isEmpty && storesMap.isNotEmpty) {
      // Fallback: use store documents directly
      for (final storeDoc in storesMap.values) {
        final storeData =
            (storeDoc is QueryDocumentSnapshot || storeDoc is DocumentSnapshot)
                ? (storeDoc as dynamic).data()
                : storeDoc;
        final cat =
            (storeData['storeCategory'] ?? storeData['primaryCategory'] ?? '')
                .toString();

        if (category == 'All' || cat.toLowerCase() == category.toLowerCase()) {
          chosenDocs.add(storeDoc);
        }
      }
    } else if (category == 'All') {
      // For each store, pick the top_ranks doc with the highest rankingScore
      final Map<String, dynamic> bestByStore = {};
      for (final doc in topRanksMap.values) {
        final data = (doc is QueryDocumentSnapshot || doc is DocumentSnapshot)
            ? (doc as dynamic).data()
            : doc;
        if (data == null) continue;

        final sid = data['storeId']?.toString() ??
            ((doc is QueryDocumentSnapshot || doc is DocumentSnapshot)
                ? (doc as dynamic).id
                : (data['id']?.toString() ?? ''));
        final rs = (data['rankingScore'] ?? 0) as num? ?? 0;
        final existing = bestByStore[sid];
        if (existing == null) {
          bestByStore[sid] = doc;
        } else {
          final existingData = (existing is QueryDocumentSnapshot ||
                  existing is DocumentSnapshot)
              ? (existing as dynamic).data()
              : existing;
          final ers = (existingData['rankingScore'] ?? 0) as num? ?? 0;
          if (rs.toDouble() > ers.toDouble()) bestByStore[sid] = doc;
        }
      }
      chosenDocs.addAll(bestByStore.values);
    } else {
      final keyLower = category.toLowerCase();
      for (final doc in topRanksMap.values) {
        final data = (doc is QueryDocumentSnapshot || doc is DocumentSnapshot)
            ? (doc as dynamic).data()
            : doc;
        if (data == null) continue;
        final cat =
            (data['category'] ?? data['storeCategory'] ?? '').toString();
        if (cat.toLowerCase() == keyLower) chosenDocs.add(doc);
      }
    }

    // Now convert chosenDocs into RankedStoreWithMovement entries
    final stores = <RankedStoreWithMovement>[];
    for (final doc in chosenDocs) {
      try {
        final data = (doc is QueryDocumentSnapshot || doc is DocumentSnapshot)
            ? (doc as dynamic).data()
            : doc;
        if (data == null) continue;

        final sid = data['storeId']?.toString() ??
            ((doc is QueryDocumentSnapshot || doc is DocumentSnapshot)
                ? (doc as dynamic).id
                : (data['id']?.toString() ?? ''));
        final storeDoc = storesMap[sid];
        final storeData = storeDoc?.data() ?? <String, dynamic>{};
        final dynamic rs = data['rankingScore'] ?? 0.0;
        final double score = rs is num
            ? rs.toDouble()
            : double.tryParse(rs?.toString() ?? '') ?? 0.0;
        final dynamic rc = data['reviewCount'] ?? 0;
        final int parsedReviewCount =
            rc is num ? rc.toInt() : int.tryParse(rc?.toString() ?? '') ?? 0;
        final dynamic ar = data['averageRating'] ?? 0.0;
        final double parsedAverageRating = ar is num
            ? ar.toDouble()
            : double.tryParse(ar?.toString() ?? '') ?? 0.0;

        DateTime? updatedAt;
        final updatedAtField = data['updatedAt'];
        if (updatedAtField is Timestamp) updatedAt = updatedAtField.toDate();

        // Extract photoUrl with proper null safety
        String? photoUrl;
        final photoUrlField = storeData['photoUrl'] ??
            storeData['imageUrl'] ??
            storeData['photo'] ??
            storeData['profilePhoto'] ??
            storeData['logo'] ??
            storeData['storeLogo'] ??
            data['photoUrl'] ??
            data['imageUrl'] ??
            data['photo'] ??
            data['profilePhoto'] ??
            data['logo'] ??
            data['storeLogo'];
        if (photoUrlField is String && photoUrlField.isNotEmpty) {
          photoUrl = photoUrlField;
        }

        stores.add(RankedStoreWithMovement(
          id: sid.isNotEmpty
              ? sid
              : ((doc is QueryDocumentSnapshot || doc is DocumentSnapshot)
                  ? (doc as dynamic).id
                  : (data['id']?.toString() ?? '')),
          name: storeData['storeName'] ??
              storeData['businessName'] ??
              storeData['name'] ??
              (data['storeName'] ?? 'Unknown'),
          photoUrl: photoUrl,
          rankingScore: score,
          averageRating: parsedAverageRating,
          reviewCount: parsedReviewCount,
          currentRank: 0,
          previousRank: previousRanks[sid],
          rankDelta: 0,
          rankDirection: 'stable',
          updatedAt: updatedAt,
        ));
      } catch (_) {}
    }

    // Sort by rankingScore desc then reviewCount
    stores.sort((a, b) {
      final scoreCompare = b.rankingScore.compareTo(a.rankingScore);
      if (scoreCompare != 0) return scoreCompare;
      return b.reviewCount.compareTo(a.reviewCount);
    });

    for (var i = 0; i < stores.length; i++) {
      final store = stores[i];
      final newRank = i + 1;
      final previousRank = previousRanks[store.id];
      final rankDelta = previousRank != null ? previousRank - newRank : 0;
      final rankDirection =
          RealtimeRankingService.calculateRankDirection(previousRank, newRank);

      stores[i] = RankedStoreWithMovement(
        id: store.id,
        name: store.name,
        photoUrl: store.photoUrl,
        rankingScore: store.rankingScore,
        averageRating: store.averageRating,
        reviewCount: store.reviewCount,
        currentRank: newRank,
        previousRank: previousRank,
        rankDelta: rankDelta,
        rankDirection: rankDirection,
        updatedAt: store.updatedAt,
      );
    }

    previousRanks = {
      for (var i = 0; i < stores.length; i++) stores[i].id: i + 1
    };
    previousRankedStores = stores;

    if (!controller.isClosed) controller.add(stores);
  }

  subTopRanks = FirebaseFirestore.instance
      .collection('top_ranks')
      .snapshots()
      .listen((snap) {
    final items = snapshotToDocsList(snap);
    topRanksMap.clear();
    for (final d in items) {
      try {
        if (d is QueryDocumentSnapshot || d is DocumentSnapshot) {
          final id = (d as dynamic).id?.toString() ?? '';
          if (id.isNotEmpty) topRanksMap[id] = d;
        } else if (d is Map) {
          final id = (d['id']?.toString() ?? '');
          if (id.isNotEmpty) topRanksMap[id] = d;
        }
      } catch (_) {}
    }
    emitFromTopRanksAndStores();
  }, onError: (_) {});

  subStores = FirebaseFirestore.instance
      .collection('Stores')
      .snapshots()
      .listen((snap) {
    final items = snapshotToDocsList(snap);
    storesMap.clear();
    for (final d in items) {
      try {
        if (d is QueryDocumentSnapshot || d is DocumentSnapshot) {
          final id = (d as dynamic).id?.toString() ?? '';
          if (id.isNotEmpty) storesMap[id] = d;
        } else if (d is Map) {
          final id = (d['id']?.toString() ?? '');
          if (id.isNotEmpty) storesMap[id] = d;
        }
      } catch (_) {}
    }
    emitFromTopRanksAndStores();
  }, onError: (_) {});

  subStoresLower = FirebaseFirestore.instance
      .collection('stores')
      .snapshots()
      .listen((snap) {
    final items = snapshotToDocsList(snap);
    storesMap.clear();
    for (final d in items) {
      try {
        if (d is QueryDocumentSnapshot || d is DocumentSnapshot) {
          final id = (d as dynamic).id?.toString() ?? '';
          if (id.isNotEmpty) storesMap[id] = d;
        } else if (d is Map) {
          final id = (d['id']?.toString() ?? '');
          if (id.isNotEmpty) storesMap[id] = d;
        }
      } catch (_) {}
    }
    emitFromTopRanksAndStores();
  }, onError: (_) {});

  ref.onDispose(() {
    isDisposed = true;
    subStores?.cancel();
    subStoresLower?.cancel();
    subTopRanks?.cancel();
    controller.close();
  });

  return controller.stream;
});

/// Provider to initialize and recalculate all store rankings on app startup
final initializeRankingsProvider = FutureProvider<void>((ref) async {
  final calculator = ref.read(storeRankingCalculatorProvider);

  try {
    // Fetch all stores
    final stores = await FirebaseFirestore.instance.collection('Stores').get();
    if (snapshotLength(stores) == 0) {
      // Try lowercase collection
      final storesLower =
          await FirebaseFirestore.instance.collection('stores').get();
      if (snapshotLength(storesLower) == 0) return;

      // Initialization of per-store rankings on startup is skipped here because
      // RealtimeRankingService does not expose `calculateAndUpdateRanking`.
      // If startup initialization is required, implement that method in
      // RealtimeRankingService and call it here.
      for (final doc in snapshotToDocsList(storesLower)) {
        try {
          final id = (doc is QueryDocumentSnapshot || doc is DocumentSnapshot)
              ? (doc as dynamic).id
              : (doc is Map ? doc['id'] : null);
          // no-op
        } catch (e, st) {
          AppLogger.e('Error initializing ranking for store', e, st);
        }
      }
    } else {
      // Initialization of per-store rankings on startup is skipped here because
      // RealtimeRankingService does not expose `calculateAndUpdateRanking`.
      // If startup initialization is required, implement that method in
      // RealtimeRankingService and call it here.
      for (final doc in snapshotToDocsList(stores)) {
        try {
          final id = (doc is QueryDocumentSnapshot || doc is DocumentSnapshot)
              ? (doc as dynamic).id
              : (doc is Map ? doc['id'] : null);
          // no-op
        } catch (e, st) {
          AppLogger.e('Error initializing ranking for store', e, st);
        }
      }
    }
  } catch (e, st) {
    AppLogger.e('Error initializing rankings', e, st);
  }
});

/// Provider to get rank state for a specific store
final storeRankStateProvider =
    StreamProvider.family<RankedStoreWithMovement?, String>((ref, storeId) {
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

/// Refresh trigger state notifier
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

  /// Check if enough time has passed since last request (cooldown: 2 seconds)
  bool canRefresh() {
    if (lastRequestAt == null) return true;
    return DateTime.now().difference(lastRequestAt!).inSeconds >= 2;
  }
}

class RefreshRankingNotifier extends StateNotifier<RefreshRankingState> {
  final Ref ref;
  static const Duration _refreshCooldown = Duration(seconds: 2);

  RefreshRankingNotifier(this.ref)
      : super(RefreshRankingState(lastRefreshedAt: DateTime.now()));

  /// Request refresh - respects cooldown to prevent spam
  Future<void> requestRefresh(String category) async {
    if (!state.canRefresh()) {
      // Still in cooldown, skip
      return;
    }

    final now = DateTime.now();
    state = state.copyWith(
      isRefreshing: true,
      lastRequestAt: now,
    );

    try {
      // Invalidate the ranking stream to force re-fetch from Firestore
      ref.invalidate(rankingStreamProvider(category));

      // Wait a brief moment for the stream to reset
      await Future.delayed(const Duration(milliseconds: 300));

      state = state.copyWith(
        isRefreshing: false,
        lastRefreshedAt: DateTime.now(),
      );
    } catch (e, st) {
      state = state.copyWith(isRefreshing: false);
      AppLogger.e('Error refreshing rankings', e, st);
    }
  }

  /// Reset refresh state (manual override)
  void reset() {
    state = RefreshRankingState(lastRefreshedAt: DateTime.now());
  }
}

/// Provider for refresh state
final refreshRankingProvider =
    StateNotifierProvider<RefreshRankingNotifier, RefreshRankingState>((ref) {
  return RefreshRankingNotifier(ref);
});

/// Position swap event - represents a single store movement
class PositionSwapEvent {
  final String storeId;
  final int fromIndex;
  final int toIndex;
  final String direction; // 'up' or 'down'
  final int steps; // how many positions moved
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

/// Ranking list diff - detects position changes between two lists
class RankingListDiff {
  final List<RankedStoreWithMovement> currentList;
  final List<RankedStoreWithMovement> previousList;
  final List<PositionSwapEvent> swaps;
  final Map<String, int> oldIndexMap; // storeId → old index
  final Map<String, int> newIndexMap; // storeId → new index

  RankingListDiff({
    required this.currentList,
    required this.previousList,
    required this.swaps,
    required this.oldIndexMap,
    required this.newIndexMap,
  });

  /// Get swap for a specific store
  PositionSwapEvent? getSwapForStore(String storeId) {
    try {
      return swaps.firstWhere((s) => s.storeId == storeId);
    } catch (e) {
      return null;
    }
  }

  /// Check if list actually changed
  bool get hasChanges => swaps.isNotEmpty;

  /// Get stores that didn't move
  List<String> get stableStores {
    final movedIds = swaps.map((s) => s.storeId).toSet();
    return currentList
        .map((s) => s.id)
        .where((id) => !movedIds.contains(id))
        .toList();
  }
}

/// Calculate position diffs between two ranking lists
/// Compares sequential stores (1st vs 2nd, 2nd vs 3rd, etc.) to detect swaps
RankingListDiff _calculateRankingDiff(
  List<RankedStoreWithMovement> currentList,
  List<RankedStoreWithMovement> previousList,
) {
  // Build index maps
  final oldIndexMap = <String, int>{};
  for (var i = 0; i < previousList.length; i++) {
    oldIndexMap[previousList[i].id] = i;
  }

  final newIndexMap = <String, int>{};
  for (var i = 0; i < currentList.length; i++) {
    newIndexMap[currentList[i].id] = i;
  }

  // Detect swaps by comparing sequential positions
  final swaps = <PositionSwapEvent>[];
  final processedStores = <String>{};

  // Scan through current list and compare with previous positions
  for (var currentIdx = 0; currentIdx < currentList.length; currentIdx++) {
    final currentStore = currentList[currentIdx];
    final oldIdx = oldIndexMap[currentStore.id];

    // Only process if store existed in previous list
    if (oldIdx != null && oldIdx != currentIdx) {
      if (!processedStores.contains(currentStore.id)) {
        final direction = currentIdx < oldIdx ? 'up' : 'down';
        final steps = (oldIdx - currentIdx).abs();

        swaps.add(PositionSwapEvent(
          storeId: currentStore.id,
          fromIndex: oldIdx,
          toIndex: currentIdx,
          direction: direction,
          steps: steps,
        ));

        processedStores.add(currentStore.id);
      }
    }
  }

  // Sort swaps by index to process in order (upward moves first, then downward)
  swaps.sort((a, b) {
    if (a.direction != b.direction) {
      return a.direction == 'up' ? -1 : 1;
    }
    return a.fromIndex.compareTo(b.fromIndex);
  });

  return RankingListDiff(
    currentList: currentList,
    previousList: previousList,
    swaps: swaps,
    oldIndexMap: oldIndexMap,
    newIndexMap: newIndexMap,
  );
}

/// State notifier to track previous ranking state for diff calculation
class PreviousRankingNotifier
    extends StateNotifier<Map<String, List<RankedStoreWithMovement>>> {
  PreviousRankingNotifier()
      : super({
          // Initialize with empty lists for all categories
        });

  /// Update previous state for a category
  void updatePrevious(String category, List<RankedStoreWithMovement> ranking) {
    state = {
      ...state,
      category: ranking,
    };
  }

  /// Get previous ranking for a category
  List<RankedStoreWithMovement> getPrevious(String category) {
    return state[category] ?? [];
  }
}

/// Provider to track previous rankings per category
final previousRankingStateProvider = StateNotifierProvider<
    PreviousRankingNotifier, Map<String, List<RankedStoreWithMovement>>>((ref) {
  return PreviousRankingNotifier();
});

/// Stream-based ranking diff provider with live updates
/// Emits RankingListDiff whenever the ranking changes
final rankingDiffStreamProvider =
    StreamProvider.family<RankingListDiff, String>((ref, category) {
  final previousRankingNotifier =
      ref.watch(previousRankingStateProvider.notifier);

  final controller = StreamController<RankingListDiff>.broadcast();

  final storesMap = <String, dynamic>{};

  bool isDisposed = false;

  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? s1;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? s2;

  void emit() {
    if (isDisposed || controller.isClosed) return;

    try {
      final docs = storesMap.values.toList();

      // Build ranking list for the requested category
      final stores = <RankedStoreWithMovement>[];
      final keyName = category.trim();
      final keyNameLower = keyName.toLowerCase();

      for (final doc in docs) {
        Map<String, dynamic> data;
        String id = '';
        if (doc is QueryDocumentSnapshot || doc is DocumentSnapshot) {
          data = (doc as dynamic).data() as Map<String, dynamic>;
          id = (doc as dynamic).id?.toString() ?? '';
        } else if (doc is Map<String, dynamic>) {
          data = doc;
          id = (data['id']?.toString() ?? '');
        } else if (doc is Map) {
          data = Map<String, dynamic>.from(doc);
          id = (data['id']?.toString() ?? '');
        } else {
          continue;
        }
        final topRanks = data['topRanks'] as Map<String, dynamic>?;
        if (topRanks == null) continue;

        Map<String, dynamic>? chosen;
        if (category == 'All') {
          // pick the topRanks entry with highest rankingScore
          double best = -double.maxFinite;
          topRanks.forEach((k, v) {
            try {
              final val = Map<String, dynamic>.from(v as Map);
              final rs = (val['rankingScore'] ?? 0) as num;
              final rscore = rs.toDouble();
              if (rscore > best) {
                best = rscore;
                chosen = val;
              }
            } catch (_) {}
          });
        } else {
          String? matchedKey;
          if (topRanks.containsKey(keyName)) {
            matchedKey = keyName;
          } else {
            final found = topRanks.keys.firstWhere(
              (k) => k.toString().toLowerCase() == keyNameLower,
              orElse: () => '',
            );
            if (found.isNotEmpty) matchedKey = found;
          }

          if (matchedKey != null) {
            chosen = Map<String, dynamic>.from(topRanks[matchedKey] as Map);
          } else {
            topRanks.forEach((k, v) {
              try {
                final val = Map<String, dynamic>.from(v as Map);
                final cat = (val['category'] ?? '').toString().trim();
                if (cat == category || cat.toLowerCase() == keyNameLower)
                  chosen = val;
              } catch (_) {}
            });
          }
        }

        if (chosen == null) continue;

        final chosenMap = Map<String, dynamic>.from(chosen as Map);

        final dynamic rs = chosenMap['rankingScore'] ?? 0.0;
        final double score = rs is num
            ? rs.toDouble()
            : double.tryParse(rs?.toString() ?? '') ?? 0.0;
        final dynamic rc = chosenMap['reviewCount'] ?? 0;
        final int parsedReviewCount =
            rc is num ? rc.toInt() : int.tryParse(rc?.toString() ?? '') ?? 0;
        final dynamic ar = chosenMap['averageRating'] ?? 0.0;
        final double parsedAverageRating = ar is num
            ? ar.toDouble()
            : double.tryParse(ar?.toString() ?? '') ?? 0.0;
        DateTime? updatedAt;
        final updatedAtField = chosenMap['updatedAt'];
        if (updatedAtField is Timestamp) updatedAt = updatedAtField.toDate();

        // Extract photoUrl with proper null safety
        String? photoUrl;
        final photoUrlField =
            data['photoUrl'] ?? data['imageUrl'] ?? data['photo'];
        if (photoUrlField is String && photoUrlField.isNotEmpty) {
          photoUrl = photoUrlField;
        }

        stores.add(RankedStoreWithMovement(
          id: doc.id,
          name: data['storeName'] ??
              data['businessName'] ??
              data['name'] ??
              'Unknown',
          photoUrl: photoUrl,
          rankingScore: score,
          averageRating: parsedAverageRating,
          reviewCount: parsedReviewCount,
          currentRank: 0,
          previousRank: null,
          rankDelta: 0,
          rankDirection: 'stable',
          updatedAt: updatedAt,
        ));
      }

      // Sort by rankingScore DESC
      stores.sort((a, b) {
        final scoreCompare = b.rankingScore.compareTo(a.rankingScore);
        if (scoreCompare != 0) return scoreCompare;
        return b.reviewCount.compareTo(a.reviewCount);
      });

      // Reassign ranks and compute previous
      final previousRanking = previousRankingNotifier.getPrevious(category);
      for (var i = 0; i < stores.length; i++) {
        final store = stores[i];
        final newRank = i + 1;
        final prevIndex = previousRanking.indexWhere((s) => s.id == store.id);
        final previousRank = prevIndex >= 0 ? prevIndex + 1 : null;
        final rankDelta = previousRank != null ? previousRank - newRank : 0;
        final rankDirection = RealtimeRankingService.calculateRankDirection(
            previousRank, newRank);

        stores[i] = RankedStoreWithMovement(
          id: store.id,
          name: store.name,
          photoUrl: store.photoUrl,
          rankingScore: store.rankingScore,
          averageRating: store.averageRating,
          reviewCount: store.reviewCount,
          currentRank: newRank,
          previousRank: previousRank,
          rankDelta: rankDelta,
          rankDirection: rankDirection,
          updatedAt: store.updatedAt,
        );
      }

      final diff = _calculateRankingDiff(stores, previousRanking);
      previousRankingNotifier.updatePrevious(category, stores);
      if (!controller.isClosed) controller.add(diff);
    } catch (e, st) {
      AppLogger.e('Error building ranking diff for $category', e, st);
      if (!controller.isClosed)
        controller.add(RankingListDiff(
            currentList: const [],
            previousList: [],
            swaps: [],
            oldIndexMap: {},
            newIndexMap: {}));
    }
  }

  s1 = FirebaseFirestore.instance.collection('Stores').snapshots().listen(
      (snap) {
    final items = snapshotToDocsList(snap);
    storesMap.clear();
    for (final d in items) {
      try {
        if (d is QueryDocumentSnapshot || d is DocumentSnapshot) {
          final id = (d as dynamic).id?.toString() ?? '';
          if (id.isNotEmpty) storesMap[id] = d;
        } else if (d is Map) {
          final id = (d['id']?.toString() ?? '');
          if (id.isNotEmpty) storesMap[id] = d;
        }
      } catch (_) {}
    }
    emit();
  }, onError: (_) {});

  s2 = FirebaseFirestore.instance.collection('stores').snapshots().listen(
      (snap) {
    final items = snapshotToDocsList(snap);
    storesMap.clear();
    for (final d in items) {
      try {
        if (d is QueryDocumentSnapshot || d is DocumentSnapshot) {
          final id = (d as dynamic).id?.toString() ?? '';
          if (id.isNotEmpty) storesMap[id] = d;
        } else if (d is Map) {
          final id = (d['id']?.toString() ?? '');
          if (id.isNotEmpty) storesMap[id] = d;
        }
      } catch (_) {}
    }
    emit();
  }, onError: (_) {});

  ref.onDispose(() {
    isDisposed = true;
    s1?.cancel();
    s2?.cancel();
    controller.close();
  });

  return controller.stream;
});
