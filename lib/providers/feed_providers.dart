import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../Models/shopping_feed_model.dart';
import '../helpers/app_logger.dart';
import '../services/event_bus/app_event_bus.dart';
import 'repository_providers.dart';
import 'store_follows_provider.dart';

/// The three feed tabs from spec screen 2a: For you · Following · Top ranked.
enum FeedTab { forYou, following, topRanked }

/// Which tab the feed is showing. Held above the page so the selection
/// survives a rebuild of the page's slivers.
final feedTabProvider = StateProvider<FeedTab>((ref) => FeedTab.forYou);

/// A store's rank as the feed presents it: "#3 FASHION".
///
/// [category] is null when the only ranking row a store has is the global
/// 'All' row. The chip then shows the rank alone, because labelling a global
/// rank with a category name would assert something the data does not say.
class StoreRankChipData {
  final int rank;
  final String? category;

  const StoreRankChipData({required this.rank, this.category});
}

/// Rank per store, derived from `top_ranks`.
///
/// Rank is computed here rather than read from `top_ranks.rank`. That column is
/// only ever written by `SupabaseTopRanksWriter._assignRanks`, which is
/// dev-only and skipped on web, so in production it is stale or zero — the
/// same reason `capture_monthly_ranking_snapshot()` derives rank with
/// ROW_NUMBER() instead of trusting the column.
///
/// One top-level provider, deliberately not a family: the feed asks about a
/// different store on every card, and a family would open one realtime
/// subscription on `top_ranks` per store scrolled past.
///
/// A store with no ranking row is absent from the map, and its post renders
/// with no chip at all.
final storeRankIndexProvider =
    StreamProvider.autoDispose<Map<String, StoreRankChipData>>((ref) {
  final repository = ref.watch(rankingRepositoryProvider);

  return repository.getRankingStream(table: 'top_ranks').map((rows) {
    // Group by category, then rank within each group by score. Categories are
    // compared case-insensitively because the writer stores whatever casing
    // the store's own category field carries.
    final byCategory = <String, List<Map<String, dynamic>>>{};
    for (final row in rows) {
      final storeId = row['store_id']?.toString() ?? '';
      if (storeId.isEmpty) continue;
      final category = (row['category'] ?? 'All').toString().trim();
      byCategory.putIfAbsent(category.toLowerCase(), () => []).add(row);
    }

    double scoreOf(Map<String, dynamic> row) =>
        (row['ranking_score'] as num?)?.toDouble() ?? 0.0;

    final index = <String, StoreRankChipData>{};

    for (final entry in byCategory.entries) {
      final isGlobal = entry.key == 'all';
      final ranked = List<Map<String, dynamic>>.from(entry.value)
        ..sort((a, b) => scoreOf(b).compareTo(scoreOf(a)));

      for (var i = 0; i < ranked.length; i++) {
        final row = ranked[i];
        final storeId = row['store_id'].toString();
        final rank = i + 1;
        final label =
            isGlobal ? null : (row['category'] ?? '').toString().trim();

        final existing = index[storeId];
        // A category rank always wins over the global one: "#3 FASHION" is
        // what the design shows, and it is the more useful claim. Between two
        // category ranks the better (lower) one wins.
        if (existing == null ||
            (existing.category == null && label != null) ||
            (existing.category != null && label != null && rank < existing.rank)) {
          index[storeId] = StoreRankChipData(
            rank: rank,
            category: (label == null || label.isEmpty) ? null : label,
          );
        }
      }
    }

    return index;
  }).handleError((Object error) {
    AppLogger.error('Rank index stream failed: $error');
  });
});

/// Posts for [tab].
///
/// Unlike `getPosts`, this does not swallow errors into an empty list. The
/// page distinguishes "no posts" from "could not load", and it can only do
/// that if the failure actually reaches it.
final feedPostsProvider = FutureProvider.autoDispose
    .family<List<ShoppingFeedModel>, FeedTab>((ref, tab) async {
  final eventBus = ref.watch(eventBusProvider);
  final sub = eventBus.stream.listen((event) {
    if (event is PostCreatedEvent ||
        event is PostUpdatedEvent ||
        event is StoreCreatedEvent ||
        (event is GenericTableChangeEvent && event.tableName == 'posts')) {
      ref.invalidateSelf();
    }
  });
  ref.onDispose(sub.cancel);

  final repository = ref.watch(shoppingFeedRepositoryProvider);

  switch (tab) {
    case FeedTab.following:
      // Watched through a value key rather than as the whole state.
      // `StoreFollowsState` has no `==`, so every optimistic override and every
      // commit is a new instance — watching the object directly would refetch
      // the feed two or three times per follow tap, plus once more on the
      // realtime echo, for a set that never changed between them.
      final followKey = ref.watch(
        storeFollowsProvider.select(_followSetKey),
      );
      // Wait for the follow set before querying. Firing on an unhydrated empty
      // set would return "no posts" and then flip to a full feed a moment
      // later, which reads as a bug.
      if (followKey == null) return const <ShoppingFeedModel>[];
      return repository.getPostsForStores(followKey.split(','));

    case FeedTab.topRanked:
      final posts = await repository.getFeedPosts();
      final ranks = ref.watch(storeRankIndexProvider).value;
      if (ranks == null || ranks.isEmpty) return posts;
      return sortPostsByStoreRank(posts, ranks);

    case FeedTab.forYou:
      return repository.getFeedPosts();
  }
});

/// A `==`-comparable stand-in for the follow set.
///
/// Null while signed out or unhydrated — the two cases where the correct
/// answer is "do not query yet" rather than "query for nothing". Sorted so a
/// set that arrives in a different order does not read as a change.
String? _followSetKey(StoreFollowsState state) {
  if (!state.isSignedIn || !state.isHydrated) return null;
  final ids = state.storeIds.toList()..sort();
  return ids.join(',');
}

/// Orders posts by their store's rank, best first.
///
/// Posts from unranked stores keep their newest-first order and sit after
/// every ranked post — they are not dropped, because "this store has no
/// ranking row yet" is not a reason to hide its posts from the feed.
///
/// Top-level and pure so it can be exercised without a Flutter binding.
List<ShoppingFeedModel> sortPostsByStoreRank(
  List<ShoppingFeedModel> posts,
  Map<String, StoreRankChipData> ranks,
) {
  final ordered = List<ShoppingFeedModel>.from(posts);
  // Stable sort: `List.sort` is not stable, so ties are broken on the original
  // index to preserve the newest-first order the query returned.
  final originalIndex = <String, int>{
    for (var i = 0; i < ordered.length; i++) ordered[i].id: i,
  };

  ordered.sort((a, b) {
    final rankA = ranks[a.storeId]?.rank;
    final rankB = ranks[b.storeId]?.rank;
    if (rankA != rankB) {
      if (rankA == null) return 1;
      if (rankB == null) return -1;
      return rankA.compareTo(rankB);
    }
    return (originalIndex[a.id] ?? 0).compareTo(originalIndex[b.id] ?? 0);
  });

  return ordered;
}
