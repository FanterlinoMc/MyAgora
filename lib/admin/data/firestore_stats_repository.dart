import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:rxdart/rxdart.dart';

class FirestoreStatsRepository {
  final FirebaseFirestore _db;
  FirestoreStatsRepository({FirebaseFirestore? db})
      : _db = db ?? FirebaseFirestore.instance;

  // Stores
  Stream<int> totalStores() =>
      _db.collection('Stores').snapshots().map((s) => s.docs.length);
  Stream<int> newStoresSince(DateTime from) => _db
      .collection('Stores')
      .where('createdAt', isGreaterThanOrEqualTo: Timestamp.fromDate(from))
      .snapshots()
      .map((s) => s.docs.length);
  Stream<Map<String, dynamic>> topStoresByOrders({int limit = 10}) {
    final cg = _db.collectionGroup('StoreOrders');
    return cg.snapshots().map((snap) {
      final Map<String, int> counts = {};
      for (final d in snap.docs) {
        final storeId = d.reference.parent.parent?.id;
        if (storeId != null) {
          counts[storeId] = (counts[storeId] ?? 0) + 1;
        }
      }
      final list = counts.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));
      final top = list.take(limit).toList();
      return {'items': top};
    });
  }

  // Users
  Stream<int> totalUsers() =>
      _db.collection('User').snapshots().map((s) => s.docs.length);
  Stream<int> activeUsersSince(DateTime from) => _db
      .collection('User')
      .where('lastActive', isGreaterThanOrEqualTo: Timestamp.fromDate(from))
      .snapshots()
      .map((s) => s.docs.length);
  Stream<Map<String, int>> userSplit() =>
      _db.collection('ChangeUser').snapshots().map((s) {
        int owners = 0, customers = 0;
        for (final d in s.docs) {
          final isStoreOwner = (d.data()['isStoreOwner'] as bool?) ?? false;
          if (isStoreOwner) {
            owners++;
          } else {
            customers++;
          }
        }
        return {'owners': owners, 'customers': customers};
      });

  // Orders
  Query<Map<String, dynamic>> get _ordersCG =>
      _db.collectionGroup('StoreOrders');
  Stream<int> totalOrders() => _ordersCG.snapshots().map((s) => s.docs.length);
  Stream<int> ordersSince(DateTime from) => _ordersCG
      .where('createdAt', isGreaterThanOrEqualTo: Timestamp.fromDate(from))
      .snapshots()
      .map((s) => s.docs.length);
  Stream<Map<String, int>> ordersByStatus() => _ordersCG.snapshots().map((s) {
        final Map<String, int> m = {
          'pending': 0,
          'confirmed': 0,
          'delivered': 0,
          'cancelled': 0
        };
        for (final d in s.docs) {
          final status =
              (d.data()['orderStatus'] as String?)?.toLowerCase() ?? 'pending';
          m[status] = (m[status] ?? 0) + 1;
        }
        return m;
      });
  Stream<double> revenueSince(DateTime from) => _ordersCG
          .where('createdAt', isGreaterThanOrEqualTo: Timestamp.fromDate(from))
          .snapshots()
          .map((s) {
        double total = 0.0;
        for (final d in s.docs) {
          final amount =
              (d.data()['storeSpecificTotal'] ?? d.data()['price']) as num?;
          if (amount != null) total += amount.toDouble();
        }
        return total;
      });
  Stream<double> averageOrderValueSince(DateTime from) => _ordersCG
          .where('createdAt', isGreaterThanOrEqualTo: Timestamp.fromDate(from))
          .snapshots()
          .map((s) {
        double total = 0.0;
        int n = 0;
        for (final d in s.docs) {
          final amount =
              (d.data()['storeSpecificTotal'] ?? d.data()['price']) as num?;
          if (amount != null) {
            total += amount.toDouble();
            n++;
          }
        }
        return n == 0 ? 0.0 : total / n;
      });
  Stream<Map<String, int>> ordersByCity() => _ordersCG.snapshots().map((s) {
        final Map<String, int> m = {};
        for (final d in s.docs) {
          final city = (d.data()['city'] as String?) ?? 'Unknown';
          m[city] = (m[city] ?? 0) + 1;
        }
        return m;
      });

  // Products
  Stream<int> totalProducts() {
    return Rx.combineLatest2(
      _db.collection('delivery_products').snapshots(),
      _db.collection('in_store_products').snapshots(),
      (a, b) => a.docs.length + b.docs.length,
    );
  }

  Stream<int> newProductsSince(DateTime from) {
    final start = Timestamp.fromDate(from);
    return Rx.combineLatest2(
      _db
          .collection('delivery_products')
          .where('createdAt', isGreaterThanOrEqualTo: start)
          .snapshots(),
      _db
          .collection('in_store_products')
          .where('createdAt', isGreaterThanOrEqualTo: start)
          .snapshots(),
      (a, b) => a.docs.length + b.docs.length,
    );
  }

  Stream<Map<String, int>> productsByCategory() {
    return Rx.combineLatest2(
      _db.collection('delivery_products').snapshots(),
      _db.collection('in_store_products').snapshots(),
      (a, b) {
        final Map<String, int> m = {};
        for (final d in [...a.docs, ...b.docs]) {
          final cat = (d.data()['productType'] as String?) ?? 'Other';
          m[cat] = (m[cat] ?? 0) + 1;
        }
        return m;
      },
    );
  }

  Stream<List<MapEntry<String, int>>> mostSoldProducts({int limit = 10}) =>
      _ordersCG.snapshots().map((s) {
        final Map<String, int> counts = {};
        for (final d in s.docs) {
          for (final item in (d.data()['items'] as List?) ?? const []) {
            final id = (item as Map)['productId'] as String?;
            if (id != null) counts[id] = (counts[id] ?? 0) + 1;
          }
        }
        final list = counts.entries.toList()
          ..sort((a, b) => b.value.compareTo(a.value));
        return list.take(limit).toList();
      });

  // Engagement
  Stream<int> totalReviews() =>
      _db.collectionGroup('Reviews').snapshots().map((s) => s.docs.length);
  Stream<Map<String, double>> averageRatingPerStore() =>
      _db.collectionGroup('Reviews').snapshots().map((s) {
        final Map<String, List<num>> acc = {};
        for (final d in s.docs) {
          final storeId = d.reference.parent.parent?.id;
          final rating = (d.data()['rating'] as num?) ?? 0;
          if (storeId != null) (acc[storeId] ??= []).add(rating);
        }
        return acc.map((k, v) => MapEntry(
            k, v.isEmpty ? 0.0 : v.reduce((a, b) => a + b) / v.length));
      });
  Stream<int> totalMessages() =>
      _db.collectionGroup('Messages').snapshots().map((s) => s.docs.length);

  // Overview (one-shot example)
  Stream<Map<String, int>> overviewCounts() async* {
    final stores = await _db.collection('Stores').get();
    final users = await _db.collection('User').get();
    final deliveryProducts = await _db.collection('delivery_products').get();
    final inStoreProducts = await _db.collection('in_store_products').get();
    final orders = await _db.collectionGroup('StoreOrders').get();
    yield {
      'stores': stores.size,
      'users': users.size,
      'products': deliveryProducts.size + inStoreProducts.size,
      'orders': orders.size,
    };
  }
}
