import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../providers/repository_providers.dart';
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

final discoverOpenNowFilterProvider = StateProvider<bool>((ref) => false);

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
