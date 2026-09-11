import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../Models/store.dart';
import '../../explore/category_theme.dart';
import '../near_me_data.dart';

/// Derivations behind screen 4e (Near me — desktop). Nothing here invents a
/// number: every count is a length of a real list, and every ordering is one
/// the data can actually support.

/// The two orderings the rail can honestly offer.
///
/// "Best ranked" is the order `nearMeStoresProvider` already produces (ranked
/// stores by rank, then the unranked tail). "Nearest" needs the shopper's
/// position, so the rail only offers it when there is a location signal —
/// a sort that cannot do what it says is not offered at all.
enum NearMeDesktopSort { bestRanked, nearest }

/// Desktop-only, deliberately. `NearMeState` is shared with the mobile sheet,
/// which lists by rank and has no sort control; putting this there would give
/// the mobile path state it can never show.
final nearMeDesktopSortProvider =
    StateProvider<NearMeDesktopSort>((ref) => NearMeDesktopSort.bestRanked);

/// [stores] in the requested order.
///
/// Nearest: stores with a distance first, closest first; stores without one
/// (no coordinates) keep their rank order after them — the same tail rule
/// `_sorted` in `near_me_data.dart` uses, so a missing distance never sorts
/// to the front. `List.sort` is not stable, so the incoming index is the
/// tiebreak and equal distances keep their rank order.
List<NearMeStore> sortNearMeDesktop(
  List<NearMeStore> stores,
  NearMeDesktopSort sort, {
  required bool hasLocationSignal,
}) {
  if (sort != NearMeDesktopSort.nearest || !hasLocationSignal) return stores;

  final indexed = <(int, NearMeStore)>[
    for (var i = 0; i < stores.length; i++) (i, stores[i]),
  ];
  indexed.sort((a, b) {
    final left = a.$2.distanceKm;
    final right = b.$2.distanceKm;
    if (left != null && right != null) {
      final cmp = left.compareTo(right);
      if (cmp != 0) return cmp;
    } else if (left != null) {
      return -1;
    } else if (right != null) {
      return 1;
    }
    return a.$1.compareTo(b.$1);
  });
  return <NearMeStore>[for (final entry in indexed) entry.$2];
}

/// The same normaliser `browsingStoresProvider` applies to both sides of its
/// category match (`discover_providers.dart`, private there). Restated rather
/// than imported because it is private to another screen's file; if one of
/// the two changes, chip counts and the list stop agreeing.
String _normalizeFilterValue(String? value) {
  return (value ?? '')
      .trim()
      .toLowerCase()
      .replaceAll('_', ' ')
      .replaceAll('-', ' ');
}

/// The same fields `filterNearMeStores` matches, on the raw store row.
bool _matchesSearch(StoreModel store, String needle) {
  if (needle.isEmpty) return true;
  return store.businessName.toLowerCase().contains(needle) ||
      store.categories.toLowerCase().contains(needle) ||
      store.city.toLowerCase().contains(needle) ||
      store.address.toLowerCase().contains(needle);
}

/// How many stores each category chip would list, keyed by category key.
///
/// Computed from `browsingStoresProvider('All')` with exactly the predicate
/// `browsingStoresProvider(category)` uses, then narrowed by the rail's search
/// box — so "Coffee Shops 6" is the length of the list that tapping the chip
/// produces, not an estimate. The list for a category is that browsing set
/// merged with the category's `top_ranks` rows; `top_ranks.category` is
/// written from the store's own `categories` column
/// (`supabase_top_ranks_writer.dart`), so the ranked rows are a subset of
/// the browsing rows whenever `top_ranks` is current. The one way they can
/// part is a stale `top_ranks` row for a category the store has since
/// dropped; the *selected* chip therefore shows the rendered list's own
/// length (see the rail), which is exact by construction.
///
/// Returns null while the store table is still loading or failed, so the
/// chips render without a number rather than with a false "0".
Map<String, int>? nearMeCategoryCounts(
  List<Map<String, dynamic>>? allStoreRows,
  String searchQuery,
) {
  if (allStoreRows == null) return null;

  final needle = searchQuery.trim().toLowerCase();
  final stores = <StoreModel>[];
  final seen = <String>{};
  for (final row in allStoreRows) {
    final store = StoreModel.fromMap(row);
    // `nearMeStoresProvider` drops id-less rows and de-duplicates by id.
    if (store.id.isEmpty || !seen.add(store.id)) continue;
    if (_matchesSearch(store, needle)) stores.add(store);
  }

  final counts = <String, int>{};
  for (final key in discoverCategoryOrder) {
    final normalizedKey = normalizeDiscoverCategory(key);
    if (normalizedKey == 'All') {
      counts[key] = stores.length;
      continue;
    }
    final requested = _normalizeFilterValue(normalizedKey);
    var count = 0;
    for (final store in stores) {
      final matches = store.categories
          .split(',')
          .map(_normalizeFilterValue)
          .where((value) => value.isNotEmpty)
          .contains(requested);
      if (matches) count++;
    }
    counts[key] = count;
  }
  return counts;
}

/// A Google Maps directions link to the store's own recorded coordinates, or
/// null when it has none. No origin is sent: Google resolves "from here" on
/// the shopper's side, so this screen never has to claim to know where they
/// are.
Uri? nearMeDirectionsUri(NearMeStore store) {
  if (!store.hasPosition) return null;
  return Uri.https('www.google.com', '/maps/dir/', <String, String>{
    'api': '1',
    'destination': '${store.latitude},${store.longitude}',
  });
}
