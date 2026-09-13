import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../providers/repository_providers.dart';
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

final browsingStoresProvider =
    FutureProvider.family<List<Map<String, dynamic>>, String?>(
        (ref, category) async {
  final normalizedCategory = normalizeDiscoverCategory(category);
  final storeRepo = ref.read(storeRepositoryProvider);
  final stores = await storeRepo.searchStores('');

  if (normalizedCategory != 'All') {
    final requestedCategory = _normalizeFilterValue(normalizedCategory);
    return stores
        .where((store) {
          final categories = (store.categories)
              .split(',')
              .map(_normalizeFilterValue)
              .where((value) => value.isNotEmpty);
          return categories.contains(requestedCategory);
        })
        .map((store) => store.toMap())
        .toList(growable: false);
  }

  return stores.map((store) => store.toMap()).toList(growable: false);
});
