import 'package:cache_manager/cache_manager.dart';
import "package:cloud_firestore/cloud_firestore.dart";
// import 'package:provider/provider.dart';

import 'package:firebase_auth/firebase_auth.dart';

FirebaseAuth auth = FirebaseAuth.instance;

String? uid = auth.currentUser?.uid;
String? fUserP = auth.currentUser!.photoURL;
String? fUserN = auth.currentUser!.displayName;
String? fUserE = auth.currentUser!.email;
String? fUserPhone = auth.currentUser!.phoneNumber;
FirebaseFirestore _firestore = FirebaseFirestore.instance;
String? userName;

class CloudStreams {
  //**User Streams */
  Stream<QuerySnapshot<Map<String, dynamic>>> getStores() {
    return FirebaseFirestore.instance.collection('Stores').snapshots();
  }

  Stream<DocumentSnapshot<Map<String, dynamic>>> getChangeUser() {
    return _firestore.collection('ChangeUser').doc(uid).snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> getPost() {
    return FirebaseFirestore.instance.collectionGroup('Post').snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> getUserPost() async* {
    String? randomString = await ReadCache.getString(key: "randomString");

    yield* _firestore
        .collectionGroup('Post')
        .where("userpostId", isEqualTo: uid)
        .snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> getStore() async* {
    yield* _firestore
        .collection('Stores')
        .where("userId", isEqualTo: uid)
        .snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> productRow() async* {
    yield* _firestore
        .collection("product")
        .where("storeId", isEqualTo: uid)

        //   .orderBy("onCreated", descending: true)
        .snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> getProductSuggtion() async* {
    yield* _firestore
        .collection("product")

        //   .orderBy("onCreated", descending: true)
        .snapshots();
  }

//**View Streams */

  Stream<QuerySnapshot<Map<String, dynamic>>> getUserPostView() async* {
    String? randomString = await ReadCache.getString(key: "randomString");

    yield* _firestore
        .collectionGroup('Post')
        .where("userpostId", isEqualTo: randomString)
        .snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> getStoreView() async* {
    String? randomString = await ReadCache.getString(key: "randomString");
    yield* _firestore
        .collection('Stores')
        .where("userId", isEqualTo: randomString)
        .snapshots();
  }

  Future<QuerySnapshot<Map<String, dynamic>>> productRowView() async {
    String? randomString = await ReadCache.getString(key: "randomString");
    return _firestore
        .collection("product")
        .where("storeId", isEqualTo: randomString)

        //   .orderBy("onCreated", descending: true)
        .get();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> getRandomProduct() async* {
    var proType = await ReadCache.getString(key: "proType");
    // Use a Set to track unique product IDs and filter duplicates
    await for (var snapshot in _firestore
        .collectionGroup("product")
        .where("productType", isEqualTo: proType ?? "Phones")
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
    String? collectionId = await ReadCache.getString(key: "collectionId");
    String? docId = await ReadCache.getString(key: "docId");
    yield* _firestore
        .collection("product")
        .doc(collectionId)
        .collection("product")
        .where("productId", isEqualTo: docId)
        .snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> getCheckOut() async* {
    String? collectionId = await ReadCache.getString(key: "collectionId");
    String? docId = await ReadCache.getString(key: "docId");
    if (collectionId == null ||
        collectionId.isEmpty ||
        docId == null ||
        docId.isEmpty) {
      // Yield an empty stream to avoid assertion error
      yield* const Stream.empty();
      return;
    }
    yield* _firestore
        .collection("product")
        .doc(collectionId)
        .collection("product")
        .where("productId", isEqualTo: docId)
        .snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> getCategroise() async* {
    String? randomString = await ReadCache.getString(key: "randomString");

    yield* _firestore
        .collection('Stores')
        .where("categories", isEqualTo: randomString)
        .snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> storeMap() async* {
    String? randomMap = await ReadCache.getString(key: "randomMap");
    yield* _firestore
        .collection('Stores')
        .where("businessName", isGreaterThanOrEqualTo: randomMap)

        //  .where("businessName", isEqualTo: randomMap)
        .snapshots();
  }

  // Stream<QuerySnapshot<Map<String, dynamic>>> storeMapCat() async* {
  // String? randomMap = await ReadCache.getString(key: "randomMap");
  // yield* _firestore
  // .collection('Stores')
  // .where("categories", isEqualTo: randomMap)
  //.where("businessName", isEqualTo: randomMap)
  // .snapshots();
  // }

  Stream<DocumentSnapshot<Map<String, dynamic>>> getUsers() {
    return _firestore.collection('User').doc(uid).snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> getUserOrders() async* {
    yield* _firestore
        .collection("UserOrder")
        .doc(uid)
        .collection("UserOrder")
        .snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> getStoreOrders() async* {
    String? randomString = await ReadCache.getString(key: "randomString");
    yield* _firestore
        .collection("StoreOrder")
        .doc(uid)
        .collection("StoreOrder")
        .where("orderStatus", isEqualTo: randomString)
        .snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> getProduct() async* {
    String? routecId = await ReadCache.getString(key: "routeId");
    String? subRouteId = await ReadCache.getString(key: "subRouteId");
    yield* _firestore
        .collection("product")
        .doc(routecId)
        .collection("product")
        //   .orderBy("onCreated", descending: true)
        .where("productType", isEqualTo: subRouteId)
        .snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> getCart() {
    return _firestore
        .collection('Cart')
        .doc(uid)
        .collection("Cart")
        .snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> messageList() {
    return _firestore
        .collection("ChatList")
        .doc(uid)
        .collection("Messages")
        .snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> chatRoom() async* {
    String? id = await ReadCache.getString(key: "roomId");
    yield* _firestore
        .collection("ChatRoom")
        .doc(id)
        .collection("Messages")
        .doc(id)
        .collection("Messages")
        .orderBy("newMassage", descending: true)
        .snapshots();
  }

  static Stream<QuerySnapshot<Map<String, dynamic>>> searchProduct(
      String productName) {
    return _firestore
        .collectionGroup("product")
        //.where("name", isGreaterThanOrEqualTo: productName)
        .where("name", isLessThanOrEqualTo: productName)
        .snapshots();
  }

  static Stream<QuerySnapshot<Map<String, dynamic>>> searchStores(
      String productName) {
    return _firestore
        .collection("Stores")
        .where("businessName",
            isGreaterThanOrEqualTo: productName.toUpperCase())
        .where("businessName", isLessThan: '${productName.toLowerCase()}z')
        .snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> reviewStream() async* {
    String? randomString = await ReadCache.getString(key: "randomString");
    yield* _firestore
        .collection('Reviews')
        .doc(randomString)
        .collection("Reviews")
        .snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> getLikes() async* {
    String? randomMap = await ReadCache.getString(key: "randomMap");
    yield* _firestore
        .collection("Like")
        .doc(randomMap)
        .collection("Like")
        .snapshots();
  }
}
