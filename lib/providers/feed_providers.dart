import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../Models/shopping_feed_model.dart';
import '../helpers/app_logger.dart';
import '../services/event_bus/app_event_bus.dart';
import '../services/supabase/database/repositories/shopping_feed_repository.dart';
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

/// How many posts the first page of a tab holds: the newest 50, what the
/// feed showed before it paged.
const int feedFirstPageSize = 50;

/// How many posts each later page holds.
const int feedNextPageSize = 30;

/// A tab's loaded posts and where paging stands.
class FeedPostsState {
  /// Newest first, unique by id.
  final List<ShoppingFeedModel> posts;

  /// The last row fetched so far; the next page starts after it.
  final FeedCursor? cursor;

  /// False once a page came back short. Always false for Top ranked, which
  /// does not page.
  final bool hasMore;

  /// Pages appended so far, the first one included.
  final int pagesLoaded;

  /// A next page is in flight.
  final bool isLoadingMore;

  /// Why the last next-page request failed; null after a success or while a
  /// retry is in flight. The first page's failure is the provider's error,
  /// not this.
  final Object? loadMoreError;

  const FeedPostsState({
    required this.posts,
    this.cursor,
    this.hasMore = false,
    this.pagesLoaded = 1,
    this.isLoadingMore = false,
    this.loadMoreError,
  });

  factory FeedPostsState.firstPage(FeedPage page) => FeedPostsState(
        posts: _uniqueById(page.posts),
        cursor: page.nextCursor,
        hasMore: !page.isLastPage,
      );

  /// The end-of-feed row. Not shown when the first page was already the
  /// whole feed: "you've reached the end" under three posts reads as a fault.
  bool get reachedEnd => !hasMore && pagesLoaded > 1;

  FeedPostsState copyWith({
    bool? isLoadingMore,
    Object? loadMoreError,
    bool clearLoadMoreError = false,
  }) {
    return FeedPostsState(
      posts: posts,
      cursor: cursor,
      hasMore: hasMore,
      pagesLoaded: pagesLoaded,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      loadMoreError:
          clearLoadMoreError ? null : (loadMoreError ?? this.loadMoreError),
    );
  }

  /// [page] appended after the posts already loaded. A post that is already
  /// in the list keeps its place.
  FeedPostsState appendPage(FeedPage page) {
    final seen = <String>{for (final post in posts) post.id};
    return FeedPostsState(
      posts: <ShoppingFeedModel>[
        ...posts,
        for (final post in page.posts)
          if (seen.add(post.id)) post,
      ],
      cursor: page.nextCursor ?? cursor,
      hasMore: !page.isLastPage,
      pagesLoaded: pagesLoaded + 1,
    );
  }

  /// A fresh first page folded into what is loaded, after a post changed.
  ///
  /// With only the first page loaded this is a plain replace, exactly what
  /// the feed did before it paged. Deeper in, the union of both lists is
  /// re-sorted in the server's order, so new posts land on top, edited ones
  /// are replaced in place, and the pages below are kept rather than
  /// collapsing the list back to 50 under a shopper who scrolled past them.
  FeedPostsState mergeFirstPage(FeedPage page) {
    if (pagesLoaded <= 1) {
      return FeedPostsState(
        posts: _uniqueById(page.posts),
        cursor: page.nextCursor,
        hasMore: !page.isLastPage,
        isLoadingMore: isLoadingMore,
        loadMoreError: loadMoreError,
      );
    }

    final byId = <String, ShoppingFeedModel>{
      for (final post in posts) post.id: post,
    };
    for (final post in page.posts) {
      byId[post.id] = post;
    }

    return FeedPostsState(
      posts: byId.values.toList()..sort(compareFeedOrder),
      cursor: cursor,
      hasMore: hasMore,
      pagesLoaded: pagesLoaded,
      isLoadingMore: isLoadingMore,
      loadMoreError: loadMoreError,
    );
  }

  static List<ShoppingFeedModel> _uniqueById(List<ShoppingFeedModel> posts) {
    final seen = <String>{};
    return <ShoppingFeedModel>[
      for (final post in posts)
        if (seen.add(post.id)) post,
    ];
  }
}

/// The feed's order, `created_at desc, id desc`, in memory. Matches the
/// repository's keyset. (On the web `createdAt` is millisecond-precise, so two
/// posts inside one millisecond may swap; nothing is skipped or duplicated.)
int compareFeedOrder(ShoppingFeedModel a, ShoppingFeedModel b) {
  final byTime = b.createdAt.compareTo(a.createdAt);
  if (byTime != 0) return byTime;
  return b.id.compareTo(a.id);
}

/// Posts for [FeedTab], paged for For you and Following.
///
/// Unlike `getPosts`, this does not swallow errors into an empty list. The
/// page distinguishes "no posts" from "could not load", and it can only do
/// that if the failure actually reaches it. A failed next page is kept on the
/// state as [FeedPostsState.loadMoreError] and logged, and the list offers a
/// retry.
final feedPostsProvider = AsyncNotifierProvider.autoDispose
    .family<FeedPostsNotifier, FeedPostsState, FeedTab>(FeedPostsNotifier.new);

class FeedPostsNotifier
    extends AutoDisposeFamilyAsyncNotifier<FeedPostsState, FeedTab> {
  /// Bumped on every build and every dispose. A request remembers the value
  /// it started under and drops its result if the value moved: the list it
  /// would have written into has been reset or thrown away.
  int _generation = 0;

  /// False once the provider is disposed for good. Between a rebuild's
  /// dispose and its build this flips false and straight back.
  bool _alive = false;

  /// The follow set the Following tab's current build queried with; later
  /// pages must ask about the same stores.
  List<String> _followIds = const <String>[];

  bool _firstPageRefreshRunning = false;
  bool _firstPageRefreshQueued = false;

  @override
  Future<FeedPostsState> build(FeedTab tab) async {
    final generation = ++_generation;
    _alive = true;
    _firstPageRefreshRunning = false;
    _firstPageRefreshQueued = false;
    ref.onDispose(() {
      _alive = false;
      if (_generation == generation) _generation++;
    });

    final eventBus = ref.watch(eventBusProvider);
    final sub = eventBus.stream.listen((event) {
      if (event is PostCreatedEvent ||
          event is PostUpdatedEvent ||
          event is StoreCreatedEvent ||
          (event is GenericTableChangeEvent && event.tableName == 'posts')) {
        _onPostsChanged();
      }
    });
    ref.onDispose(sub.cancel);

    final repository = ref.watch(shoppingFeedRepositoryProvider);

    switch (tab) {
      case FeedTab.following:
        // Watched through a value key rather than as the whole state.
        // `StoreFollowsState` has no `==`, so every optimistic override and
        // every commit is a new instance — watching the object directly would
        // refetch the feed two or three times per follow tap, plus once more
        // on the realtime echo, for a set that never changed between them.
        //
        // A real change of the set rebuilds, which starts again from the
        // first page: the pages loaded so far were for a different set.
        final followKey = ref.watch(
          storeFollowsProvider.select(_followSetKey),
        );
        // Wait for the follow set before querying. Firing on an unhydrated
        // empty set would return "no posts" and then flip to a full feed a
        // moment later, which reads as a bug.
        if (followKey == null) {
          _followIds = const <String>[];
          return const FeedPostsState(posts: <ShoppingFeedModel>[]);
        }
        _followIds = followKey.split(',');
        return FeedPostsState.firstPage(
          await repository.getPostsForStoresPage(
            _followIds,
            limit: feedFirstPageSize,
          ),
        );

      case FeedTab.topRanked:
        // Not paged. This tab re-sorts what it fetched by store rank, so an
        // appended page would reorder the whole list under the shopper and
        // restart whatever video was playing.
        final posts = await repository.getFeedPosts();
        final ranks = ref.watch(storeRankIndexProvider).value;
        return FeedPostsState(
          posts: (ranks == null || ranks.isEmpty)
              ? posts
              : sortPostsByStoreRank(posts, ranks),
        );

      case FeedTab.forYou:
        return FeedPostsState.firstPage(
          await repository.getFeedPage(limit: feedFirstPageSize),
        );
    }
  }

  /// Fetches the next page and appends it. Does nothing while the first page
  /// is loading or reloading, while a page is already in flight, or once the
  /// feed has ended, so the list may call it as often as it likes.
  Future<void> loadMore() async {
    if (!_alive || state.isLoading) return;
    final current = state.valueOrNull;
    if (current == null ||
        !current.hasMore ||
        current.isLoadingMore ||
        current.cursor == null) {
      return;
    }

    final generation = _generation;
    state = AsyncData(
      current.copyWith(isLoadingMore: true, clearLoadMoreError: true),
    );

    try {
      final page = await _fetch(after: current.cursor, limit: feedNextPageSize);
      if (!_alive || generation != _generation) return;
      final latest = state.valueOrNull ?? current;
      state = AsyncData(latest.appendPage(page));
    } catch (error, stack) {
      AppLogger.error('Feed next page failed to load', error, stack);
      if (!_alive || generation != _generation) return;
      final latest = state.valueOrNull ?? current;
      state = AsyncData(
        latest.copyWith(isLoadingMore: false, loadMoreError: error),
      );
    }
  }

  Future<FeedPage> _fetch({FeedCursor? after, required int limit}) {
    final repository = ref.read(shoppingFeedRepositoryProvider);
    if (arg == FeedTab.following) {
      return repository.getPostsForStoresPage(
        _followIds,
        after: after,
        limit: limit,
      );
    }
    return repository.getFeedPage(after: after, limit: limit);
  }

  /// A post was created or changed somewhere.
  ///
  /// Before paging the whole provider was invalidated, and that is still what
  /// happens for Top ranked and before the first page has arrived. Once pages
  /// are loaded the first page is re-fetched and folded in instead, so new
  /// posts still appear on top without throwing away the pages below.
  void _onPostsChanged() {
    if (!_alive) return;
    if (arg == FeedTab.topRanked || !state.hasValue || state.isLoading) {
      ref.invalidateSelf();
      return;
    }
    _refreshFirstPage();
  }

  Future<void> _refreshFirstPage() async {
    // Likes rewrite `posts.likes_count`, so events can arrive in bursts. One
    // request at a time, plus one more after it if anything came in meanwhile.
    if (_firstPageRefreshRunning) {
      _firstPageRefreshQueued = true;
      return;
    }
    _firstPageRefreshRunning = true;
    final generation = _generation;

    try {
      do {
        _firstPageRefreshQueued = false;
        final page = await _fetch(limit: feedFirstPageSize);
        if (!_alive || generation != _generation) return;
        final latest = state.valueOrNull;
        if (latest == null) return;
        state = AsyncData(latest.mergeFirstPage(page));
      } while (_firstPageRefreshQueued);
    } catch (error, stack) {
      // Logged, and the list on screen is kept: replacing posts the shopper
      // is reading with an error page because a background refresh failed
      // would be worse than showing them a minute-old like count. Pull to
      // refresh surfaces the failure if it persists.
      AppLogger.error('Feed refresh after a post change failed', error, stack);
    } finally {
      if (generation == _generation) _firstPageRefreshRunning = false;
    }
  }
}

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
