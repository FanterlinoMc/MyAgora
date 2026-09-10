// Search — the split (spec 1c).
//
// One query, two result sets that are never mixed, and one number for each.
// Everything here exists to make those two numbers honest: the same store
// count that labels the Stores segment is the count the summary line reports,
// and neither is derived from a query that silently truncates.

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../Models/store.dart';
import '../../../helpers/streams_providers.dart';
import '../../../providers/feed_providers.dart';
import '../../../providers/repository_providers.dart';

/// Which half of the results is on screen.
enum SearchSegment { products, stores }

/// How the results are ordered. Deliberately a small set: these are the only
/// orderings this screen can actually deliver.
///
/// `bestRanked` has no server-side equivalent — `top_ranks` is a separate
/// table and `getDiscoveryProducts`' `sort` switch has no case for it (and no
/// `default`, so passing an unknown token there returns *unordered* rows).
/// It is therefore applied client-side over [storeRankIndexProvider], and the
/// repository is asked for `newest` underneath so the fetch itself is still
/// deterministic.
enum SearchOrder { bestRanked, newest, priceLowHigh, priceHighLow }

/// The `sort` token [SearchOrder] sends to `getDiscoveryProducts`.
String repositorySortToken(SearchOrder order) {
  switch (order) {
    case SearchOrder.bestRanked:
    case SearchOrder.newest:
      return 'newest';
    case SearchOrder.priceLowHigh:
      return 'price_low_high';
    case SearchOrder.priceHighLow:
      return 'price_high_low';
  }
}

final searchSegmentProvider =
    StateProvider.autoDispose<SearchSegment>((ref) => SearchSegment.products);

/// The spec's own default: "Best ranked ▾".
///
/// Null means the ordering was set from the filter panel, which offers three
/// tokens this control does not name (`oldest`, `name_a_z`, `name_z_a`). The
/// database still applies them; the header stops naming the order rather than
/// printing a label that is a guess.
final searchOrderProvider =
    StateProvider.autoDispose<SearchOrder?>((ref) => SearchOrder.bestRanked);

/// Store standing as a filter — spec 3b's addition to the desktop rail:
/// "Store standing joins price and category as a filter".
///
/// Both terms are read off [storeRankIndexProvider], which derives rank from
/// `top_ranks` with the same grouping the feed chip uses. [goldTier] is rank 1
/// — the definition `storefront.dart` already ships for the Ranked board's
/// gold chip.
///
/// **The scope is the store's own, not the board's.** `storeRankIndexProvider`
/// prefers a store's *category* rank over its global one, because "#3 FASHION"
/// is the more useful claim on a feed card. Carried into a filter, that means
/// [topTen] admits a store ranked third in Coffee alongside one ranked third
/// overall, and [goldTier] admits the leader of every category rather than one
/// store. Both are "the standing this store is carrying", which is the claim
/// the rest of the app already makes about these numbers — but it is a
/// per-category reading of a label that sounds absolute, and a scoped version
/// would be a change to the shared index, not to this screen.
///
/// A store with no ranking row fails both terms. That is not a judgement about
/// the store: an unranked store is simply not making the claim these boxes
/// filter on, and the rail says so rather than dropping it silently.
enum SearchStanding { topTen, goldTier }

/// Which standing terms are ticked. Empty is the unset state and the whole
/// filter is then inert — which is why every mobile surface, where the rail
/// does not exist, behaves exactly as it did before 3b.
///
/// Not `autoDispose`, and deliberately global rather than desktop-only: a
/// filter the user can set at 1440 and not clear at 424 is a trap, so the
/// mobile chip row surfaces this one *when it is set*.
final searchStandingProvider =
    StateProvider<Set<SearchStanding>>((ref) => const <SearchStanding>{});

/// True when [rank] satisfies every ticked term.
///
/// Conjunctive, not disjunctive: ticking both boxes asks for stores that are
/// in the top ten *and* gold, which resolves to gold. Two boxes that widened
/// the result set as you ticked more of them would be the surprising reading.
bool standingAdmits(int? rank, Set<SearchStanding> standing) {
  if (standing.isEmpty) return true;
  if (rank == null) return false;
  if (standing.contains(SearchStanding.topTen) && rank > 10) return false;
  if (standing.contains(SearchStanding.goldTier) && rank != 1) return false;
  return true;
}

/// The products half after the standing filter, and before ordering.
///
/// Both halves of the screen read this one list, so the grid, the store rows'
/// "N matching products" and the two counts in the header can never be
/// computed over different sets.
final searchStandingFilteredProductsProvider =
    Provider.autoDispose<AsyncValue<List<Map<String, dynamic>>>>((ref) {
  final page = ref.watch(discoveryProductsStreamProvider);
  final standing = ref.watch(searchStandingProvider);
  // Watched unconditionally, outside `whenData`. Reading it only on the
  // standing-is-set branch would make this provider's dependencies come and
  // go with the filter — and while the products were still loading it would
  // not be watched at all, so a rank arriving later would not rebuild the
  // list it belongs to.
  final ranks = ref.watch(storeRankIndexProvider).value ??
      const <String, StoreRankChipData>{};

  return page.whenData((page) {
    if (standing.isEmpty) return page.items;
    return page.items
        .where((data) => standingAdmits(ranks[_storeIdOf(data)]?.rank, standing))
        .toList();
  });
});

/// A store in the results, with the rank it is carrying — or no rank at all.
///
/// `rank` is null for a store with no `top_ranks` row. That is the ordinary
/// case in this database, not an error, and nothing downstream renders a
/// placeholder for it.
class SearchStoreResult {
  final StoreModel store;
  final int? rank;
  final String? rankCategory;

  /// How many of the products currently in the grid come from this store.
  /// Zero is legitimate: a store can match by name while none of its products
  /// match the same words.
  final int matchingProducts;

  const SearchStoreResult({
    required this.store,
    required this.rank,
    required this.rankCategory,
    required this.matchingProducts,
  });
}

String _fold(String value) => value.trim().toLowerCase();

/// Sorts after every real rank without pretending to be one.
const int _unranked = 1 << 30;

String _storeIdOf(Map<String, dynamic> data) =>
    data['storeId']?.toString() ?? data['store_id']?.toString() ?? '';

/// The union that defines "a store in these results", over whatever product
/// list it is handed.
///
/// A store is in the results when it matches the words typed — by business
/// name, description, category or city — **or** when it is the source of one
/// of the products in the other half. That union is the definition the whole
/// screen counts by: the number on the Stores segment and the number in the
/// summary line are this list's length, and nothing else on the screen names
/// a different store count.
///
/// Sourced from [getStores], which streams the table uncapped, rather than
/// `storeRepository.searchStores`, which ends in `.limit(50)` — a live count
/// that silently stops at 50 is the ambiguity this screen was drawn to fix.
/// Matching is done here, in Dart, over every store; like the product filter
/// it does not scale past a few hundred rows.
///
/// Pulled out of [searchStoreResultsProvider] so screen 3b's rail can ask a
/// second question of the same definition — "is any matching store ranked at
/// all?" — without a second, divergent notion of which stores matched.
List<SearchStoreResult> _storeMatches({
  required List<StoreModel> stores,
  required List<Map<String, dynamic>> products,
  required Map<String, StoreRankChipData> ranks,
  required String query,
  required String category,
  required String location,
  required Set<SearchStanding> standing,
}) {
  final productCounts = <String, int>{};
  for (final product in products) {
    final id = _storeIdOf(product);
    if (id.isEmpty) continue;
    productCounts[id] = (productCounts[id] ?? 0) + 1;
  }

  final results = <SearchStoreResult>[];
  for (final store in stores) {
    if (store.id.isEmpty) continue;

    // Standing gates the store record itself, not only its products.
    //
    // Filtering the product list alone would leave the "matched by its own
    // words" path below wide open, and "Top 10 only" would return a Stores
    // half full of unranked stores while the grid beside it showed ten. This
    // is a claim about the store, so it is applied to the store.
    if (!standingAdmits(ranks[store.id]?.rank, standing)) continue;

    // Selling one of the listed products is unconditional entry. The gates
    // below only decide whether a store that matched on its *own* words
    // belongs here, because they are gates on the store record and the
    // products were filtered on the product record.
    //
    // This ordering is load-bearing for the category chip. The chip list is
    // built from `products.category` (see `discovery_filters.dart`), while a
    // store carries a separate, free-text `stores.categories`. Gating first
    // would drop a store whose products are in the chosen category but whose
    // own category string does not spell it the same way — and the screen
    // would then read "12 products · 0 stores" while asserting both.
    final sellsMatch = productCounts.containsKey(store.id);

    if (!sellsMatch) {
      // The chips apply to both halves. Price does not — a store has no
      // price — and the chip row claims nothing about one.
      if (category != 'All') {
        final categories =
            store.categories.split(',').map(_fold).where((c) => c.isNotEmpty);
        if (!categories.contains(_fold(category))) continue;
      }
      if (location != 'All' && _fold(store.city) != _fold(location)) continue;

      final matchesWords = query.isEmpty ||
          _fold(store.businessName).contains(query) ||
          _fold(store.description).contains(query) ||
          _fold(store.categories).contains(query) ||
          _fold(store.city).contains(query);
      if (!matchesWords) continue;
    }

    final rank = ranks[store.id];
    results.add(SearchStoreResult(
      store: store,
      rank: rank?.rank,
      rankCategory: rank?.category,
      matchingProducts: productCounts[store.id] ?? 0,
    ));
  }

  // Ranked first, best rank first; everyone else keeps a stable order behind
  // them, best-rated first. Unranked stores are never dropped — the same
  // convention `sortPostsByStoreRank` set for the feed.
  results.sort((a, b) {
    final ra = a.rank;
    final rb = b.rank;
    if (ra != null && rb != null) return ra.compareTo(rb);
    if (ra != null) return -1;
    if (rb != null) return 1;
    final byRating = b.store.rating.compareTo(a.store.rating);
    if (byRating != 0) return byRating;
    return a.store.businessName.compareTo(b.store.businessName);
  });

  return results;
}

/// The stores half of the results.
final searchStoreResultsProvider =
    Provider.autoDispose<AsyncValue<List<SearchStoreResult>>>((ref) {
  final storesAsync = ref.watch(getStores);
  final productsAsync = ref.watch(searchStandingFilteredProductsProvider);
  final ranks = ref.watch(storeRankIndexProvider).value ??
      const <String, StoreRankChipData>{};

  if (storesAsync.hasError) {
    return AsyncValue<List<SearchStoreResult>>.error(
      storesAsync.error!,
      storesAsync.stackTrace ?? StackTrace.current,
    );
  }

  // `valueOrNull` rather than `isLoading`: on a re-query both providers keep
  // their previous value, and the results should hold steady rather than
  // blanking between keystrokes.
  final stores = storesAsync.valueOrNull;
  final products = productsAsync.valueOrNull;
  if (stores == null || products == null) {
    return const AsyncValue<List<SearchStoreResult>>.loading();
  }

  return AsyncValue<List<SearchStoreResult>>.data(_storeMatches(
    stores: stores,
    products: products,
    ranks: ranks,
    query: _fold(ref.watch(discoverySearchQueryProvider)),
    category: ref.watch(discoveryCategoryProvider),
    location: ref.watch(discoveryLocationProvider),
    standing: ref.watch(searchStandingProvider),
  ));
});

/// Whether the standing filter has anything to bite on — screen 3b.
///
/// `top_ranks` is not written in production (`AppConfig.enableTopRanksWriter`
/// is dev-only and `main.dart` skips it on web), so this is routinely false
/// against a live database. Two checkboxes that silently empty the grid
/// because no store carries a rank would be exactly the decorative control
/// the brief forbids; the rail renders a sentence instead.
///
/// Asked of the matches *before* the standing filter, so ticking a box can
/// never be what makes the section disappear.
final searchStandingApplicableProvider = Provider.autoDispose<bool>((ref) {
  final stores = ref.watch(getStores).valueOrNull;
  final products = ref.watch(discoveryProductsStreamProvider).valueOrNull;
  final ranks = ref.watch(storeRankIndexProvider).value;
  if (stores == null || products == null || ranks == null || ranks.isEmpty) {
    return false;
  }

  final matches = _storeMatches(
    stores: stores,
    products: products.items,
    ranks: ranks,
    query: _fold(ref.watch(discoverySearchQueryProvider)),
    category: ref.watch(discoveryCategoryProvider),
    location: ref.watch(discoveryLocationProvider),
    standing: const <SearchStanding>{},
  );

  return matches.any((match) => match.rank != null);
});

/// The products half, in the order the sort control asks for.
///
/// Only `bestRanked` reorders anything here: the other three are applied by
/// the database, and re-sorting them in Dart would be a second, divergent
/// implementation of the same ordering.
final searchProductResultsProvider =
    Provider.autoDispose<AsyncValue<List<Map<String, dynamic>>>>((ref) {
  final productsAsync = ref.watch(searchStandingFilteredProductsProvider);
  final order = ref.watch(searchOrderProvider);

  if (order != SearchOrder.bestRanked) return productsAsync;

  final ranks = ref.watch(storeRankIndexProvider).value ??
      const <String, StoreRankChipData>{};

  return productsAsync.whenData((products) {
    // A store with no ranking row sorts last and is never dropped: "this
    // store has no rank yet" is a fact about the data, not a reason to hide
    // its products from a search that matched them.
    int rankOf(int index) =>
        ranks[_storeIdOf(products[index])]?.rank ?? _unranked;

    // Indices, not the maps themselves: `List.sort` is not stable, so ties
    // are broken by the position the database already put a row in rather
    // than by chance.
    final order = <int>[for (var i = 0; i < products.length; i++) i]
      ..sort((a, b) {
        final byRank = rankOf(a).compareTo(rankOf(b));
        return byRank != 0 ? byRank : a.compareTo(b);
      });

    return <Map<String, dynamic>>[for (final i in order) products[i]];
  });
});

/// True when the products half is showing a page that stopped at
/// [kDiscoveryProductLimit] — so the count beside it must say so.
final searchProductsTruncatedProvider = Provider.autoDispose<bool>((ref) {
  return ref.watch(discoveryProductsStreamProvider).valueOrNull?.truncated ??
      false;
});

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
/// [truncated] means the facet query hit [kDiscoveryProductLimit] and every
/// count is a floor rather than a total. The rail then renders "98+", the same
/// convention the segment counts already use, rather than a number that
/// stopped counting and does not say so.
class SearchCategoryFacets {
  final List<SearchCategoryFacet> categories;
  final bool truncated;

  const SearchCategoryFacets({
    required this.categories,
    required this.truncated,
  });
}

/// A page of the facet query, and whether it hit the ceiling.
class _FacetRows {
  final List<Map<String, dynamic>> items;
  final bool truncated;

  const _FacetRows({required this.items, required this.truncated});
}

/// The current search with the category filter lifted — the fetch only.
///
/// A facet count answers "how many results if I pick this", so it has to be
/// computed over the search *minus* the term it offers.
///
/// It goes through [enrichDiscoveryProducts], the same post-processing the
/// grid's own query gets. The city pass in particular runs in Dart rather than
/// SQL, and a facet that skipped it would count products from cities the grid
/// excludes.
///
/// What this watches is load-bearing, because a `FutureProvider` re-runs — and
/// re-queries the network — on any of it. Sort is out because ordering cannot
/// change a count. Category is out because lifting it is the whole point.
/// Standing is out because it is a predicate over rows already fetched, and is
/// applied by [searchCategoryFacetsProvider] instead: watching it here would
/// put the rail's category list behind a spinner every time a standing box was
/// ticked, to fetch the identical rows back.
final _searchFacetRowsProvider =
    FutureProvider.autoDispose<_FacetRows>((ref) async {
  final query = ref.watch(discoverySearchQueryProvider);
  final priceRange = ref.watch(discoveryPriceRangeProvider);
  final location = ref.watch(discoveryLocationProvider);

  final stores = await ref.watch(getStores.future);
  final storesById = <String, StoreModel>{
    for (final store in stores)
      if (store.id.isNotEmpty) store.id: store,
  };

  final products =
      await ref.watch(productRepositoryProvider).getDiscoveryProducts(
            query: query,
            category: 'All',
            // Applied below, over the enriched row — see the doc above.
            location: 'All',
            minPrice: priceRange.start,
            maxPrice: priceRange.end,
            limit: kDiscoveryProductLimit,
          );

  return _FacetRows(
    items: enrichDiscoveryProducts(
      products: products,
      storesById: storesById,
      location: location,
    ),
    truncated: products.length >= kDiscoveryProductLimit,
  );
});

/// Those rows bucketed by category, with standing applied.
///
/// Derived rather than fetched, so ticking a standing box re-counts rows the
/// screen already has instead of going back to the database for them.
final searchCategoryFacetsProvider =
    Provider.autoDispose<AsyncValue<SearchCategoryFacets>>((ref) {
  final rows = ref.watch(_searchFacetRowsProvider);
  final standing = ref.watch(searchStandingProvider);
  final ranks = ref.watch(storeRankIndexProvider).value ??
      const <String, StoreRankChipData>{};

  return rows.whenData((rows) {
    final counts = <String, int>{};
    for (final data in rows.items) {
      if (!standingAdmits(ranks[_storeIdOf(data)]?.rank, standing)) continue;
      final category = data['category']?.toString().trim() ?? '';
      if (category.isEmpty) continue;
      counts[category] = (counts[category] ?? 0) + 1;
    }

    final categories = counts.entries
        .map((e) => SearchCategoryFacet(category: e.key, count: e.value))
        .toList()
      ..sort((a, b) {
        final byCount = b.count.compareTo(a.count);
        return byCount != 0 ? byCount : a.category.compareTo(b.category);
      });

    return SearchCategoryFacets(
      categories: categories,
      truncated: rows.truncated,
    );
  });
});

/// The best-ranked store among the matches — the strip's whole reason to
/// exist, and null whenever no matching store is ranked.
final promotedSearchStoreProvider =
    Provider.autoDispose<SearchStoreResult?>((ref) {
  final results = ref.watch(searchStoreResultsProvider).valueOrNull;
  if (results == null || results.isEmpty) return null;
  final best = results.first;
  return best.rank == null ? null : best;
});
