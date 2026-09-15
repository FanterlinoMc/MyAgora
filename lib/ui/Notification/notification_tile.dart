import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../Models/notification_model.dart';
import '../../Widgets/card.dart';
import '../../helpers/localization_helper.dart';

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
    final cs = Theme.of(context).colorScheme;
    final accentColor = _getNotificationColor(notification.type);
    final metadata =
        notification.displayMetadata.take(3).toList(growable: false);

    return Dismissible(
      key: Key(notification.id),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => onDismiss?.call(),
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: cs.error,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Icon(
          Icons.delete_rounded,
          color: cs.onError,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
        child: CloudCard(
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: onTap,
              child: Container(
                decoration: BoxDecoration(
                  color: notification.isRead
                      ? Colors.transparent
                      : accentColor.withOpacity(0.06),
                  borderRadius: BorderRadius.circular(18),
                  border: Border(
                    left: BorderSide(
                      color: notification.isRead
                          ? cs.outlineVariant.withOpacity(0.2)
                          : accentColor,
                      width: 3,
                    ),
                  ),
                ),
                padding: const EdgeInsets.all(16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildNotificationIcon(),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Text(
                                  notification.title,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleSmall
                                      ?.copyWith(
                                        fontWeight: notification.isRead
                                            ? FontWeight.w600
                                            : FontWeight.w800,
                                      ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Text(
                                _formatTimestamp(notification.createdAt, ref),
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(
                                      color: cs.onSurface.withOpacity(0.55),
                                      fontWeight: FontWeight.w600,
                                    ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            notification.body,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(
                                  color: cs.onSurface.withOpacity(
                                    notification.isRead ? 0.7 : 0.88,
                                  ),
                                  height: 1.35,
                                ),
                          ),
                          if (metadata.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: metadata
                                  .map(
                                    (item) => Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: accentColor.withOpacity(0.1),
                                        borderRadius:
                                            BorderRadius.circular(999),
                                      ),
                                      child: Text(
                                        item,
                                        style: Theme.of(context)
                                            .textTheme
                                            .labelMedium
                                            ?.copyWith(
                                              color: accentColor,
                                              fontWeight: FontWeight.w700,
                                            ),
                                      ),
                                    ),
                                  )
                                  .toList(growable: false),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        if (!notification.isRead)
                          Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                              color: cs.primary,
                              shape: BoxShape.circle,
                            ),
                          ),
                        const SizedBox(height: 18),
                        Icon(
                          Icons.chevron_right_rounded,
                          color: cs.onSurface.withOpacity(0.35),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNotificationIcon() {
    final iconColor = _getNotificationColor(notification.type);

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: iconColor.withOpacity(0.12),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Icon(
        _getNotificationIcon(notification.type),
        color: iconColor,
        size: 20,
      ),
    );
  }

  Color _getNotificationColor(NotificationType type) {
    switch (type) {
      case NotificationType.newOrder:
        return Colors.green;
      case NotificationType.newMessage:
        return Colors.blue;
      case NotificationType.orderStatusUpdate:
      case NotificationType.orderCancelled:
        return Colors.orange;
      case NotificationType.dailySummary:
        return Colors.deepPurple;
      case NotificationType.general:
      case NotificationType.test:
        return Colors.teal;
    }
  }

  IconData _getNotificationIcon(NotificationType type) {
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

  String _formatTimestamp(DateTime timestamp, WidgetRef ref) {
    final localTimestamp = timestamp.toLocal();
    final now = DateTime.now();
    final difference = now.difference(localTimestamp);

    if (difference.inDays >= 2) {
      return DateFormat('MMM d').format(localTimestamp);
    }
    if (difference.inDays == 1) {
      return 'Yesterday';
    }
    if (difference.inHours >= 1) {
      return ref
          .l((localizations) => localizations.hoursAgo ?? '{hours}h ago')
          .replaceAll('{hours}', '${difference.inHours}');
    }
    if (difference.inMinutes >= 1) {
      return ref
          .l((localizations) => localizations.minutesAgo ?? '{minutes}m ago')
          .replaceAll('{minutes}', '${difference.inMinutes}');
    }
    return ref.l((localizations) => localizations.justNow ?? 'Just now');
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
    final iconColor = _getNotificationColor(notification.type);

    return ListTile(
      dense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      leading: Icon(
        _getNotificationIcon(notification.type),
        color: iconColor,
        size: 18,
      ),
      title: Text(
        notification.title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontWeight: notification.isRead ? FontWeight.w500 : FontWeight.w700,
          fontSize: 14,
        ),
      ),
      subtitle: Text(
        notification.body,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 12,
          color: Theme.of(context).colorScheme.onSurface.withOpacity(0.65),
        ),
      ),
      trailing: notification.isRead
          ? null
          : Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(
                color: iconColor,
                shape: BoxShape.circle,
              ),
            ),
      onTap: onTap,
    );
  }

  Color _getNotificationColor(NotificationType type) {
    switch (type) {
      case NotificationType.newOrder:
        return Colors.green;
      case NotificationType.newMessage:
        return Colors.blue;
      case NotificationType.orderStatusUpdate:
      case NotificationType.orderCancelled:
        return Colors.orange;
      case NotificationType.dailySummary:
        return Colors.deepPurple;
      case NotificationType.general:
      case NotificationType.test:
        return Colors.teal;
    }
  }

  IconData _getNotificationIcon(NotificationType type) {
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
