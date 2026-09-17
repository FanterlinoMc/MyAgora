import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../Models/shopping_feed_model.dart';
import '../helpers/app_logger.dart';
import '../services/event_bus/app_event_bus.dart';
import '../services/supabase/database/repositories/shopping_feed_repository.dart';
import 'auth_provider.dart';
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

/// Rank per store, from `top_ranks`.
///
/// The chip must show the number the board and the Top ranked tab show. The
/// server writes `top_ranks.rank` as `ROW_NUMBER() OVER (PARTITION BY
/// lower(category) ORDER BY ranking_score DESC NULLS LAST, store_id)`
/// (`ranking_rerank`, `20260916_live_ranking_trigger.sql`), on every review
/// change and from the `refresh_top_ranks` cron job, and the tab's plan walks
/// the `All` board in that same order. See [buildStoreRankIndex] for how the
/// stored column and that order are combined.
///
/// One top-level provider, deliberately not a family: the feed asks about a
/// different store on every card, and a family would open one realtime
/// subscription on `top_ranks` per store scrolled past. The Top ranked tab
/// does not watch it, so a `top_ranks` write never reloads the tab.
///
/// A store with no ranking row is absent from the map, and its post renders
/// with no chip at all.
final storeRankIndexProvider =
    StreamProvider.autoDispose<Map<String, StoreRankChipData>>((ref) {
  final repository = ref.watch(rankingRepositoryProvider);

  return repository
      .getRankingStream(table: 'top_ranks')
      .map(buildStoreRankIndex)
      .handleError((Object error) {
    AppLogger.error('Rank index stream failed: $error');
  });
});

/// Maps `top_ranks` rows to one chip per store.
///
/// Rows are grouped by `lower(category)`, as the server partitions them. A
/// group uses the stored `rank` only when the ranks are exactly 1 to the
/// group's size, each once: then they are what the board shows. Otherwise
/// (rows not ranked yet, or a realtime update caught half way through a
/// re-rank) the whole group is ranked here in the server's order, score
/// descending with nulls last, then `store_id`. Stored and derived ranks are
/// never mixed within a group, which would give duplicate or missing numbers.
///
/// A category rank beats the global `All` rank ("#3 FASHION" is what the
/// design shows); between two category ranks the lower wins. `All` rows carry
/// no category, so that chip shows the number alone.
Map<String, StoreRankChipData> buildStoreRankIndex(
    List<Map<String, dynamic>> rows) {
  final byCategory = <String, List<Map<String, dynamic>>>{};
  for (final row in rows) {
    final storeId = row['store_id']?.toString() ?? '';
    if (storeId.isEmpty) continue;
    final category = (row['category'] ?? 'All').toString().trim();
    byCategory.putIfAbsent(category.toLowerCase(), () => []).add(row);
  }

  final index = <String, StoreRankChipData>{};

  for (final entry in byCategory.entries) {
    final isGlobal = entry.key == 'all';
    final group = entry.value;

    final stored = <int>{};
    for (final row in group) {
      final rank = (row['rank'] as num?)?.toInt() ?? 0;
      // 1..n, each once: a gap (a store deleted since the last re-rank) would
      // show a number the board, which numbers by position, does not.
      if (rank <= 0 || rank > group.length || !stored.add(rank)) break;
    }
    final useStored = stored.length == group.length;

    final ranked = List<Map<String, dynamic>>.from(group);
    if (!useStored) ranked.sort(_compareBoardOrder);

    for (var i = 0; i < ranked.length; i++) {
      final row = ranked[i];
      final storeId = row['store_id'].toString();
      final rank = useStored ? (row['rank'] as num).toInt() : i + 1;
      final label = isGlobal ? null : (row['category'] ?? '').toString().trim();

      final existing = index[storeId];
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
}

/// `ranking_score DESC NULLS LAST, store_id`: the order `ranking_rerank`
/// numbers a category in. `store_id` is a uuid, which Postgres orders byte by
/// byte, the same as comparing its lower-case text.
int _compareBoardOrder(Map<String, dynamic> a, Map<String, dynamic> b) {
  final scoreA = (a['ranking_score'] as num?)?.toDouble();
  final scoreB = (b['ranking_score'] as num?)?.toDouble();
  if (scoreA == null || scoreB == null) {
    if (scoreA != scoreB) return scoreA == null ? 1 : -1;
  } else {
    final byScore = scoreB.compareTo(scoreA);
    if (byScore != 0) return byScore;
  }
  return a['store_id']
      .toString()
      .toLowerCase()
      .compareTo(b['store_id'].toString().toLowerCase());
}

/// How many posts the first page of a tab holds: the newest 50, what the
/// feed showed before it paged.
const int feedFirstPageSize = 50;

/// How many posts each later page holds.
const int feedNextPageSize = 30;

/// The id of the store the signed-in user owns, or null (signed out, or not
/// an owner). Decides whether a post card offers the owner's menu
/// (feature 13).
///
/// Derived from `appStoreStreamProvider`, which already streams the `stores`
/// row whose `owner_id` is the signed-in uid (the same test the post write
/// policies apply), so a card costs no fetch. Watched through this `String?`
/// rather than the snapshot, which has no `==` and would rebuild every card on
/// each emission. That provider holds an owner's first store only, so posts of
/// a second store get no menu.
final ownedStoreIdProvider = Provider.autoDispose<String?>((ref) {
  return ref.watch(
    appStoreStreamProvider.select((store) {
      final snapshot = store.valueOrNull;
      return (snapshot != null && snapshot.exists) ? snapshot.id : null;
    }),
  );
});

/// A tab's loaded posts and where paging stands.
class FeedPostsState {
  /// Newest first, unique by id.
  final List<ShoppingFeedModel> posts;

  /// The last row fetched so far; the next page starts after it.
  final FeedCursor? cursor;

  /// False once the feed has ended: a short page, or the end of the Top
  /// ranked walk.
  final bool hasMore;

  /// Pages appended so far, the first one included.
  final int pagesLoaded;

  /// Where the next Top ranked page starts, when that tab walks the board.
  /// Null for the other tabs, and for Top ranked once the walk is done.
  final TopRankedPosition? rankedAt;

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
    this.rankedAt,
    this.isLoadingMore = false,
    this.loadMoreError,
  });

  factory FeedPostsState.firstPage(FeedPage page) => FeedPostsState(
        posts: _uniqueById(page.posts),
        cursor: page.nextCursor,
        hasMore: !page.isLastPage,
      );

  /// The first page of the Top ranked walk.
  factory FeedPostsState.firstRankedPage(TopRankedPage page) => FeedPostsState(
        posts: _uniqueById(page.posts),
        rankedAt: page.next,
        hasMore: page.next != null,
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
      rankedAt: rankedAt,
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

  /// [page] of the Top ranked walk appended after the posts already loaded.
  /// Nothing loaded moves: the walk is in a frozen order, and a post already
  /// in the list keeps its place.
  FeedPostsState appendRankedPage(TopRankedPage page) {
    final seen = <String>{for (final post in posts) post.id};
    return FeedPostsState(
      posts: <ShoppingFeedModel>[
        ...posts,
        for (final post in page.posts)
          if (seen.add(post.id)) post,
      ],
      rankedAt: page.next,
      hasMore: page.next != null,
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
      rankedAt: rankedAt,
      isLoadingMore: isLoadingMore,
      loadMoreError: loadMoreError,
    );
  }

  /// This state without the posts in [ids]; the same instance when none of
  /// them is loaded. Paging is untouched: the cursor is a `(created_at, id)`
  /// value, not a reference to a loaded row, so it stays valid.
  FeedPostsState withoutPosts(Set<String> ids) {
    if (ids.isEmpty || !posts.any((post) => ids.contains(post.id))) {
      return this;
    }
    return FeedPostsState(
      posts: <ShoppingFeedModel>[
        for (final post in posts)
          if (!ids.contains(post.id)) post,
      ],
      cursor: cursor,
      hasMore: hasMore,
      pagesLoaded: pagesLoaded,
      rankedAt: rankedAt,
      isLoadingMore: isLoadingMore,
      loadMoreError: loadMoreError,
    );
  }

  /// This state with the loaded copy of [post] replaced where it stands; the
  /// same instance when [post] is not loaded.
  FeedPostsState withPost(ShoppingFeedModel post) {
    final index = posts.indexWhere((loaded) => loaded.id == post.id);
    if (index < 0) return this;
    return FeedPostsState(
      posts: List<ShoppingFeedModel>.of(posts)..[index] = post,
      cursor: cursor,
      hasMore: hasMore,
      pagesLoaded: pagesLoaded,
      rankedAt: rankedAt,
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

/// Posts for [FeedTab], paged on every tab: For you and Following by keyset,
/// Top ranked by walking the board in a frozen rank order.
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

  /// Posts deleted while this notifier lived. Kept across rebuilds: a first
  /// page, next page or refresh already in flight when a post was deleted
  /// would otherwise put it back.
  final Set<String> _deletedIds = <String>{};

  /// The order Top ranked walks, frozen by the build that loaded page 1.
  /// Null on other tabs, and on Top ranked when the board could not be read
  /// (that tab then pages newest first).
  TopRankedPlan? _rankedPlan;

  /// Set just before a post change reloads Top ranked's only page, so the
  /// reload keeps the order the shopper is looking at. Any other rebuild
  /// (pull to refresh, retry) takes a fresh plan.
  bool _keepRankedPlanOnce = false;

  bool get _walksRankedPlan =>
      arg == FeedTab.topRanked && _rankedPlan != null;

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
    // One realtime `posts` payload reaches the bus twice: as
    // `PostCreatedEvent` / `PostUpdatedEvent` and as a
    // `GenericTableChangeEvent` (`supabase_realtime_service.dart`, the only
    // emitter of either). Only the generic one says which kind of change it
    // was and carries the row, so it alone is handled; reacting to both
    // fetched twice per change.
    final sub = eventBus.stream.listen((event) {
      if (event is GenericTableChangeEvent) {
        if (event.tableName == 'posts') _onPostRowEvent(event);
      } else if (event is StoreCreatedEvent) {
        _onPostsChanged(storeCreated: true);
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
        ).withoutPosts(_deletedIds);

      case FeedTab.topRanked:
        // Paged by walking the board in a frozen order (`TopRankedPlan`):
        // every page is fetched already in rank order, so nothing is
        // re-sorted after it lands and an appended page moves no row.
        //
        // The rank stream is deliberately not watched. Watching it re-ran
        // this build on every `top_ranks` write, resetting the pages and
        // restarting the playing video; a new order now applies on refresh.
        final keepPlan = _keepRankedPlanOnce && _rankedPlan != null;
        _keepRankedPlanOnce = false;
        final plan =
            keepPlan ? _rankedPlan : await repository.getTopRankedPlan();
        if (generation != _generation) {
          // A newer build owns the plan; this result is thrown away.
          return const FeedPostsState(posts: <ShoppingFeedModel>[]);
        }
        _rankedPlan = plan;
        if (plan == null) {
          // No readable board: newest first, paged like For you, rather than
          // an empty tab.
          return FeedPostsState.firstPage(
            await repository.getFeedPage(limit: feedFirstPageSize),
          ).withoutPosts(_deletedIds);
        }
        return FeedPostsState.firstRankedPage(
          await repository.getTopRankedPage(plan, limit: feedFirstPageSize),
        ).withoutPosts(_deletedIds);

      case FeedTab.forYou:
        return FeedPostsState.firstPage(
          await repository.getFeedPage(limit: feedFirstPageSize),
        ).withoutPosts(_deletedIds);
    }
  }

  /// Fetches the next page and appends it. Does nothing while the first page
  /// is loading or reloading, while a page is already in flight, or once the
  /// feed has ended, so the list may call it as often as it likes.
  Future<void> loadMore() async {
    if (!_alive || state.isLoading) return;
    final current = state.valueOrNull;
    final plan = _walksRankedPlan ? _rankedPlan : null;
    if (current == null ||
        !current.hasMore ||
        current.isLoadingMore ||
        (plan != null ? current.rankedAt == null : current.cursor == null)) {
      return;
    }

    final generation = _generation;
    state = AsyncData(
      current.copyWith(isLoadingMore: true, clearLoadMoreError: true),
    );

    try {
      if (plan != null) {
        final page = await ref
            .read(shoppingFeedRepositoryProvider)
            .getTopRankedPage(plan,
                after: current.rankedAt, limit: feedNextPageSize);
        if (!_alive || generation != _generation) return;
        final latest = state.valueOrNull ?? current;
        state =
            AsyncData(latest.appendRankedPage(page).withoutPosts(_deletedIds));
        return;
      }
      final page = await _fetch(after: current.cursor, limit: feedNextPageSize);
      if (!_alive || generation != _generation) return;
      final latest = state.valueOrNull ?? current;
      state = AsyncData(latest.appendPage(page).withoutPosts(_deletedIds));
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
  /// happens before the first page has arrived. Once pages
  /// are loaded the first page is re-fetched and folded in instead, so new
  /// posts still appear on top without throwing away the pages below.
  ///
  /// Top ranked, while it walks the board, never merges: `mergeFirstPage`
  /// re-sorts newest first, which would reorder every loaded row. With one
  /// page loaded it reloads that page in the same frozen order ([storeCreated]
  /// takes a fresh plan, since a new store is not in the old one). Deeper in,
  /// the change is left for pull to refresh, so nothing moves under the
  /// shopper. Deletes and in-place edits do not come here (`removePost`,
  /// `replacePost`).
  void _onPostsChanged({bool storeCreated = false}) {
    if (!_alive) return;
    if (!state.hasValue || state.isLoading) {
      ref.invalidateSelf();
      return;
    }
    if (_walksRankedPlan) {
      if (state.requireValue.pagesLoaded <= 1) {
        _keepRankedPlanOnce = !storeCreated;
        ref.invalidateSelf();
      } else {
        AppLogger.debug(
            'Top ranked: a post changed below loaded pages; shown on refresh');
      }
      return;
    }
    _refreshFirstPage();
  }

  /// Drops the post [id] from this tab at once, keeping every loaded page and
  /// the rows around it, and keeps it out of any page or refresh that lands
  /// later. Called after the owner deletes a post and for a realtime DELETE;
  /// a second call is a no-op.
  void removePost(String id) {
    if (id.isEmpty) return;
    _deletedIds.add(id);
    if (!_alive) return;
    final current = state.valueOrNull;
    if (current == null) return;
    final next = current.withoutPosts(<String>{id});
    if (identical(next, current)) return;
    state = AsyncData(next);
    // Everything loaded is gone but older posts exist: fetch them rather than
    // show an empty feed.
    if (next.posts.isEmpty && next.hasMore) unawaited(loadMore());
  }

  /// Replaces the loaded copy of [post] where it stands: same index, same
  /// row key, so its card keeps its video player and nothing restarts. A post
  /// not loaded in this tab is ignored.
  void replacePost(ShoppingFeedModel post) {
    if (!_alive || _deletedIds.contains(post.id)) return;
    final current = state.valueOrNull;
    if (current == null) return;
    final next = current.withPost(post);
    if (identical(next, current)) return;
    state = AsyncData(next);
  }

  /// A realtime change to one `posts` row.
  ///
  /// The app's channel (`public-db-changes` in
  /// `supabase_realtime_service.dart`) listens to `posts` unfiltered, so a
  /// DELETE does arrive, carrying only the primary key. An UPDATE carries the
  /// whole new row and replaces the post in place, without a fetch. The
  /// owner's own delete and edit never wait for either: `PostOwnerActions`
  /// applies them locally first, and this echo is then a no-op. An INSERT,
  /// or a payload that cannot be used, takes the refresh path as before.
  void _onPostRowEvent(GenericTableChangeEvent event) {
    if (!_alive) return;
    final id = event.record['id']?.toString() ?? '';
    switch (event.eventType) {
      case 'delete':
        if (id.isNotEmpty) {
          removePost(id);
          return;
        }
      case 'update':
        if (id.isNotEmpty && _replaceFromRecord(event.record)) return;
    }
    _onPostsChanged();
  }

  /// True when [record] is a whole row and has been applied (or needed
  /// nothing, because that post is not loaded here). False sends the change
  /// down the refresh path instead.
  bool _replaceFromRecord(Map<String, dynamic> record) {
    if (state.isLoading || !state.hasValue) return false;
    if (!record.containsKey('created_at') || !record.containsKey('content')) {
      return false;
    }
    final ShoppingFeedModel post;
    try {
      post = ShoppingFeedModel.fromMap(record);
    } catch (error) {
      AppLogger.warning('Feed: unreadable realtime posts row: $error');
      return false;
    }
    replacePost(post);
    return true;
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
        state =
            AsyncData(latest.mergeFirstPage(page).withoutPosts(_deletedIds));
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
