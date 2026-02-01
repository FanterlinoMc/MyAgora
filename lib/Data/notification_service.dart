import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart';
import 'package:firebase_messaging/firebase_messaging.dart' as fcm;
import 'package:uuid/uuid.dart';

import '../Models/notification_model.dart';
import '../helpers/app_logger.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final fcm.FirebaseMessaging _fcm = fcm.FirebaseMessaging.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final Uuid _uuid = const Uuid();
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Collection names from firestore_service.dart
  static const String _userCollection = 'User';
  static const String _notificationCollection = 'Notifications';

  Future<void> initialize() async {
    try {
      AppLogger.debug('🔧 Initializing Notification Service...');

      // Request permission
      final settings = await _fcm.requestPermission(
        alert: true,
        badge: true,
        sound: true,
        provisional: false,
        criticalAlert: true,
      );

      AppLogger.debug(
          '📱 FCM Permission status: ${settings.authorizationStatus}');

      if (settings.authorizationStatus == fcm.AuthorizationStatus.authorized ||
          settings.authorizationStatus == fcm.AuthorizationStatus.provisional) {
        // Get FCM token
        final token = await _fcm.getToken();
        AppLogger.debug('🔑 FCM Token: $token');

        // Save token to Firestore
        await _saveTokenToFirestore(token);

        // Set up message handlers
        _setupMessageHandlers();

        // Set up token refresh listener
        _fcm.onTokenRefresh.listen(_saveTokenToFirestore);

        AppLogger.debug('✅ Notification Service initialized successfully!');
        AppLogger.debug('');
        AppLogger.debug('🎯 TO TEST NOTIFICATIONS:');
        AppLogger.debug('1. Use the test button in the app');
        AppLogger.debug('2. Or trigger notifications from user actions');
        AppLogger.debug('3. Check your phone for notifications');
        AppLogger.debug('');
      } else {
        AppLogger.debug('❌ FCM Permission denied');
        AppLogger.debug(
            '💡 Go to Android Settings > Apps > Your App > Notifications > Enable');
      }
    } catch (e) {
      AppLogger.debug('❌ Notification initialization error: $e');
    }
  }

  Future<void> _saveTokenToFirestore(String? token) async {
    if (token == null) return;

    final user = _auth.currentUser;
    if (user != null) {
      // Save to User collection (as used in firestore_service.dart)
      await _firestore.collection(_userCollection).doc(user.uid).update({
        'fcmToken': token,
        'lastTokenUpdate': FieldValue.serverTimestamp(),
        'notificationEnabled': true,
      });
      AppLogger.debug('FCM token saved to Firestore for user: ${user.uid}');
    }
  }

  void _setupMessageHandlers() {
    // Handle foreground messages
    fcm.FirebaseMessaging.onMessage.listen(_handleForegroundMessage);

    // Handle when app is opened from notification
    fcm.FirebaseMessaging.onMessageOpenedApp.listen(_handleMessageOpenedApp);

    // Handle initial message if app was opened from notification
    _fcm.getInitialMessage().then((message) {
      if (message != null) {
        _handleMessageOpenedApp(message);
      }
    });
  }

  Future<void> _handleForegroundMessage(fcm.RemoteMessage message) async {
    AppLogger.debug('Handling foreground message: ${message.messageId}');

    final notification = message.notification;
    final data = message.data;

    if (notification != null) {
      // Save notification to Firestore
      await _saveNotificationToFirestore(
        title: notification.title ?? 'New Notification',
        body: notification.body ?? '',
        data: data,
        type: _getNotificationTypeFromData(data),
      );

      // Notify the user through a haptic action
      await HapticFeedback.heavyImpact();
    }
  }

  void _handleNotificationTap(Map<String, dynamic> data) {
    final type = data['type'] as String?;
    final orderId = data['orderId'] as String?;
    final messageId = data['messageId'] as String?;

    // Navigate based on notification type
    switch (type) {
      case 'newOrder':
        if (orderId != null) {
          // Navigate to order detail page
          _navigateToOrderDetail(orderId);
        }
        break;
      case 'newMessage':
        if (messageId != null) {
          // Navigate to chat screen
          _navigateToChat(messageId);
        }
        break;
      case 'orderStatusUpdate':
        if (orderId != null) {
          // Navigate to order detail page
          _navigateToOrderDetail(orderId);
        }
        break;
    }
  }

  void _navigateToOrderDetail(String orderId) {
    // Hook for navigation; the UI layer handles actual routing
    AppLogger.debug('Navigate to order detail: $orderId');
  }

  void _navigateToChat(String messageId) {
    // Hook for navigation; the UI layer handles actual routing
    AppLogger.debug('Navigate to chat: $messageId');
  }

  void _handleMessageOpenedApp(fcm.RemoteMessage message) {
    AppLogger.debug('Message opened app: ${message.messageId}');
    _handleNotificationTap(message.data);
  }

  NotificationType _getNotificationTypeFromData(Map<String, dynamic> data) {
    final type = data['type'] as String?;
    switch (type) {
      case 'newOrder':
        return NotificationType.newOrder;
      case 'newMessage':
        return NotificationType.newMessage;
      case 'orderStatusUpdate':
        return NotificationType.orderStatusUpdate;
      case 'dailySummary':
        return NotificationType.dailySummary;
      default:
        return NotificationType.newOrder;
    }
  }

  Future<void> _saveNotificationToFirestore({
    required String title,
    required String body,
    required Map<String, dynamic> data,
    required NotificationType type,
  }) async {
    final user = _auth.currentUser;
    if (user == null) return;

    final notification = NotificationModel(
      id: _uuid.v4(),
      title: title,
      body: body,
      type: type,
      data: data,
      recipientId: user.uid,
      senderId: data['senderId'],
      createdAt: Timestamp.now(),
      orderId: data['orderId'],
      messageId: data['messageId'],
      customerName: data['customerName'],
      productSummary: data['productSummary'],
    );

    await _firestore
        .collection(_notificationCollection)
        .doc(notification.id)
        .set(notification.toMap());
  }

  Stream<List<NotificationModel>> getNotificationsStream(String userId) {
    return _firestore
        .collection(_notificationCollection)
        .where('recipientId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .limit(50)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => NotificationModel.fromMap(doc.data()))
              .toList(),
        );
  }

  Stream<int> getUnreadCountStream(String userId) {
    return _firestore
        .collection(_notificationCollection)
        .where('recipientId', isEqualTo: userId)
        .where('isRead', isEqualTo: false)
        .snapshots()
        .map((snapshot) => snapshot.docs.length);
  }

  Future<void> markNotificationAsRead(String notificationId) async {
    await _firestore
        .collection(_notificationCollection)
        .doc(notificationId)
        .update({
      'isRead': true,
    });
  }

  Future<void> markAllNotificationsAsRead(String userId) async {
    final batch = _firestore.batch();
    final notifications = await _firestore
        .collection(_notificationCollection)
        .where('recipientId', isEqualTo: userId)
        .where('isRead', isEqualTo: false)
        .get();

    for (final doc in notifications.docs) {
      batch.update(doc.reference, {'isRead': true});
    }

    await batch.commit();
  }

  Future<void> deleteNotification(String notificationId) async {
    await _firestore
        .collection(_notificationCollection)
        .doc(notificationId)
        .delete();
  }

  Future<void> sendNotification({
    required String recipientId,
    required String title,
    required String body,
    required NotificationType type,
    Map<String, dynamic>? data,
  }) async {
    try {
      // Get recipient's FCM token
      final recipientDoc =
          await _firestore.collection(_userCollection).doc(recipientId).get();
      final fcmToken = recipientDoc.data()?['fcmToken'] as String?;

      if (fcmToken != null) {
        // Send FCM notification
        await _sendFCMNotification(
          token: fcmToken,
          title: title,
          body: body,
          data: data ?? {},
        );
      }

      // Save to Firestore
      final notification = NotificationModel(
        id: _uuid.v4(),
        title: title,
        body: body,
        type: type,
        data: data ?? {},
        recipientId: recipientId,
        createdAt: Timestamp.now(),
        orderId: data?['orderId'],
        messageId: data?['messageId'],
        customerName: data?['customerName'],
        productSummary: data?['productSummary'],
      );

      await _firestore
          .collection(_notificationCollection)
          .doc(notification.id)
          .set(notification.toMap());
    } catch (e) {
      AppLogger.debug('Error sending notification: $e');
    }
  }

  Future<void> _sendFCMNotification({
    required String token,
    required String title,
    required String body,
    required Map<String, dynamic> data,
  }) async {
    try {
      // Use the deployed Firebase Function
      final functions = FirebaseFunctions.instanceFor(region: 'us-central1');

      AppLogger.debug('🔔 Sending FCM notification via Firebase Function...');
      AppLogger.debug('📱 Token: $token');
      AppLogger.debug('📝 Title: $title');
      AppLogger.debug('📄 Body: $body');
      AppLogger.debug('📊 Data: $data');

      // Get the recipient ID from the data or use the current user
      final recipientId = data['recipientId'] ?? _auth.currentUser?.uid;

      final result =
          await functions.httpsCallable('sendTestNotification').call({
        'recipientId': recipientId,
        'title': title,
        'body': body,
        'data': data,
      });

      AppLogger.debug('✅ Notification sent successfully: ${result.data}');
    } catch (e) {
      AppLogger.debug('❌ Error sending FCM notification: $e');
      AppLogger.debug('💡 Make sure Firebase Functions are deployed');
    }
  }

  Future<NotificationSettings?> getNotificationSettings(String userId) async {
    final doc =
        await _firestore.collection('notificationSettings').doc(userId).get();
    if (doc.exists) {
      return NotificationSettings.fromMap(doc.data()!);
    }
    return null;
  }

  Future<void> updateNotificationSettings(NotificationSettings settings) async {
    await _firestore
        .collection('notificationSettings')
        .doc(settings.userId)
        .set(settings.toMap());
  }

  // Method to test notification system with current user
  Future<void> testNotificationSystem() async {
    final user = _auth.currentUser;
    if (user != null) {
      AppLogger.debug('🧪 Testing notification system for user: ${user.uid}');
      await triggerTestNotification(user.uid);
      AppLogger.debug('✅ Test notification sent to user: ${user.uid}');
      AppLogger.debug(
          '📱 Check the debug console above for FCM token and instructions');
    } else {
      AppLogger.debug('❌ No user logged in for test notification');
      AppLogger.debug('💡 Please log in to test notifications');
    }
  }

  // Manual notification triggers for user actions
  Future<void> triggerNewOrderNotification({
    required String storeId,
    required String customerName,
    required String orderNumber,
    required double totalAmount,
  }) async {
    try {
      await sendNotification(
        recipientId: storeId,
        title: 'New Order Received',
        body: 'New order from $customerName',
        type: NotificationType.newOrder,
        data: {
          'recipientId': storeId,
          'customerName': customerName,
          'orderNumber': orderNumber,
          'totalAmount': totalAmount,
          'type': 'newOrder',
        },
      );
      AppLogger.debug('✅ New order notification sent to store: $storeId');
    } catch (e) {
      AppLogger.debug('❌ Error sending new order notification: $e');
    }
  }

  Future<void> triggerOrderStatusUpdateNotification({
    required String customerId,
    required String orderNumber,
    required String status,
    required String orderId,
  }) async {
    try {
      await sendNotification(
        recipientId: customerId,
        title: 'Order Status Updated',
        body: 'Your order #$orderNumber is now $status',
        type: NotificationType.orderStatusUpdate,
        data: {
          'recipientId': customerId,
          'orderId': orderId,
          'orderNumber': orderNumber,
          'status': status,
          'type': 'orderStatusUpdate',
        },
      );
      AppLogger.debug(
          '✅ Order status update notification sent to customer: $customerId');
    } catch (e) {
      AppLogger.debug('❌ Error sending order status update notification: $e');
    }
  }

  Future<void> triggerNewMessageNotification({
    required String recipientId,
    required String senderId,
    required String senderName,
    required String messageId,
  }) async {
    try {
      await sendNotification(
        recipientId: recipientId,
        title: 'New Message',
        body: 'New message from $senderName',
        type: NotificationType.newMessage,
        data: {
          'recipientId': recipientId,
          'messageId': messageId,
          'senderId': senderId,
          'senderName': senderName,
          'type': 'newMessage',
        },
      );
      AppLogger.debug('✅ New message notification sent to: $recipientId');
    } catch (e) {
      AppLogger.debug('❌ Error sending new message notification: $e');
    }
  }

  Future<void> triggerTestNotification(String recipientId) async {
    try {
      await sendNotification(
        recipientId: recipientId,
        title: 'Test Notification',
        body: 'This is a test notification from the app',
        type: NotificationType.dailySummary,
        data: {
          'recipientId': recipientId,
          'type': 'test',
          'timestamp': DateTime.now().toIso8601String(),
        },
      );
      AppLogger.debug('✅ Test notification sent to: $recipientId');
    } catch (e) {
      AppLogger.debug('❌ Error sending test notification: $e');
    }
  }
}

// Background message handler
@pragma('vm:entry-point')
Future<void> _handleBackgroundMessage(fcm.RemoteMessage message) async {
  AppLogger.debug('Handling background message: ${message.messageId}');

  // Save notification to Firestore even when app is in background
  final notificationService = NotificationService();
  final notification = message.notification;
  final data = message.data;

  if (notification != null) {
    await notificationService._saveNotificationToFirestore(
      title: notification.title ?? 'New Notification',
      body: notification.body ?? '',
      data: data,
      type: notificationService._getNotificationTypeFromData(data),
    );
  }
}
