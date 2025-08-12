import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../Data/notification_service.dart';
import '../../helpers/localization_helper.dart';

class NotificationTestButton extends ConsumerWidget {
  const NotificationTestButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ElevatedButton(
      onPressed: () async {
        try {
          final notificationService = NotificationService();
          await notificationService.testNotificationSystem();

          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(ref.l((localizations) =>
                    localizations.testNotificationSent ??
                    'Test notification sent')),
                backgroundColor: Colors.green,
              ),
            );
          }
        } catch (e) {
          if (context.mounted) {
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
      },
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.notifications),
          const SizedBox(width: 8),
          Text(ref.l((localizations) =>
              localizations.testFCMNotification ?? 'Test FCM Notification')),
        ],
      ),
    );
  }
}
