import 'package:cache_manager/cache_manager.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:clowdstores/Models/like_model.dart';
import 'package:clowdstores/Models/user.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../Models/delivery_model.dart';
import '../Models/messages_model.dart';
import '../Models/order.dart';
import '../Models/product.dart';
import '../Models/review_model.dart';
import '../Models/shopping_feedModel.dart';
import '../Models/store.dart';
import '../Widgets/coming_soon.dart';
import 'fire_store_streams.dart';

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  FirebaseAuth auth = FirebaseAuth.instance;

  Future storeOrders(DeliveryModel orderModel, String storeId) async {
    var id = orderModel.orderNumber;
    return await _db
        .collection("StoreOrder")
        .doc(storeId)
        .collection("StoreOrder")
        .doc(id)
        .set(orderModel.toMap());
  }

  Future userOrders(
    DeliveryModel orderModel,
  ) async {
    var id = orderModel.orderNumber;
    return await _db
        .collection("UserOrder")
        .doc(uid)
        .collection("UserOrder")
        .doc(id)
        .set(orderModel.toMap());
  }

  /// Checks if an order already exists for a given user, store, and product
  Future<bool> orderExists({
    required String userId,
    required String storeId,
    required String productId,
  }) async {
    // Check in UserOrder
    final userOrderSnap = await _db
        .collection("UserOrder")
        .doc(uid)
        .collection("UserOrder")
        .where("productId", isEqualTo: productId)
        .get();
    if (userOrderSnap.docs.isNotEmpty) return true;

    // Check in StoreOrder
    final storeOrderSnap = await _db
        .collection("StoreOrder")
        .doc(storeId)
        .collection("StoreOrder")
        .where("productId", isEqualTo: productId)
        .get();
    if (storeOrderSnap.docs.isNotEmpty) return true;

    // Check in Deliverys
    final deliverySnap = await _db
        .collection("Deliverys")
        .where("productId", isEqualTo: productId)
        .get();
    if (deliverySnap.docs.isNotEmpty) return true;

    return false;
  }

  /// Checks if a product is already in the user's cart
  Future<bool> cartContainsProduct({
    required String userId,
    required String productId,
  }) async {
    final cartSnap = await _db
        .collection("Cart")
        .doc(userId)
        .collection("Cart")
        .where("productId", isEqualTo: productId)
        .limit(1)
        .get();
    return cartSnap.docs.isNotEmpty;
  }

  Future savepost(ShoppingFeedModel savePost) async {
    var id = savePost.postId;
    return await _db
        .collection("Post")
        .doc(uid)
        .collection("Post")
        .doc(id)
        .set(savePost.toMap());
  }

  Future userCart(CartModel cartModel) async {
    var id = cartModel.cartId;
    return await _db
        .collection("Cart")
        .doc(uid)
        .collection("Cart")
        .doc(id)
        .set(cartModel.toMap());
  }

  ///*Product Collection
  ///
  ///
  createProduct(ProductModelT productModelT) async {
    return await _db.collection("product").doc(uid).set(productModelT.toMap());
  }

  Future saveProduct(ProductModel productModel) async {
    var id = productModel.productId;
    try {
      return await _db
          .collection("product")
          .doc(uid)
          .collection("product")
          .doc(id)
          .set(productModel.toMap())
          .whenComplete(
              () => const Exption(erorr: "Product added successfully"));
    } catch (e) {
      // print(e);
    }
  }

  updatProduct(ProductModelT productModelT) async {
    return await _db
        .collection("product")
        .doc(uid)
        .update(productModelT.toMap());
  }

  Future updateProduct({ProductModel? productModel, String? id}) async {
    return await _db
        .collection("product")
        .doc(uid)
        .collection("product")
        .doc(id)
        .update(productModel!.toMap());

    // .set(productModel!.toMap());
  }

  ///* Review Collection
  ///
  ///
  addReview(ReviewModel reviewModel, String storeId) async {
    return await _db
        .collection("Reviews")
        .doc(storeId)
        .collection("Reviews")
        .add(reviewModel.toMap());
  }

  ///* Messages Collecion
  ///
  ///

  Future chatList({ChatRoomModel? chatRoomModel}) async {
    var senderId = chatRoomModel!.senderId;
    final docRef = _db
        .collection("ChatList")
        .doc(senderId)
        .collection("Messages")
        .doc(senderId);
    final docSnapshot = await docRef.get();
    if (docSnapshot.exists) {
      // Document exists, update it
      return docRef.update(chatRoomModel.updateToMap());
    } else {
      // Document does not exist, handle the error or create a new
      return docRef.set(chatRoomModel.toMap());
    }

    // return _db
    // .collection("ChatList")
    // .doc(senderId)
    // .collection("Messages")
    // .doc(id)
    // .set(chatRoomModel.toMap());
  }

  Future chatListUid({
    ChatRoomModel? chatRoomModel,
  }) async {
    var senderId = chatRoomModel!.senderId;

    final docRef = _db
        .collection("ChatList")
        .doc(uid)
        .collection("Messages")
        .doc(senderId);
    final docSnapshot = await docRef.get();
    if (docSnapshot.exists) {
      // Document exists, update it
      return docRef.update(chatRoomModel.updateToMap());
    } else {
      // Document does not exist, handle the error or create a new
      return docRef.set(chatRoomModel.toMap());
    }
    // return _db
    // .collection("ChatList")
    // .doc(uid)
    // .collection("Messages")
    // .doc(id)
    // .set(chatRoomModel.toMap());
  }

  ///? update Chat Room
  // Future updateRoom(
  // UpdateMessagesModel? chatRoomModel, String? senderId) async {
  // final docRef = _db
  // .collection("ChatList")
  // .doc(senderId)
  // .collection("Messages")
  // .doc(senderId);
  // final docSnapshot = await docRef.get();
  // if (docSnapshot.exists) {
  //  Document exists, update it
  // return docRef.update(chatRoomModel!.toMapUpdate());
  // } else {
  //  Document does not exist, handle the error or create a new document
  // return docRef.set(chatRoomModel!.toMapUpdate());
  // }
  // }

  // Future updateRoomUid(
  // UpdateMessagesModel chatRoomModel, String? senderId) async {
  // return _db
  // .collection("ChatList")
  // .doc(uid)
  // .collection("Messages")
  // .doc(senderId)
  // .update(chatRoomModel.toMapUpdate());
  // }

  Future chatRoom(
      {required MessagesModel messagesModel, String? senderId}) async {
    // var messages = messagesModel.messagesId;
    CollectionReference chatRoom = FirebaseFirestore.instance
        .collection("ChatRoom")
        .doc(senderId)
        .collection("Messages");

    return chatRoom
        .doc(senderId)
        .collection("Messages")
        .add(messagesModel.toMap());
  }

//* Users Collection

  Future saveUser(UserModel userModel) async {
    final String userId = userModel.userId;
    return _db.collection("User").doc(userId).set(userModel.toMap());
  }

  Future changeUser(ChangeUseModel userModel) async {
    final id = userModel.userId;
    return _db.collection("ChangeUser").doc(id).set(userModel.toMap());
  }

  Future updateChangeuser(
    ChangeUseModel userModel,
    bool isUser,
  ) async {
//    final id = userModel.userId;
    String? userId = await ReadCache.getString(key: "uid");
    return _db
        .collection("ChangeUser")
        .doc(userId)
        .update({'isStoreOwner': isUser});
  }

  Future saveStore(StoreModel userStore) async {
    return _db.collection("Stores").doc(uid).set(userStore.toMap());
  }

  Future setDelivery(DeliveryModel deliveryModel) {
    final String orderId = deliveryModel.orderNumber;
    return _db.collection("Deliverys").doc(orderId).set(deliveryModel.toMap());
  }

  Future<void> removeLike(String postId, String userId) async {
    try {
      _db
          .collection('Likes')
          .doc(userId)
          .collection("Likes")
          .doc(postId)
          .delete();

      // for (var doc in querySnapshot.docs) {
      // await _db.collection("Likes").doc(doc.id).delete();
      // }
    } catch (e) {
      debugPrint('Error removing like: $e');
      rethrow;
    }
  }

  Future addLike(String postId, String posterId, LikeModel likeModel) async {
    return await _db
        .collection('Likes')
        .doc(posterId)
        .collection("Likes")
        .doc(postId)
        .set(likeModel.toMap());
  }

  // Future<void> updateLikeCount(
  // String postId, String posterId, int increment) async {
  // try {
  //  Update the like count in the Post collection - need to find the correct d//ocument first
  // final postSnapshot = await _db
  // .collection('Post')
  // .doc(posterId)
  // .collection("Post")
  // .doc(postId)
  // .update({'likeCount': increment - 1});
  // } catch (e) {
  // debugPrint('Error updating like count: $e');
  // rethrow;
  // }

  // Stream<QuerySnapshot> getUser(String userName, String cate) {
  //   return FirebaseFirestore.instance
  //       .collection("User")
  //       .where("Name", isLessThanOrEqualTo: userName)
  //       .snapshots();
  // }

  // ///? Stores Collection

  // static Future<QuerySnapshot> searchUsers(String name) async {
  //   Future<QuerySnapshot> users = FirebaseFirestore.instance
  //       .collection("Stores")
  //       .where("businessName", isGreaterThanOrEqualTo: name)
  //       .get();

  //   return users;
  // }

  // Stream<QuerySnapshot<Map<String, dynamic>>> reviewStream(String? userId) {
  //   return FirebaseFirestore.instance
  //       .collection('Reviews')
  //       .doc(userId)
  //       .collection("Reviews")
  //       .snapshots();
  // }
}
