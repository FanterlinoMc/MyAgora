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
    return SnackBar(
      content: Row(
        children: [
          _buildNotificationIcon(),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  notification.title,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  notification.body,
                  style: const TextStyle(
                    color: Colors.white70,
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
      backgroundColor: _getNotificationColor(),
      duration: const Duration(seconds: 4),
      action: SnackBarAction(
        label: ref.l((localizations) => localizations.view ?? 'View'),
        textColor: Colors.white,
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

  Widget _buildNotificationIcon() {
    IconData iconData;
    Color iconColor;

    switch (notification.type) {
      case NotificationType.newOrder:
        iconData = Icons.shopping_cart;
        iconColor = Colors.white;
        break;
      case NotificationType.newMessage:
        iconData = Icons.message;
        iconColor = Colors.white;
        break;
      case NotificationType.orderStatusUpdate:
        iconData = Icons.update;
        iconColor = Colors.white;
        break;
      case NotificationType.dailySummary:
        iconData = Icons.summarize;
        iconColor = Colors.white;
        break;
    }

    return Icon(
      iconData,
      color: iconColor,
      size: 20,
    );
  }

  Color _getNotificationColor() {
    switch (notification.type) {
      case NotificationType.newOrder:
        return Colors.green;
      case NotificationType.newMessage:
        return Colors.blue;
      case NotificationType.orderStatusUpdate:
        return Colors.orange;
      case NotificationType.dailySummary:
        return Colors.purple;
    }
  }
}

class NotificationSnackBarService {
  static void showNotificationSnackBar(
    BuildContext context,
    NotificationModel notification, {
    VoidCallback? onTap,
  }) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              _getNotificationIcon(notification.type),
              color: Colors.white,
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
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    notification.body,
                    style: const TextStyle(
                      color: Colors.white70,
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
        backgroundColor: _getNotificationColor(notification.type),
        duration: const Duration(seconds: 4),
        action: SnackBarAction(
          label: 'View',
          textColor: Colors.white,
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

  static Color _getNotificationColor(NotificationType type) {
    switch (type) {
      case NotificationType.newOrder:
        return Colors.green;
      case NotificationType.newMessage:
        return Colors.blue;
      case NotificationType.orderStatusUpdate:
        return Colors.orange;
      case NotificationType.dailySummary:
        return Colors.purple;
    }
  }
}
