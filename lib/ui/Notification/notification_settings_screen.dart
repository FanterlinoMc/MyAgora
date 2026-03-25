import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../helpers/localization_helper.dart';
import '../../providers/notification_provider.dart';

class NotificationSettingsScreen extends ConsumerWidget {
  const NotificationSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settingsNotifier = ref.watch(notificationSettingsProvider.notifier);
    final settings = ref.watch(notificationSettingsProvider);
    final preferences = ref.watch(notificationPreferencesProvider);

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        title: Text(ref.l((localizations) =>
            localizations.notificationSettings ?? 'Notification Settings')),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              // Refresh settings
              ref.invalidate(notificationSettingsProvider);
            },
          ),
        ],
      ),
      body: settings == null
          ? const Center(
              child: CircularProgressIndicator(),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _buildSectionHeader(
                    ref,
                    ref.l((localizations) =>
                        localizations.orderNotifications ??
                        'Order Notifications')),
                SwitchListTile(
                  title: Text(
                      ref.l((localizations) =>
                          localizations.newOrders ?? 'New Orders'),
                      style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurface)),
                  subtitle: Text(
                      ref.l((localizations) =>
                          localizations.newOrdersSubtitle ??
                          'Get notified when customers place new orders'),
                      style: TextStyle(
                          color: Theme.of(context).brightness == Brightness.dark
                              ? Colors.grey[400]
                              : Colors.grey[600])),
                  value: preferences.hasNewOrderNotifications,
                  onChanged: (value) {
                    settingsNotifier.toggleNotificationType(
                        ref.l((localizations) =>
                            localizations.newOrder ?? 'New Order'),
                        value);
                  },
                ),
                SwitchListTile(
                  title: Text(
                      ref.l((localizations) =>
                          localizations.orderStatusUpdates ??
                          'Order Status Updates'),
                      style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurface)),
                  subtitle: Text(
                      ref.l((localizations) =>
                          localizations.orderStatusUpdatesSubtitle ??
                          'Get notified when order status changes'),
                      style: TextStyle(
                          color: Theme.of(context).brightness == Brightness.dark
                              ? Colors.grey[400]
                              : Colors.grey[600])),
                  value: preferences.hasOrderStatusNotifications,
                  onChanged: (value) {
                    settingsNotifier.toggleNotificationType(
                        ref.l((localizations) =>
                            localizations.orderStatus ?? 'Order Status'),
                        value);
                  },
                ),
                const Divider(),
                _buildSectionHeader(
                    ref,
                    ref.l((localizations) =>
                        localizations.communication ?? 'Communication')),
                SwitchListTile(
                  title: Text(
                      ref.l((localizations) =>
                          localizations.newMessages ?? 'New Messages'),
                      style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurface)),
                  subtitle: Text(
                      ref.l((localizations) =>
                          localizations.newMessagesSubtitle ??
                          'Get notified when you receive new messages'),
                      style: TextStyle(
                          color: Theme.of(context).brightness == Brightness.dark
                              ? Colors.grey[400]
                              : Colors.grey[600])),
                  value: preferences.hasNewMessageNotifications,
                  onChanged: (value) {
                    settingsNotifier.toggleNotificationType(
                        ref.l((localizations) =>
                            localizations.newMessage ?? 'New Message'),
                        value);
                  },
                ),
                const Divider(),
                _buildSectionHeader(
                    ref,
                    ref.l((localizations) =>
                        localizations.summaryNotifications ??
                        'Summary Notifications')),
                SwitchListTile(
                  title: Text(
                      ref.l((localizations) =>
                          localizations.dailySummary ?? 'Daily Summary'),
                      style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurface)),
                  subtitle: Text(
                      ref.l((localizations) =>
                          localizations.dailySummarySubtitle ??
                          'Get a daily summary of your activities'),
                      style: TextStyle(
                          color: Theme.of(context)
                              .colorScheme
                              .onSurface
                              .withOpacity(0.6))),
                  value: preferences.hasDailySummaryNotifications,
                  onChanged: (value) {
                    settingsNotifier.toggleNotificationType(
                        ref.l((localizations) =>
                            localizations.dailySummary ?? 'Daily Summary'),
                        value);
                  },
                ),
                const Divider(),
                _buildSectionHeader(
                    ref,
                    ref.l(
                      (localizations) =>
                          localizations.notificationPreferences ??
                          'Notification Preferences',
                    )),
                SwitchListTile(
                  title: Text(
                      ref.l((localizations) => localizations.sound ?? 'Sound'),
                      style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurface)),
                  subtitle: Text(
                      ref.l((localizations) =>
                          localizations.soundSubtitle ??
                          'Play sound for notifications'),
                      style: TextStyle(
                          color: Theme.of(context)
                              .colorScheme
                              .onSurface
                              .withOpacity(0.6))),
                  value: preferences.hasSoundEnabled,
                  onChanged: (value) {
                    settingsNotifier.toggleSound(value);
                  },
                ),
                SwitchListTile(
                  title: Text(
                      ref.l((localizations) =>
                          localizations.vibration ?? 'Vibration'),
                      style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurface)),
                  subtitle: Text(
                      ref.l((localizations) =>
                          localizations.vibrationSubtitle ??
                          'Vibrate for notifications'),
                      style: TextStyle(
                          color: Theme.of(context)
                              .colorScheme
                              .onSurface
                              .withOpacity(0.6))),
                  value: preferences.hasVibrationEnabled,
                  onChanged: (value) {
                    settingsNotifier.toggleVibration(value);
                  },
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: () {
                    settingsNotifier.resetToDefaults();
                  },
                  child: Text(ref.l((localizations) =>
                      localizations.resetToDefaults ?? 'Reset to Defaults')),
                ),
              ],
            ),
    );
  }

  Widget _buildSectionHeader(WidgetRef ref, String title) {
    return Builder(
      builder: (context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
        child: Text(
          title,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Theme.of(context).colorScheme.primary,
          ),
        ),
      ),
    );
  }
}
