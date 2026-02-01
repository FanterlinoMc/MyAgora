import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../Models/notification_model.dart';
import '../../helpers/localization_helper.dart';
import '../../providers/notification_provider.dart';
import '../widgets/notification_tile.dart';

import '../../Widgets/state_builders.dart';
import '../../Widgets/empty_states.dart';
import '../../helpers/error_mapper.dart';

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
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        automaticallyImplyLeading: false,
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
                    Icon(Icons.mark_email_read_rounded),
                    SizedBox(width: 8),
                    Text(ref.l((localizations) => localizations.markAllAsRead)),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'filters',
                child: Row(
                  children: [
                    Icon(Icons.filter_list_rounded),
                    SizedBox(width: 8),
                    Text(ref.l((localizations) => localizations.filters)),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'settings',
                child: Row(
                  children: [
                    Icon(Icons.settings_rounded),
                    SizedBox(width: 8),
                    Text(ref.l(
                        (localizations) => localizations.notificationSettings)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: AsyncValueBuilder<List<NotificationModel>>(
        value: notificationsAsync,
        isEmpty: (notifications) => notifications.isEmpty,
        empty: () => EmptyStates.noNotifications(context),
        data: (notifications) {
          return Column(
            children: [
              _buildUnreadCountHeader(unreadCountAsync),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: () async {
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
                          setState(() {});
                        },
                      );
                    },
                  ),
                ),
              ),
            ],
          );
        },
        error: (error, stack) =>
            // Treat errors (often empty collections) as empty state
            EmptyStates.noNotifications(
          context,
          // onRetry: () => ref.invalidate(userNotificationsProvider),
        ),
      ),
    );
  }

  Widget _buildUnreadCountHeader(AsyncValue<int> unreadCountAsync) {
    return unreadCountAsync.when(
      data: (count) {
        if (count == 0) return const SizedBox.shrink();

        final theme = Theme.of(context);
        final cs = theme.colorScheme;
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          color: cs.primary.withOpacity(0.1),
          child: Row(
            children: [
              Icon(
                Icons.mark_email_unread,
                size: 16,
                color: cs.primary,
              ),
              const SizedBox(width: 8),
              Text(
                ref.l((localizations) =>
                    localizations.unreadNotificationsCount(count)),
                style: TextStyle(
                  color: cs.primary,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const Spacer(),
              TextButton(
                onPressed: _markAllAsRead,
                child: Text(
                  ref.l((localizations) => localizations.markAllAsRead),
                  style: TextStyle(
                    color: cs.primary,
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
    // Navigate to the orders page; filter by orderId can be added later
    if (mounted) {
      context.push('/OrderDetail', extra: orderId);
    }
  }

  void _navigateToChat(String messageId) {
    // Navigate to chat list, passing messageId as extra if needed later
    if (mounted) {
      context.push('/ChatList', extra: messageId);
    }
  }

  void _showDailySummaryDetails(NotificationModel notification) {
    showDialog(
      context: context,
      builder: (context) => AnimatedPadding(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
        padding: MediaQuery.of(context).viewInsets,
        child: AlertDialog(
          title:
              Text(ref.l((localizations) => localizations.dailySummaryTitle)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                  '${ref.l((localizations) => localizations.date)}: ${notification.createdAt.toDate().toString().split(' ')[0]}'),
              const SizedBox(height: 8),
              Text(ref
                  .l((localizations) => localizations.totalOrders)
                  .replaceAll(
                      '{count}', '${notification.data['totalOrders']}')),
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
            content: Text(ref.l(
                (localizations) => localizations.allNotificationsMarkedAsRead)),
            behavior: SnackBarBehavior.floating,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            backgroundColor: Theme.of(context).colorScheme.primary,
          ),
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
      isScrollControlled: true,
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
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title:
            Text(ref.l((localizations) => localizations.notificationSettings)),
        actions: [
          IconButton(
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.close),
          ),
        ],
      ),
      body: settingsAsync == null
          ? const Center(child: CircularProgressIndicator())
          : _buildSettingsContent(context, settingsAsync, ref),
    );
  }

  Widget _buildSettingsContent(
      BuildContext context, NotificationSettings? settings, WidgetRef ref) {
    if (settings == null) {
      return const Center(child: CircularProgressIndicator());
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _buildSectionHeader(
            context, ref.l((localizations) => localizations.notificationTypes)),
        _buildSwitchTile(
          context,
          title: ref.l((localizations) => localizations.newOrders),
          subtitle: ref.l((localizations) => localizations.newOrdersSubtitle),
          value: settings.newOrderNotifications,
          onChanged: (value) {
            ref
                .read(notificationSettingsProvider.notifier)
                .toggleNotificationType('newOrder', value);
          },
        ),
        _buildSwitchTile(
          context,
          title: ref.l((localizations) => localizations.newMessages),
          subtitle: ref.l((localizations) => localizations.newMessagesSubtitle),
          value: settings.newMessageNotifications,
          onChanged: (value) {
            ref
                .read(notificationSettingsProvider.notifier)
                .toggleNotificationType('newMessage', value);
          },
        ),
        _buildSwitchTile(
          context,
          title: ref.l((localizations) => localizations.orderStatusUpdates),
          subtitle: ref
              .l((localizations) => localizations.orderStatusUpdatesSubtitle),
          value: settings.orderStatusNotifications,
          onChanged: (value) {
            ref
                .read(notificationSettingsProvider.notifier)
                .toggleNotificationType('orderStatus', value);
          },
        ),
        _buildSwitchTile(
          context,
          title: ref.l((localizations) => localizations.dailySummary),
          subtitle:
              ref.l((localizations) => localizations.dailySummarySubtitle),
          value: settings.dailySummaryNotifications,
          onChanged: (value) {
            ref
                .read(notificationSettingsProvider.notifier)
                .toggleNotificationType('dailySummary', value);
          },
        ),
        const SizedBox(height: 24),
        _buildSectionHeader(context,
            ref.l((localizations) => localizations.notificationPreferences)),
        _buildSwitchTile(
          context,
          title: ref.l((localizations) => localizations.sound),
          subtitle: ref.l((localizations) => localizations.soundSubtitle),
          value: settings.soundEnabled,
          onChanged: (value) {
            ref.read(notificationSettingsProvider.notifier).toggleSound(value);
          },
        ),
        _buildSwitchTile(
          context,
          title: ref.l((localizations) => localizations.vibration),
          subtitle: ref.l((localizations) => localizations.vibrationSubtitle),
          value: settings.vibrationEnabled,
          onChanged: (value) {
            ref
                .read(notificationSettingsProvider.notifier)
                .toggleVibration(value);
          },
        ),
      ],
    );
  }

  Widget _buildSectionHeader(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.bold,
          color: Theme.of(context)
              .colorScheme
              .primary, // Used primary color for better visibility
        ),
      ),
    );
  }

  Widget _buildSwitchTile(
    BuildContext context, {
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return SwitchListTile(
      title: Text(title,
          style: TextStyle(color: Theme.of(context).colorScheme.onSurface)),
      subtitle: Text(subtitle,
          style: TextStyle(
              // Use a specific visible color for subtitles instead of just opacity
              // to ensure visibility on dark backgrounds
              color: Theme.of(context).brightness == Brightness.dark
                  ? Colors.grey[400]
                  : Colors.grey[600])),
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
