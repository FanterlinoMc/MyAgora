import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../helpers/app_logger.dart';
import '../../helpers/localization_helper.dart';
import '../../helpers/streams_providers.dart';
import '../Notification/test_notification_button.dart';
import '../../providers/notification_provider.dart';
import '../../providers/repository_providers.dart';

class NotificationTestPage extends ConsumerWidget {
  const NotificationTestPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final clientManager = ref.watch(supabaseProvider);
    final userId = clientManager.userId;
    final userEmail = clientManager.user?.email;

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        title: Text(ref.l((localizations) =>
            localizations.notificationTest ?? 'Notification Test')),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              ref.l((localizations) =>
                  localizations.localNotificationSystemTest ??
                  'Local Notification System Test'),
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            if (userId != null) ...[
              Text(
                ref
                    .l((localizations) =>
                        localizations.loggedInAs ?? 'Logged in as')
                    .replaceAll('{email}', userEmail ?? ''),
                style: const TextStyle(fontSize: 16),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
            ],
            const TestNotificationButton(),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () => _testNewOrderNotification(context, ref),
              icon: const Icon(Icons.shopping_cart),
              label: Text(ref.l((localizations) =>
                  localizations.testNewOrderNotification ??
                  'Test New Order Notification')),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                foregroundColor: Colors.white,
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () => _testNewMessageNotification(context, ref),
              icon: const Icon(Icons.message),
              label: Text(ref.l((localizations) =>
                  localizations.testNewMessageNotification ??
                  'Test New Message Notification')),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.orange,
                foregroundColor: Colors.white,
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () => _testOrderStatusUpdateNotification(context, ref),
              icon: const Icon(Icons.update),
              label: Text(ref.l((localizations) =>
                  localizations.testOrderStatusUpdate ??
                  'Test Order Status Update')),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.purple,
                foregroundColor: Colors.white,
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              ref.l((localizations) =>
                  localizations.instructions ?? 'Instructions'),
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '${ref.l((localizations) => localizations.tapAnyTestButton ?? 'Tap any test button')}\n'
              '${ref.l((localizations) => localizations.checkDeviceForNotification ?? 'Check device for notification')}\n'
              '${ref.l((localizations) => localizations.tapNotificationToTestNavigation ?? 'Tap notification to test navigation')}\n'
              // Rows are written to Supabase's `notifications` table and read
              // back by the inbox; nothing here touches Firestore.
              '${ref.l((localizations) => localizations.notificationTestSavedToInbox)}',
              style: const TextStyle(fontSize: 14),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _testNewOrderNotification(
      BuildContext context, WidgetRef ref) async {
    final clientManager = ref.read(supabaseProvider);
    final userId = clientManager.userId;

    if (userId == null) {
      _showErrorSnackBar(
          context,
          ref.l((localizations) =>
              localizations.pleaseLogInToTestNotifications ??
              'Please log in to test notifications'));
      return;
    }

    try {
      // A new-order notification goes to a STORE's owner, so it needs a store
      // id. This used to pass the user id, which matches no store: nothing was
      // sent and success was shown. The tester's own active store is used, and
      // the page says so when there is none.
      final stores =
          await ref.read(storeRepositoryProvider).getOwnerStores(userId);
      if (!context.mounted) return;
      if (stores.isEmpty) {
        _showErrorSnackBar(
          context,
          ref.l((localizations) => localizations.notificationTestNoActiveStore),
        );
        return;
      }

      final notificationActions = ref.read(notificationActionsProvider);
      final bool sent = await notificationActions.sendNewOrderNotification(
        storeId: stores.first.id,
        customerName: 'John Doe',
        orderNumber: 'ORD-${DateTime.now().millisecondsSinceEpoch}',
        totalAmount: 99.99,
      );
      if (!context.mounted) return;

      if (!sent) {
        _showErrorSnackBar(
          context,
          ref.l((localizations) => localizations.notificationTestNotSent),
        );
        return;
      }

      _showSuccessSnackBar(
          context,
          ref.l((localizations) =>
              localizations.newOrderNotificationSent ??
              'New order notification sent'));
    } catch (error, stackTrace) {
      _reportFailure(context, ref, error, stackTrace);
    }
  }

  /// A failed send, in the reader's language. The exception goes to the log,
  /// not the screen: it is English and often a raw Postgres message.
  void _reportFailure(
    BuildContext context,
    WidgetRef ref,
    Object error,
    StackTrace stackTrace,
  ) {
    AppLogger.error('Notification test failed: $error', error, stackTrace);
    if (!context.mounted) return;
    _showErrorSnackBar(
      context,
      ref.l((localizations) => localizations.notificationTestSendFailed),
    );
  }

  Future<void> _testNewMessageNotification(
      BuildContext context, WidgetRef ref) async {
    final clientManager = ref.read(supabaseProvider);
    final userId = clientManager.userId;

    if (userId == null) {
      _showErrorSnackBar(
          context,
          ref.l((localizations) =>
              localizations.pleaseLogInToTestNotifications ??
              'Please log in to test notifications'));
      return;
    }

    try {
      final notificationActions = ref.read(notificationActionsProvider);
      await notificationActions.sendNewMessageNotification(
        recipientId: userId,
        senderId: 'sender123',
        senderName: 'Jane Smith',
        messageId: 'MSG-${DateTime.now().millisecondsSinceEpoch}',
      );
      if (!context.mounted) return;

      _showSuccessSnackBar(
          context,
          ref.l((localizations) =>
              localizations.newMessageNotificationSent ??
              'New message notification sent'));
    } catch (error, stackTrace) {
      _reportFailure(context, ref, error, stackTrace);
    }
  }

  Future<void> _testOrderStatusUpdateNotification(
      BuildContext context, WidgetRef ref) async {
    final clientManager = ref.read(supabaseProvider);
    final userId = clientManager.userId;

    if (userId == null) {
      _showErrorSnackBar(
          context,
          ref.l((localizations) =>
              localizations.pleaseLogInToTestNotifications ??
              'Please log in to test notifications'));
      return;
    }

    try {
      final notificationActions = ref.read(notificationActionsProvider);
      await notificationActions.sendOrderStatusUpdateNotification(
        customerId: userId,
        orderNumber: 'ORD-${DateTime.now().millisecondsSinceEpoch}',
        status: 'Shipped',
        orderId: 'order123',
      );
      if (!context.mounted) return;

      _showSuccessSnackBar(
          context,
          ref.l((localizations) =>
              localizations.orderStatusUpdateNotificationSent ??
              'Order status update notification sent'));
    } catch (error, stackTrace) {
      _reportFailure(context, ref, error, stackTrace);
    }
  }

  void _showSuccessSnackBar(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.green,
      ),
    );
  }

  void _showErrorSnackBar(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
      ),
    );
  }
}
