import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../Models/notification_model.dart';
import '../../helpers/localization_helper.dart';
import '../../providers/notification_provider.dart';
import '../widgets/notification_tile.dart';

class NotificationsPage extends ConsumerStatefulWidget {
  const NotificationsPage({super.key});

  @override
  ConsumerState<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends ConsumerState<NotificationsPage> {
  @override
  Widget build(BuildContext context) {
    final notificationsAsync = ref.watch(filteredNotificationsProvider);
    final unreadCountAsync = ref.watch(unreadNotificationsCountProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(ref.l((localizations) => localizations.notifications)),
        actions: [
          PopupMenuButton<String>(
            onSelected: (value) {
              switch (value) {
                case 'mark_all_read':
                  _markAllAsRead();
                  break;
                case 'settings':
                  _showNotificationSettings();
                  break;
                case 'filters':
                  _showFilters();
                  break;
              }
            },
            itemBuilder: (context) => [
              PopupMenuItem(
                value: 'mark_all_read',
                child: Row(
                  children: [
                    Icon(Icons.mark_email_read),
                    SizedBox(width: 8),
                    Text(ref.l((localizations) => localizations.markAllAsRead)),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'filters',
                child: Row(
                  children: [
                    Icon(Icons.filter_list),
                    SizedBox(width: 8),
                    Text(ref.l((localizations) => localizations.filters)),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'settings',
                child: Row(
                  children: [
                    Icon(Icons.settings),
                    SizedBox(width: 8),
                    Text(ref.l((localizations) => localizations.settings)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: notificationsAsync.when(
        data: (notifications) {
          if (notifications.isEmpty) {
            return _buildEmptyState();
          }

          return Column(
            children: [
              _buildUnreadCountHeader(unreadCountAsync),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: () async {
                    // Refresh notifications
                    ref.invalidate(userNotificationsProvider);
                  },
                  child: ListView.builder(
                    itemCount: notifications.length,
                    itemBuilder: (context, index) {
                      final notification = notifications[index];
                      return NotificationTile(
                        notification: notification,
                        onTap: () => _handleNotificationTap(notification),
                        onDismiss: () {
                          setState(() {
                            // List will be updated automatically
                          });
                        },
                      );
                    },
                  ),
                ),
              ),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 64, color: Colors.red),
              const SizedBox(height: 16),
              Text(
                  '${ref.l((localizations) => localizations.errorLoadingNotifications)}: $error'),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () {
                  ref.invalidate(userNotificationsProvider);
                },
                child: Text(ref.l((localizations) => localizations.retry)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.notifications_none,
            size: 64,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 16),
          Text(
            ref.l((localizations) => localizations.noNotifications),
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            ref.l((localizations) => localizations.noNotificationsMessage),
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.grey[500],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUnreadCountHeader(AsyncValue<int> unreadCountAsync) {
    return unreadCountAsync.when(
      data: (count) {
        if (count == 0) return const SizedBox.shrink();

        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          color: Colors.blue.withValues(alpha: 0.1),
          child: Row(
            children: [
              Icon(
                Icons.mark_email_unread,
                size: 16,
                color: Colors.blue[700],
              ),
              const SizedBox(width: 8),
              Text(
                ref.l((localizations) =>
                    localizations.unreadNotificationsCount(count)),
                style: TextStyle(
                  color: Colors.blue[700],
                  fontWeight: FontWeight.w500,
                ),
              ),
              const Spacer(),
              TextButton(
                onPressed: _markAllAsRead,
                child: Text(
                  ref.l((localizations) => localizations.markAllAsRead),
                  style: TextStyle(
                    color: Colors.blue[700],
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        );
      },
      loading: () => const SizedBox.shrink(),
      error: (_, __) => const SizedBox.shrink(),
    );
  }

  void _handleNotificationTap(NotificationModel notification) {
    // Navigate based on notification type
    switch (notification.type) {
      case NotificationType.newOrder:
        if (notification.orderId != null) {
          // Navigate to order detail page
          _navigateToOrderDetail(notification.orderId!);
        }
        break;
      case NotificationType.newMessage:
        if (notification.messageId != null) {
          // Navigate to chat screen
          _navigateToChat(notification.messageId!);
        }
        break;
      case NotificationType.orderStatusUpdate:
        if (notification.orderId != null) {
          // Navigate to order detail page
          _navigateToOrderDetail(notification.orderId!);
        }
        break;
      case NotificationType.dailySummary:
        // Show daily summary details
        _showDailySummaryDetails(notification);
        break;
    }
  }

  void _navigateToOrderDetail(String orderId) {
    // TODO: Implement navigation to order detail page
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
          content: Text(
              '${ref.l((localizations) => localizations.navigateToOrder)}: $orderId')),
    );
  }

  void _navigateToChat(String messageId) {
    // TODO: Implement navigation to chat screen
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
          content: Text(
              '${ref.l((localizations) => localizations.navigateToChat)}: $messageId')),
    );
  }

  void _showDailySummaryDetails(NotificationModel notification) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(ref.l((localizations) => localizations.dailySummaryTitle)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
                '${ref.l((localizations) => localizations.date)}: ${notification.createdAt.toDate().toString().split(' ')[0]}'),
            const SizedBox(height: 8),
            Text(ref
                .l((localizations) => localizations.totalOrders)
                .replaceAll('{count}', '${notification.data['totalOrders']}')),
            const SizedBox(height: 4),
            Text(ref
                .l((localizations) => localizations.totalMessages)
                .replaceAll(
                    '{count}', '${notification.data['totalMessages']}')),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(ref.l((localizations) => localizations.close)),
          ),
        ],
      ),
    );
  }

  void _markAllAsRead() async {
    final user = ref.read(currentUserProvider).value;
    if (user != null) {
      final notificationActions = ref.read(notificationActionsProvider);
      await notificationActions.markAllAsRead(user.uid);

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(ref.l((localizations) =>
                  localizations.allNotificationsMarkedAsRead))),
        );
      }
    }
  }

  void _showNotificationSettings() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => const NotificationSettingsPage(),
      ),
    );
  }

  void _showFilters() {
    showModalBottomSheet(
      context: context,
      builder: (context) => const NotificationFiltersSheet(),
    );
  }
}

class NotificationSettingsPage extends ConsumerWidget {
  const NotificationSettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settingsAsync = ref.watch(notificationSettingsProvider);

    return Scaffold(
      appBar: AppBar(
        title:
            Text(ref.l((localizations) => localizations.notificationSettings)),
      ),
      body: settingsAsync == null
          ? const Center(child: CircularProgressIndicator())
          : _buildSettingsContent(settingsAsync, ref),
    );
  }

  Widget _buildSettingsContent(NotificationSettings? settings, WidgetRef ref) {
    if (settings == null) {
      return const Center(child: CircularProgressIndicator());
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _buildSectionHeader(
            ref.l((localizations) => localizations.notificationTypes)),
        _buildSwitchTile(
          title: ref.l((localizations) => localizations.newOrders),
          subtitle: ref.l((localizations) => localizations.newOrdersSubtitle),
          value: settings.newOrderNotifications,
          onChanged: (value) {
            // TODO: Implement toggle
          },
        ),
        _buildSwitchTile(
          title: ref.l((localizations) => localizations.newMessages),
          subtitle: ref.l((localizations) => localizations.newMessagesSubtitle),
          value: settings.newMessageNotifications,
          onChanged: (value) {
            // TODO: Implement toggle
          },
        ),
        _buildSwitchTile(
          title: ref.l((localizations) => localizations.orderStatusUpdates),
          subtitle: ref
              .l((localizations) => localizations.orderStatusUpdatesSubtitle),
          value: settings.orderStatusNotifications,
          onChanged: (value) {
            // TODO: Implement toggle
          },
        ),
        _buildSwitchTile(
          title: ref.l((localizations) => localizations.dailySummary),
          subtitle:
              ref.l((localizations) => localizations.dailySummarySubtitle),
          value: settings.dailySummaryNotifications,
          onChanged: (value) {
            // TODO: Implement toggle
          },
        ),
        const SizedBox(height: 24),
        _buildSectionHeader(
            ref.l((localizations) => localizations.notificationPreferences)),
        _buildSwitchTile(
          title: ref.l((localizations) => localizations.sound),
          subtitle: ref.l((localizations) => localizations.soundSubtitle),
          value: settings.soundEnabled,
          onChanged: (value) {
            // TODO: Implement sound toggle
          },
        ),
        _buildSwitchTile(
          title: ref.l((localizations) => localizations.vibration),
          subtitle: ref.l((localizations) => localizations.vibrationSubtitle),
          value: settings.vibrationEnabled,
          onChanged: (value) {
            // TODO: Implement vibration toggle
          },
        ),
      ],
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.bold,
          color: Colors.grey,
        ),
      ),
    );
  }

  Widget _buildSwitchTile({
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return SwitchListTile(
      title: Text(title),
      subtitle: Text(subtitle),
      value: value,
      onChanged: onChanged,
    );
  }
}

class NotificationFiltersSheet extends ConsumerWidget {
  const NotificationFiltersSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filters = ref.watch(notificationFiltersProvider);

    return Container(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                ref.l((localizations) => localizations.filterNotifications),
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Spacer(),
              TextButton(
                onPressed: () {
                  ref.read(notificationFiltersProvider.notifier).resetFilters();
                },
                child: Text(ref.l((localizations) => localizations.reset)),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _buildFilterSwitch(
            context,
            ref,
            ref.l((localizations) => localizations.newOrders),
            filters.showNewOrders,
            (value) => ref
                .read(notificationFiltersProvider.notifier)
                .toggleNewOrders(value),
          ),
          _buildFilterSwitch(
            context,
            ref,
            ref.l((localizations) => localizations.newMessages),
            filters.showNewMessages,
            (value) => ref
                .read(notificationFiltersProvider.notifier)
                .toggleNewMessages(value),
          ),
          _buildFilterSwitch(
            context,
            ref,
            ref.l((localizations) => localizations.orderStatusUpdates),
            filters.showOrderStatusUpdates,
            (value) => ref
                .read(notificationFiltersProvider.notifier)
                .toggleOrderStatusUpdates(value),
          ),
          _buildFilterSwitch(
            context,
            ref,
            ref.l((localizations) => localizations.dailySummaries),
            filters.showDailySummaries,
            (value) => ref
                .read(notificationFiltersProvider.notifier)
                .toggleDailySummaries(value),
          ),
          _buildFilterSwitch(
            context,
            ref,
            ref.l((localizations) => localizations.readNotifications),
            filters.showReadNotifications,
            (value) => ref
                .read(notificationFiltersProvider.notifier)
                .toggleReadNotifications(value),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildFilterSwitch(
    BuildContext context,
    WidgetRef ref,
    String title,
    bool value,
    ValueChanged<bool> onChanged,
  ) {
    return SwitchListTile(
      title: Text(title),
      value: value,
      onChanged: onChanged,
    );
  }
}
