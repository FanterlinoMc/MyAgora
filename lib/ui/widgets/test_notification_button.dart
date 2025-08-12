import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../helpers/localization_helper.dart';
import '../../providers/local_notification_provider.dart';

class TestNotificationButton extends ConsumerWidget {
  const TestNotificationButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ElevatedButton.icon(
      onPressed: () => _testNotification(context, ref),
      icon: const Icon(Icons.notifications),
      label: Text(ref.l((localizations) =>
          localizations.testNotification ?? 'Test Notification')),
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      ),
    );
  }

  Future<void> _testNotification(BuildContext context, WidgetRef ref) async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(ref.l((localizations) =>
              localizations.pleaseLogInToTestNotifications ??
              'Please log in to test notifications')),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    try {
      final notificationActions = ref.read(notificationActionsProvider);
      await notificationActions.testNotification(user.uid);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(ref.l((localizations) =>
              localizations.testNotificationSent ?? 'Test notification sent')),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(ref
              .l((localizations) =>
                  localizations.errorSendingTestNotification ??
                  'Error sending test notification')
              .replaceAll('{error}', e.toString())),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
}
