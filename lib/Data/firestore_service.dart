import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:Myagoraz/Models/favorite_model.dart';
import 'package:Myagoraz/Models/like_model.dart';
import 'package:Myagoraz/Models/user.dart';
import 'package:cache_manager/cache_manager.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';

import '../../helpers/app_logger.dart';
import '../Models/delivery_model.dart';
import '../Models/messages_model.dart';
// import '../Models/multi_order_model.dart'; // Using DeliveryModel instead
import '../Models/notification_model.dart';
import '../Models/order.dart';
import '../Models/product.dart';
import '../Models/review_model.dart';
import '../Models/shopping_feed_model.dart';
import '../Models/store.dart';
import '../Widgets/coming_soon.dart';
import 'local_notification_service.dart';
import '../core/utils/store_type_resolver.dart';

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  FirebaseAuth auth = FirebaseAuth.instance;
  final LocalNotificationService _notificationService =
      LocalNotificationService();

  // Cache for user data to reduce Firestore queries
  static final Map<String, Map<String, dynamic>> _userDataCache = {};
  static final Map<String, int> _cacheTimestamps = {};
  static const int _cacheDurationSeconds = 60;

  // Get current user uid dynamically
  String? get uid => auth.currentUser?.uid;

  Future storeOrders(DeliveryModel orderModel, String storeId) async {
    var id = orderModel.orderNumber;
    final result = await _db
        .collection('StoreOrders')
        .doc(storeId)
        .collection('StoreOrders')
        .doc(id)
        .set(orderModel.toMap());

    // Trigger local notification for store owner with duplicate prevention
    await _notificationService.triggerNewOrderNotification(
      storeId: storeId,
      customerName: orderModel.userName,
      orderNumber: orderModel.orderNumber,
      totalAmount: (orderModel.price as num).toDouble(),
    );

    return result;
  }

  Future userOrders(
    DeliveryModel orderModel,
  ) async {
    var id = orderModel.orderNumber;
    final result = await _db
        .collection('UserOrders')
        .doc(uid)
        .collection('UserOrders')
        .doc(id)
        .set(orderModel.toMap());

    // Trigger local notification for customer with duplicate prevention
    if (uid != null) {
      await _notificationService.sendNotification(
        recipientId: uid!,
        title: 'Order Placed Successfully',
        body: 'Your order #${orderModel.orderNumber} has been placed',
        type: NotificationType.newOrder,
        data: {
          'orderId': id,
          'orderNumber': orderModel.orderNumber,
          'totalAmount': (orderModel.price as num).toDouble(),
          'type': 'orderPlaced',
        },
      );
    }

    return result;
  }

  /// Checks if an order already exists for a given user, store, and product
  Future<bool> orderExists({
    required String userId,
    required String storeId,
    required String productId,
  }) async {
    // Check in UserOrder
    final userOrderSnap = await _db
        .collection('UserOrders')
        .doc(uid)
        .collection('UserOrders')
        .where('productId', isEqualTo: productId)
        .get();
    if (userOrderSnap.docs.isNotEmpty) return true;

    // Check in StoreOrder
    final storeOrderSnap = await _db
        .collection('StoreOrders')
        .doc(storeId)
        .collection('StoreOrders')
        .where('productId', isEqualTo: productId)
        .get();
    if (storeOrderSnap.docs.isNotEmpty) return true;

    // Check in Deliveries
    final deliverySnap = await _db
        .collection('Deliveries')
        .where('productId', isEqualTo: productId)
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
        .collection('Cart')
        .doc(userId)
        .collection('Cart')
        .where('productId', isEqualTo: productId)
        .limit(1)
        .get();
    return cartSnap.docs.isNotEmpty;
  }

  /// Removes a product from the user's cart
  Future<bool> removeFromCart({
    required String userId,
    required String cartDocId,
  }) async {
    try {
      await _db
          .collection('Cart')
          .doc(userId)
          .collection('Cart')
          .doc(cartDocId)
          .delete();
      return true;
    } catch (e) {
      AppLogger.debug('Error removing from cart: $e');
      return false;
    }
  }

  Future savepost(ShoppingFeedModel savePost) async {
    var id = savePost.postId;
    return await _db
        .collection('Post')
        .doc(uid)
        .collection('Post')
        .doc(id)
        .set(savePost.toMap());
  }

  Future userCart(CartModel cartModel) async {
    var id = cartModel.cartId;
    return await _db
        .collection('Cart')
        .doc(uid)
        .collection('Cart')
        .doc(id)
        .set(cartModel.toMap());
  }

  ///*Product Category Metadata
  ///
  /// Saves product categories (tabs) directly to the store document
  Future createProduct(ProductModelT productModelT) async {
    final curUid = uid;
    if (curUid == null) throw Exception('Not authenticated');

    // Get current store data to resolve type if needed
    final storeDoc = await _db.collection('Stores').doc(curUid).get();
    String category = '';
    if (storeDoc.exists) {
      category = storeDoc.data()?['categories'] ?? '';
    }

    final type = resolveProductType(category);
    final typeString = type == ProductType.delivery ? 'DELIVERY' : 'IN_STORE';

    final data = {
      ...productModelT.toMap(),
      'productType': typeString, // The "Product Separation" aspect
    };

    return await _db
        .collection('Stores')
        .doc(curUid)
        .set(data, SetOptions(merge: true));
  }

  Future saveProduct(ProductModel productModel) async {
    final curUid = uid;
    if (curUid == null) {
      throw Exception('User not authenticated. Cannot save product.');
    }

    var id = productModel.productId;
    var finalModel = productModel;

    try {
      // 1. Fetch store data to ensure we have the correct service mode and missing info
      final storeDoc = await _db.collection('Stores').doc(curUid).get();
      if (!storeDoc.exists) {
        throw Exception('Store document not found for UI: $curUid');
      }
      final storeData = storeDoc.data()!;

      // 2. Determine service mode (Collection)
      // We prioritize the explicit 'productType' field set during onboarding
      final storeMode = storeData['productType']?.toString().toUpperCase();
      String collectionName;

      if (storeMode == 'DELIVERY') {
        collectionName = 'delivery_products';
      } else if (storeMode == 'IN_STORE') {
        collectionName = 'in_store_products';
      } else {
        // Fallback: Resolve from store category if explicit mode is missing
        final category = storeData['categories'] ?? finalModel.storeCategory;
        final type = resolveProductType(category);
        collectionName = type == ProductType.delivery
            ? 'delivery_products'
            : 'in_store_products';
      }

      // 3. Ensure city, storeName, and other metadata are added from Stores collection
      finalModel = ProductModel(
        name: finalModel.name,
        city: finalModel.city.isEmpty
            ? (storeData['city'] ?? '')
            : finalModel.city,
        storeName: finalModel.storeName.isEmpty
            ? (storeData['businessName'] ?? '')
            : finalModel.storeName,
        storeCategory: (storeData['categories'] as String?)?.isNotEmpty == true
            ? storeData['categories']
            : finalModel.storeCategory,
        description: finalModel.description,
        storeId: finalModel.storeId,
        productId: finalModel.productId,
        price: finalModel.price,
        quantity: finalModel.quantity,
        photoUrl: finalModel.photoUrl,
        storephotoUrl: finalModel.storephotoUrl.isEmpty
            ? (storeData['photoUrl'] ?? '')
            : finalModel.storephotoUrl,
        productType: finalModel.productType,
        latitude: finalModel.latitude == 0
            ? (storeData['latitude'] ?? 0.0)
            : finalModel.latitude,
        longitude: finalModel.longitude == 0
            ? (storeData['longitude'] ?? 0.0)
            : finalModel.longitude,
        onCreated: finalModel.onCreated,
        hasOffer: finalModel.hasOffer,
        offerText: finalModel.offerText,
      );

      // 4. Save to the determined collection
      final result =
          await _db.collection(collectionName).doc(id).set(finalModel.toMap());

      // Trigger notification for store owner about new product
      await _notificationService.sendNotification(
        recipientId: curUid,
        title: 'Product Added',
        body: 'Product ${finalModel.name} has been added to $collectionName',
        type: NotificationType.newOrder,
        data: {
          'productId': id,
          'productName': finalModel.name,
          'collection': collectionName,
          'type': 'productAdded',
        },
      );

      return result;
    } catch (e) {
      AppLogger.debug('Error saving product: $e');
      rethrow;
    }
  }

  Future updateProduct({ProductModel? productModel, String? id}) async {
    if (productModel == null || id == null) return;

    final curUid = uid;
    String collectionName;

    // Check store's explicit mode first
    if (curUid != null) {
      final storeDoc = await _db.collection('Stores').doc(curUid).get();
      final storeMode =
          storeDoc.data()?['productType']?.toString().toUpperCase();

      if (storeMode == 'DELIVERY') {
        collectionName = 'delivery_products';
      } else if (storeMode == 'IN_STORE') {
        collectionName = 'in_store_products';
      } else {
        final type = resolveProductType(productModel.storeCategory);
        collectionName = type == ProductType.delivery
            ? 'delivery_products'
            : 'in_store_products';
      }
    } else {
      final type = resolveProductType(productModel.storeCategory);
      collectionName = type == ProductType.delivery
          ? 'delivery_products'
          : 'in_store_products';
    }

    return await _db
        .collection(collectionName)
        .doc(id)
        .update(productModel.toMap());
  }

  ///* Review Collection
  ///
  ///
  addReview(ReviewModel reviewModel, String storeId) async {
    final result = await _db
        .collection('Reviews')
        .doc(storeId)
        .collection('Reviews')
        .add(reviewModel.toMap());

    // Trigger notification for store owner about new review
    await _notificationService.sendNotification(
      recipientId: storeId,
      title: 'New Review Received',
      body: 'You received a new review',
      type: NotificationType.newOrder, // Using newOrder as closest type
      data: {
        'reviewId': result.id,
        'storeId': storeId,
        'type': 'newReview',
      },
    );

    return result;
  }

  /// Accepts a raw map for new-style Review objects
  Future addReviewMap(Map<String, dynamic> reviewMap, String storeId) async {
    final map = Map<String, dynamic>.from(reviewMap);
    try {
      // Normalize createdAt to Firestore Timestamp
      if (map['createdAt'] is DateTime) {
        map['createdAt'] =
            Timestamp.fromDate((map['createdAt'] as DateTime).toUtc());
      } else if (map['createdAt'] == null) {
        map['createdAt'] = Timestamp.now();
      }

      // Ensure userId exists
      map['userId'] = map['userId'] ?? uid;

      // Ensure rating is an int
      if (map['rating'] is String)
        map['rating'] = int.tryParse(map['rating']) ?? 0;

      AppLogger.debug('Adding review for store=$storeId map=$map');
      final result = await _db
          .collection('Reviews')
          .doc(storeId)
          .collection('Reviews')
          .add(map);

      await _notificationService.sendNotification(
        recipientId: storeId,
        title: 'New Review Received',
        body: 'You received a new review',
        type: NotificationType.newOrder,
        data: {
          'reviewId': result.id,
          'storeId': storeId,
          'type': 'newReview',
        },
      );
      return result;
    } catch (e) {
      AppLogger.debug('Failed to add review: $e');
      rethrow;
    }
  }

  /// Update an existing review document
  Future updateReviewMap(
      String storeId, String reviewId, Map<String, dynamic> updateMap) async {
    final map = Map<String, dynamic>.from(updateMap);
    if (map['createdAt'] is DateTime)
      map['createdAt'] = (map['createdAt'] as DateTime).toUtc();
    return _db
        .collection('Reviews')
        .doc(storeId)
        .collection('Reviews')
        .doc(reviewId)
        .update(map);
  }

  /// Stream reviews for a store (ordered by creation date desc)
  Stream<List<Map<String, dynamic>>> watchStoreReviews(String storeId) {
    return _db
        .collection('Reviews')
        .doc(storeId)
        .collection('Reviews')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map((d) {
              final m = d.data();
              m['id'] = d.id;
              return m;
            }).toList());
  }

  /// Add a reply by store owner to a review
  Future addReviewReply(
      String storeId, String reviewId, Map<String, dynamic> replyMap) async {
    final result = await _db
        .collection('Reviews')
        .doc(storeId)
        .collection('Reviews')
        .doc(reviewId)
        .collection('Replies')
        .add(replyMap);

    // Notify the reviewer (if present)
    if (replyMap['reviewerId'] != null) {
      await _notificationService.sendNotification(
        recipientId: replyMap['reviewerId'],
        title: 'Store Owner Replied',
        body: 'The store owner replied to your review',
        type: NotificationType.newOrder,
        data: {'storeId': storeId, 'reviewId': reviewId, 'type': 'reviewReply'},
      );
    }

    return result;
  }

  /// Add a like/upvote to a review (one document per user)
  Future addReviewLike(String storeId, String reviewId, String userId) async {
    final likesRef = _db
        .collection('Reviews')
        .doc(storeId)
        .collection('Reviews')
        .doc(reviewId)
        .collection('Likes')
        .doc(userId);
    final exists = await likesRef.get();
    if (exists.exists) return null;
    return likesRef
        .set({'userId': userId, 'createdAt': DateTime.now().toUtc()});
  }

  /// Add or set a reaction (one document per user) for a review
  Future addReviewReaction(
      String storeId, String reviewId, String userId, String type) async {
    final ref = _db
        .collection('Reviews')
        .doc(storeId)
        .collection('Reviews')
        .doc(reviewId)
        .collection('Reactions')
        .doc(userId);
    final data = {
      'userId': userId,
      'type': type,
      'createdAt': DateTime.now().toUtc(),
      'reviewId': reviewId
    };
    return ref.set(data);
  }

  Future removeReviewReaction(
      String storeId, String reviewId, String userId) async {
    final ref = _db
        .collection('Reviews')
        .doc(storeId)
        .collection('Reviews')
        .doc(reviewId)
        .collection('Reactions')
        .doc(userId);
    return ref.delete();
  }

  /// Watch reactions for a review
  Stream<List<Map<String, dynamic>>> watchReviewReactions(
      String storeId, String reviewId) {
    return _db
        .collection('Reviews')
        .doc(storeId)
        .collection('Reviews')
        .doc(reviewId)
        .collection('Reactions')
        .snapshots()
        .map((snap) => snap.docs.map((d) {
              final m = d.data();
              m['id'] = d.id;
              return m;
            }).toList());
  }

  Future removeReviewLike(
      String storeId, String reviewId, String userId) async {
    final likesRef = _db
        .collection('Reviews')
        .doc(storeId)
        .collection('Reviews')
        .doc(reviewId)
        .collection('Likes')
        .doc(userId);
    return likesRef.delete();
  }

  /// Count likes for a review
  Future<int> reviewLikesCount(String storeId, String reviewId) async {
    final snap = await _db
        .collection('Reviews')
        .doc(storeId)
        .collection('Reviews')
        .doc(reviewId)
        .collection('Likes')
        .get();
    return snap.docs.length;
  }

  ///* Messages Collecion
  ///
  ///

  Future chatList({ChatRoomModel? chatRoomModel}) async {
    var senderId = chatRoomModel!.senderId;
    final docRef = _db
        .collection('ChatList')
        .doc(senderId)
        .collection('Messages')
        .doc(senderId);
    final docSnapshot = await docRef.get();
    if (docSnapshot.exists) {
      // Document exists, update it
      final result = await docRef.update(chatRoomModel.updateToMap());

      // Trigger local notification for recipient with duplicate prevention
      // if (senderId != null && uid != null) {
      // await _notificationService.triggerNewMessageNotification(
      // recipientId: senderId,
      // senderId: uid!,
      // senderName: chatRoomModel.name ?? 'User',
      // messageId: senderId ?? '',
      // );
      // }

      return result;
    } else {
      // Document does not exist, handle the error or create a new
      final result = await docRef.set(chatRoomModel.toMap());

      // Trigger local notification for recipient with duplicate prevention
      // if (senderId != null && uid != null) {
      // await _notificationService.triggerNewMessageNotification(
      // recipientId: senderId,
      // senderId: uid!,
      // senderName: chatRoomModel.name ?? 'User',
      // messageId: senderId ?? '',
      // );
      // }

      return result;
    }
  }

  Future chatListUid({
    ChatRoomModel? chatRoomModel,
  }) async {
    var senderId = chatRoomModel!.senderId;

    final docRef = _db
        .collection('ChatList')
        .doc(uid)
        .collection('Messages')
        .doc(senderId);
    final docSnapshot = await docRef.get();
    if (docSnapshot.exists) {
      // Document exists, update it
      final result = await docRef.update(chatRoomModel.updateToMap());

      // Trigger local notification for sender with duplicate prevention
      // if (senderId != null && uid != null) {
      // await _notificationService.triggerNewMessageNotification(
      // recipientId: senderId,
      // senderId: uid!,
      // senderName: chatRoomModel.name ?? 'User',
      // messageId: senderId ?? '',
      // );
      //}

      return result;
    } else {
      // Document does not exist, handle the error or create a new
      final result = await docRef.set(chatRoomModel.toMap());

      // Trigger local notification for sender with duplicate prevention
      // if (senderId != null && uid != null) {
      // await _notificationService.triggerNewMessageNotification(
      // recipientId: senderId,
      // senderId: uid!,
      // senderName: chatRoomModel.name ?? 'User',
      // messageId: senderId ?? '',
      // );
      // }

      return result;
    }
    // return _db
    // .collection('ChatList')
    // .doc(uid)
    // .collection('Messages')
    // .doc(id)
    // .set(chatRoomModel.toMap());
  }

  // Future updateRoom(
  // UpdateMessagesModel? chatRoomModel, String? senderId) async {
  // final docRef = _db
  // .collection('ChatList')
  // .doc(senderId)
  // .collection('Messages')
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
  // .collection('ChatList')
  // .doc(uid)
  // .collection('Messages')
  // .doc(senderId)
  // .update(chatRoomModel.toMapUpdate());
  // }

  Future chatRoom(
      {required MessagesModel messagesModel, String? senderId}) async {
    // var messages = messagesModel.messagesId;
    CollectionReference chatRoom = FirebaseFirestore.instance
        .collection('ChatRoom')
        .doc(senderId)
        .collection('Messages');

    final result = await chatRoom
        .doc(senderId)
        .collection('Messages')
        .add(messagesModel.toMap());

    // Trigger local notification for recipient with duplicate prevention
    if (senderId != null && uid != null) {
      await _notificationService.triggerNewMessageNotification(
        recipientId: senderId,
        senderId: uid!,
        senderName: 'User', // We don't have sender name in this context
        messageId: result.id,
      );
    }

    return result;
  }

//* Users Collection

  Future changeUser(ChangeUseModel userModel) async {
    final id = userModel.userId;
    AppLogger.debug('FirestoreService.changeUser called');
    AppLogger.debug('  - userId: $id');
    AppLogger.debug('  - isStoreOwner: ${userModel.isUser}');
    AppLogger.debug('  - Writing to: ChangeUser/$id');
    AppLogger.debug('  - Data: ${userModel.toMap()}');

    final result =
        await _db.collection('ChangeUser').doc(id).set(userModel.toMap());

    AppLogger.debug('  - ChangeUser document written successfully');
    return result;
  }

  Future updateChangeuser(
    ChangeUseModel userModel,
    bool isUser,
  ) async {
    final id = userModel.userId ?? await ReadCache.getString(key: 'uid');
    if (id == null) return;
    return _db
        .collection('ChangeUser')
        .doc(id)
        .set({'isStoreOwner': isUser}, SetOptions(merge: true));
  }

  /// Gets existing user data for validation and role switching (with caching)
  Future<Map<String, dynamic>?> getChangeUserData(String userId) async {
    try {
      // Check cache first
      final cacheKey = 'changeUser_$userId';
      if (_userDataCache.containsKey(cacheKey)) {
        final cacheTime = _cacheTimestamps[cacheKey] ?? 0;
        if (DateTime.now().millisecondsSinceEpoch - cacheTime <
            (_cacheDurationSeconds * 1000)) {
          return _userDataCache[cacheKey];
        }
      }

      final doc = await _db.collection('ChangeUser').doc(userId).get();
      if (doc.exists) {
        final data = doc.data();
        _userDataCache[cacheKey] = data ?? {};
        _cacheTimestamps[cacheKey] = DateTime.now().millisecondsSinceEpoch;
        return data;
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  /// Gets user profile data from User collection (with caching)
  Future<Map<String, dynamic>?> getUserData(String userId) async {
    try {
      // Check cache first
      final cacheKey = 'user_$userId';
      if (_userDataCache.containsKey(cacheKey)) {
        final cacheTime = _cacheTimestamps[cacheKey] ?? 0;
        if (DateTime.now().millisecondsSinceEpoch - cacheTime <
            (_cacheDurationSeconds * 1000)) {
          return _userDataCache[cacheKey];
        }
      }

      final doc = await _db.collection('User').doc(userId).get();
      if (doc.exists) {
        final data = doc.data();
        _userDataCache[cacheKey] = data ?? {};
        _cacheTimestamps[cacheKey] = DateTime.now().millisecondsSinceEpoch;
        return data;
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  /// Clear user data cache
  static void clearUserDataCache(String userId) {
    _userDataCache.remove('user_$userId');
    _userDataCache.remove('changeUser_$userId');
    _cacheTimestamps.remove('user_$userId');
    _cacheTimestamps.remove('changeUser_$userId');
  }

  Future saveStore(StoreModel userStore) async {
    final result =
        await _db.collection('Stores').doc(uid).set(userStore.toMap());

    // Trigger notification for store owner
    // if (uid != null) {
    // await _notificationService.sendNotification(
    // recipientId: uid!,
    // title: 'Store Created',
    // body:
    // 'Your store '${userStore.businessName}' has been created successfully',
    // type: NotificationType.newOrder, // Using newOrder as closest type
    // data: {
    // 'storeId': uid,
    // 'storeName': userStore.businessName,
    // 'type': 'storeCreated',
    // },
    // );
    // }

    return result;
  }

  Future setDelivery(DeliveryModel deliveryModel) {
    final String orderId = deliveryModel.orderNumber;
    return _db.collection('Deliveries').doc(orderId).set(deliveryModel.toMap());
  }

  /// Places a multi-product order as a single order document using DeliveryModel
  Future<bool> placeMultiOrder(DeliveryModel orderModel) async {
    try {
      // Debug logging
      AppLogger.debug('DEBUG: placeMultiOrder called with:');
      AppLogger.debug('  uid: $uid');
      AppLogger.debug('  orderNumber: ${orderModel.orderNumber}');
      AppLogger.debug('  storeIds: ${orderModel.storeIds}');
      AppLogger.debug('  items count: ${orderModel.items?.length ?? 0}');

      // Validate required fields
      if (uid == null || uid!.isEmpty) {
        AppLogger.debug('Error: userId is empty');
        return false;
      }
      if (orderModel.orderNumber.isEmpty) {
        AppLogger.debug('Error: orderNumber is empty');
        return false;
      }
      if (orderModel.storeIds.isEmpty) {
        AppLogger.debug('Error: no store IDs found');
        return false;
      }

      // Validate all store IDs are not empty
      for (String storeId in orderModel.storeIds) {
        if (storeId.isEmpty) {
          AppLogger.debug('Error: storeId is empty');
          return false;
        }
      }

      final batch = _db.batch();

      // Store in UserOrders collection
      final userOrderRef = _db
          .collection('UserOrders')
          .doc(uid)
          .collection('UserOrders')
          .doc(orderModel.orderNumber);
      batch.set(userOrderRef, orderModel.toMap());

      // Store in Deliveries collection
      final deliveryRef =
          _db.collection('Deliveries').doc(orderModel.orderNumber);
      batch.set(deliveryRef, orderModel.toMap());

      // Store in StoreOrders collection for each store
      for (String storeId in orderModel.storeIds) {
        final storeItems = orderModel.getItemsByStore(storeId);
        final storeOrderData = {
          ...orderModel.toMap(),
          'items': storeItems.map((item) => item.toMap()).toList(),
          'storeSpecificTotal': orderModel.getTotalForStore(storeId),
        };

        final storeOrderRef = _db
            .collection('StoreOrders')
            .doc(storeId)
            .collection('StoreOrders')
            .doc(orderModel.orderNumber);
        batch.set(storeOrderRef, storeOrderData);
      }

      // Commit all writes atomically
      await batch.commit();

      // Send notifications for each store
      for (String storeId in orderModel.storeIds) {
        await _notificationService.triggerNewOrderNotification(
          storeId: storeId,
          customerName: orderModel.userName,
          orderNumber: orderModel.orderNumber,
          totalAmount: orderModel.getTotalForStore(storeId),
        );
      }

      // Send notification to customer
      await _notificationService.sendNotification(
        recipientId: uid!,
        title: 'Order Placed Successfully',
        body:
            'Your order #${orderModel.orderNumber} with ${orderModel.items?.length ?? 1} items has been placed',
        type: NotificationType.newOrder,
        data: {
          'orderId': orderModel.orderNumber,
          'orderNumber': orderModel.orderNumber,
          'totalAmount': orderModel.totalAmount,
          'itemCount': orderModel.items?.length ?? 1,
          'type': 'multiOrderPlaced',
        },
      );

      return true;
    } catch (e) {
      AppLogger.debug('Error placing multi-order: $e');
      return false;
    }
  }

  /// Checks if any product in the list already has an order
  Future<List<String>> getExistingProductOrders(
    String userId,
    List<String> productIds,
  ) async {
    final List<String> existingProducts = [];

    for (String productId in productIds) {
      final exists = await orderExists(
        userId: userId,
        storeId: '', // We'll check across all stores
        productId: productId,
      );
      if (exists) {
        existingProducts.add(productId);
      }
    }

    return existingProducts;
  }

  Future<void> removeLike(String postId, String userId) async {
    try {
      await _db
          .collection('Likes')
          .doc(userId)
          .collection('Likes')
          .doc(postId)
          .delete();

      // for (var doc in querySnapshot.docs) {
      // await _db.collection('Likes').doc(doc.id).delete();
      // }
    } catch (e) {
      AppLogger.debug('Error removing like: $e');
      rethrow;
    }
  }

  Future addLike(String postId, String posterId, LikeModel likeModel) async {
    final result = await _db
        .collection('Likes')
        .doc(posterId)
        .collection('Likes')
        .doc(postId)
        .set(likeModel.toMap());

    // Trigger notification for post owner about new like
    if (uid != null) {
      await _notificationService.sendNotification(
        recipientId: posterId,
        title: 'New Like',
        body: 'Someone liked your post',
        type: NotificationType.newOrder, // Using newOrder as closest type
        data: {
          'postId': postId,
          'likerId': uid,
          'type': 'newLike',
        },
      );
    }

    return result;
  }

  /// Favorites API
  Future<void> addFavorite({
    required String userId,
    required FavoriteModel favorite,
  }) async {
    await _db
        .collection('Favorites')
        .doc(userId)
        .collection('Products')
        .doc(favorite.productId)
        .set(favorite.toMap());
  }

  Future<void> removeFavorite({
    required String userId,
    required String productId,
  }) async {
    await _db
        .collection('Favorites')
        .doc(userId)
        .collection('Products')
        .doc(productId)
        .delete();
  }

  Future<bool> isFavorite({
    required String userId,
    required String productId,
  }) async {
    final doc = await _db
        .collection('Favorites')
        .doc(userId)
        .collection('Products')
        .doc(productId)
        .get();
    return doc.exists;
  }

  Future<bool> toggleFavorite({
    required String userId,
    required FavoriteModel favorite,
  }) async {
    final already = await isFavorite(
      userId: userId,
      productId: favorite.productId,
    );
    if (already) {
      await removeFavorite(userId: userId, productId: favorite.productId);
      return false;
    } else {
      await addFavorite(userId: userId, favorite: favorite);
      return true;
    }
  }

  /// Favorite Stores API
  Future<void> addFavoriteStore({
    required String userId,
    required Map<String, dynamic> storeData,
  }) async {
    await _db
        .collection('Favorites')
        .doc(userId)
        .collection('Stores')
        .doc(storeData['storeId'])
        .set({
      ...storeData,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> removeFavoriteStore({
    required String userId,
    required String storeId,
  }) async {
    await _db
        .collection('Favorites')
        .doc(userId)
        .collection('Stores')
        .doc(storeId)
        .delete();
  }

  Future<bool> isFavoriteStore({
    required String userId,
    required String storeId,
  }) async {
    final doc = await _db
        .collection('Favorites')
        .doc(userId)
        .collection('Stores')
        .doc(storeId)
        .get();
    return doc.exists;
  }

  Future<bool> toggleFavoriteStore({
    required String userId,
    required Map<String, dynamic> storeData,
  }) async {
    final storeId = storeData['storeId'];
    final already = await isFavoriteStore(
      userId: userId,
      storeId: storeId,
    );
    if (already) {
      await removeFavoriteStore(userId: userId, storeId: storeId);
      return false;
    } else {
      await addFavoriteStore(userId: userId, storeData: storeData);
      return true;
    }
  }

  /// Offers API
  Future<String?> createOffer({
    required String storeId,
    required String productId,
    required String offerText,
  }) async {
    try {
      final doc = await _db
          .collection('Offers')
          .doc(uid)
          .collection('Offers')
          .doc(productId)
          .set({
        'storeId': storeId,
        'productId': productId,
        'offerText': offerText,
        'createdAt': FieldValue.serverTimestamp(),
        'createdBy': uid,
      });
      return productId;
    } catch (e) {
      AppLogger.debug('Error creating offer: $e');
      return null;
    }
  }

  /// Tables API for Coffee Shops
  Future<String?> createTable({
    required String tableId,
    required String tableNumber,
    required String storeId,
    String? qrCodeUrl,
    int? capacity,
    String? status,
    String? location,
    String? notes,
  }) async {
    try {
      if (uid == null || uid!.isEmpty) {
        AppLogger.debug('Error: userId is empty');
        return null;
      }

      final tableData = {
        'tableId': tableId,
        'tableNumber': tableNumber,
        'storeId': storeId,
        'qrCodeUrl': qrCodeUrl,
        'capacity': capacity,
        'status': status ?? 'available',
        'location': location,
        'notes': notes,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      };

      await _db
          .collection('tables')
          .doc(uid)
          .collection('tables')
          .doc(tableId)
          .set(tableData);

      return tableId;
    } catch (e) {
      AppLogger.debug('Error creating table: $e');
      return null;
    }
  }

  Future<bool> updateTable({
    required String tableId,
    String? tableNumber,
    String? qrCodeUrl,
    int? capacity,
    String? status,
    String? location,
    String? notes,
  }) async {
    try {
      if (uid == null || uid!.isEmpty) {
        AppLogger.debug('Error: userId is empty');
        return false;
      }

      final updateData = <String, dynamic>{
        'updatedAt': FieldValue.serverTimestamp(),
      };

      if (tableNumber != null) updateData['tableNumber'] = tableNumber;
      if (qrCodeUrl != null) updateData['qrCodeUrl'] = qrCodeUrl;
      if (capacity != null) updateData['capacity'] = capacity;
      if (status != null) updateData['status'] = status;
      if (location != null) updateData['location'] = location;
      if (notes != null) updateData['notes'] = notes;

      await _db
          .collection('tables')
          .doc(uid)
          .collection('tables')
          .doc(tableId)
          .update(updateData);

      return true;
    } catch (e) {
      AppLogger.debug('Error updating table: $e');
      return false;
    }
  }

  Future<bool> deleteTable(String tableId) async {
    try {
      if (uid == null || uid!.isEmpty) {
        AppLogger.debug('Error: userId is empty');
        return false;
      }

      await _db
          .collection('tables')
          .doc(uid)
          .collection('tables')
          .doc(tableId)
          .delete();

      return true;
    } catch (e) {
      AppLogger.debug('Error deleting table: $e');
      return false;
    }
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> getTables() {
    if (uid == null || uid!.isEmpty) {
      return const Stream.empty();
    }
    return _db
        .collection('tables')
        .doc(uid)
        .collection('tables')
        .orderBy('tableNumber')
        .snapshots();
  }

  Future<DocumentSnapshot<Map<String, dynamic>>?> getTableById(
      String tableId) async {
    try {
      if (uid == null || uid!.isEmpty) {
        return null;
      }
      return await _db
          .collection('tables')
          .doc(uid)
          .collection('tables')
          .doc(tableId)
          .get();
    } catch (e) {
      AppLogger.debug('Error getting table: $e');
      return null;
    }
  }

  Stream<DocumentSnapshot<Map<String, dynamic>>> getTableByIdStream(
      {required String userTableId, required String tableId}) {
    return _db
        .collection('tables')
        .doc(userTableId)
        .collection('tables')
        .doc(tableId)
        .snapshots();
  }

  // Future<void> updateLikeCount(
  // String postId, String posterId, int increment) async {
  // try {
  //  Update the like count in the Post collection - need to find the correct d//ocument first
  // final postSnapshot = await _db
  // .collection('Post')
  // .doc(posterId)
  // .collection('Post')
  // .doc(postId)
  // .update({'likeCount': increment - 1});
  // } catch (e) {
  // AppLogger.debug('Error updating like count: $e');
  // rethrow;
  // }

  // Stream<QuerySnapshot> getUser(String userName, String cate) {
  //   return FirebaseFirestore.instance
  //       .collection('User')
  //       .where('Name', isLessThanOrEqualTo: userName)
  //       .snapshots();
  // }

  // ///? Stores Collection

  // static Future<QuerySnapshot> searchUsers(String name) async {
  //   Future<QuerySnapshot> users = FirebaseFirestore.instance
  //       .collection('Stores')
  //       .where('businessName', isGreaterThanOrEqualTo: name)
  //       .get();

  //   return users;
  // }

  // Stream<QuerySnapshot<Map<String, dynamic>>> reviewStream(String? userId) {
  //   return FirebaseFirestore.instance
  //       .collection('Reviews')
  //       .doc(userId)
  //       .collection('Reviews')
  //       .snapshots();
  // }

  /// Update user profile with name, phone, and profile picture.
  /// This method performs image upload synchronously (awaited) so callers
  /// have the `photoUrl` available after completion.
  ///
  /// Accepts either a `File` (`profileImage`) for mobile or `Uint8List`
  /// (`profileImageBytes`) for web. If both provided, `profileImageBytes`
  /// takes precedence.
  Future<String?> updateUserProfile({
    required String userId,
    String? name,
    String? phone,
    File? profileImage,
    Uint8List? profileImageBytes,
    bool setProfileCompleted = false,
    Map<String, dynamic>? extraData,
    Function(double)? onProgress,
  }) async {
    try {
      Map<String, dynamic> updateData = {
        if (name != null) 'userName': name,
        if (phone != null) 'phone': phone,
        if (extraData != null) ...extraData,
        'updatedAt': FieldValue.serverTimestamp(),
      };

      // Handle Image: Upload once, compress before upload.
      if (profileImageBytes != null || profileImage != null) {
        try {
          // Rule: Use predictable storage path: users/{uid}/profile.jpg
          final Reference ref =
              FirebaseStorage.instance.ref('users/$userId/profile.jpg');
          UploadTask uploadTask;

          if (profileImageBytes != null) {
            uploadTask = ref.putData(
              profileImageBytes,
              SettableMetadata(contentType: 'image/jpeg'),
            );
          } else {
            uploadTask = ref.putFile(profileImage!);
          }

          // Report progress
          if (onProgress != null) {
            uploadTask.snapshotEvents.listen((event) {
              final progress =
                  (event.bytesTransferred / event.totalBytes) * 100;
              onProgress(progress);
            });
          }

          final TaskSnapshot snapshot = await uploadTask;
          final downloadUrl = await snapshot.ref.getDownloadURL();
          updateData['photoUrl'] = downloadUrl;
        } catch (e) {
          AppLogger.error('Image upload failed: $e');
          rethrow;
        }
      }

      if (setProfileCompleted) {
        updateData['profileCompleted'] = true;
        // Rules say: Do NOT re-read Firestore after write. Write once only.
        // We set createdAt only if it's likely a new user.
        updateData['createdAt'] = FieldValue.serverTimestamp();
      }

      AppLogger.debug('FirestoreService.updateUserProfile called');
      AppLogger.debug('  - userId: $userId');
      AppLogger.debug('  - Writing to: User/$userId');
      AppLogger.debug('  - Data: $updateData');

      await _db.collection('User').doc(userId).set(
            updateData,
            SetOptions(merge: true),
          );

      AppLogger.debug('  - User document updated successfully');

      // Also update Firebase Auth displayName (non-blocking)
      if (auth.currentUser != null && name != null) {
        unawaited(
          auth.currentUser!.updateDisplayName(name).catchError((e) {
            AppLogger.debug('Could not update Firebase Auth profile: $e');
          }),
        );
      }
    } catch (e) {
      AppLogger.error('Error updating user profile: $e');
      rethrow;
    }
    return null;
  }

  /// Get user profile document
  Future<DocumentSnapshot<Map<String, dynamic>>> getUserProfile(
    String userId,
  ) async {
    return await _db.collection('User').doc(userId).get();
  }

  /// Delete user profile picture
  Future<void> deleteProfilePicture(String userId) async {
    try {
      // Delete from storage
      await FirebaseStorage.instance
          .ref('users/$userId/profile_picture')
          .delete();

      // Remove URL from Firestore
      await _db.collection('User').doc(userId).update({
        'photoUrl': FieldValue.delete(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      AppLogger.error('Failed to delete profile picture: $e');
      rethrow;
    }
  }
}
