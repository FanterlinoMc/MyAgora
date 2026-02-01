import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:uuid/uuid.dart';

import '../Models/notification_model.dart';
import '../helpers/app_logger.dart';
import '../helpers/notification_permissions.dart';
import 'notification_service.dart';

class LocalNotificationService {
  static final LocalNotificationService _instance =
      LocalNotificationService._internal();
  factory LocalNotificationService() => _instance;
  LocalNotificationService._internal();

  final FlutterLocalNotificationsPlugin _flutterLocalNotificationsPlugin =
      FlutterLocalNotificationsPlugin();

  FirebaseFirestore get _firestore => FirebaseFirestore.instance;

  final Uuid _uuid = const Uuid();

  FirebaseAuth get _auth => FirebaseAuth.instance;

  // Collection names
  static const String _userCollection = 'User';
  static const String _notificationCollection = 'Notifications';

  // Notification channel IDs
  static const String _highImportanceChannelId = 'high_importance_channel';
  static const String _defaultChannelId = 'default_channel';

  Future<void> initialize() async {
    try {
      AppLogger.debug('🔧 Initializing Local Notification Service...');

      // Initialize settings for Android
      const AndroidInitializationSettings initializationSettingsAndroid =
          AndroidInitializationSettings('@mipmap/ic_launcher');

      // Initialize settings for iOS
      const DarwinInitializationSettings initializationSettingsIOS =
          DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
      );

      // Initialize settings
      const InitializationSettings initializationSettings =
          InitializationSettings(
        android: initializationSettingsAndroid,
        iOS: initializationSettingsIOS,
      );

      // Initialize the plugin
      await _flutterLocalNotificationsPlugin.initialize(
        initializationSettings,
        onDidReceiveNotificationResponse: _onNotificationTapped,
      );

      // Create notification channels for Android
      await _createNotificationChannels();

      AppLogger.debug('✅ Local Notification Service initialized successfully!');
    } catch (e) {
      AppLogger.debug('❌ Local Notification initialization error: $e');
    }
  }

  /// Request notification permissions (via UI) and initialize Firebase Messaging
  /// This method defers heavy FCM setup until the user grants permission.
  Future<bool> requestPermissionAndInitFcm(BuildContext context) async {
    try {
      final granted =
          await NotificationPermissions().initializePermissions(context);

      if (granted) {
        // Initialize server-synced notification service (FCM handlers, token save)
        await NotificationService().initialize();
        AppLogger.debug('✅ FCM initialized after permission granted');
        return true;
      } else {
        AppLogger.debug(
            'ℹ️ FCM not initialized because permission was not granted');
        return false;
      }
    } catch (e) {
      AppLogger.debug('❌ Error during FCM permission/init: $e');
      return false;
    }
  }

  Future<void> _createNotificationChannels() async {
    // High importance channel for orders and messages
    const AndroidNotificationChannel highImportanceChannel =
        AndroidNotificationChannel(
      _highImportanceChannelId,
      'High Importance Notifications',
      description:
          'This channel is used for important notifications like new orders and messages.',
      importance: Importance.high,
      playSound: true,
      enableVibration: true,
      enableLights: true,
    );

    // Default channel for other notifications
    const AndroidNotificationChannel defaultChannel =
        AndroidNotificationChannel(
      _defaultChannelId,
      'Default Notifications',
      description: 'This channel is used for general notifications.',
      importance: Importance.defaultImportance,
      playSound: true,
      enableVibration: true,
    );

    await _flutterLocalNotificationsPlugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(highImportanceChannel);

    await _flutterLocalNotificationsPlugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(defaultChannel);
  }

  void _onNotificationTapped(NotificationResponse response) {
    AppLogger.debug('Notification tapped: ${response.payload}');

    // Parse the payload and navigate accordingly
    if (response.payload != null) {
      final data = _parseNotificationPayload(response.payload!);
      _handleNotificationNavigation(data);
    }
  }

  Map<String, dynamic> _parseNotificationPayload(String payload) {
    try {
      // Simple payload parsing - you can make this more sophisticated
      final parts = payload.split('|');
      final Map<String, dynamic> data = {};

      for (final part in parts) {
        final keyValue = part.split(':');
        if (keyValue.length == 2) {
          data[keyValue[0]] = keyValue[1];
        }
      }

      return data;
    } catch (e) {
      AppLogger.debug('Error parsing notification payload: $e');
      return {};
    }
  }

  void _handleNotificationNavigation(Map<String, dynamic> data) {
    final type = data['type'];
    final orderId = data['orderId'];
    final messageId = data['messageId'];

    switch (type) {
      case 'newOrder':
        if (orderId != null) {
          _navigateToOrderDetail(orderId);
        }
        break;
      case 'newMessage':
        if (messageId != null) {
          _navigateToChat(messageId);
        }
        break;
      case 'orderStatusUpdate':
        if (orderId != null) {
          _navigateToOrderDetail(orderId);
        }
        break;
    }
  }

  void _navigateToOrderDetail(String orderId) {
    // Hook for navigation; UI layer handles actual route
    AppLogger.debug('Navigate to order detail: $orderId');
  }

  void _navigateToChat(String messageId) {
    // Hook for navigation; UI layer handles actual route
    AppLogger.debug('Navigate to chat: $messageId');
  }

  Future<void> showNotification({
    required String title,
    required String body,
    required NotificationType type,
    Map<String, dynamic>? data,
    String? payload,
  }) async {
    try {
      // Determine channel based on notification type
      String channelId = _defaultChannelId;
      if (type == NotificationType.newOrder ||
          type == NotificationType.newMessage) {
        channelId = _highImportanceChannelId;
      }

      // Create payload for navigation
      final notificationPayload = payload ?? _createPayload(type, data);

      // Show the notification
      await _flutterLocalNotificationsPlugin.show(
        _uuid.v4().hashCode, // Unique ID for each notification
        title,
        body,
        NotificationDetails(
          android: AndroidNotificationDetails(
            channelId,
            channelId == _highImportanceChannelId
                ? 'High Importance Notifications'
                : 'Default Notifications',
            channelDescription: 'Notification channel',
            importance: Importance.high,
            priority: Priority.high,
            showWhen: true,
            enableVibration: true,
            playSound: true,
            icon: '@mipmap/ic_launcher',
          ),
          iOS: const DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
          ),
        ),
        payload: notificationPayload,
      );

      // Trigger haptic feedback
      await HapticFeedback.lightImpact();

      AppLogger.debug('✅ Local notification shown: $title');
    } catch (e) {
      AppLogger.debug('❌ Error showing local notification: $e');
    }
  }

  String _createPayload(NotificationType type, Map<String, dynamic>? data) {
    final List<String> payloadParts = ['type:${type.name}'];

    if (data != null) {
      data.forEach((key, value) {
        if (value != null) {
          payloadParts.add('$key:$value');
        }
      });
    }

    return payloadParts.join('|');
  }

  Future<void> sendNotification({
    required String recipientId,
    required String title,
    required String body,
    required NotificationType type,
    Map<String, dynamic>? data,
  }) async {
    try {
      // Show local notification immediately
      await showNotification(
        title: title,
        body: body,
        type: type,
        data: data,
      );

      // Save to Firestore for persistence
      await _saveNotificationToFirestore(
        title: title,
        body: body,
        type: type,
        data: data ?? {},
        recipientId: recipientId,
      );

      AppLogger.debug('✅ Notification sent and saved: $title');
    } catch (e) {
      AppLogger.debug('❌ Error sending notification: $e');
    }
  }

  Future<void> _saveNotificationToFirestore({
    required String title,
    required String body,
    required NotificationType type,
    required Map<String, dynamic> data,
    required String recipientId,
  }) async {
    // Check for duplicate notification within the last 5 minutes
    final fiveMinutesAgo =
        Timestamp.fromDate(DateTime.now().subtract(const Duration(minutes: 5)));

    final existingNotifications = await _firestore
        .collection(_notificationCollection)
        .where('recipientId', isEqualTo: recipientId)
        .where('type', isEqualTo: type.name)
        .where('createdAt', isGreaterThan: fiveMinutesAgo)
        .get();

    // Check if a similar notification already exists
    bool isDuplicate = false;
    for (final doc in existingNotifications.docs) {
      final existingData = doc.data()['data'] as Map<String, dynamic>?;
      if (existingData != null) {
        // Check for order duplicates
        if (type == NotificationType.newOrder && data['orderId'] != null) {
          if (existingData['orderId'] == data['orderId']) {
            isDuplicate = true;
            break;
          }
        }
        // Check for message duplicates
        else if (type == NotificationType.newMessage &&
            data['messageId'] != null) {
          if (existingData['messageId'] == data['messageId']) {
            isDuplicate = true;
            break;
          }
        }
        // Check for order status update duplicates
        else if (type == NotificationType.orderStatusUpdate &&
            data['orderId'] != null) {
          if (existingData['orderId'] == data['orderId'] &&
              existingData['status'] == data['status']) {
            isDuplicate = true;
            break;
          }
        }
      }
    }

    if (isDuplicate) {
      AppLogger.debug('⚠️ Duplicate notification prevented: $title');
      return;
    }

    final notification = NotificationModel(
      id: _uuid.v4(),
      title: title,
      body: body,
      type: type,
      data: data,
      recipientId: recipientId,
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

    AppLogger.debug('✅ Notification saved to Firestore: $title');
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

  // Test notification method
  Future<void> testNotificationSystem() async {
    final user = _auth.currentUser;
    if (user != null) {
      AppLogger.debug(
          '🧪 Testing local notification system for user: ${user.uid}');
      await triggerTestNotification(user.uid);
      AppLogger.debug('✅ Test notification sent to user: ${user.uid}');
    } else {
      AppLogger.debug('❌ No user logged in for test notification');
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
        body: 'New order from $customerName - Order #$orderNumber',
        type: NotificationType.newOrder,
        data: {
          'recipientId': storeId,
          'customerName': customerName,
          'orderNumber': orderNumber,
          'totalAmount': totalAmount,
          'orderId':
              orderNumber, // Use orderNumber as orderId for duplicate prevention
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

  // Cancel all notifications
  Future<void> cancelAllNotifications() async {
    await _flutterLocalNotificationsPlugin.cancelAll();
    AppLogger.debug('✅ All notifications cancelled');
  }

  // Cancel specific notification
  Future<void> cancelNotification(int id) async {
    await _flutterLocalNotificationsPlugin.cancel(id);
    AppLogger.debug('✅ Notification cancelled: $id');
  }
}
