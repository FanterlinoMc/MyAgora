import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../providers/repository_providers.dart';
import '../../../Models/product.dart';
import '../../../Models/store.dart';
import 'category_theme.dart';

enum DiscoverSortOption {
  popularity,
  rating,
  newest,
  nearest,
}

enum DiscoverServiceFilter {
  all,
  delivery,
  inStore,
}

String _normalizeFilterValue(String? value) {
  return (value ?? '')
      .trim()
      .toLowerCase()
      .replaceAll('_', ' ')
      .replaceAll('-', ' ');
}

/// The Ranked board's category, as the pills wrote it. Null means every
/// category.
///
/// Written only by the board's own pills (`category_pills.dart` on the phone,
/// `_DesktopCategoryPills` in `ranked_desktop_page.dart`). It used to be the
/// café menu's `selectedCategoryProvider` (`systems/providers.dart`), which the
/// business form, the category dropdown and the QR menu also write, so filling
/// in a store's categories or opening a menu changed the board. Read it
/// through [selectedDiscoverCategoryProvider], never raw.
final rankedCategoryProvider = StateProvider<String?>((ref) => null);

final selectedDiscoverCategoryProvider = Provider<String>((ref) {
  final selected = ref.watch(rankedCategoryProvider);
  return normalizeDiscoverCategory(selected);
});

final discoverSortOptionProvider =
    StateProvider<DiscoverSortOption>((ref) => DiscoverSortOption.popularity);

final discoverServiceFilterProvider =
    StateProvider<DiscoverServiceFilter>((ref) => DiscoverServiceFilter.all);

final getTopRanksByCategoryProvider =
    StreamProvider.family<List<Map<String, dynamic>>, String?>((ref, category) {
  final normalizedCategory = normalizeDiscoverCategory(category);
  final stream =
      Supabase.instance.client.from('top_ranks').stream(primaryKey: ['id']);

  return stream.map((data) {
    final source = data
        .map((entry) => Map<String, dynamic>.from(entry))
        .toList(growable: false);

    if (normalizedCategory == 'All') {
      source.sort((a, b) => (a['rank'] ?? 0).compareTo(b['rank'] ?? 0));
      return source.take(10).toList(growable: false);
    }

    final filtered = source.where((item) {
      return normalizeDiscoverCategory(item['category']?.toString()) ==
          normalizedCategory;
    }).toList();

    filtered.sort((a, b) => (a['rank'] ?? 0).compareTo(b['rank'] ?? 0));
    return filtered.take(10).toList(growable: false);
  });
});

/// A store row as the "Every store" grid and Near me read it.
///
/// `StoreModel.toMap` is the *write* map (the repository inserts and updates
/// with it), so it carries no `created_at` and stamps `updated_at` with now.
/// Without `created_at` the grid's "Newest" sort saw every store as equally
/// old and fell through to its rating tie-break: Newest and Rating rendered
/// the same list. The model does parse the column, so it is put back here,
/// on the read side, rather than into the write map.
Map<String, dynamic> _browsingRow(StoreModel store) => <String, dynamic>{
      ...store.toMap(),
      'created_at': store.createdAt?.toIso8601String(),
    };

/// The key a category is compared on: aliases folded the way the ranking
/// board folds them (`normalizeDiscoverCategory`), then case, `_` and `-`.
///
/// The board already merged aliases, so under "Local & Flavor" it listed a
/// store saved as "Restaurants" while this grid, comparing without aliases,
/// left the same store out.
String _categoryKey(String? value) =>
    _normalizeFilterValue(normalizeDiscoverCategory(value));

final browsingStoresProvider =
    FutureProvider.family<List<Map<String, dynamic>>, String?>(
        (ref, category) async {
  final normalizedCategory = normalizeDiscoverCategory(category);
  final storeRepo = ref.read(storeRepositoryProvider);
  final stores = await storeRepo.searchStores('');

  if (normalizedCategory != 'All') {
    final requestedCategory = _categoryKey(normalizedCategory);
    return stores
        .where((store) {
          final categories = (store.categories)
              .split(',')
              .where((value) => value.trim().isNotEmpty)
              .map(_categoryKey);
          return categories.contains(requestedCategory);
        })
        .map(_browsingRow)
        .toList(growable: false);
  }

  return stores.map(_browsingRow).toList(growable: false);
});

// ── Discover home: what is new and what is happening ──────────────────────
//
// Each provider below feeds one Discover section. Every one is autoDispose
// (Discover is a kept tab, so it stays watched while the tab lives) and every
// failure is an AsyncError the section turns into "draw nothing". Queries
// that no repository offers are kept small and live here, in discovery's
// file, rather than forking storefront's repositories.

/// How many stores "New on Agora" shows.
const int kDiscoverNewStoresMax = 8;

/// The newest active stores by `stores.created_at`
/// (`StoreRepository.getNewStores`, which filters `is_active`).
final discoverNewStoresProvider =
    FutureProvider.autoDispose<List<StoreModel>>((ref) async {
  final stores = await ref
      .read(storeRepositoryProvider)
      .getNewStores(limit: kDiscoverNewStoresMax);
  return stores
      .where((s) => s.isActive && s.id.trim().isNotEmpty)
      .where((s) => s.createdAt != null)
      .toList(growable: false);
});

/// A review with text, joined to its store.
class DiscoverReview {
  final String id;
  final int rating;
  final String comment;
  final DateTime createdAt;

  /// The reviewer's first name, or '' when none is known.
  final String firstName;
  final StoreModel store;

  const DiscoverReview({
    required this.id,
    required this.rating,
    required this.comment,
    required this.createdAt,
    required this.firstName,
    required this.store,
  });
}

/// How many reviews "Just reviewed" shows.
const int kDiscoverReviewsMax = 6;

String _firstWord(String? value) {
  final text = (value ?? '').trim();
  if (text.isEmpty) return '';
  return text.split(RegExp(r'\s+')).first;
}

/// The latest store reviews that carry text.
///
/// `reviews` is readable by anyone (`reviews_select_all`, `USING (true)`).
/// Names: the review's own metadata first, then `public_profiles` (name
/// only). `users` is never read here: it is limited to the caller's own row.
/// When the view is missing (an unmigrated database) the review shows no
/// name rather than a guess. Reviews of inactive stores are dropped.
final discoverRecentReviewsProvider =
    FutureProvider.autoDispose<List<DiscoverReview>>((ref) async {
  final storeRepo = ref.read(storeRepositoryProvider);
  final client = Supabase.instance.client;
  final rows = await client
      .from('reviews')
      .select('id, store_id, user_id, rating, comment, created_at, metadata')
      .not('store_id', 'is', null)
      .neq('comment', '')
      .order('created_at', ascending: false)
      .limit(24);

  final reviews = <Map<String, dynamic>>[
    for (final row in rows)
      if ((row['comment']?.toString().trim() ?? '').isNotEmpty &&
          (row['store_id']?.toString().trim() ?? '').isNotEmpty &&
          DateTime.tryParse(row['created_at']?.toString() ?? '') != null)
        Map<String, dynamic>.from(row),
  ];
  if (reviews.isEmpty) return const <DiscoverReview>[];

  final stores = await storeRepo.getStoresByIds(
    reviews.map((r) => r['store_id'].toString()).toSet().toList(),
  );
  final storeById = <String, StoreModel>{
    for (final s in stores)
      if (s.isActive) s.id: s,
  };

  String metadataName(Map<String, dynamic> row) {
    final meta = row['metadata'];
    if (meta is! Map) return '';
    return _firstWord(
      (meta['display_name'] ?? meta['displayName'] ?? meta['name'])
          ?.toString(),
    );
  }

  final kept = reviews
      .where((r) => storeById.containsKey(r['store_id'].toString()))
      .take(kDiscoverReviewsMax)
      .toList(growable: false);

  final needNames = kept
      .where((r) => metadataName(r).isEmpty)
      .map((r) => r['user_id']?.toString() ?? '')
      .where((id) => id.isNotEmpty)
      .toSet()
      .toList();
  final profileNames = <String, String>{};
  if (needNames.isNotEmpty) {
    try {
      final profiles = await client
          .from('public_profiles')
          .select('id,name')
          .inFilter('id', needNames);
      for (final p in profiles) {
        final id = p['id']?.toString() ?? '';
        final name = _firstWord(p['name']?.toString());
        if (id.isNotEmpty && name.isNotEmpty) profileNames[id] = name;
      }
    } catch (_) {
      // No view on this database: the reviews show without names.
    }
  }

  return <DiscoverReview>[
    for (final r in kept)
      DiscoverReview(
        id: r['id']?.toString() ?? '',
        rating: ((r['rating'] as num?)?.toInt() ?? 0).clamp(0, 5),
        comment: r['comment'].toString().trim().replaceAll(RegExp(r'\s+'), ' '),
        createdAt: DateTime.parse(r['created_at'].toString()),
        firstName: metadataName(r).isNotEmpty
            ? metadataName(r)
            : (profileNames[r['user_id']?.toString() ?? ''] ?? ''),
        store: storeById[r['store_id'].toString()]!,
      ),
  ];
});

/// A new product with a photo, joined to its (active) store.
class DiscoverProduct {
  final ProductModel product;
  final StoreModel store;

  const DiscoverProduct({required this.product, required this.store});
}

/// How many products "Fresh in stores" shows.
const int kDiscoverProductsMax = 8;

/// The newest active products that have a photo, from active stores.
///
/// Read through storefront's `ProductRepository.getDiscoveryProducts`
/// (newest first), which lists active DELIVERY products only, the same pool
/// Search shows. In-store products are therefore not in this strip.
final discoverFreshProductsProvider =
    FutureProvider.autoDispose<List<DiscoverProduct>>((ref) async {
  final products = await ref
      .read(productRepositoryProvider)
      .getDiscoveryProducts(sort: 'newest', limit: 40);
  final withPhoto = products
      .where((p) => p.isActive && (p.photoUrl ?? '').trim().isNotEmpty)
      .where((p) => p.storeId.trim().isNotEmpty && p.id.trim().isNotEmpty)
      .toList(growable: false);
  if (withPhoto.isEmpty) return const <DiscoverProduct>[];

  final stores = await ref
      .read(storeRepositoryProvider)
      .getStoresByIds(withPhoto.map((p) => p.storeId).toSet().toList());
  final storeById = <String, StoreModel>{
    for (final s in stores)
      if (s.isActive) s.id: s,
  };
  return <DiscoverProduct>[
    for (final p in withPhoto)
      if (storeById[p.storeId] != null)
        DiscoverProduct(product: p, store: storeById[p.storeId]!),
  ].take(kDiscoverProductsMax).toList(growable: false);
});

/// A random active store for "Surprise me": one open now by its structured
/// hours when any is, else one whose hours are not known, and one known to
/// be closed only when nothing else exists. Null when there is no store.
///
/// The pool is up to 300 active stores (`getNewStores`, the repository's one
/// `is_active` read); a store without hours is never treated as open.
Future<StoreModel?> pickSurpriseStore(
  WidgetRef ref, {
  String? excludeStoreId,
}) async {
  final stores = await ref.read(storeRepositoryProvider).getNewStores(
        limit: 300,
      );
  final pool = stores
      .where((s) => s.isActive && s.id.trim().isNotEmpty)
      .where((s) => s.id != excludeStoreId)
      .toList(growable: false);
  if (pool.isEmpty) return null;
  final now = DateTime.now();
  final open = pool
      .where((s) => s.openingHours?.statusAt(now)?.isOpen == true)
      .toList(growable: false);
  // A store known to be closed is picked only when nothing else exists.
  final unknown = pool
      .where((s) => s.openingHours?.statusAt(now) == null)
      .toList(growable: false);
  final from = open.isNotEmpty
      ? open
      : (unknown.isNotEmpty ? unknown : pool);
  return from[math.Random().nextInt(from.length)];
}

// ── Compare ────────────────────────────────────────────────────────────────

/// The compared stores, in the order of [idsKey] (ids joined by ','),
/// active ones only, at most `kCompareMax`. Ids that are not stores are
/// dropped (`getStoresByIds` skips non-UUIDs).
final compareStoresProvider = FutureProvider.autoDispose
    .family<List<StoreModel>, String>((ref, idsKey) async {
  final ids = idsKey
      .split(',')
      .map((id) => id.trim())
      .where((id) => id.isNotEmpty)
      .toSet()
      .take(3)
      .toList(growable: false);
  if (ids.isEmpty) return const <StoreModel>[];
  final stores = await ref.read(storeRepositoryProvider).getStoresByIds(ids);
  final byId = <String, StoreModel>{for (final s in stores) s.id: s};
  return <StoreModel>[
    for (final id in ids)
      if (byId[id] != null && byId[id]!.isActive) byId[id]!,
  ];
});

/// A store's listed products: how many are active, and their price range.
class CompareProductStats {
  /// Active products counted, up to [kCompareProductRows].
  final int count;

  /// True when the count hit [kCompareProductRows] (shown as "N+").
  final bool atLeast;

  /// Lowest and highest price above zero, or null when none is priced.
  final double? minPrice;
  final double? maxPrice;

  const CompareProductStats({
    required this.count,
    required this.atLeast,
    required this.minPrice,
    required this.maxPrice,
  });
}

/// The most product rows read per store.
const int kCompareProductRows = 1000;

/// Active products of one store: only the price column, no other data.
final compareStoreProductsProvider = FutureProvider.autoDispose
    .family<CompareProductStats, String>((ref, storeId) async {
  final rows = await Supabase.instance.client
      .from('products')
      .select('price')
      .eq('store_id', storeId)
      .eq('is_active', true)
      .limit(kCompareProductRows);
  double? low;
  double? high;
  for (final row in rows) {
    final raw = row['price'];
    final price =
        raw is num ? raw.toDouble() : double.tryParse(raw?.toString() ?? '');
    if (price == null || price <= 0) continue;
    if (low == null || price < low) low = price;
    if (high == null || price > high) high = price;
  }
  return CompareProductStats(
    count: rows.length,
    atLeast: rows.length >= kCompareProductRows,
    minPrice: low,
    maxPrice: high,
  );
});

/// Active stores whose name or description matches [query], folded for
/// Arabic server-side (`StoreRepository.searchStores`, `search_pattern.dart`).
final compareStoreSearchProvider = FutureProvider.autoDispose
    .family<List<StoreModel>, String>((ref, query) async {
  final q = query.trim();
  if (q.isEmpty) return const <StoreModel>[];
  final stores =
      await ref.read(storeRepositoryProvider).searchStores(q, limit: 12);
  return stores
      .where((s) => s.isActive && s.id.trim().isNotEmpty)
      .take(8)
      .toList(growable: false);
});
