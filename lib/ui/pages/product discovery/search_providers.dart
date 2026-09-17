// Search — spec 9a ("Each screen doing its own job").
//
// Search shows the goods. The ranking lives on the Ranked board, not here:
// nothing in this file reads `top_ranks`, orders by standing, or promotes a
// store. The earlier 1c/3b providers did all three (a "Best ranked" order, a
// store-standing filter and a promoted strip); 9a removes them.
//
// One query, two result sets that are never mixed — products and stores — and
// one number for each: the length of the list on screen, with a "+" while the
// server says there is another page.
//
// Both halves are searched, filtered, ordered and paged on the server
// (feature 8): `ProductRepository.searchProductsPage` and
// `StoreRepository.searchStoresPage`, 30 rows a page, "load more" as the
// shopper nears the end. The old 200-row ceiling and its "200+" are gone.

import 'package:flutter/material.dart' show RangeValues;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart'
    show PostgrestException, Supabase;

import '../../../Models/product.dart';
import '../../../Models/search_page.dart';
import '../../../Models/store.dart';
import '../../../helpers/app_logger.dart';
import '../../../helpers/change_notifiiers.dart';
import '../../../helpers/search_pattern.dart' show foldedMatchPattern;
import '../../../helpers/search_text.dart' show foldForSearch;
import '../../../helpers/streams_providers.dart';
import '../../../providers/delivery_fee.dart' show calculateDistanceKm;
import '../../../providers/repository_providers.dart';
import '../../../services/supabase/database/repositories/product_repository.dart';
import '../../../services/supabase/database/repositories/store_repository.dart';

/// Which half of the results is on screen.
enum SearchSegment { products, stores }

/// How the products are ordered — spec 9a's sheet: "Cheapest first · Most
/// expensive · Newest · Closest (only when a location signal exists)".
enum SearchOrder { cheapest, mostExpensive, newest, closest }

/// The `sort` token [SearchOrder] sends to `searchProductsPage`.
///
/// Closest has no database ordering — distance is computed here, from the
/// store's own coordinates — so the fetch underneath it is asked for `newest`
/// and stays deterministic.
String repositorySortToken(SearchOrder order) {
  switch (order) {
    case SearchOrder.cheapest:
      return 'price_low_high';
    case SearchOrder.mostExpensive:
      return 'price_high_low';
    case SearchOrder.newest:
    case SearchOrder.closest:
      return 'newest';
  }
}

final searchSegmentProvider =
    StateProvider.autoDispose<SearchSegment>((ref) => SearchSegment.products);

/// The order the shopper picked. Spec 9a's default is Cheapest first.
///
/// Read [effectiveSearchOrderProvider] to render or apply it: a Closest pick
/// stops being possible the moment the location signal goes away.
final searchOrderProvider =
    StateProvider.autoDispose<SearchOrder>((ref) => SearchOrder.cheapest);

/// Writes an order to both places it lives: the chip's state, and the global
/// sort token (`discoverySortProvider`, platform's).
///
/// Search's own pages no longer read the token: [searchProductPagesProvider]
/// derives its sort from [effectiveSearchOrderProvider], so the chip and the
/// server order cannot disagree. The token is still written so any other
/// reader of `discoverySortProvider` stays in line with the chip.
void setSearchOrder(WidgetRef ref, SearchOrder order) {
  ref.read(searchOrderProvider.notifier).state = order;
  ref.read(discoverySortProvider.notifier).state = repositorySortToken(order);
}

/// True when the shopper has shared a location this session.
///
/// The app's one location store is `deliveryFeeNotifierProvider`, and every
/// surface reading it treats `customerLat == 0 && customerLng == 0` as "no
/// signal" (see `storeDistanceKm` in `ranked_formatting.dart`).
final searchHasLocationProvider = Provider.autoDispose<bool>((ref) {
  // Watched whole, the way every other reader of this notifier does. A
  // `Provider<bool>` only notifies its own dependents when the bool changes.
  final delivery = ref.watch(deliveryFeeNotifierProvider);
  return !(delivery.customerLat == 0 && delivery.customerLng == 0);
});

/// The orders the sheet may offer. Closest is absent — not greyed out — when
/// there is no location signal (spec 9a, data contract).
final searchOrderOptionsProvider =
    Provider.autoDispose<List<SearchOrder>>((ref) {
  final hasLocation = ref.watch(searchHasLocationProvider);
  return <SearchOrder>[
    SearchOrder.cheapest,
    SearchOrder.mostExpensive,
    SearchOrder.newest,
    if (hasLocation) SearchOrder.closest,
  ];
});

/// The order actually applied, and therefore the one the chip names.
final effectiveSearchOrderProvider = Provider.autoDispose<SearchOrder>((ref) {
  final order = ref.watch(searchOrderProvider);
  if (order == SearchOrder.closest && !ref.watch(searchHasLocationProvider)) {
    return SearchOrder.cheapest;
  }
  return order;
});

// ── Filters ─────────────────────────────────────────────────────────────────

/// The price filter's full range. Anything narrower is a set filter.
const RangeValues kSearchPriceFullRange = RangeValues(0, 5000);

/// True while the price filter is offered: on the Products half only.
///
/// A store has no price, so on the Stores half a narrowed price changed
/// nothing the shopper could see ("nothing changes"). The control is hidden
/// there instead of left inert (the sheet and the rail both read this). The
/// stored range is kept and applies again on returning to Products.
bool searchPriceFilterApplies(SearchSegment segment) =>
    segment != SearchSegment.stores;

// ── Open now (Wave B) ───────────────────────────────────────────────────────
//
// A Stores-half filter on the computed column `stores.is_open_now`
// (20260918_store_open_now.sql): true, false, or null when the store lists no
// structured hours. While it is on, only `true` rows come back, so a store
// with unknown hours is *excluded*, never called closed. The control exists
// only once the database has the column.

/// True while the Open now filter is offered: on the Stores half only. A
/// product has no opening hours of its own, and Search does not filter
/// products by their store.
bool searchOpenNowFilterApplies(SearchSegment segment) =>
    segment == SearchSegment.stores;

/// The shopper's Open now choice. Read [searchOpenNowActiveProvider] to apply
/// it: the choice counts only while the database supports it.
final searchOpenNowOnlyProvider =
    StateProvider.autoDispose<bool>((ref) => false);

/// Set once a search came back with `OpenNowUnsupportedException`: the column
/// is not deployed after all, so the control stays hidden for this screen.
final searchOpenNowRefusedProvider =
    StateProvider.autoDispose<bool>((ref) => false);

/// Whether this database has `stores.is_open_now` (the repository probes once
/// per session). [searchOpenNowAvailableProvider] treats loading as "not
/// yet", so the control never appears before the answer. A probe that
/// fails for any other reason hides the control and is logged, not shown.
final searchOpenNowSupportedProvider =
    FutureProvider.autoDispose<bool>((ref) async {
  try {
    return await ref.watch(storeRepositoryProvider).supportsOpenNow();
  } catch (error, stack) {
    AppLogger.warning(
        'Search: Open now probe failed; filter hidden', error, stack);
    return false;
  }
});

/// The Open now control is shown: the probe answered true and no search has
/// since been refused for lack of the column. Hidden while the probe loads.
final searchOpenNowAvailableProvider = Provider.autoDispose<bool>((ref) {
  if (ref.watch(searchOpenNowRefusedProvider)) return false;
  return ref.watch(searchOpenNowSupportedProvider).valueOrNull == true;
});

/// The filter actually sent with the Stores half.
final searchOpenNowActiveProvider = Provider.autoDispose<bool>((ref) =>
    ref.watch(searchOpenNowAvailableProvider) &&
    ref.watch(searchOpenNowOnlyProvider));

/// Turns the filter off and hides it for this screen, after a search was
/// refused because `is_open_now` is missing. The Stores half rebuilds without
/// the filter (it watches [searchOpenNowActiveProvider]).
void refuseSearchOpenNow(WidgetRef ref) {
  ref.read(searchOpenNowRefusedProvider.notifier).state = true;
  ref.read(searchOpenNowOnlyProvider.notifier).state = false;
}

/// True when any filter is applied — drives the filter button's dot, the
/// rail's "Clear all", and the "no results because of filters" state.
///
/// On the Stores half the price is not counted: its control is hidden there,
/// and a dot or a "Clear filters" for a filter the shopper cannot see would
/// point at nothing. Open now, by the same rule, counts on the Stores half
/// only.
final searchFiltersSetProvider = Provider.autoDispose<bool>((ref) {
  final segment = ref.watch(searchSegmentProvider);
  final priceApplies = searchPriceFilterApplies(segment);
  return (priceApplies &&
          ref.watch(discoveryPriceRangeProvider) != kSearchPriceFullRange) ||
      (searchOpenNowFilterApplies(segment) &&
          ref.watch(searchOpenNowActiveProvider)) ||
      ref.watch(discoveryCategoryProvider) != 'All' ||
      ref.watch(discoveryLocationProvider) != 'All';
});

/// Resets every filter the current half shows. The order is deliberately
/// untouched: how results are sorted is not a claim about which results there
/// are. On the Stores half the hidden price is left as it is, and on the
/// Products half the hidden Open now, so "Clear all" never changes a filter
/// the shopper cannot see.
void clearSearchFilters(WidgetRef ref) {
  final segment = ref.read(searchSegmentProvider);
  if (searchPriceFilterApplies(segment)) {
    ref.read(discoveryPriceRangeProvider.notifier).state =
        kSearchPriceFullRange;
  }
  if (searchOpenNowFilterApplies(segment)) {
    ref.read(searchOpenNowOnlyProvider.notifier).state = false;
  }
  ref.read(discoveryCategoryProvider.notifier).state = 'All';
  ref.read(discoveryLocationProvider.notifier).state = 'All';
}

// ── Paging ──────────────────────────────────────────────────────────────────

/// One half of the results, as far as it has been loaded.
///
/// [items] are in the server's order and are never re-sorted here (a sorted
/// accumulation of pages would be a list no query returned). The one
/// exception is Closest, which has no server order; see
/// [searchProductResultsProvider].
class SearchResultsState<T> {
  /// Every row loaded so far, pages appended in order.
  final List<T> items;

  /// Page 1 is in flight. Nothing is known yet.
  final bool loadingFirst;

  /// Page 1 failed. Shown as the offline state with a retry, never as
  /// "nothing matched".
  final Object? firstError;

  /// The server has a row after the last one loaded.
  final bool hasMore;

  /// A later page is in flight.
  final bool loadingMore;

  /// A later page failed. The rows already loaded stay; the footer offers a
  /// retry.
  final Object? moreError;

  /// Rows the query should include may be missing (the Stores half: too many
  /// selling stores to name in one request, or a product scan that stopped at
  /// its cap). The screen says so.
  final bool partial;

  /// More than one page has been appended.
  final bool pagedPastFirst;

  const SearchResultsState({
    this.items = const [],
    this.loadingFirst = true,
    this.firstError,
    this.hasMore = false,
    this.loadingMore = false,
    this.moreError,
    this.partial = false,
    this.pagedPastFirst = false,
  });

  /// The rows, or null while page 1 is loading or after it failed.
  List<T>? get loaded =>
      (loadingFirst || firstError != null) ? null : items;
}

/// What one fetch returned: the rows to append and where the next page starts.
class _Fetched<T> {
  final List<T> items;
  final int nextOffset;
  final bool hasMore;
  final bool partial;

  const _Fetched({
    required this.items,
    required this.nextOffset,
    required this.hasMore,
    this.partial = false,
  });
}

/// Loads page 1 on [start], appends pages on [loadMore], and drops any page
/// that lands after a reset.
///
/// **Resets.** The providers below build a new pager whenever a watched input
/// changes (query, category, city, price, sort), so a changed search always
/// starts again at page 1; the old pager is disposed.
///
/// **Stale pages.** Each fetch captures [_generation] before awaiting. A page
/// that arrives after its pager was disposed (`mounted` is false) or after a
/// retry started a new generation is dropped, so an answer to an old query can
/// never be appended to a new one.
abstract class _SearchPager<T> extends StateNotifier<SearchResultsState<T>> {
  _SearchPager() : super(SearchResultsState<T>());

  int _generation = 0;
  int _nextOffset = 0;

  Future<_Fetched<T>> fetch(int offset);

  /// The identity of a row, so a row that shifted across a page boundary
  /// between two requests is not listed twice.
  String keyOf(T item);

  /// Loads page 1. Called once, as the provider builds the pager.
  void start() => _loadFirst();

  /// Page 1 again, after it failed.
  void retry() {
    if (state.firstError != null) {
      state = SearchResultsState<T>();
      _loadFirst();
    } else if (state.moreError != null) {
      loadMore();
    }
  }

  Future<void> _loadFirst() async {
    final generation = ++_generation;
    try {
      final page = await fetch(0);
      if (!mounted || generation != _generation) return;
      _nextOffset = page.nextOffset;
      state = SearchResultsState<T>(
        items: _unique(<T>[], page.items),
        loadingFirst: false,
        hasMore: page.hasMore,
        partial: page.partial,
      );
    } catch (error) {
      if (!mounted || generation != _generation) return;
      state = SearchResultsState<T>(loadingFirst: false, firstError: error);
    }
  }

  /// The next page. Does nothing while a page is in flight, after page 1
  /// failed, or when there is no next page.
  Future<void> loadMore() async {
    final current = state;
    if (current.loadingFirst ||
        current.firstError != null ||
        current.loadingMore ||
        !current.hasMore) {
      return;
    }
    final generation = _generation;
    state = SearchResultsState<T>(
      items: current.items,
      loadingFirst: false,
      hasMore: current.hasMore,
      loadingMore: true,
      partial: current.partial,
      pagedPastFirst: current.pagedPastFirst,
    );
    try {
      final page = await fetch(_nextOffset);
      if (!mounted || generation != _generation) return;
      _nextOffset = page.nextOffset;
      state = SearchResultsState<T>(
        items: _unique(current.items, page.items),
        loadingFirst: false,
        hasMore: page.hasMore,
        partial: current.partial || page.partial,
        pagedPastFirst: true,
      );
    } catch (error) {
      if (!mounted || generation != _generation) return;
      // Never swallowed: the rows stay, and the footer says the next page
      // failed and offers to try again.
      state = SearchResultsState<T>(
        items: current.items,
        loadingFirst: false,
        hasMore: current.hasMore,
        moreError: error,
        partial: current.partial,
        pagedPastFirst: current.pagedPastFirst,
      );
    }
  }

  List<T> _unique(List<T> existing, List<T> incoming) {
    final seen = <String>{for (final item in existing) keyOf(item)};
    return <T>[
      ...existing,
      for (final item in incoming)
        if (seen.add(keyOf(item))) item,
    ];
  }
}

// ── Products ────────────────────────────────────────────────────────────────

/// Loads the Products half a page at a time.
///
/// Each page is enriched with its stores' name, city and rating (the card
/// reads `storeName`, `storeCity` and `storeRating`), fetched by id for that
/// page only: at most one extra request of 30 ids per page, where the grid
/// used to hold an uncapped realtime subscription to the whole `stores` table
/// for the same three fields.
class SearchProductPager extends _SearchPager<Map<String, dynamic>> {
  final ProductRepository _products;
  final StoreRepository _stores;
  final String query;
  final String category;
  final String location;
  final double? minPrice;
  final double? maxPrice;
  final String sort;

  final Map<String, StoreModel> _storesById = <String, StoreModel>{};

  SearchProductPager({
    required ProductRepository products,
    required StoreRepository stores,
    required this.query,
    required this.category,
    required this.location,
    required this.minPrice,
    required this.maxPrice,
    required this.sort,
  })  : _products = products,
        _stores = stores;

  /// The store behind a loaded product, for Closest. Null when the store row
  /// was not returned (deleted, or not readable).
  StoreModel? storeFor(String storeId) => _storesById[storeId];

  @override
  String keyOf(Map<String, dynamic> item) =>
      item['id']?.toString() ?? item['productId']?.toString() ?? '';

  @override
  Future<_Fetched<Map<String, dynamic>>> fetch(int offset) async {
    final page = await _products.searchProductsPage(
      query: query,
      category: category,
      // Matched on the store's city on the server, so there is no Dart city
      // pass any more.
      location: location,
      minPrice: minPrice,
      maxPrice: maxPrice,
      sort: sort,
      offset: offset,
    );

    final missing = <String>{
      for (final product in page.items)
        if (product.storeId.isNotEmpty &&
            !_storesById.containsKey(product.storeId))
          product.storeId,
    };
    if (missing.isNotEmpty) {
      // Rethrows: a page whose stores cannot be read is reported as a failed
      // page, not shown with blank store lines.
      final stores = await _stores.getStoresByIds(missing.toList());
      for (final store in stores) {
        if (store.id.isNotEmpty) _storesById[store.id] = store;
      }
    }

    return _Fetched<Map<String, dynamic>>(
      // `location: 'All'` on purpose: the server already filtered by city,
      // and this pass would compare cities again with an exact lower-case
      // match, dropping rows the folded server match correctly returned.
      items: enrichDiscoveryProducts(
        products: page.items,
        storesById: _storesById,
        location: 'All',
      ),
      // From the repository's page, not the enriched list, so the next
      // offset is exact even if enrichment ever dropped a row.
      nextOffset: page.nextOffset,
      hasMore: page.hasMore,
      partial: page.partial,
    );
  }
}

/// The Products half: rows in the server's order, a page at a time.
///
/// Rebuilt — back to page 1 — whenever the query, category, city, price or
/// the *server* sort changes. The sort is a reset too: page 2 of "cheapest"
/// appended to page 1 of "newest" would be a list no query returned. Newest
/// and Closest send the same token, so switching between them keeps the pages.
final searchProductPagesProvider = StateNotifierProvider.autoDispose<
    SearchProductPager, SearchResultsState<Map<String, dynamic>>>((ref) {
  final range = ref.watch(discoveryPriceRangeProvider);
  final sort = ref.watch(
    effectiveSearchOrderProvider.select(repositorySortToken),
  );

  return SearchProductPager(
    products: ref.watch(productRepositoryProvider),
    stores: ref.watch(storeRepositoryProvider),
    query: ref.watch(discoverySearchQueryProvider),
    category: ref.watch(discoveryCategoryProvider),
    location: ref.watch(discoveryLocationProvider),
    // A bound at the slider's end is no bound: null, not the slider's 5000,
    // or every product priced over 5000 EGP would vanish.
    minPrice:
        range.start <= kSearchPriceFullRange.start ? null : range.start,
    maxPrice: range.end >= kSearchPriceFullRange.end ? null : range.end,
    sort: sort,
  )..start();
});

/// The Products half in the order the chip names, or null until page 1 has
/// loaded (read [searchProductPagesProvider] for loading, errors and paging).
///
/// Cheapest, Most expensive and Newest are the server's order, untouched.
///
/// Closest has no server order: the pages are fetched newest first and **only
/// the rows already loaded** are sorted by distance. Loading another page can
/// therefore put a nearer product above ones already seen. That is accepted
/// (lead's decision, feature 8): a true nearest-first across every match
/// would need the distance computed on the server.
final searchProductResultsProvider =
    Provider.autoDispose<List<Map<String, dynamic>>?>((ref) {
  final rows = ref.watch(searchProductPagesProvider).loaded;
  if (rows == null) return null;

  final order = ref.watch(effectiveSearchOrderProvider);
  if (order != SearchOrder.closest) return rows;

  final pager = ref.watch(searchProductPagesProvider.notifier);
  final delivery = ref.watch(deliveryFeeNotifierProvider);
  final customerLat = delivery.customerLat;
  final customerLng = delivery.customerLng;

  // Straight-line distance from the shopper to the store selling the
  // product. A store that never recorded coordinates (0, 0) has no distance:
  // it sorts after every product that has one and is never dropped.
  final distances = <double?>[
    for (final data in rows)
      () {
        final id =
            data['storeId']?.toString() ?? data['store_id']?.toString() ?? '';
        final store = pager.storeFor(id);
        if (store == null) return null;
        if (store.latitude == 0 && store.longitude == 0) return null;
        return calculateDistanceKm(
          store.latitude,
          store.longitude,
          customerLat,
          customerLng,
        );
      }(),
  ];

  // Sorting indices with the row's position as the tie-break keeps the sort
  // stable, so equal distances stay in the order the server returned them.
  final indices = <int>[for (var i = 0; i < rows.length; i++) i]
    ..sort((a, b) {
      final da = distances[a];
      final db = distances[b];
      final int c;
      if (da == null && db == null) {
        c = 0;
      } else if (da == null) {
        c = 1;
      } else if (db == null) {
        c = -1;
      } else {
        c = da.compareTo(db);
      }
      return c != 0 ? c : a.compareTo(b);
    });

  return <Map<String, dynamic>>[for (final i in indices) rows[i]];
});

// ── Stores ──────────────────────────────────────────────────────────────────

/// A store in the results.
class SearchStoreResult {
  final StoreModel store;

  /// How many products matching the search this store sells, **at any
  /// price** (feature 12): a price set on the Products half does not narrow
  /// the Stores half or this count. Zero is legitimate: a store can match by
  /// name while none of its products match the same words.
  final int matchingProducts;

  /// True when the count is a floor ("12+"): the product scan behind it
  /// stopped at its row cap before reading every match.
  final bool matchingProductsAtLeast;

  const SearchStoreResult({
    required this.store,
    required this.matchingProducts,
    this.matchingProductsAtLeast = false,
  });
}

/// Loads the Stores half a page at a time.
///
/// A store is in the results when it matches the words typed — by business
/// name, description, category or city — **or** when it sells a product that
/// matches the search at any price. The first page counts those products
/// (`countMatchingProductsByStore`, no price) and hands the selling stores'
/// ids to every page request, most matches first, so a cut at the URL limit
/// drops the stores with the fewest matches.
///
/// Active stores only (`searchStoresPage`'s default; lead's decision): the old
/// Dart matcher listed inactive stores too. The order is `business_name` then
/// `id`, alphabetical and nothing else, in Postgres collation; it is not
/// re-sorted here.
class SearchStorePager extends _SearchPager<SearchStoreResult> {
  final ProductRepository _products;
  final StoreRepository _stores;
  final String query;
  final String category;
  final String location;

  /// Only stores whose `is_open_now` is true (Wave B). Fixed for the pager's
  /// life, so every page of one list carries the same filter; a change
  /// rebuilds the pager at page 1.
  final bool openNowOnly;

  StoreProductMatchCounts? _counts;

  SearchStorePager({
    required ProductRepository products,
    required StoreRepository stores,
    required this.query,
    required this.category,
    required this.location,
    this.openNowOnly = false,
  })  : _products = products,
        _stores = stores;

  @override
  String keyOf(SearchStoreResult item) => item.store.id;

  @override
  Future<_Fetched<SearchStoreResult>> fetch(int offset) async {
    // Counted once per search, and again only if that count failed.
    final counts = _counts ??= await _products.countMatchingProductsByStore(
      query: query,
      category: category,
      location: location,
    );

    final page = await _stores.searchStoresPage(
      query: query,
      category: category,
      location: location,
      alsoIncludeStoreIds: counts.storeIdsByCount,
      offset: offset,
      // Throws `OpenNowUnsupportedException` when the column is missing. It
      // lands as this page's error; `DiscoveryPage` turns the filter off and
      // hides it, which rebuilds this half without it.
      openNowOnly: openNowOnly,
    );

    return _Fetched<SearchStoreResult>(
      items: <SearchStoreResult>[
        for (final store in page.items)
          if (store.id.isNotEmpty)
            SearchStoreResult(
              store: store,
              matchingProducts: counts.counts[store.id] ?? 0,
              matchingProductsAtLeast: counts.truncated,
            ),
      ],
      nextOffset: page.nextOffset,
      hasMore: page.hasMore,
      // A truncated scan can miss a selling store as well as undercount one.
      partial: page.partial || counts.truncated,
    );
  }
}

/// The Stores half, a page at a time.
///
/// Watches the query, category, city and Open now — **not** the price range
/// (feature 12).
final searchStorePagesProvider = StateNotifierProvider.autoDispose<
    SearchStorePager, SearchResultsState<SearchStoreResult>>((ref) {
  return SearchStorePager(
    products: ref.watch(productRepositoryProvider),
    stores: ref.watch(storeRepositoryProvider),
    query: ref.watch(discoverySearchQueryProvider),
    category: ref.watch(discoveryCategoryProvider),
    location: ref.watch(discoveryLocationProvider),
    openNowOnly: ref.watch(searchOpenNowActiveProvider),
  )..start();
});

// ── Desktop rail: category facets ───────────────────────────────────────────

/// One row of the rail's category list: the value as the database spells it,
/// and how many of the current results carry it.
class SearchCategoryFacet {
  /// The raw `products.category` value. Not title-cased: `getDiscoveryProducts`
  /// matches with `.eq('category', …)`, so the string shown, the string written
  /// to [discoveryCategoryProvider] and the string counted must be one string.
  final String category;
  final int count;

  const SearchCategoryFacet({required this.category, required this.count});
}

/// The rail's category counts — spec 3b: "Fashion 98 · Shopping 21 · Tech 9".
///
/// [truncated] is true only on the fallback path, when the 200-row sample hit
/// [kDiscoveryProductLimit]: every count is then a floor rather than a total,
/// so the rail shows none, and the list itself may be missing categories, so
/// both the rail and the phone sheet say the categories come from the first
/// [kDiscoveryProductLimit] matches (`searchCategoriesSampledNote`). Exact
/// counts from `search_product_category_counts` are never truncated.
class SearchCategoryFacets {
  final List<SearchCategoryFacet> categories;
  final bool truncated;

  const SearchCategoryFacets({
    required this.categories,
    required this.truncated,
  });
}

/// Set once `search_product_category_counts` answered PGRST202, PGRST203 or
/// 42883 (the migration is not applied), so the facets stop asking and use
/// the sample for the rest of the session.
///
/// Deliberately **not** autoDispose, unlike [searchOpenNowRefusedProvider]
/// ("for this screen"): the function will not appear mid-session, and
/// re-probing on every visit to Search would cost a failed round trip each
/// time. Written only by [searchCategoryFacetsProvider], after the failed
/// call returns.
final searchCategoryCountsUnsupportedProvider =
    StateProvider<bool>((ref) => false);

/// The one RPC this team calls. It belongs in storefront's
/// `ProductRepository` (requested in discovery's report, fix pass C
/// follow-up); until it moves there it stays this small, with no fallback or
/// logging of its own.
///
/// Returns the server's rows as sent: the raw `category` and its exact
/// `product_count`. Throws what the client throws.
Future<List<Map<String, dynamic>>> _fetchSearchProductCategoryCounts({
  required String? namePattern,
  required String? cityPattern,
  required double? minPrice,
  required double? maxPrice,
}) async {
  final result = await Supabase.instance.client.rpc(
    'search_product_category_counts',
    params: <String, dynamic>{
      'p_name_pattern': namePattern,
      'p_city_pattern': cityPattern,
      'p_min_price': minPrice,
      'p_max_price': maxPrice,
    },
  );
  return <Map<String, dynamic>>[
    for (final row in (result as List? ?? const <dynamic>[]))
      if (row is Map) Map<String, dynamic>.from(row),
  ];
}

/// True for the errors that mean the facet function is not deployed.
///
/// PGRST203 is included beside PGRST202 / 42883, following the codebase-wide
/// fallback rule: backend drops every overload before creating the function,
/// so it should never occur, but treating it as a passing failure would retry
/// the RPC on every keystroke.
bool _isCategoryCountsUnsupported(Object error) =>
    error is PostgrestException &&
    const <String>{'PGRST202', 'PGRST203', '42883'}.contains(error.code);

/// Count desc, then category, on both paths, so the order never depends on
/// which path answered (the server breaks ties in byte order).
List<SearchCategoryFacet> _sortedFacets(Map<String, int> counts) =>
    counts.entries
        .map((e) => SearchCategoryFacet(category: e.key, count: e.value))
        .toList()
      ..sort((a, b) {
        final byCount = b.count.compareTo(a.count);
        return byCount != 0 ? byCount : a.category.compareTo(b.category);
      });

/// The current search with the category filter lifted.
///
/// A facet count answers "how many results if I pick this", so it has to be
/// computed over the search *minus* the term it offers. Sort is not watched:
/// ordering cannot change a count.
///
/// **Exact path (fix pass C follow-up).** `search_product_category_counts`
/// (`20260918_search_product_category_counts.sql`) counts every match per raw
/// `products.category` on the server, from exactly the patterns and bounds the
/// grid sends (`searchProductsPage`): `foldedMatchPattern(query)`, the city
/// through `foldedEqualsPattern`, and a price bound only where the slider is
/// narrowed. The category is kept exactly as returned, untrimmed, because a
/// tap writes it to [discoveryCategoryProvider] and the grid compares it with
/// `.eq('category', …)`.
///
/// **Fallback path.** Before the migration is applied the call fails with
/// PGRST202 / 42883: that is remembered for the session
/// ([searchCategoryCountsUnsupportedProvider]) and the facets come from one
/// 200-row `getDiscoveryProducts` sample over the `getStores` stream, with
/// `searchCategoriesSampledNote` once the sample is full. Any other RPC error
/// is logged and falls back for this request only. A failure of the sample
/// itself is not caught: it surfaces as an AsyncError, which the rail and the
/// sheet render as `searchResultsUnavailable`. The sample's city is compared
/// folded, as the grid's server `imatch` compares it.
///
/// Price counts only where the price control is shown (the Products half),
/// the rule the Stores pager follows. Neither path holds up results: this is
/// its own provider, and both consumers keep the last answer while it
/// reloads (`valueOrNull`).
final searchCategoryFacetsProvider =
    FutureProvider.autoDispose<SearchCategoryFacets>((ref) async {
  final query = ref.watch(discoverySearchQueryProvider);
  final priceApplies = ref.watch(
    searchSegmentProvider.select(searchPriceFilterApplies),
  );
  final priceRange = priceApplies
      ? ref.watch(discoveryPriceRangeProvider)
      : kSearchPriceFullRange;
  final location = ref.watch(discoveryLocationProvider);

  // Every `ref` use comes before the first await: a debounced keystroke
  // rebuilds this provider mid-flight, and `ref` is unusable once its element
  // is disposed. The flag's controller is safe to hold across the awaits
  // because its provider is not autoDispose.
  final countsUnsupported = ref.read(searchCategoryCountsUnsupportedProvider);
  final countsUnsupportedFlag =
      ref.read(searchCategoryCountsUnsupportedProvider.notifier);
  final productRepository = ref.watch(productRepositoryProvider);

  // Watched although only the fallback reads it. The rail already watches
  // `getStores`, so after its first emission this costs nothing.
  final stores = await ref.watch(getStores.future);

  if (!countsUnsupported) {
    try {
      final rows = await _fetchSearchProductCategoryCounts(
        namePattern: foldedMatchPattern(query),
        cityPattern: location == 'All' ? null : foldedEqualsPattern(location),
        // The grid's own rule (`searchProductPagesProvider`): a bound at the
        // slider's end is no bound. On the Stores half [priceRange] is the
        // full range, so both are null there.
        minPrice: priceRange.start <= kSearchPriceFullRange.start
            ? null
            : priceRange.start,
        maxPrice: priceRange.end >= kSearchPriceFullRange.end
            ? null
            : priceRange.end,
      );
      final counts = <String, int>{};
      for (final row in rows) {
        final category = row['category']?.toString() ?? '';
        // The server already leaves out blank categories.
        if (category.trim().isEmpty) continue;
        counts[category] = (counts[category] ?? 0) +
            ((row['product_count'] as num?)?.toInt() ?? 0);
      }
      return SearchCategoryFacets(
        categories: _sortedFacets(counts),
        truncated: false,
      );
    } catch (error, stack) {
      if (_isCategoryCountsUnsupported(error)) {
        countsUnsupportedFlag.state = true;
      } else {
        AppLogger.warning(
          'Search: category counts RPC failed; using the 200-row sample',
          error,
          stack,
        );
      }
    }
  }

  final storesById = <String, StoreModel>{
    for (final store in stores)
      if (store.id.isNotEmpty) store.id: store,
  };

  final List<ProductModel> products =
      await productRepository.getDiscoveryProducts(
            query: query,
            category: 'All',
            // Applied below, over the enriched row.
            location: 'All',
            minPrice: priceRange.start,
            // The same bound the grid sends. An untouched slider means any
            // price; sending its 5000 end here too would count only products
            // at or under 5000 beside a grid that shows every price.
            maxPrice: discoveryMaxPriceFor(priceRange),
            limit: kDiscoveryProductLimit,
          );

  // `location: 'All'`, then the city folded here: `enrichDiscoveryProducts`
  // compares exact lower case, while the grid's `searchProductsPage` matches
  // the store's city folded on the server (`foldedEqualsPattern`), so an alef
  // or ta marbuta variant made the rail disagree with the grid beside it.
  final wantedCity = foldForSearch(location);
  final rows = enrichDiscoveryProducts(
    products: products,
    storesById: storesById,
    location: 'All',
  ).where((data) {
    if (location == 'All' || wantedCity.isEmpty) return true;
    final city = (data['city'] ?? data['storeCity'])?.toString() ?? '';
    return foldForSearch(city) == wantedCity;
  }).toList();

  final counts = <String, int>{};
  for (final data in rows) {
    final category = data['category']?.toString().trim() ?? '';
    if (category.isEmpty) continue;
    counts[category] = (counts[category] ?? 0) + 1;
  }

  return SearchCategoryFacets(
    categories: _sortedFacets(counts),
    truncated: products.length >= kDiscoveryProductLimit,
  );
});
