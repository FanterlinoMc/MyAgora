import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../Models/notification_model.dart';
import '../../helpers/localization_helper.dart';

class NotificationSnackBar extends ConsumerWidget {
  final NotificationModel notification;
  final VoidCallback? onTap;
  final VoidCallback? onDismiss;

  const NotificationSnackBar({
    super.key,
    required this.notification,
    this.onTap,
    this.onDismiss,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = Theme.of(context).colorScheme;
    return SnackBar(
      content: Row(
        children: [
          _buildNotificationIcon(context),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  notification.title,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: cs.onPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  notification.body,
                  style: TextStyle(
                    color: cs.onPrimary.withOpacity(0.82),
                    fontSize: 12,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
      backgroundColor: _getNotificationColor(context),
      duration: const Duration(seconds: 4),
      action: SnackBarAction(
        label: ref.l((localizations) => localizations.view ?? 'View'),
        textColor: cs.onPrimary,
        onPressed: () {
          onTap?.call();
        },
      ),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
      ),
      margin: const EdgeInsets.all(8),
    );
  }

  Widget _buildNotificationIcon(BuildContext context) {
    return Icon(
      NotificationSnackBarService._getNotificationIcon(notification.type),
      color: Theme.of(context).colorScheme.onPrimary,
      size: 20,
    );
  }

  Color _getNotificationColor(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    switch (notification.type) {
      case NotificationType.newOrder:
        return cs.secondary;
      case NotificationType.newMessage:
        return cs.primary;
      case NotificationType.orderStatusUpdate:
      case NotificationType.orderCancelled:
        return cs.tertiary;
      case NotificationType.dailySummary:
        return Colors.deepPurple;
      case NotificationType.general:
      case NotificationType.test:
        return Colors.teal;
    }
  }
}

class NotificationSnackBarService {
  static void showNotificationSnackBar(
    BuildContext context,
    NotificationModel notification, {
    VoidCallback? onTap,
  }) {
    final cs = Theme.of(context).colorScheme;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              _getNotificationIcon(notification.type),
              color: cs.onPrimary,
              size: 20,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    notification.title,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: cs.onPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    notification.body,
                    style: TextStyle(
                      color: cs.onPrimary.withOpacity(0.82),
                      fontSize: 12,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
        backgroundColor: _getNotificationColor(context, notification.type),
        duration: const Duration(seconds: 4),
        action: SnackBarAction(
          label: 'View',
          textColor: cs.onPrimary,
          onPressed: () {
            onTap?.call();
          },
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
        margin: const EdgeInsets.all(8),
      ),
    );
  }

  static void showCustomSnackBar(
    BuildContext context, {
    required String title,
    required String message,
    NotificationType type = NotificationType.general,
    VoidCallback? onTap,
  }) {
    final notification = NotificationModel(
      id: '',
      title: title,
      body: message,
      type: type,
      recipientUserId: '',
      createdAt: DateTime.now().toUtc(),
    );

    showNotificationSnackBar(context, notification, onTap: onTap);
  }

  static Color _getNotificationColor(
    BuildContext context,
    NotificationType type,
  ) {
    final cs = Theme.of(context).colorScheme;
    switch (type) {
      case NotificationType.newOrder:
        return cs.secondary;
      case NotificationType.newMessage:
        return cs.primary;
      case NotificationType.orderStatusUpdate:
      case NotificationType.orderCancelled:
        return cs.tertiary;
      case NotificationType.dailySummary:
        return Colors.deepPurple;
      case NotificationType.general:
      case NotificationType.test:
        return Colors.teal;
    }
  }

  static IconData _getNotificationIcon(NotificationType type) {
    switch (type) {
      case NotificationType.newOrder:
        return Icons.shopping_bag_rounded;
      case NotificationType.newMessage:
        return Icons.chat_bubble_rounded;
      case NotificationType.orderStatusUpdate:
      case NotificationType.orderCancelled:
        return Icons.local_shipping_rounded;
      case NotificationType.dailySummary:
        return Icons.insights_rounded;
      case NotificationType.general:
        return Icons.notifications_rounded;
      case NotificationType.test:
        return Icons.notifications_active_rounded;
    }
  }
}
