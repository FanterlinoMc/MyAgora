import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:myagoraz/services/event_bus/app_event_bus.dart';

import '../ui/pages/explore/category_theme.dart' show normalizeDiscoverCategory;
import '../ui/reviews/realtime_ranking_service.dart';
import 'repository_providers.dart';
import '../Models/store.dart';
import '../helpers/app_logger.dart';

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
  /// last 30 days: `top_ranks.helpful_count` and
  /// `top_ranks.reviews_last_30_days`, the same values the server scored.
  /// They are carried on the model so a screen can show *what the score is
  /// made of* rather than only the total.
  ///
  /// Added for screen 3a, whose hero prints the two bonus terms as tiles.
  /// They default to 0 rather than being required: a row that carries neither
  /// has earned nothing measurable, and 0 is the truthful reading of that.
  ///
  /// [helpfulCount] is the sum of `reviews.likes_count`, recounted from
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

/// How long a burst of `top_ranks` changes is gathered into one board update.
///
/// Realtime delivers one event per changed row and `.stream()` re-emits the
/// whole table on each. A cron tick restamps every row, and one review can
/// re-rank a whole category, so without this the board would re-sort, and
/// measure movement against, a half-applied state many times in a row.
const Duration _rankingEmitCoalesce = Duration(milliseconds: 300);

/// Real-time ranking stream provider by category.
///
/// Reads scores straight from `top_ranks`, which the server keeps live: the
/// review trigger rescores a store as soon as its reviews, stars or helpful
/// votes change (`20260916_live_ranking_trigger.sql`), and the `*/15`
/// `refresh_top_ranks` job is the backstop. The board does not recompute
/// scores. On a database without the trigger, rows move every 15 minutes.
///
/// Order is `ranking_score` descending, then `store_id` ascending, the
/// server's own ordering, so on a board fed by one category partition the
/// position equals `top_ranks.rank`. Boards that merge category aliases (and
/// 'All', which falls back to a store's best row) have no single server rank,
/// so the position is taken from this sort rather than from the rows' `rank`.
///
/// Movement is in-session: [RankedStoreWithMovement.previousRank] is the rank
/// a store held before the last update that changed the board's order. An
/// update that moves nothing (a cron restamp, a review that shifts no one)
/// keeps the arrows from the last real move instead of clearing them.
final rankingStreamProvider =
    StreamProvider.autoDispose.family<List<RankedStoreWithMovement>, String>(
        (ref, category) {
  final controller =
      StreamController<List<RankedStoreWithMovement>>.broadcast();

  // The ranks shown by the last board change, and each moved store's rank
  // before that change.
  var lastRanks = <String, int>{};
  var movedFrom = <String, int>{};
  final storesMap = <String, StoreModel>{};
  final topRanksMap = <String, Map<String, dynamic>>{};
  StreamSubscription? subTopRanks;
  StreamSubscription? subEvents;
  Timer? emitTimer;
  var hasEmitted = false;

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
              storedRankingScore(data) > storedRankingScore(existing)) {
            globalByStore[sid] = data;
          }
          continue;
        }

        final existing = bestByStore[sid];
        if (existing == null ||
            storedRankingScore(data) > storedRankingScore(existing)) {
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
    // it would appear twice, at two ranks. A store's rows all carry the same
    // score (the server scores the store once, then writes one row per
    // category), so which row wins does not change the order.
    final boardKey = boardCategoryKey(category);
    final bestByStore = <String, Map<String, dynamic>>{};
    for (final data in topRanksMap.values) {
      if (boardCategoryKey(data['category']?.toString()) != boardKey) continue;
      final sid = rowStoreId(data);
      if (sid.isEmpty) continue;
      final existing = bestByStore[sid];
      if (existing == null ||
          storedRankingScore(data) > storedRankingScore(existing)) {
        bestByStore[sid] = data;
      }
    }
    chosenDocs.addAll(bestByStore.values);

    return chosenDocs;
  }

  bool sameRanks(Map<String, int> a, Map<String, int> b) {
    if (a.length != b.length) return false;
    for (final entry in a.entries) {
      if (b[entry.key] != entry.value) return false;
    }
    return true;
  }

  void emitNow() {
    emitTimer?.cancel();
    emitTimer = null;
    if (controller.isClosed) return;

    try {
      final chosenDocs = chosenDocsForCategory();

      final stores = <RankedStoreWithMovement>[];
      for (final data in chosenDocs) {
        final sid = rowStoreId(data);
        final store = storesMap[sid];

        final rating =
            (data['average_rating'] ?? store?.rating ?? 0.0) as num;
        final count = (data['review_count'] ?? store?.reviewCount ?? 0) as num;

        stores.add(RankedStoreWithMovement(
          id: sid,
          profileId: store?.ownerId ?? data['owner_id']?.toString() ?? sid,
          name: store?.businessName ?? data['store_name'] ?? 'Unknown',
          photoUrl: store?.photoUrl ?? data['photo_url'],
          category: store?.categories.isNotEmpty == true
              ? store!.categories
              : data['category']?.toString(),
          city: store?.city,
          address: store?.address,
          description: store?.description,
          productType: store?.productType,
          workingHours: store?.workingHours,
          latitude: store?.latitude,
          longitude: store?.longitude,
          rankingScore: storedRankingScore(data),
          averageRating: rating.toDouble(),
          reviewCount: count.toInt(),
          currentRank: 0,
          rankDelta: 0,
          rankDirection: 'stable',
          createdAt: store?.createdAt,
          updatedAt: data['updated_at'] != null
              ? DateTime.tryParse(data['updated_at'].toString())
              : null,
          helpfulCount: (data['helpful_count'] as num?)?.toInt() ?? 0,
          reviewsLast30Days:
              (data['reviews_last_30_days'] as num?)?.toInt() ?? 0,
        ));
      }

      stores.sort((a, b) {
        final cmp = b.rankingScore.compareTo(a.rankingScore);
        if (cmp != 0) return cmp;
        // `ORDER BY ranking_score DESC, store_id` in the SQL. Comparing the
        // canonical lowercase UUID strings orders them as PostgreSQL orders
        // UUIDs (byte by byte).
        return a.id.compareTo(b.id);
      });

      final ranks = <String, int>{
        for (var i = 0; i < stores.length; i++) stores[i].id: i + 1,
      };
      final before = lastRanks;
      if (!sameRanks(ranks, before)) {
        movedFrom = <String, int>{
          for (final entry in ranks.entries)
            if (before[entry.key] != null && before[entry.key] != entry.value)
              entry.key: before[entry.key]!,
        };
        lastRanks = ranks;
      }

      for (var i = 0; i < stores.length; i++) {
        final s = stores[i];
        final newRank = i + 1;
        final prevRank = movedFrom[s.id] ?? before[s.id];
        final delta = prevRank != null ? prevRank - newRank : 0;
        final direction =
            RealtimeRankingService.calculateRankDirection(prevRank, newRank);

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
          // every emission, which for these two would read as an honest
          // "nothing earned" and never look like a bug. Carry them through.
          helpfulCount: s.helpfulCount,
          reviewsLast30Days: s.reviewsLast30Days,
        );
      }

      if (!controller.isClosed) controller.add(stores);
    } catch (e, st) {
      AppLogger.error('Error in ranking stream emit: $e', st);
    }
  }

  /// The first board is shown at once; later changes are coalesced.
  void scheduleEmit() {
    if (controller.isClosed) return;
    if (!hasEmitted) {
      hasEmitted = true;
      emitNow();
      return;
    }
    emitTimer?.cancel();
    emitTimer = Timer(_rankingEmitCoalesce, emitNow);
  }

  final rankingRepo = ref.read(rankingRepositoryProvider);
  subTopRanks =
      rankingRepo.getRankingStream(category: category).listen((data) async {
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

    // Store details (city, coordinates, hours) for stores not seen yet. One
    // batched read; scores never come from here.
    if (newIds.isNotEmpty) {
      await syncStoreDetails(newIds);
    }
    scheduleEmit();
  }, onError: (Object error, StackTrace stackTrace) {
    // Without this a refused or dropped `top_ranks` subscription never
    // reached the board: the provider sat in loading forever. `addError`
    // surfaces it as AsyncError, whose Retry invalidates this provider.
    AppLogger.error('Ranking stream failed for $category: $error', stackTrace);
    if (!controller.isClosed) controller.addError(error, stackTrace);
  });

  // A store edit changes what a row shows (name, photo, city), not its score.
  // Review changes need no listener: the server rescores and `top_ranks`
  // streams the result.
  final eventBus = ref.watch(eventBusProvider);
  subEvents = eventBus.stream.listen((event) async {
    if (event is StoreUpdatedEvent) {
      storesMap.remove(event.storeId);
      await syncStoreDetails([event.storeId]);
      scheduleEmit();
    }
  });

  ref.onDispose(() {
    emitTimer?.cancel();
    subTopRanks?.cancel();
    subEvents?.cancel();
    controller.close();
  });

  return controller.stream;
});
