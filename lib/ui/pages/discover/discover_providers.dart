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
