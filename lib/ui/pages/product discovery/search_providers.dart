// Search — spec 9a ("Each screen doing its own job").
//
// Search shows the goods. The ranking lives on the Ranked board, not here:
// nothing in this file reads `top_ranks`, orders by standing, or promotes a
// store. The earlier 1c/3b providers did all three (a "Best ranked" order, a
// store-standing filter and a promoted strip); 9a removes them.
//
// One query, two result sets that are never mixed — products and stores — and
// one number for each: the length of the list on screen.

import 'package:flutter/material.dart' show RangeValues;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../Models/store.dart';
import '../../../helpers/change_notifiiers.dart';
import '../../../helpers/search_text.dart';
import '../../../helpers/streams_providers.dart';
import '../../../providers/delivery_fee.dart' show calculateDistanceKm;
import '../../../providers/repository_providers.dart';

/// Which half of the results is on screen.
enum SearchSegment { products, stores }

/// How the products are ordered — spec 9a's sheet: "Cheapest first · Most
/// expensive · Newest · Closest (only when a location signal exists)".
enum SearchOrder { cheapest, mostExpensive, newest, closest }

/// The `sort` token [SearchOrder] sends to `getDiscoveryProducts`.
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

/// Writes an order to both places it lives: the chip's state, and the token
/// the repository query sorts by.
///
/// The token matters for the 200-row ceiling — "cheapest first" should be the
/// cheapest 200 matches, not the newest 200 sorted by price — but the grid's
/// correctness does not depend on it: [searchProductResultsProvider] applies
/// the order itself, so the chip and the grid agree even while the re-query is
/// still in flight.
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

/// True when any filter is applied — drives the filter button's dot, the
/// rail's "Clear all", and the "no results because of filters" state.
///
/// On the Stores half the price is not counted: its control is hidden there,
/// and a dot or a "Clear filters" for a filter the shopper cannot see would
/// point at nothing.
final searchFiltersSetProvider = Provider.autoDispose<bool>((ref) {
  final priceApplies =
      searchPriceFilterApplies(ref.watch(searchSegmentProvider));
  return (priceApplies &&
          ref.watch(discoveryPriceRangeProvider) != kSearchPriceFullRange) ||
      ref.watch(discoveryCategoryProvider) != 'All' ||
      ref.watch(discoveryLocationProvider) != 'All';
});

/// Resets every filter the current half shows. The order is deliberately
/// untouched: how results are sorted is not a claim about which results there
/// are. On the Stores half the hidden price is left as it is, so "Clear all"
/// never changes a filter the shopper cannot see.
void clearSearchFilters(WidgetRef ref) {
  if (searchPriceFilterApplies(ref.read(searchSegmentProvider))) {
    ref.read(discoveryPriceRangeProvider.notifier).state =
        kSearchPriceFullRange;
  }
  ref.read(discoveryCategoryProvider.notifier).state = 'All';
  ref.read(discoveryLocationProvider.notifier).state = 'All';
}

// ── Stores ──────────────────────────────────────────────────────────────────

/// A store in the results.
class SearchStoreResult {
  final StoreModel store;

  /// How many of the products currently in the grid come from this store.
  /// Zero is legitimate: a store can match by name while none of its products
  /// match the same words.
  final int matchingProducts;

  const SearchStoreResult({
    required this.store,
    required this.matchingProducts,
  });
}

// Lower-casing alone missed Arabic spelling variants: a store saved as
// "اورجينال" was invisible to "أورجينال". Both sides of every comparison go
// through this, so folding one side and not the other cannot happen.
String _fold(String value) => foldForSearch(value.trim());

String _storeIdOf(Map<String, dynamic> data) =>
    data['storeId']?.toString() ?? data['store_id']?.toString() ?? '';

/// The union that defines "a store in these results".
///
/// A store is in the results when it matches the words typed — by business
/// name, description, category or city — **or** when it is the source of one
/// of the products in the other half.
///
/// Sourced from [getStores], which streams the table uncapped, rather than
/// `storeRepository.searchStores`, which ends in `.limit(50)`. Matching is done
/// here, in Dart, over every store; it does not scale past a few hundred rows.
List<SearchStoreResult> _storeMatches({
  required List<StoreModel> stores,
  required List<Map<String, dynamic>> products,
  required String query,
  required String category,
  required String location,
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

    // Selling one of the listed products is unconditional entry. The gates
    // below only decide whether a store that matched on its *own* words
    // belongs here: the chip list is built from `products.category`, while a
    // store carries a separate free-text `stores.categories`, and gating first
    // would drop a store whose products are in the chosen category.
    final sellsMatch = productCounts.containsKey(store.id);

    if (!sellsMatch) {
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

    results.add(SearchStoreResult(
      store: store,
      matchingProducts: productCounts[store.id] ?? 0,
    ));
  }

  // Alphabetical, and nothing else. Ordering by rank, rating or standing
  // would make the list an unlabelled ranking — the claim 9a takes off this
  // screen.
  results.sort((a, b) {
    final byName =
        _fold(a.store.businessName).compareTo(_fold(b.store.businessName));
    return byName != 0 ? byName : a.store.id.compareTo(b.store.id);
  });

  return results;
}

/// The products the query returned, before ordering.
final _searchProductRowsProvider =
    Provider.autoDispose<AsyncValue<List<Map<String, dynamic>>>>((ref) {
  return ref
      .watch(discoveryProductsStreamProvider)
      .whenData((page) => page.items);
});

/// The stores half of the results.
final searchStoreResultsProvider =
    Provider.autoDispose<AsyncValue<List<SearchStoreResult>>>((ref) {
  final storesAsync = ref.watch(getStores);
  final productsAsync = ref.watch(_searchProductRowsProvider);

  if (storesAsync.hasError) {
    return AsyncValue<List<SearchStoreResult>>.error(
      storesAsync.error!,
      storesAsync.stackTrace ?? StackTrace.current,
    );
  }

  // The stores half is a union with the products half (a store is in the
  // results when it sells a listed product), so it cannot be computed without
  // them. `discoveryProductsStreamProvider` used to turn a failed fetch into
  // an empty page; now that it reports the error, a failed products fetch has
  // no value, and without this branch the stores half would wait for one
  // forever. Checked before `valueOrNull` too: after a failed re-query the
  // previous rows are still there, and a union built from them would be stale
  // without saying so.
  if (productsAsync.hasError) {
    return AsyncValue<List<SearchStoreResult>>.error(
      productsAsync.error!,
      productsAsync.stackTrace ?? StackTrace.current,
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
    query: _fold(ref.watch(discoverySearchQueryProvider)),
    category: ref.watch(discoveryCategoryProvider),
    location: ref.watch(discoveryLocationProvider),
  ));
});

// ── Products ────────────────────────────────────────────────────────────────

double _priceOf(Map<String, dynamic> data) {
  final raw = data['price'];
  if (raw is num) return raw.toDouble();
  return double.tryParse(raw?.toString() ?? '') ?? 0;
}

/// The products half, in the order the chip names.
///
/// Every order is applied here, not only Closest. The repository also sorts
/// (see [setSearchOrder]), but a re-query keeps showing its previous rows while
/// it runs, and the chip must never name an order the grid on screen is not
/// in. Sorting indices with the row's position as the tie-break keeps the sort
/// stable, so equal prices stay in the order the database returned them.
final searchProductResultsProvider =
    Provider.autoDispose<AsyncValue<List<Map<String, dynamic>>>>((ref) {
  final productsAsync = ref.watch(_searchProductRowsProvider);
  final order = ref.watch(effectiveSearchOrderProvider);

  // Stores and the shopper's position only matter for Closest, so they are
  // watched only then: any other order does not re-sort every time the
  // location notifier ticks (it notifies on loading flags, not just moves).
  final closest = order == SearchOrder.closest;
  final stores = closest
      ? ref.watch(getStores).valueOrNull ?? const <StoreModel>[]
      : const <StoreModel>[];
  final delivery = closest ? ref.watch(deliveryFeeNotifierProvider) : null;
  final customerLat = delivery?.customerLat ?? 0;
  final customerLng = delivery?.customerLng ?? 0;

  return productsAsync.whenData((products) {
    int Function(int a, int b) compare;

    switch (order) {
      case SearchOrder.cheapest:
        compare = (a, b) => _priceOf(products[a]).compareTo(_priceOf(products[b]));
        break;
      case SearchOrder.mostExpensive:
        compare = (a, b) => _priceOf(products[b]).compareTo(_priceOf(products[a]));
        break;
      case SearchOrder.newest:
        // ISO-8601 strings from `ProductModel.toMap`, one format for every
        // row, so they order lexically.
        String createdOf(int i) => products[i]['created_at']?.toString() ?? '';
        compare = (a, b) => createdOf(b).compareTo(createdOf(a));
        break;
      case SearchOrder.closest:
        final storesById = <String, StoreModel>{
          for (final store in stores)
            if (store.id.isNotEmpty) store.id: store,
        };
        // Straight-line distance from the shopper to the store selling the
        // product. A store that never recorded coordinates (0, 0) has no
        // distance: it sorts after every product that has one and is never
        // dropped from the results.
        final distances = <double?>[
          for (final data in products)
            () {
              final store = storesById[_storeIdOf(data)];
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
        compare = (a, b) {
          final da = distances[a];
          final db = distances[b];
          if (da == null && db == null) return 0;
          if (da == null) return 1;
          if (db == null) return -1;
          return da.compareTo(db);
        };
        break;
    }

    final indices = <int>[for (var i = 0; i < products.length; i++) i]
      ..sort((a, b) {
        final c = compare(a, b);
        return c != 0 ? c : a.compareTo(b);
      });

    return <Map<String, dynamic>>[for (final i in indices) products[i]];
  });
});

/// True when the products half is showing a page that stopped at
/// [kDiscoveryProductLimit] — so the count beside it must say so ("200+").
final searchProductsTruncatedProvider = Provider.autoDispose<bool>((ref) {
  return ref.watch(discoveryProductsStreamProvider).valueOrNull?.truncated ??
      false;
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
/// [truncated] means the facet query hit [kDiscoveryProductLimit], so every
/// count is a floor rather than a total and the rail shows none.
class SearchCategoryFacets {
  final List<SearchCategoryFacet> categories;
  final bool truncated;

  const SearchCategoryFacets({
    required this.categories,
    required this.truncated,
  });
}

/// The current search with the category filter lifted.
///
/// A facet count answers "how many results if I pick this", so it has to be
/// computed over the search *minus* the term it offers. It goes through
/// [enrichDiscoveryProducts], the same post-processing the grid's own query
/// gets. Sort is not watched: ordering cannot change a count.
final searchCategoryFacetsProvider =
    FutureProvider.autoDispose<SearchCategoryFacets>((ref) async {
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
            // Applied below, over the enriched row.
            location: 'All',
            minPrice: priceRange.start,
            // The same bound the grid sends. An untouched slider means any
            // price; sending its 5000 end here too would count only products
            // at or under 5000 beside a grid that shows every price.
            maxPrice: discoveryMaxPriceFor(priceRange),
            limit: kDiscoveryProductLimit,
          );

  final rows = enrichDiscoveryProducts(
    products: products,
    storesById: storesById,
    location: location,
  );

  final counts = <String, int>{};
  for (final data in rows) {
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
    truncated: products.length >= kDiscoveryProductLimit,
  );
});
