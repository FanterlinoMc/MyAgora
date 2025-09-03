import 'package:cloud_firestore/cloud_firestore.dart';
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
                    color: cs.onPrimary.withValues(alpha: 0.8),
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
    IconData iconData;
    Color iconColor;

    switch (notification.type) {
      case NotificationType.newOrder:
        iconData = Icons.shopping_cart;
        iconColor = Theme.of(context).colorScheme.onPrimary;
        break;
      case NotificationType.newMessage:
        iconData = Icons.message;
        iconColor = Theme.of(context).colorScheme.onPrimary;
        break;
      case NotificationType.orderStatusUpdate:
        iconData = Icons.update;
        iconColor = Theme.of(context).colorScheme.onPrimary;
        break;
      case NotificationType.dailySummary:
        iconData = Icons.summarize;
        iconColor = Theme.of(context).colorScheme.onPrimary;
        break;
    }

    return Icon(
      iconData,
      color: iconColor,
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
        return cs.tertiary;
      case NotificationType.dailySummary:
        return cs.surfaceTint;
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
                      color: cs.onPrimary.withValues(alpha: 0.8),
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
    NotificationType type = NotificationType.newOrder,
    VoidCallback? onTap,
  }) {
    final notification = NotificationModel(
      id: '',
      title: title,
      body: message,
      type: type,
      data: {},
      recipientId: '',
      createdAt: Timestamp.now(),
    );

    showNotificationSnackBar(context, notification, onTap: onTap);
  }

  static IconData _getNotificationIcon(NotificationType type) {
    switch (type) {
      case NotificationType.newOrder:
        return Icons.shopping_cart;
      case NotificationType.newMessage:
        return Icons.message;
      case NotificationType.orderStatusUpdate:
        return Icons.update;
      case NotificationType.dailySummary:
        return Icons.summarize;
    }
  }

  static Color _getNotificationColor(
      BuildContext context, NotificationType type) {
    final cs = Theme.of(context).colorScheme;
    switch (type) {
      case NotificationType.newOrder:
        return cs.secondary;
      case NotificationType.newMessage:
        return cs.primary;
      case NotificationType.orderStatusUpdate:
        return cs.tertiary;
      case NotificationType.dailySummary:
        return cs.surfaceTint;
    }
  }
}
