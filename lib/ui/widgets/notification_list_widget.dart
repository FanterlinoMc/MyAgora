import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../Models/notification_model.dart';
import '../../helpers/localization_helper.dart';
import '../../providers/notification_provider.dart';

class NotificationListWidget extends ConsumerWidget {
  const NotificationListWidget({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notificationsAsync = ref.watch(filteredNotificationsProvider);
    final unreadCount = ref.watch(unreadNotificationsCountProvider);

    return Column(
      children: [
        // Header with unread count
        Container(
          padding: const EdgeInsets.all(16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                ref.l((localizations) =>
                    localizations.notifications ?? 'Notifications'),
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              if (unreadCount.hasValue && unreadCount.value! > 0)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.red,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${unreadCount.value}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
            ],
          ),
        ),

        // Notifications list
        Expanded(
          child: notificationsAsync.when(
            data: (notifications) {
              if (notifications.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.notifications_none,
                        size: 64,
                        color: Colors.grey,
                      ),
                      SizedBox(height: 16),
                      Text(
                        ref.l((localizations) =>
                            localizations.noNotificationsYet ??
                            'No notifications yet'),
                        style: TextStyle(
                          fontSize: 18,
                          color: Colors.grey,
                        ),
                      ),
                    ],
                  ),
                );
              }

              return ListView.builder(
                itemCount: notifications.length,
                itemBuilder: (context, index) {
                  final notification = notifications[index];
                  return _buildNotificationTile(context, ref, notification);
                },
              );
            },
            loading: () => const Center(
              child: CircularProgressIndicator(),
            ),
            error: (error, stack) => Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error, size: 48, color: Colors.red),
                  const SizedBox(height: 16),
                  Text(
                      '${ref.l((localizations) => localizations.error ?? 'Error')}: $error'),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () {
                      ref.invalidate(filteredNotificationsProvider);
                    },
                    child: Text(ref
                        .l((localizations) => localizations.retry ?? 'Retry')),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildNotificationTile(
    BuildContext context,
    WidgetRef ref,
    NotificationModel notification,
  ) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: _getNotificationColor(notification.type),
          child: Icon(
            _getNotificationIcon(notification.type),
            color: Colors.white,
          ),
        ),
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
            Text(notification.body),
            const SizedBox(height: 4),
            Text(
              _formatTimestamp(notification.createdAt.toDate()),
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
        trailing: PopupMenuButton<String>(
          itemBuilder: (context) => [
            PopupMenuItem(
              value: 'mark_read',
              child: Text(ref.l((localizations) =>
                  localizations.markAsRead ?? 'Mark as Read')),
            ),
            PopupMenuItem(
              value: 'delete',
              child: Text(
                  ref.l((localizations) => localizations.delete ?? 'Delete')),
            ),
          ],
          onSelected: (value) {
            switch (value) {
              case 'mark_read':
                ref
                    .read(notificationActionsProvider)
                    .markAsRead(notification.id);
                break;
              case 'delete':
                ref
                    .read(notificationActionsProvider)
                    .deleteNotification(notification.id);
                break;
            }
          },
        ),
        onTap: () {
          // Mark as read when tapped
          if (!notification.isRead) {
            ref.read(notificationActionsProvider).markAsRead(notification.id);
          }
          // Navigate to relevant screen based on notification type
          _handleNotificationTap(context, notification);
        },
      ),
    );
  }

  Color _getNotificationColor(NotificationType type) {
    switch (type) {
      case NotificationType.newOrder:
        return Colors.blue;
      case NotificationType.newMessage:
        return Colors.green;
      case NotificationType.orderStatusUpdate:
        return Colors.orange;
      case NotificationType.dailySummary:
        return Colors.purple;
      default:
        return Colors.grey;
    }
  }

  IconData _getNotificationIcon(NotificationType type) {
    switch (type) {
      case NotificationType.newOrder:
        return Icons.shopping_cart;
      case NotificationType.newMessage:
        return Icons.message;
      case NotificationType.orderStatusUpdate:
        return Icons.update;
      case NotificationType.dailySummary:
        return Icons.summarize;
      default:
        return Icons.notifications;
    }
  }

  String _formatTimestamp(DateTime timestamp) {
    final now = DateTime.now();
    final difference = now.difference(timestamp);

    if (difference.inDays > 0) {
      return '${difference.inDays}d ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours}h ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes}m ago';
    } else {
      return 'Just now';
    }
  }

  void _handleNotificationTap(
      BuildContext context, NotificationModel notification) {
    // Navigate to relevant screen based on notification type
    switch (notification.type) {
      case NotificationType.newOrder:
        if (notification.orderId != null) {
          // Navigate to order details
          // Navigator.pushNamed(context, '/order-details', arguments: notification.orderId);
        }
        break;
      case NotificationType.newMessage:
        if (notification.messageId != null) {
          // Navigate to chat
          // Navigator.pushNamed(context, '/chat', arguments: notification.senderId);
        }
        break;
      case NotificationType.orderStatusUpdate:
        if (notification.orderId != null) {
          // Navigate to order details
          // Navigator.pushNamed(context, '/order-details', arguments: notification.orderId);
        }
        break;
      case NotificationType.dailySummary:
        // Navigate to dashboard or summary page
        // Navigator.pushNamed(context, '/dashboard');
        break;
    }
  }
}
