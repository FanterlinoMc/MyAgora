import 'package:cache_manager/cache_manager.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
// import 'package:provider/provider.dart';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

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

  Stream<QuerySnapshot<Map<String, dynamic>>> productRow() async* {
    final curUid = _currentUid;
    if (curUid == null) return;
    yield* _firestore
        .collection('product')
        .where('storeId', isEqualTo: curUid)
        .snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> getProductSuggtion() async* {
    yield* _firestore
        .collection('product')

        //   .orderBy('onCreated', descending: true)
        .snapshots();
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

  Future<QuerySnapshot<Map<String, dynamic>>> productRowView() async {
    String? randomString = await ReadCache.getString(key: 'randomString');
    return _firestore
        .collection('product')
        .where('storeId', isEqualTo: randomString)

        //   .orderBy('onCreated', descending: true)
        .get();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> getRandomProduct() async* {
    var proType = await ReadCache.getString(key: 'proType');
    // Use a Set to track unique product IDs and filter duplicates
    await for (var snapshot in _firestore
        .collectionGroup('product')
        .where('productType', isEqualTo: proType ?? 'Phones')
        .snapshots()) {
      // Remove duplicate documents by productId
      final seen = <dynamic>{};
      final uniqueDocs = snapshot.docs.where((doc) {
        final id = doc.data()['productId'] ?? doc.id;
        if (seen.contains(id)) {
          return false;
        } else {
          seen.add(id);
          return true;
        }
      }).toList();

      // Create a new QuerySnapshot-like object with uniqueDocs
      // Since QuerySnapshot cannot be constructed directly, yield a custom snapshot
      // For compatibility, yield a QuerySnapshot with filtered docs if possible
      // Otherwise, yield the original snapshot if no duplicates found
      if (uniqueDocs.length == snapshot.docs.length) {
        yield snapshot;
      } else {
        // Create a fake QuerySnapshot with uniqueDocs
        // This requires a workaround since QuerySnapshot is not constructible
        // Instead, yield the original snapshot if no duplicates found,
        // otherwise yield a filtered snapshot using a helper method.
        //  yield _createFilteredQuerySnapshot(snapshot, uniqueDocs);
      }
    }
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> getProductDetail() async* {
    String? collectionId = await ReadCache.getString(key: 'collectionId');
    String? docId = await ReadCache.getString(key: 'docId');
    yield* _firestore
        .collection('product')
        .doc(collectionId)
        .collection('product')
        .where('productId', isEqualTo: docId)
        .snapshots();
  }

  // New method that accepts parameters directly instead of reading from cache
  Stream<QuerySnapshot<Map<String, dynamic>>> getProductDetailById({
    required String productId,
    String? storeId,
  }) async* {
    if (storeId == null || storeId.isEmpty) {
      // If no storeId, try to find product across all stores
      yield* _firestore
          .collectionGroup('product')
          .where('productId', isEqualTo: productId)
          .snapshots();
    } else {
      yield* _firestore
          .collection('product')
          .doc(storeId)
          .collection('product')
          .where('productId', isEqualTo: productId)
          .snapshots();
    }
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> getCheckOut() async* {
    String? collectionId = await ReadCache.getString(key: 'collectionId');
    String? docId = await ReadCache.getString(key: 'docId');
    if (collectionId == null ||
        collectionId.isEmpty ||
        docId == null ||
        docId.isEmpty) {
      // Yield an empty stream to avoid assertion error
      yield* const Stream.empty();
      return;
    }
    yield* _firestore
        .collection('product')
        .doc(collectionId)
        .collection('product')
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
    if (category == null || category.isEmpty || category == 'All') {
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

  Stream<QuerySnapshot<Map<String, dynamic>>> getProduct() async* {
    String? routecId = await ReadCache.getString(key: 'routeId');
    String? subRouteId = await ReadCache.getString(key: 'subRouteId');
    yield* _firestore
        .collection('product')
        .doc(routecId)
        .collection('product')
        //   .orderBy('onCreated', descending: true)
        .where('productType', isEqualTo: subRouteId)
        .snapshots();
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

  static Stream<QuerySnapshot<Map<String, dynamic>>> searchProduct(
      String productName) {
    return _firestore
        .collectionGroup('product')
        //.where('name', isGreaterThanOrEqualTo: productName)
        .where('name', isLessThanOrEqualTo: productName)
        .snapshots();
  }

  static Stream<QuerySnapshot<Map<String, dynamic>>> searchStores(
      String productName) {
    return _firestore
        .collection('Stores')
        .where('businessName',
            isGreaterThanOrEqualTo: productName.toUpperCase())
        .where('businessName', isLessThan: '${productName.toLowerCase()}z')
        .snapshots();
  }

  // Filter functions for discovery page
  static Stream<QuerySnapshot<Map<String, dynamic>>> getFilteredProducts({
    String? category,
    RangeValues? priceRange,
    String? location,
    String? searchQuery,
  }) {
    // Build a base collectionGroup query. Avoid server-side range queries
    // on `name` to prevent missing-index errors. Search will be applied
    // client-side for more predictable behavior.
    Query<Map<String, dynamic>> query = _firestore.collectionGroup('product');

    // Apply category filter (server-side) if provided
    if (category != null && category != 'All') {
      query = query.where('storeCategory', isEqualTo: category);
    } else {
      // Keep previous behavior of defaulting to 'Fashion' category
      query = query.where('storeCategory', isEqualTo: 'Fashion');
    }

    // Note: Price range, location and name search are applied client-side
    // to avoid complex Firestore index requirements and to support
    // case-insensitive/partial matches.
    return query.snapshots();
  }

  // Filter functions for discovery page
  static Stream<QuerySnapshot<Map<String, dynamic>>> getFilteredStore({
    String? category,
    RangeValues? priceRange,
    String? location,
    String? searchQuery,
    String? storeId,
  }) {
    Query<Map<String, dynamic>> query = _firestore.collectionGroup('product');

    // Apply category filter
    if (category != null && category != 'Fashion') {
      query = query.where('storeCategory', isEqualTo: 'Fashion');
    }

    // Apply search query
    if (searchQuery != null && searchQuery.isNotEmpty) {
      query = query.where('name', isLessThanOrEqualTo: searchQuery);
    }

    // Note: Firestore has limitations on compound queries
    // Price range and location filters are applied client-side for now
    return query.snapshots();
  }

  // Get all products for discovery page
  static Stream<QuerySnapshot<Map<String, dynamic>>> getAllProducts() {
    return _firestore
        .collectionGroup('product')
        .where('storeCategory', isEqualTo: 'Fashion')
        .snapshots();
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
}
