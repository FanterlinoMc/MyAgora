import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Simple holder for query arguments used by the stores query provider.
class StoresQuery {
  final String? category;
  final String search;
  final double minRating;
  const StoresQuery({this.category, this.search = '', this.minRating = 0.0});
}

/// Streams store documents with optional server-side filters for category,
/// rating and (best-effort) prefix search on `businessNameLower`.
final storesQueryProvider =
    StreamProvider.family<List<Map<String, dynamic>>, StoresQuery>((ref, q) {
  Query<Map<String, dynamic>> query = FirebaseFirestore.instance
      .collection('stores')
      .withConverter<Map<String, dynamic>>(
        fromFirestore: (snap, _) =>
            Map<String, dynamic>.from(snap.data() ?? {}),
        toFirestore: (m, _) => m,
      );

  if (q.category != null && q.category!.isNotEmpty && q.category != 'All') {
    query = query.where('storeCategory', isEqualTo: q.category);
  }

  if (q.minRating > 0.0) {
    // Use averageRating (or rating) as the canonical numeric field in Firestore.
    query = query.where('averageRating', isGreaterThanOrEqualTo: q.minRating);
  }

  if (q.search.isNotEmpty) {
    // Best-effort server-side prefix search. Requires a `businessNameLower`
    // field indexed in Firestore. If that field doesn't exist, Firestore will
    // return zero results — the consumer can fall back to client-side filtering
    // if desired.
    final s = q.search.trim().toLowerCase();
    query = query.orderBy('businessNameLower').startAt([s]).endAt(['$s\uf8ff']);
  } else {
    // By default order by rating desc to show best stores first.
    query = query.orderBy('averageRating', descending: true);
  }

  query = query.limit(200);

  return query.snapshots().map((snap) {
    return snap.docs.map((d) {
      final m = Map<String, dynamic>.from(d.data());
      m['id'] = d.id;
      return m;
    }).toList(growable: false);
  });
});
