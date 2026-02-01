import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../Models/notification_model.dart';
import '../../helpers/localization_helper.dart';
import '../../Widgets/card.dart';

class NotificationTile extends ConsumerWidget {
  final NotificationModel notification;
  final VoidCallback? onTap;
  final VoidCallback? onDismiss;

  const NotificationTile({
    super.key,
    required this.notification,
    this.onTap,
    this.onDismiss,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Dismissible(
      key: Key(notification.id),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => onDismiss?.call(),
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        color: Theme.of(context).colorScheme.error,
        child: Icon(
          Icons.delete_rounded,
          color: Theme.of(context).colorScheme.onError,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        child: CloudCard(
          child: ListTile(
            leading: _buildNotificationIcon(context),
            title: Text(
              notification.title,
              style: TextStyle(
                fontWeight:
                    notification.isRead ? FontWeight.normal : FontWeight.bold,
              ),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  notification.body,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Theme.of(context).brightness == Brightness.dark
                        ? Colors.grey[400]
                        : Colors.grey[600],
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _formatTimestamp(notification.createdAt, ref),
                  style: TextStyle(
                    fontSize: 12,
                    color: Theme.of(context).brightness == Brightness.dark
                        ? Colors.grey[500]
                        : Colors.grey[600],
                  ),
                ),
              ],
            ),
            trailing: notification.isRead
                ? null
                : Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.primary,
                      shape: BoxShape.circle,
                    ),
                  ),
            onTap: onTap,
          ),
        ),
      ),
    );
  }

  Widget _buildNotificationIcon(BuildContext context) {
    IconData iconData;
    Color iconColor;

    switch (notification.type) {
      case NotificationType.newOrder:
        iconData = Icons.shopping_cart_rounded;
        iconColor = Colors.green;
        break;
      case NotificationType.newMessage:
        iconData = Icons.message_rounded;
        iconColor = Colors.blue;
        break;
      case NotificationType.orderStatusUpdate:
        iconData = Icons.update_rounded;
        iconColor = Colors.orange;
        break;
      case NotificationType.dailySummary:
        iconData = Icons.summarize_rounded;
        iconColor = Colors.purple;
        break;
    }

    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: iconColor.withOpacity(0.12),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(
        iconData,
        color: iconColor,
        size: 20,
      ),
    );
  }

  String _formatTimestamp(Timestamp timestamp, WidgetRef ref) {
    final now = DateTime.now();
    final notificationTime = timestamp.toDate();
    final difference = now.difference(notificationTime);

    if (difference.inDays > 0) {
      return DateFormat('MMM dd').format(notificationTime);
    } else if (difference.inHours > 0) {
      return ref
          .l((localizations) => localizations.hoursAgo ?? 'hours ago')
          .replaceAll('{hours}', '${difference.inHours}');
    } else if (difference.inMinutes > 0) {
      return ref
          .l((localizations) => localizations.minutesAgo ?? 'minutes ago')
          .replaceAll('{minutes}', '${difference.inMinutes}');
    } else {
      return ref.l((localizations) => localizations.justNow ?? 'just now');
    }
  }
}

class NotificationTileCompact extends ConsumerWidget {
  final NotificationModel notification;
  final VoidCallback? onTap;

  const NotificationTileCompact({
    super.key,
    required this.notification,
    this.onTap,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ListTile(
      dense: true,
      leading: _buildNotificationIcon(),
      title: Text(
        notification.title,
        style: TextStyle(
          fontWeight: notification.isRead ? FontWeight.normal : FontWeight.bold,
          fontSize: 14,
        ),
      ),
      subtitle: Text(
        notification.body,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 12,
          color: Theme.of(context).brightness == Brightness.dark
              ? Colors.grey[400]
              : Colors.grey[600],
        ),
      ),
      trailing: notification.isRead
          ? null
          : Container(
              width: 6,
              height: 6,
              decoration: const BoxDecoration(
                color: Colors.blue,
                shape: BoxShape.circle,
              ),
            ),
      onTap: onTap,
    );
  }

  Widget _buildNotificationIcon() {
    IconData iconData;
    Color iconColor;

    switch (notification.type) {
      case NotificationType.newOrder:
        iconData = Icons.shopping_cart;
        iconColor = Colors.green;
        break;
      case NotificationType.newMessage:
        iconData = Icons.message;
        iconColor = Colors.blue;
        break;
      case NotificationType.orderStatusUpdate:
        iconData = Icons.update;
        iconColor = Colors.orange;
        break;
      case NotificationType.dailySummary:
        iconData = Icons.summarize;
        iconColor = Colors.purple;
        break;
    }

    return Icon(
      iconData,
      color: iconColor,
      size: 16,
    );
  }
}
