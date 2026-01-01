import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providerstable_providers.dart';

/// POS Settings & Configuration
/// Allows customization of POS behavior, notifications, and display settings
class POSSettingsPanel extends ConsumerStatefulWidget {
  final VoidCallback? onClose;

  const POSSettingsPanel({super.key, this.onClose});

  @override
  ConsumerState<POSSettingsPanel> createState() => _POSSettingsPanelState();
}

class _POSSettingsPanelState extends ConsumerState<POSSettingsPanel> {
  late bool _autoRefresh;
  late int _refreshIntervalSeconds;
  late bool _soundNotifications;
  late bool _vibrationAlerts;
  late int _urgentThresholdMinutes;

  @override
  void initState() {
    super.initState();
    _autoRefresh = true;
    _refreshIntervalSeconds = 5;
    _soundNotifications = true;
    _vibrationAlerts = true;
    _urgentThresholdMinutes = 20;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('POS Settings'),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: widget.onClose ?? () => Navigator.pop(context),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Display Settings
          Text(
            'Display Settings',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  SwitchListTile(
                    title: const Text('Wall Display Mode'),
                    subtitle: const Text('Kitchen Display System (KDS)'),
                    value: ref.watch(wallDisplayModeProvider),
                    onChanged: (val) =>
                        ref.read(wallDisplayModeProvider.notifier).state = val,
                  ),
                  Divider(color: theme.dividerColor),
                  SwitchListTile(
                    title: const Text('Auto Refresh'),
                    subtitle: const Text('Automatically refresh orders'),
                    value: _autoRefresh,
                    onChanged: (val) => setState(() => _autoRefresh = val),
                  ),
                  if (_autoRefresh) ...[
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Refresh Interval: ${_refreshIntervalSeconds}s',
                            style: theme.textTheme.bodySmall,
                          ),
                          Slider(
                            value: _refreshIntervalSeconds.toDouble(),
                            min: 2,
                            max: 30,
                            divisions: 28,
                            label: '${_refreshIntervalSeconds}s',
                            onChanged: (val) => setState(
                                () => _refreshIntervalSeconds = val.toInt()),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),

          // Notification Settings
          Text(
            'Notification Settings',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  SwitchListTile(
                    title: const Text('Sound Notifications'),
                    subtitle: const Text('Play sound for order updates'),
                    value: _soundNotifications,
                    onChanged: (val) =>
                        setState(() => _soundNotifications = val),
                  ),
                  Divider(color: theme.dividerColor),
                  SwitchListTile(
                    title: const Text('Vibration Alerts'),
                    subtitle: const Text('Vibrate on urgent notifications'),
                    value: _vibrationAlerts,
                    onChanged: (val) => setState(() => _vibrationAlerts = val),
                  ),
                  Divider(color: theme.dividerColor),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Urgent Threshold',
                              style: theme.textTheme.titleSmall,
                            ),
                            Text(
                              '$_urgentThresholdMinutes min',
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        Slider(
                          value: _urgentThresholdMinutes.toDouble(),
                          min: 5,
                          max: 60,
                          divisions: 11,
                          label: '${_urgentThresholdMinutes}m',
                          onChanged: (val) => setState(
                              () => _urgentThresholdMinutes = val.toInt()),
                        ),
                        Text(
                          'Tables waiting longer than this will be marked as urgent',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurface.withOpacity(0.6),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),

          // Printer Settings
          Text(
            'Printer Settings',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.print),
                    title: const Text('Kitchen Printer'),
                    subtitle: const Text('Tap to configure'),
                    trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                    onTap: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Printer configuration coming soon'),
                        ),
                      );
                    },
                  ),
                  Divider(color: theme.dividerColor),
                  ListTile(
                    leading: const Icon(Icons.receipt),
                    title: const Text('Receipt Printer'),
                    subtitle: const Text('Tap to configure'),
                    trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                    onTap: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Printer configuration coming soon'),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),

          // Action Buttons
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => setState(() {
                    _autoRefresh = true;
                    _refreshIntervalSeconds = 5;
                    _soundNotifications = true;
                    _vibrationAlerts = true;
                    _urgentThresholdMinutes = 20;
                  }),
                  child: const Text('Reset to Defaults'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Settings saved'),
                        duration: Duration(seconds: 2),
                      ),
                    );
                    if (widget.onClose != null) {
                      widget.onClose!();
                    } else {
                      Navigator.pop(context);
                    }
                  },
                  child: const Text('Save Settings'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
