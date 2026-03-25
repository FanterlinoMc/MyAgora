import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../Models/notification_model.dart';
import '../../Widgets/empty_states.dart';
import '../../Widgets/state_builders.dart';
import '../../helpers/localization_helper.dart';
import '../../helpers/snackbar_helper.dart';
import '../../providers/notification_provider.dart';
import '../Notification/notification_tile.dart';
import '../Notification/commerce_ui.dart';

class NotificationsPage extends ConsumerWidget {
  const NotificationsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notificationsAsync = ref.watch(filteredNotificationsProvider);
    final unreadCount = ref.watch(notificationUnreadCountProvider);
    final notificationState = ref.watch(notificationCenterProvider);

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Text(
          ref.l((localizations) => localizations.notifications),
        ),
        actions: [
          IconButton(
            tooltip: ref.l((localizations) => localizations.markAllAsRead),
            onPressed:
                unreadCount > 0 ? () => _markAllAsRead(context, ref) : null,
            icon: const Icon(Icons.mark_email_read_rounded),
          ),
          PopupMenuButton<String>(
            onSelected: (value) {
              switch (value) {
                case 'mark_all_read':
                  _markAllAsRead(context, ref);
                  break;
                case 'filters':
                  _showFilters(context);
                  break;
                case 'settings':
                  _showNotificationSettings(context);
                  break;
              }
            },
            itemBuilder: (context) => [
              PopupMenuItem(
                value: 'mark_all_read',
                enabled: unreadCount > 0,
                child: Row(
                  children: [
                    const Icon(Icons.mark_email_read_rounded),
                    const SizedBox(width: 8),
                    Text(
                      ref.l((localizations) => localizations.markAllAsRead),
                    ),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'filters',
                child: Row(
                  children: [
                    const Icon(Icons.filter_list_rounded),
                    const SizedBox(width: 8),
                    Text(ref.l((localizations) => localizations.filters)),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'settings',
                child: Row(
                  children: [
                    const Icon(Icons.settings_rounded),
                    const SizedBox(width: 8),
                    Text(
                      ref.l(
                        (localizations) => localizations.notificationSettings,
                      ),
                    ),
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
        loading: () => const Padding(
          padding: EdgeInsets.all(16),
          child: LoadingSkeleton.list(itemCount: 5),
        ),
        empty: () => RefreshIndicator(
          onRefresh: () => ref.read(notificationActionsProvider).refresh(),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
            children: [
              _NotificationSummaryCard(
                unreadCount: unreadCount,
                totalCount: notificationState.notifications.length,
                lastUpdatedAt: notificationState.lastUpdatedAt,
              ),
              const SizedBox(height: 24),
              SizedBox(
                height: MediaQuery.of(context).size.height * 0.5,
                child: EmptyStates.noNotifications(context),
              ),
            ],
          ),
        ),
        data: (notifications) {
          final groups = _groupNotifications(notifications);
          return RefreshIndicator(
            onRefresh: () => ref.read(notificationActionsProvider).refresh(),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final horizontalPadding =
                    constraints.maxWidth > 720 ? 24.0 : 16.0;
                return Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 860),
                    child: ListView.builder(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: EdgeInsets.fromLTRB(
                        horizontalPadding,
                        20,
                        horizontalPadding,
                        28,
                      ),
                      itemCount: 1 + groups.length,
                      itemBuilder: (context, index) {
                        if (index == 0) {
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 18),
                            child: _NotificationSummaryCard(
                              unreadCount: unreadCount,
                              totalCount: notifications.length,
                              lastUpdatedAt: notificationState.lastUpdatedAt,
                            ),
                          );
                        }

                        final group = groups[index - 1];
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Padding(
                                padding: const EdgeInsets.only(
                                  left: 4,
                                  bottom: 10,
                                ),
                                child: Text(
                                  group.label,
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleSmall
                                      ?.copyWith(
                                        fontWeight: FontWeight.w700,
                                      ),
                                ),
                              ),
                              ...group.notifications.map(
                                (notification) => NotificationTile(
                                  notification: notification,
                                  onTap: () => ref
                                      .read(notificationActionsProvider)
                                      .openNotification(context, notification),
                                  onDismiss: () => ref
                                      .read(notificationActionsProvider)
                                      .deleteNotification(notification.id),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                );
              },
            ),
          );
        },
        error: (error, stack) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: ActionableErrorWidget(
              error: error,
              onRetry: () => ref.read(notificationActionsProvider).refresh(),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _markAllAsRead(BuildContext context, WidgetRef ref) async {
    try {
      await ref.read(notificationActionsProvider).markAllAsRead();
      if (!context.mounted) {
        return;
      }
      SnackBarHelper.success(
        context,
        ref.l(
          (localizations) => localizations.allNotificationsMarkedAsRead,
        ),
      );
    } catch (error) {
      if (!context.mounted) {
        return;
      }
      SnackBarHelper.error(
        context,
        error.toString().replaceAll('Exception: ', ''),
      );
    }
  }

  void _showNotificationSettings(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => const NotificationSettingsPage(),
      ),
    );
  }

  void _showFilters(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) => const NotificationFiltersSheet(),
    );
  }

  List<_NotificationGroup> _groupNotifications(
    List<NotificationModel> notifications,
  ) {
    final groups = <DateTime, List<NotificationModel>>{};
    for (final notification in notifications) {
      final localDate = notification.createdAt.toLocal();
      final dayKey = DateTime(localDate.year, localDate.month, localDate.day);
      groups.putIfAbsent(dayKey, () => <NotificationModel>[]).add(notification);
    }

    final keys = groups.keys.toList()
      ..sort((left, right) => right.compareTo(left));
    return keys
        .map(
          (key) => _NotificationGroup(
            label: _formatDayLabel(key),
            notifications: groups[key]!
              ..sort(
                (left, right) => right.createdAt.compareTo(left.createdAt),
              ),
          ),
        )
        .toList(growable: false);
  }

  String _formatDayLabel(DateTime day) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    if (day == today) {
      return 'Today';
    }
    if (day == yesterday) {
      return 'Yesterday';
    }
    return '${day.day}/${day.month}/${day.year}';
  }
}

class NotificationSettingsPage extends ConsumerWidget {
  const NotificationSettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(notificationSettingsProvider);

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Text(
          ref.l((localizations) => localizations.notificationSettings),
        ),
        actions: [
          IconButton(
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.close),
          ),
        ],
      ),
      body: settings == null
          ? const Center(child: CircularProgressIndicator())
          : _buildSettingsContent(context, settings, ref),
    );
  }

  Widget _buildSettingsContent(
    BuildContext context,
    NotificationSettings settings,
    WidgetRef ref,
  ) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _buildSectionHeader(
          context,
          ref.l((localizations) => localizations.notificationTypes),
        ),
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
          subtitle: ref.l(
            (localizations) => localizations.orderStatusUpdatesSubtitle,
          ),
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
          subtitle: ref.l(
            (localizations) => localizations.dailySummarySubtitle,
          ),
          value: settings.dailySummaryNotifications,
          onChanged: (value) {
            ref
                .read(notificationSettingsProvider.notifier)
                .toggleNotificationType('dailySummary', value);
          },
        ),
        const SizedBox(height: 24),
        _buildSectionHeader(
          context,
          ref.l((localizations) => localizations.notificationPreferences),
        ),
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
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: Theme.of(context).colorScheme.primary,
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
      title: Text(title),
      subtitle: Text(
        subtitle,
        style: TextStyle(
          color: Theme.of(context).brightness == Brightness.dark
              ? Colors.grey[400]
              : Colors.grey[600],
        ),
      ),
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

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  ref.l((localizations) => localizations.filterNotifications),
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const Spacer(),
                TextButton(
                  onPressed: () {
                    ref
                        .read(notificationFiltersProvider.notifier)
                        .resetFilters();
                  },
                  child: Text(ref.l((localizations) => localizations.reset)),
                ),
              ],
            ),
            const SizedBox(height: 12),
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
              ref.l((localizations) => localizations.notifications),
              filters.showGeneralNotifications,
              (value) => ref
                  .read(notificationFiltersProvider.notifier)
                  .toggleGeneralNotifications(value),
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
            const SizedBox(height: 8),
          ],
        ),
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

class _NotificationSummaryCard extends StatelessWidget {
  final int unreadCount;
  final int totalCount;
  final DateTime? lastUpdatedAt;

  const _NotificationSummaryCard({
    required this.unreadCount,
    required this.totalCount,
    required this.lastUpdatedAt,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final statusText = unreadCount == 0
        ? 'All caught up'
        : '$unreadCount unread notification${unreadCount == 1 ? '' : 's'}';

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          colors: [
            cs.primary.withOpacity(0.12),
            cs.secondary.withOpacity(0.08),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(color: cs.outlineVariant.withOpacity(0.35)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: cs.primary.withOpacity(0.14),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              unreadCount > 0
                  ? Icons.notifications_active_rounded
                  : Icons.notifications_none_rounded,
              color: cs.primary,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  statusText,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 4),
                Text(
                  totalCount == 0
                      ? 'New activity will appear here.'
                      : 'Showing $totalCount notification${totalCount == 1 ? '' : 's'}${lastUpdatedAt != null ? ' • updated ${_formatTime(lastUpdatedAt!)}' : ''}',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: cs.onSurface.withOpacity(0.7),
                      ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _formatTime(DateTime dateTime) {
    final local = dateTime.toLocal();
    return '${local.hour}:${local.minute.toString().padLeft(2, '0')}';
  }
}

class _NotificationGroup {
  final String label;
  final List<NotificationModel> notifications;

  const _NotificationGroup({
    required this.label,
    required this.notifications,
  });
}
