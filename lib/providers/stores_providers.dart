import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/supabase/database/repositories/store_repository.dart';
import '../services/supabase/supabase_client.dart';
import '../Models/store.dart';

// Provider for StoreRepository
final storeRepositoryProvider = Provider((ref) => StoreRepository());

/// Simple holder for query arguments used by the stores query provider.
class StoresQuery {
  final String? category;
  final String search;
  final double minRating;
  const StoresQuery({this.category, this.search = '', this.minRating = 0.0});
}

/// Fetches store documents with optional filters for category,
/// rating and search.
final storesQueryProvider =
    FutureProvider.family<List<StoreModel>, StoresQuery>((ref, q) async {
  final storeRepo = ref.watch(storeRepositoryProvider);
  
  if (q.search.isNotEmpty) {
    return await storeRepo.searchStores(q.search);
  }
  
  if (q.category != null && q.category!.isNotEmpty && q.category != 'All') {
    return await storeRepo.getStoresByCategory(q.category!);
  }
  
  return await storeRepo.getAllStores();
});

