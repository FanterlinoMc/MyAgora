import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// Stream provider: top_ranks for a given category
final getTopRanksByCategoryProvider =
    StreamProvider.family<QuerySnapshot<Map<String, dynamic>>, String?>(
        (ref, category) {
  final collection = FirebaseFirestore.instance.collection('top_ranks');
  if (category == null || category.isEmpty || category == 'All') {
    return collection.orderBy('rank').limit(10).snapshots();
  }
  return collection
      .where('category', isEqualTo: category)
      .orderBy('rank')
      .limit(10)
      .snapshots();
});

/// Future provider for the browsing list of stores.
/// This separates the general browsing logic from the live top ranks stream.
final browsingStoresProvider =
    FutureProvider.family<List<Map<String, dynamic>>, String?>(
        (ref, category) async {
  final firestore = FirebaseFirestore.instance;
  // Use capitalized 'Stores' to match the actual Firestore collection name
  var query = firestore.collection('Stores') as Query<Map<String, dynamic>>;

  if (category != null && category.isNotEmpty && category != 'All') {
    // The StoreModel uses 'categories' as the field name.
    query = query.where('categories', isEqualTo: category);
  }

  // Fetch verified or active stores first, then others
  final snapshot = await query.limit(50).get();

  return snapshot.docs.map((doc) {
    return {
      ...doc.data(),
      'id': doc.id,
    };
  }).toList();
});
