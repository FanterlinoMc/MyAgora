import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../Data/notification_service.dart';
import '../Models/notification_model.dart';

// Notification service provider
final notificationServiceProvider = Provider<NotificationService>((ref) {
  return NotificationService();
});

// Current user provider
final currentUserProvider = StreamProvider<User?>((ref) {
  return FirebaseAuth.instance.authStateChanges();
});

// Notifications for current user
final userNotificationsProvider =
    StreamProvider<List<NotificationModel>>((ref) {
  final userAsync = ref.watch(currentUserProvider);
  return userAsync.when(
    data: (user) {
      if (user == null) return Stream.value([]);
      return NotificationService().getNotificationsStream(user.uid);
    },
    loading: () => Stream.value([]),
    error: (_, __) => Stream.value([]),
  );
});

// Unread notifications count for current user
final unreadNotificationsCountProvider = StreamProvider<int>((ref) {
  final userAsync = ref.watch(currentUserProvider);
  return userAsync.when(
    data: (user) {
      if (user == null) return Stream.value(0);
      return NotificationService().getUnreadCountStream(user.uid);
    },
    loading: () => Stream.value(0),
    error: (_, __) => Stream.value(0),
  );
});

// Notification settings for current user
final notificationSettingsProvider =
    StateNotifierProvider<NotificationSettingsNotifier, NotificationSettings?>(
        (ref) {
  return NotificationSettingsNotifier();
});

// Notification actions provider
final notificationActionsProvider = Provider<NotificationActions>((ref) {
  final notificationService = ref.watch(notificationServiceProvider);
  return NotificationActions(notificationService);
});

class NotificationActions {
  final NotificationService _notificationService;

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

  Future<void> sendNewOrderNotification({
    required String storeOwnerId,
    required String orderId,
    required String customerName,
    required String productSummary,
  }) async {
    // Note: This method will need to be updated to accept WidgetRef for localization
    // For now, using fallback English text
    await _notificationService.sendNotification(
      recipientId: storeOwnerId,
      title: 'New Order Received',
      body: 'Order from $customerName: $productSummary',
      type: NotificationType.newOrder,
      data: {
        'type': 'newOrder',
        'orderId': orderId,
        'customerName': customerName,
        'productSummary': productSummary,
      },
    );
  }

  Future<void> sendNewMessageNotification({
    required String recipientId,
    required String senderId,
    required String senderName,
    required String messageSnippet,
    required String messageId,
  }) async {
    // Note: This method will need to be updated to accept WidgetRef for localization
    // For now, using fallback English text
    await _notificationService.sendNotification(
      recipientId: recipientId,
      title: 'New message from $senderName',
      body: messageSnippet,
      type: NotificationType.newMessage,
      data: {
        'type': 'newMessage',
        'senderId': senderId,
        'senderName': senderName,
        'messageSnippet': messageSnippet,
        'messageId': messageId,
      },
    );
  }

  Future<void> sendOrderStatusUpdateNotification({
    required String customerId,
    required String orderId,
    required String status,
    required String storeName,
  }) async {
    // Note: This method will need to be updated to accept WidgetRef for localization
    // For now, using fallback English text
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

  Future<void> sendDailySummaryNotification({
    required String storeOwnerId,
    required int totalOrders,
    required int totalMessages,
  }) async {
    // Note: This method will need to be updated to accept WidgetRef for localization
    // For now, using fallback English text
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
      },
    );
  }

  Future<void> sendProductOutOfStockNotification({
    required String storeOwnerId,
    required String productName,
    required String productId,
  }) async {
    await _notificationService.sendNotification(
      recipientId: storeOwnerId,
      title: 'Product Out of Stock',
      body: '$productName is now out of stock',
      type: NotificationType.orderStatusUpdate, // Reusing existing type
      data: {
        'type': 'productOutOfStock',
        'productId': productId,
        'productName': productName,
      },
    );
  }

  Future<void> sendLowStockNotification({
    required String storeOwnerId,
    required String productName,
    required String productId,
    required int currentStock,
    required int threshold,
  }) async {
    await _notificationService.sendNotification(
      recipientId: storeOwnerId,
      title: 'Low Stock Alert',
      body:
          '$productName is running low ($currentStock remaining, threshold: $threshold)',
      type: NotificationType.orderStatusUpdate, // Reusing existing type
      data: {
        'type': 'lowStock',
        'productId': productId,
        'productName': productName,
        'currentStock': currentStock,
        'threshold': threshold,
      },
    );
  }

  Future<void> sendDeliveryUpdateNotification({
    required String customerId,
    required String orderId,
    required String status,
    required String? estimatedDelivery,
  }) async {
    String body = 'Your order #$orderId delivery status: $status';
    if (estimatedDelivery != null) {
      body += ' (Estimated: $estimatedDelivery)';
    }

    await _notificationService.sendNotification(
      recipientId: customerId,
      title: 'Delivery Update',
      body: body,
      type: NotificationType.orderStatusUpdate,
      data: {
        'type': 'deliveryUpdate',
        'orderId': orderId,
        'status': status,
        'estimatedDelivery': estimatedDelivery,
      },
    );
  }
}

// Notification filters provider
final notificationFiltersProvider =
    StateNotifierProvider<NotificationFiltersNotifier, NotificationFilters>(
        (ref) {
  return NotificationFiltersNotifier();
});

class NotificationFilters {
  final bool showNewOrders;
  final bool showNewMessages;
  final bool showOrderStatusUpdates;
  final bool showDailySummaries;
  final bool showReadNotifications;

  NotificationFilters({
    this.showNewOrders = true,
    this.showNewMessages = true,
    this.showOrderStatusUpdates = true,
    this.showDailySummaries = true,
    this.showReadNotifications = true,
  });

  NotificationFilters copyWith({
    bool? showNewOrders,
    bool? showNewMessages,
    bool? showOrderStatusUpdates,
    bool? showDailySummaries,
    bool? showReadNotifications,
  }) {
    return NotificationFilters(
      showNewOrders: showNewOrders ?? this.showNewOrders,
      showNewMessages: showNewMessages ?? this.showNewMessages,
      showOrderStatusUpdates:
          showOrderStatusUpdates ?? this.showOrderStatusUpdates,
      showDailySummaries: showDailySummaries ?? this.showDailySummaries,
      showReadNotifications:
          showReadNotifications ?? this.showReadNotifications,
    );
  }
}

class NotificationFiltersNotifier extends StateNotifier<NotificationFilters> {
  NotificationFiltersNotifier() : super(NotificationFilters());

  void toggleNewOrders(bool value) {
    state = state.copyWith(showNewOrders: value);
  }

  void toggleNewMessages(bool value) {
    state = state.copyWith(showNewMessages: value);
  }

  void toggleOrderStatusUpdates(bool value) {
    state = state.copyWith(showOrderStatusUpdates: value);
  }

  void toggleDailySummaries(bool value) {
    state = state.copyWith(showDailySummaries: value);
  }

  void toggleReadNotifications(bool value) {
    state = state.copyWith(showReadNotifications: value);
  }

  void resetFilters() {
    state = NotificationFilters();
  }
}

// Filtered notifications provider
final filteredNotificationsProvider =
    Provider<AsyncValue<List<NotificationModel>>>((ref) {
  final notificationsAsync = ref.watch(userNotificationsProvider);
  final filters = ref.watch(notificationFiltersProvider);

  return notificationsAsync.when(
    data: (notifications) {
      final filtered = notifications.where((notification) {
        // Apply type filters
        switch (notification.type) {
          case NotificationType.newOrder:
            if (!filters.showNewOrders) return false;
            break;
          case NotificationType.newMessage:
            if (!filters.showNewMessages) return false;
            break;
          case NotificationType.orderStatusUpdate:
            if (!filters.showOrderStatusUpdates) return false;
            break;
          case NotificationType.dailySummary:
            if (!filters.showDailySummaries) return false;
            break;
        }

        // Apply read filter
        if (!filters.showReadNotifications && notification.isRead) {
          return false;
        }

        return true;
      }).toList();

      return AsyncValue.data(filtered);
    },
    loading: () => const AsyncValue.loading(),
    error: (error, stack) => AsyncValue.error(error, stack),
  );
});

// Notification Settings Notifier
class NotificationSettingsNotifier
    extends StateNotifier<NotificationSettings?> {
  NotificationSettingsNotifier() : super(null) {
    _loadSettings();
  }

  final NotificationService _notificationService = NotificationService();

  Future<void> _loadSettings() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      final settings =
          await _notificationService.getNotificationSettings(user.uid);
      state = settings ?? NotificationSettings(userId: user.uid);
    }
  }

  Future<void> updateSettings(NotificationSettings settings) async {
    await _notificationService.updateNotificationSettings(settings);
    state = settings;
  }

  Future<void> toggleNotificationType(String type, bool value) async {
    if (state == null) return;

    NotificationSettings newSettings;
    switch (type) {
      case 'newOrder':
        newSettings = state!.copyWith(newOrderNotifications: value);
        break;
      case 'newMessage':
        newSettings = state!.copyWith(newMessageNotifications: value);
        break;
      case 'orderStatus':
        newSettings = state!.copyWith(orderStatusNotifications: value);
        break;
      case 'dailySummary':
        newSettings = state!.copyWith(dailySummaryNotifications: value);
        break;
      default:
        return;
    }

    await updateSettings(newSettings);
  }

  Future<void> toggleSound(bool value) async {
    if (state == null) return;
    final newSettings = state!.copyWith(soundEnabled: value);
    await updateSettings(newSettings);
  }

  Future<void> toggleVibration(bool value) async {
    if (state == null) return;
    final newSettings = state!.copyWith(vibrationEnabled: value);
    await updateSettings(newSettings);
  }

  Future<void> resetToDefaults() async {
    if (state == null) return;
    final defaultSettings = NotificationSettings(userId: state!.userId);
    await updateSettings(defaultSettings);
  }
}

// Notification statistics provider
final notificationStatsProvider =
    Provider<AsyncValue<NotificationStats>>((ref) {
  final notificationsAsync = ref.watch(userNotificationsProvider);

  return notificationsAsync.when(
    data: (notifications) {
      final stats = NotificationStats.fromNotifications(notifications);
      return AsyncValue.data(stats);
    },
    loading: () => const AsyncValue.loading(),
    error: (error, stack) => AsyncValue.error(error, stack),
  );
});

// Notification preferences provider
final notificationPreferencesProvider =
    Provider<NotificationPreferences>((ref) {
  final settings = ref.watch(notificationSettingsProvider);
  return NotificationPreferences.fromSettings(settings);
});

// Utility class for notification statistics
class NotificationStats {
  final int totalNotifications;
  final int unreadCount;
  final int newOrderCount;
  final int newMessageCount;
  final int orderStatusCount;
  final int dailySummaryCount;
  final DateTime? lastNotificationTime;

  NotificationStats({
    required this.totalNotifications,
    required this.unreadCount,
    required this.newOrderCount,
    required this.newMessageCount,
    required this.orderStatusCount,
    required this.dailySummaryCount,
    this.lastNotificationTime,
  });

  factory NotificationStats.fromNotifications(
      List<NotificationModel> notifications) {
    final unread = notifications.where((n) => !n.isRead).length;
    final newOrders =
        notifications.where((n) => n.type == NotificationType.newOrder).length;
    final newMessages = notifications
        .where((n) => n.type == NotificationType.newMessage)
        .length;
    final orderStatus = notifications
        .where((n) => n.type == NotificationType.orderStatusUpdate)
        .length;
    final dailySummaries = notifications
        .where((n) => n.type == NotificationType.dailySummary)
        .length;

    final lastTime = notifications.isNotEmpty
        ? notifications
            .map((n) => n.createdAt.toDate())
            .reduce((a, b) => a.isAfter(b) ? a : b)
        : null;

    return NotificationStats(
      totalNotifications: notifications.length,
      unreadCount: unread,
      newOrderCount: newOrders,
      newMessageCount: newMessages,
      orderStatusCount: orderStatus,
      dailySummaryCount: dailySummaries,
      lastNotificationTime: lastTime,
    );
  }
}

// Utility class for notification preferences
class NotificationPreferences {
  final bool hasNewOrderNotifications;
  final bool hasNewMessageNotifications;
  final bool hasOrderStatusNotifications;
  final bool hasDailySummaryNotifications;
  final bool hasSoundEnabled;
  final bool hasVibrationEnabled;

  NotificationPreferences({
    required this.hasNewOrderNotifications,
    required this.hasNewMessageNotifications,
    required this.hasOrderStatusNotifications,
    required this.hasDailySummaryNotifications,
    required this.hasSoundEnabled,
    required this.hasVibrationEnabled,
  });

  factory NotificationPreferences.fromSettings(NotificationSettings? settings) {
    if (settings == null) {
      return NotificationPreferences(
        hasNewOrderNotifications: true,
        hasNewMessageNotifications: true,
        hasOrderStatusNotifications: true,
        hasDailySummaryNotifications: false,
        hasSoundEnabled: true,
        hasVibrationEnabled: true,
      );
    }

    return NotificationPreferences(
      hasNewOrderNotifications: settings.newOrderNotifications,
      hasNewMessageNotifications: settings.newMessageNotifications,
      hasOrderStatusNotifications: settings.orderStatusNotifications,
      hasDailySummaryNotifications: settings.dailySummaryNotifications,
      hasSoundEnabled: settings.soundEnabled,
      hasVibrationEnabled: settings.vibrationEnabled,
    );
  }
}
