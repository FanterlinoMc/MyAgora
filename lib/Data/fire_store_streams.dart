import 'dart:async';
import 'package:cache_manager/cache_manager.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:rxdart/rxdart.dart';
// import 'package:provider/provider.dart';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../core/utils/store_type_resolver.dart';

FirebaseAuth auth = FirebaseAuth.instance;

FirebaseFirestore _firestore = FirebaseFirestore.instance;

// Getters to maintain compatibility with legacy code
String? get uid => FirebaseAuth.instance.currentUser?.uid;
String? get fUserP => FirebaseAuth.instance.currentUser?.photoURL;
String? get fUserN => FirebaseAuth.instance.currentUser?.displayName;
String? get fUserE => FirebaseAuth.instance.currentUser?.email;
String? get fUserPhone => FirebaseAuth.instance.currentUser?.phoneNumber;

class CloudStreams {
  /// Helper to get the current authenticated user's UID dynamically
  String? get _currentUid => FirebaseAuth.instance.currentUser?.uid;

  //**User Streams */
  Stream<QuerySnapshot<Map<String, dynamic>>> getStores() {
    return _firestore.collection('Stores').snapshots();
  }

  Stream<DocumentSnapshot<Map<String, dynamic>>> getChangeUser() {
    final curUid = _currentUid;
    if (curUid == null) return const Stream.empty();
    return _firestore.collection('ChangeUser').doc(curUid).snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> getPost() {
    return FirebaseFirestore.instance.collectionGroup('Post').snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> getUserPost() async* {
    final curUid = _currentUid;
    if (curUid == null) return;
    yield* _firestore
        .collectionGroup('Post')
        .where('userpostId', isEqualTo: curUid)
        .snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> getStore() async* {
    final curUid = _currentUid;
    if (curUid == null) return;
    yield* _firestore
        .collection('Stores')
        .where('userId', isEqualTo: curUid)
        .snapshots();
  }

  // Get single store by document id
  Stream<DocumentSnapshot<Map<String, dynamic>>> getStoreById(String id) {
    return _firestore.collection('Stores').doc(id).snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>>
      getStoreProductCategories() async* {
    String? randomString = await ReadCache.getString(key: 'randomString');
    if (randomString == null) return;
    yield* _firestore
        .collection('Stores')
        .where('userId', isEqualTo: uid)
        .snapshots();
  }

  Stream<List<QueryDocumentSnapshot<Map<String, dynamic>>>>
      productRow() async* {
    final curUid = _currentUid;
    if (curUid == null) return;

    // First fetch the store to know what collection to use
    final storeDoc = await _firestore.collection('Stores').doc(curUid).get();
    if (storeDoc.exists) {
      final storeData = storeDoc.data()!;
      final storeMode = storeData['productType']?.toString().toUpperCase();
      String collectionName;

      if (storeMode == 'DELIVERY') {
        collectionName = 'delivery_products';
      } else if (storeMode == 'IN_STORE') {
        collectionName = 'in_store_products';
      } else {
        // Fallback to category resolver
        final category = storeData['categories'] ?? '';
        final type = resolveProductType(category);
        collectionName = type == ProductType.delivery
            ? 'delivery_products'
            : 'in_store_products';
      }

      yield* _firestore
          .collection(collectionName)
          .where('storeId', isEqualTo: curUid)
          .snapshots()
          .map((snap) => snap.docs);
    } else {
      // Fallback if store doc doesn't exist yet
      yield [];
    }
  }

  Stream<List<QueryDocumentSnapshot<Map<String, dynamic>>>>
      getProductSuggtion() {
    return Rx.combineLatest2(
      _firestore.collection('delivery_products').limit(5).snapshots(),
      _firestore.collection('in_store_products').limit(5).snapshots(),
      (QuerySnapshot<Map<String, dynamic>> delivery,
          QuerySnapshot<Map<String, dynamic>> inStore) {
        return [...delivery.docs, ...inStore.docs];
      },
    );
  }

//**View Streams */

  Stream<QuerySnapshot<Map<String, dynamic>>> getUserPostView() async* {
    String? randomString = await ReadCache.getString(key: 'randomString');

    yield* _firestore
        .collectionGroup('Post')
        .where('userpostId', isEqualTo: randomString)
        .snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> getStoreView() async* {
    String? randomString = await ReadCache.getString(key: 'randomString');
    yield* _firestore
        .collection('Stores')
        .where('userId', isEqualTo: randomString)
        .snapshots();
  }

  Future<List<QueryDocumentSnapshot<Map<String, dynamic>>>>
      productRowView() async {
    String? randomString = await ReadCache.getString(key: 'randomString');
    if (randomString == null || randomString.isEmpty) return [];

    final storeDoc =
        await _firestore.collection('Stores').doc(randomString).get();
    if (storeDoc.exists) {
      final storeData = storeDoc.data()!;
      final storeMode = storeData['productType']?.toString().toUpperCase();
      String collectionName;

      if (storeMode == 'DELIVERY') {
        collectionName = 'delivery_products';
      } else if (storeMode == 'IN_STORE') {
        collectionName = 'in_store_products';
      } else {
        // Fallback to category resolver
        final category = storeData['categories'] ?? '';
        final type = resolveProductType(category);
        collectionName = type == ProductType.delivery
            ? 'delivery_products'
            : 'in_store_products';
      }

      final snap = await _firestore
          .collection(collectionName)
          .where('storeId', isEqualTo: randomString)
          .get();
      return snap.docs;
    }
    return [];
  }

  Stream<List<QueryDocumentSnapshot<Map<String, dynamic>>>> getRandomProduct() {
    return Rx.combineLatest2(
      _firestore.collection('delivery_products').snapshots(),
      _firestore.collection('in_store_products').snapshots(),
      (QuerySnapshot<Map<String, dynamic>> delivery,
          QuerySnapshot<Map<String, dynamic>> inStore) {
        final allDocs = [...delivery.docs, ...inStore.docs];
        final seen = <dynamic>{};
        return allDocs.where((doc) {
          final id = doc.data()['productId'] ?? doc.id;
          if (seen.contains(id)) return false;
          seen.add(id);
          return true;
        }).toList();
      },
    );
  }

  Stream<List<QueryDocumentSnapshot<Map<String, dynamic>>>>
      getProductDetail() async* {
    String? docId = await ReadCache.getString(key: 'docId');
    if (docId == null) {
      yield [];
      return;
    }

    yield* Rx.combineLatest2(
      _firestore
          .collection('delivery_products')
          .where('productId', isEqualTo: docId)
          .snapshots(),
      _firestore
          .collection('in_store_products')
          .where('productId', isEqualTo: docId)
          .snapshots(),
      (QuerySnapshot<Map<String, dynamic>> delivery,
          QuerySnapshot<Map<String, dynamic>> inStore) {
        return [...delivery.docs, ...inStore.docs];
      },
    );
  }

  // New method that accepts parameters directly instead of reading from cache
  Stream<List<QueryDocumentSnapshot<Map<String, dynamic>>>>
      getProductDetailById({
    required String productId,
    String? storeId,
  }) {
    return Rx.combineLatest2(
      _firestore
          .collection('delivery_products')
          .where('productId', isEqualTo: productId)
          .snapshots(),
      _firestore
          .collection('in_store_products')
          .where('productId', isEqualTo: productId)
          .snapshots(),
      (QuerySnapshot<Map<String, dynamic>> delivery,
          QuerySnapshot<Map<String, dynamic>> inStore) {
        return [...delivery.docs, ...inStore.docs];
      },
    );
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> getCheckOut() async* {
    String? collectionId = await ReadCache.getString(
        key: 'collectionId'); // This is usually storeId
    String? docId = await ReadCache.getString(key: 'docId');
    if (collectionId == null ||
        collectionId.isEmpty ||
        docId == null ||
        docId.isEmpty) {
      yield* const Stream.empty();
      return;
    }

    // Try finding in delivery_products first
    final deliverySnap = await _firestore
        .collection('delivery_products')
        .where('productId', isEqualTo: docId)
        .get();

    if (deliverySnap.docs.isNotEmpty) {
      yield* _firestore
          .collection('delivery_products')
          .where('productId', isEqualTo: docId)
          .snapshots();
      return;
    }

    // If not found, try in_store_products
    yield* _firestore
        .collection('in_store_products')
        .where('productId', isEqualTo: docId)
        .snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> getCategroise() async* {
    String? randomString = await ReadCache.getString(key: 'randomString');

    yield* _firestore
        .collection('Stores')
        .where('categories', isEqualTo: randomString)
        .snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> storeMap() async* {
    String? randomMap = await ReadCache.getString(key: 'randomMap');
    yield* _firestore
        .collection('Stores')
        .where('businessName', isEqualTo: randomMap)

        //  .where('businessName', isEqualTo: randomMap)
        .snapshots();
  }

  // New: simple category-aware stores stream. If category is null/"All", return all stores.
  Stream<QuerySnapshot<Map<String, dynamic>>> storeMapByCategory(
      String? category) {
    final collection = _firestore.collection('Stores');
    if (category == null ||
        category.isEmpty ||
        category == 'All' ||
        category == 'all') {
      return collection.snapshots();
    }
    return collection.where('categories', isEqualTo: category).snapshots();
  }

  // Stream<QuerySnapshot<Map<String, dynamic>>> storeMapCat() async* {
  // String? randomMap = await ReadCache.getString(key: 'randomMap');
  // yield* _firestore
  // .collection('Stores')
  // .where('categories', isEqualTo: randomMap)
  //.where('businessName', isEqualTo: randomMap)
  // .snapshots();
  // }

  Stream<DocumentSnapshot<Map<String, dynamic>>> getUsers() {
    final curUid = _currentUid;
    if (curUid == null) return const Stream.empty();
    return _firestore.collection('User').doc(curUid).snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> getUserOrders() async* {
    final curUid = _currentUid;
    if (curUid == null) return;
    yield* _firestore
        .collection('UserOrders')
        .doc(curUid)
        .collection('UserOrders')
        .snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> getStoreOrders() async* {
    final curUid = _currentUid;
    if (curUid == null) return;
    yield* _firestore
        .collection('StoreOrders')
        .doc(curUid)
        .collection('StoreOrders')
        .snapshots();
  }

  // Get specific order details by order number
  Stream<QuerySnapshot<Map<String, dynamic>>> getOrderDetails(
      String orderNumber) {
    return _firestore
        .collection('Deliveries')
        .where('orderNumber', isEqualTo: orderNumber)
        .snapshots();
  }

  // Get store orders for specific store
  Stream<QuerySnapshot<Map<String, dynamic>>> getStoreOrdersForStore(
      String storeId) {
    return _firestore
        .collection('StoreOrders')
        .doc(storeId)
        .collection('StoreOrders')
        .snapshots();
  }

  Stream<List<QueryDocumentSnapshot<Map<String, dynamic>>>>
      getProduct() async* {
    String? subRouteId = await ReadCache.getString(key: 'subRouteId');
    String? storeId = await ReadCache.getString(key: 'routeId');

    if (storeId == null || storeId.isEmpty) {
      yield [];
      return;
    }

    final storeDoc = await _firestore.collection('Stores').doc(storeId).get();
    if (storeDoc.exists) {
      final storeData = storeDoc.data()!;
      final storeMode = storeData['productType']?.toString().toUpperCase();
      String collectionName;

      if (storeMode == 'DELIVERY') {
        collectionName = 'delivery_products';
      } else if (storeMode == 'IN_STORE') {
        collectionName = 'in_store_products';
      } else {
        // Fallback to category resolver
        final category = storeData['categories'] ?? '';
        final type = resolveProductType(category);
        collectionName = type == ProductType.delivery
            ? 'delivery_products'
            : 'in_store_products';
      }

      yield* _firestore
          .collection(collectionName)
          .where('storeId', isEqualTo: storeId)
          .where('productType', isEqualTo: subRouteId)
          .snapshots()
          .map((snap) => snap.docs);
    } else {
      yield [];
    }
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> getCart() {
    final curUid = _currentUid;
    if (curUid == null) return const Stream.empty();
    return _firestore
        .collection('Cart')
        .doc(curUid)
        .collection('Cart')
        .snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> messageList() {
    final curUid = _currentUid;
    if (curUid == null) return const Stream.empty();
    return _firestore
        .collection('ChatList')
        .doc(curUid)
        .collection('Messages')
        .snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> chatRoom() async* {
    String? id = await ReadCache.getString(key: 'roomId');
    yield* _firestore
        .collection('ChatRoom')
        .doc(id)
        .collection('Messages')
        .doc(id)
        .collection('Messages')
        .orderBy('newMassage', descending: true)
        .snapshots();
  }

  // Get all products from separated top-level collections
  // Updated to only return delivery products as requested
  Stream<List<QueryDocumentSnapshot<Map<String, dynamic>>>>
      getCombinedProducts() {
    return Rx.combineLatest2(
      _firestore
          .collection('delivery_products')
          .orderBy('onCreated', descending: true)
          .snapshots(),
      _firestore
          .collection('in_store_products')
          .orderBy('onCreated', descending: true)
          .snapshots(),
      (QuerySnapshot<Map<String, dynamic>> delivery,
          QuerySnapshot<Map<String, dynamic>> inStore) {
        final combined = [...delivery.docs, ...inStore.docs];
        combined.sort((a, b) {
          final aTime = a.data()['onCreated'] as Timestamp?;
          final bTime = b.data()['onCreated'] as Timestamp?;
          if (aTime == null || bTime == null) return 0;
          return bTime.compareTo(aTime);
        });
        return combined;
      },
    );
  }

  Stream<List<QueryDocumentSnapshot<Map<String, dynamic>>>>
      getDeliveryProducts() {
    return _firestore
        .collection('delivery_products')
        .orderBy('onCreated', descending: true)
        .snapshots()
        .map((snap) => snap.docs);
  }

  // Get all locations from stores
  static Stream<QuerySnapshot<Map<String, dynamic>>> getStoreLocations() {
    return _firestore.collection('Stores').snapshots();
  }

  // Offers: stream all offers for current user's store
  Stream<QuerySnapshot<Map<String, dynamic>>> getOffersForMyStore() async* {
    final curUid = _currentUid;
    if (curUid == null) return;
    yield* _firestore
        .collection('Offers')
        .where('storeId', isEqualTo: curUid)
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  // Offers: stream offers by product id
  Stream<QuerySnapshot<Map<String, dynamic>>> getOffersByProduct(
      String productId) async* {
    yield* _firestore
        .collection('Offers')
        .where('productId', isEqualTo: productId)
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> reviewStream() async* {
    String? randomString = await ReadCache.getString(key: 'randomString');
    yield* _firestore
        .collection('Reviews')
        .doc(randomString)
        .collection('Reviews')
        .snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> getLikes() async* {
    String? randomMap = await ReadCache.getString(key: 'randomMap');
    yield* _firestore
        .collection('Like')
        .doc(randomMap)
        .collection('Like')
        .snapshots();
  }

  // Favorites for current user
  Stream<QuerySnapshot<Map<String, dynamic>>> getFavorites() async* {
    final curUid = _currentUid;
    if (curUid == null) return;
    yield* _firestore
        .collection('Favorites')
        .doc(curUid)
        .collection('Products')
        .snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> getFavoriteStores() async* {
    final curUid = _currentUid;
    if (curUid == null) return;
    yield* _firestore
        .collection('Favorites')
        .doc(curUid)
        .collection('Stores')
        .snapshots();
  }
}
