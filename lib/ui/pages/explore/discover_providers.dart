import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../providers/repository_providers.dart';

String _normalizeFilterValue(String? value) {
  return (value ?? '')
      .trim()
      .toLowerCase()
      .replaceAll('_', ' ')
      .replaceAll('-', ' ');
}

// Stream provider: top_ranks for a given category using Supabase
final getTopRanksByCategoryProvider =
    StreamProvider.family<List<Map<String, dynamic>>, String?>((ref, category) {
  var stream = Supabase.instance.client.from('top_ranks').stream(primaryKey: [
    'id'
  ]); // Supabase stream doesn't support .where natively for complex filters in .stream()

  // We filter in memory for consistency with how discovery works
  return stream.map((data) {
    if (category == null || category.isEmpty || category == 'All') {
      data.sort((a, b) => (a['rank'] ?? 0).compareTo(b['rank'] ?? 0));
      return data.take(10).toList();
    }
    final filtered = data
        .where((m) => m['category'] == category)
        .toList();
    filtered.sort((a, b) => (a['rank'] ?? 0).compareTo(b['rank'] ?? 0));
    return filtered.take(10).toList();
  });
});

/// Future provider for the browsing list of stores using Supabase.
final browsingStoresProvider =
    FutureProvider.family<List<Map<String, dynamic>>, String?>(
        (ref, category) async {
  try {
    final storeRepo = ref.read(storeRepositoryProvider);
    final stores = await storeRepo.searchStores('');

    if (category != null && category.isNotEmpty && category != 'All') {
      final requestedCategory = _normalizeFilterValue(category);
      final filtered = stores
          .where((s) {
            final categories = s.categories
                .split(',')
                .map(_normalizeFilterValue)
                .where((value) => value.isNotEmpty);
            return categories.contains(requestedCategory);
          })
          .map((e) => e.toMap())
          .toList();
      return filtered;
    }

    return stores.map((e) => e.toMap()).toList();
  } catch (e) {
    return [];
  }
});
