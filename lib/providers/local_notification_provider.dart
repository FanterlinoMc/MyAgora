import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../Data/local_notification_service.dart';
import '../Models/notification_model.dart';

// Provider for LocalNotificationService instance
final localNotificationServiceProvider =
    Provider<LocalNotificationService>((ref) {
  return LocalNotificationService();
});

// Provider for notification streams
final userNotificationsProvider =
    StreamProvider.family<List<NotificationModel>, String>((ref, userId) {
  final notificationService = ref.watch(localNotificationServiceProvider);
  return notificationService.getNotificationsStream(userId);
});

// Provider for unread notification count
final unreadNotificationsCountProvider =
    StreamProvider.family<int, String>((ref, userId) {
  final notificationService = ref.watch(localNotificationServiceProvider);
  return notificationService.getUnreadCountStream(userId);
});

// Provider for notification actions
final notificationActionsProvider = Provider<NotificationActions>((ref) {
  final notificationService = ref.watch(localNotificationServiceProvider);
  return NotificationActions(notificationService);
});

// Notification actions class
class NotificationActions {
  final LocalNotificationService _notificationService;

  NotificationActions(this._notificationService);

  Future<void> markAsRead(String notificationId) async {
    await _notificationService.markNotificationAsRead(notificationId);
  }

  Future<void> markAllAsRead(String userId) async {
    await _notificationService.markAllNotificationsAsRead(userId);
  }

  Future<void> deleteNotification(String notificationId) async {
    await _notificationService.deleteNotification(notificationId);
  }

  Future<void> testNotification(String userId) async {
    await _notificationService.triggerTestNotification(userId);
  }

  Future<void> sendNewOrderNotification({
    required String storeId,
    required String customerName,
    required String orderNumber,
    required double totalAmount,
  }) async {
    await _notificationService.triggerNewOrderNotification(
      storeId: storeId,
      customerName: customerName,
      orderNumber: orderNumber,
      totalAmount: totalAmount,
    );
  }

  Future<void> sendOrderStatusUpdateNotification({
    required String customerId,
    required String orderNumber,
    required String status,
    required String orderId,
  }) async {
    await _notificationService.triggerOrderStatusUpdateNotification(
      customerId: customerId,
      orderNumber: orderNumber,
      status: status,
      orderId: orderId,
    );
  }

  Future<void> sendNewMessageNotification({
    required String recipientId,
    required String senderId,
    required String senderName,
    required String messageId,
  }) async {
    await _notificationService.triggerNewMessageNotification(
      recipientId: recipientId,
      senderId: senderId,
      senderName: senderName,
      messageId: messageId,
    );
  }
}







