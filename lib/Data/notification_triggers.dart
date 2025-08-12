import 'package:cloud_firestore/cloud_firestore.dart';

import '../Models/messages_model.dart';
import '../Models/notification_model.dart';
import '../Models/order.dart';
import '../helpers/app_logger.dart';
import 'notification_service.dart';

class NotificationTriggers {
  static final NotificationTriggers _instance =
      NotificationTriggers._internal();
  factory NotificationTriggers() => _instance;
  NotificationTriggers._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final NotificationService _notificationService = NotificationService();

  /// Set up listeners for real-time notifications
  void setupNotificationListeners() {
    _setupOrderListeners();
    _setupMessageListeners();
  }

  /// Set up listeners for new orders
  void _setupOrderListeners() {
    _firestore.collection('StoreOrder').snapshots().listen((snapshot) {
      for (final change in snapshot.docChanges) {
        if (change.type == DocumentChangeType.added) {
          _handleNewOrder(change.doc.data() as Map<String, dynamic>);
        }
      }
    });
  }

  /// Set up listeners for new messages
  void _setupMessageListeners() {
    _firestore.collection('ChatList').snapshots().listen((snapshot) {
      for (final change in snapshot.docChanges) {
        if (change.type == DocumentChangeType.added) {
          _handleNewMessage(change.doc.data() as Map<String, dynamic>);
        }
      }
    });
  }

  /// Handle new order notification
  Future<void> _handleNewOrder(Map<String, dynamic> orderData) async {
    try {
      final order = OrderModel.fromMap(orderData);
      final storeOwnerId = order.storeId;

      // Get store owner's notification settings
      final settings =
          await _notificationService.getNotificationSettings(storeOwnerId);

      if (settings?.newOrderNotifications == true) {
        // Get customer information
        final customerName = order.userName;

        // Create product summary
        final productSummary = '${order.productName} - ${order.productPrice}';

        await _notificationService.sendNotification(
          recipientId: storeOwnerId,
          title: 'New Order Received',
          body: 'Order #${order.orderId} from $customerName: $productSummary',
          type: NotificationType.newOrder,
          data: {
            'type': 'newOrder',
            'orderId': order.orderId,
            'customerName': customerName,
            'productSummary': productSummary,
            'productName': order.productName,
            'productPrice': order.productPrice,
            'customerId':
                order.userName, // Using userName as customer identifier
          },
        );
      }
    } catch (e) {
      AppLogger.debug('Error handling new order notification: $e');
    }
  }

  /// Handle new message notification
  Future<void> _handleNewMessage(Map<String, dynamic> messageData) async {
    try {
      final message = MessagesModel.fromMap(messageData);
      final senderId = messageData['senderId'] as String?;

      if (senderId == null) return;

      // Get sender information
      final senderDoc = await _firestore.collection('User').doc(senderId).get();
      final senderName = senderDoc.data()?['userName'] ?? 'User';

      // Determine recipient (store owner or customer)
      String recipientId;
      bool isStoreMessage;

      // Check if this is a message to a store
      final roomDoc =
          await _firestore.collection('chatRooms').doc(message.roomId).get();
      final roomData = roomDoc.data();

      if (roomData != null) {
        final storeId = roomData['storeId'] as String?;
        if (storeId != null) {
          // Message to store owner
          recipientId = storeId;
          isStoreMessage = true;
        } else {
          // Message to customer
          recipientId = roomData['customerId'] as String? ?? '';
          isStoreMessage = false;
        }
      } else {
        return; // Invalid room
      }

      // Get recipient's notification settings
      final settings =
          await _notificationService.getNotificationSettings(recipientId);

      if (settings?.newMessageNotifications == true) {
        final messageLength = message.message?.length ?? 0;
        final messageSnippet = messageLength > 50
            ? '${message.message!.substring(0, 50)}...'
            : message.message ?? '';

        await _notificationService.sendNotification(
          recipientId: recipientId,
          title:
              isStoreMessage ? 'New Message from $senderName' : 'Store Message',
          body: messageSnippet,
          type: NotificationType.newMessage,
          data: {
            'type': 'newMessage',
            'senderId': senderId,
            'senderName': senderName,
            'messageSnippet': messageSnippet,
            'messageId': message.roomId,
            'isStoreMessage': isStoreMessage,
          },
        );
      }
    } catch (e) {
      AppLogger.debug('Error handling new message notification: $e');
    }
  }

  /// Send order status update notification
  Future<void> sendOrderStatusUpdate({
    required String orderId,
    required String customerId,
    required String status,
    required String storeName,
  }) async {
    try {
      // Get customer's notification settings
      final settings =
          await _notificationService.getNotificationSettings(customerId);

      if (settings?.orderStatusNotifications == true) {
        await _notificationService.sendNotification(
          recipientId: customerId,
          title: 'Order Status Updated',
          body: 'Your order #$orderId from $storeName is now $status',
          type: NotificationType.orderStatusUpdate,
          data: {
            'type': 'orderStatusUpdate',
            'orderId': orderId,
            'status': status,
            'storeName': storeName,
          },
        );
      }
    } catch (e) {
      AppLogger.debug('Error sending order status update notification: $e');
    }
  }

  /// Send daily summary notification
  Future<void> sendDailySummary({
    required String storeOwnerId,
    required DateTime date,
  }) async {
    try {
      // Get store owner's notification settings
      final settings =
          await _notificationService.getNotificationSettings(storeOwnerId);

      if (settings?.dailySummaryNotifications == true) {
        // Calculate daily statistics
        final startOfDay = DateTime(date.year, date.month, date.day);
        final endOfDay = startOfDay.add(const Duration(days: 1));

        // Count new orders
        final ordersSnapshot = await _firestore
            .collection('StoreOrder')
            .where('storeId', isEqualTo: storeOwnerId)
            .where('createdAt', isGreaterThanOrEqualTo: startOfDay)
            .where('createdAt', isLessThan: endOfDay)
            .get();

        final totalOrders = ordersSnapshot.docs.length;

        // Count new messages
        final messagesSnapshot = await _firestore
            .collection('ChatList')
            .where('storeId', isEqualTo: storeOwnerId)
            .where('createdAt', isGreaterThanOrEqualTo: startOfDay)
            .where('createdAt', isLessThan: endOfDay)
            .get();

        final totalMessages = messagesSnapshot.docs.length;

        if (totalOrders > 0 || totalMessages > 0) {
          await _notificationService.sendNotification(
            recipientId: storeOwnerId,
            title: 'Daily Summary',
            body:
                'You received $totalOrders new orders and $totalMessages new messages today',
            type: NotificationType.dailySummary,
            data: {
              'type': 'dailySummary',
              'totalOrders': totalOrders,
              'totalMessages': totalMessages,
              'date': date.toIso8601String(),
            },
          );
        }
      }
    } catch (e) {
      AppLogger.debug('Error sending daily summary notification: $e');
    }
  }

  /// Manually trigger a new order notification (for testing)
  Future<void> triggerNewOrderNotification({
    required String storeOwnerId,
    required String orderId,
    required String customerName,
    required String productSummary,
  }) async {
    await _notificationService.sendNotification(
      recipientId: storeOwnerId,
      title: 'New Order Received',
      body: 'Order #$orderId from $customerName: $productSummary',
      type: NotificationType.newOrder,
      data: {
        'type': 'newOrder',
        'orderId': orderId,
        'customerName': customerName,
        'productSummary': productSummary,
      },
    );
  }

  /// Manually trigger a new message notification (for testing)
  Future<void> triggerNewMessageNotification({
    required String recipientId,
    required String senderName,
    required String messageSnippet,
    required String messageId,
  }) async {
    await _notificationService.sendNotification(
      recipientId: recipientId,
      title: 'New Message from $senderName',
      body: messageSnippet,
      type: NotificationType.newMessage,
      data: {
        'type': 'newMessage',
        'senderName': senderName,
        'messageSnippet': messageSnippet,
        'messageId': messageId,
      },
    );
  }

  /// Set up scheduled daily summaries
  void setupDailySummaries() {
    // This would typically be handled by a server-side cron job
    // For now, we'll just log that this should be implemented
    AppLogger.debug(
        'Daily summaries should be implemented with a server-side cron job');
  }

  /// Clean up old notifications
  Future<void> cleanupOldNotifications() async {
    try {
      final thirtyDaysAgo = DateTime.now().subtract(const Duration(days: 30));

      final oldNotifications = await _firestore
          .collection('notifications')
          .where('createdAt', isLessThan: Timestamp.fromDate(thirtyDaysAgo))
          .get();

      final batch = _firestore.batch();
      for (final doc in oldNotifications.docs) {
        batch.delete(doc.reference);
      }

      await batch.commit();
      AppLogger.debug(
          'Cleaned up ${oldNotifications.docs.length} old notifications');
    } catch (e) {
      AppLogger.debug('Error cleaning up old notifications: $e');
    }
  }
}


