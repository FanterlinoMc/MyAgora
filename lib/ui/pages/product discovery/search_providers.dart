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

/// The stores half of the results.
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
final searchStoreResultsProvider =
    Provider.autoDispose<AsyncValue<List<SearchStoreResult>>>((ref) {
  final storesAsync = ref.watch(getStores);
  final productsAsync = ref.watch(discoveryProductsStreamProvider);
  final ranks = ref.watch(storeRankIndexProvider).value ??
      const <String, StoreRankChipData>{};

  final query = _fold(ref.watch(discoverySearchQueryProvider));
  final category = ref.watch(discoveryCategoryProvider);
  final location = ref.watch(discoveryLocationProvider);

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
  final products = productsAsync.valueOrNull?.items;
  if (stores == null || products == null) {
    return const AsyncValue<List<SearchStoreResult>>.loading();
  }

  final productCounts = <String, int>{};
  for (final product in products) {
    final id = _storeIdOf(product);
    if (id.isEmpty) continue;
    productCounts[id] = (productCounts[id] ?? 0) + 1;
  }

  final results = <SearchStoreResult>[];
  for (final store in stores) {
    if (store.id.isEmpty) continue;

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

  return AsyncValue<List<SearchStoreResult>>.data(results);
});

/// The products half, in the order the sort control asks for.
///
/// Only `bestRanked` reorders anything here: the other three are applied by
/// the database, and re-sorting them in Dart would be a second, divergent
/// implementation of the same ordering.
final searchProductResultsProvider =
    Provider.autoDispose<AsyncValue<List<Map<String, dynamic>>>>((ref) {
  final page = ref.watch(discoveryProductsStreamProvider);
  final productsAsync = page.whenData((page) => page.items);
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

/// The best-ranked store among the matches — the strip's whole reason to
/// exist, and null whenever no matching store is ranked.
final promotedSearchStoreProvider =
    Provider.autoDispose<SearchStoreResult?>((ref) {
  final results = ref.watch(searchStoreResultsProvider).valueOrNull;
  if (results == null || results.isEmpty) return null;
  final best = results.first;
  return best.rank == null ? null : best;
});
