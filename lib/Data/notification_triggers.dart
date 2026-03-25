import 'dart:async';

import '../helpers/app_logger.dart';
import '../services/supabase/supabase_client.dart';

class NotificationTriggers {
  static final NotificationTriggers _instance =
      NotificationTriggers._internal();
  factory NotificationTriggers() => _instance;
  NotificationTriggers._internal();

  final SupabaseClientManager _supabase = SupabaseClientManager();
  StreamSubscription<List<Map<String, dynamic>>>? _orderSubscription;
  StreamSubscription<List<Map<String, dynamic>>>? _messageSubscription;
  StreamSubscription<List<Map<String, dynamic>>>? _notificationSubscription;
  bool _isInitialized = false;

  /// Set up listeners for real-time notifications
  void setupNotificationListeners() {
    if (_isInitialized) {
      return;
    }
    _isInitialized = true;
    _setupOrderListeners();
    _setupMessageListeners();
    _setupUserActivityListeners();
    AppLogger.debug('✅ Supabase notification listeners initialized');
  }

  /// Listen for new orders
  void _setupOrderListeners() {
    _orderSubscription?.cancel();
    _orderSubscription =
        _supabase.client.from('orders').stream(primaryKey: const ['id']).listen(
      (rows) {
        AppLogger.debug(
          'Order listener received ${rows.length} realtime row(s).',
        );
      },
      onError: (error, stackTrace) {
        AppLogger.error(
          'Order realtime listener failed: $error',
          error,
          stackTrace,
        );
      },
    );
  }

  /// Listen for new messages
  void _setupMessageListeners() {
    _messageSubscription?.cancel();
    _messageSubscription = _supabase.client
        .from('messages')
        .stream(primaryKey: const ['id']).listen(
      (rows) {
        AppLogger.debug(
          'Message listener received ${rows.length} realtime row(s).',
        );
      },
      onError: (error, stackTrace) {
        AppLogger.error(
          'Message realtime listener failed: $error',
          error,
          stackTrace,
        );
      },
    );
  }

  /// Listen for user activity and other triggers
  void _setupUserActivityListeners() {
    _notificationSubscription?.cancel();
    _notificationSubscription = _supabase.client
        .from('notifications')
        .stream(primaryKey: const ['id']).listen(
      (rows) {
        AppLogger.debug(
          'Notification listener received ${rows.length} realtime row(s).',
        );
      },
      onError: (error, stackTrace) {
        AppLogger.error(
          'Notification realtime listener failed: $error',
          error,
          stackTrace,
        );
      },
    );
  }

  /// Clean up listeners when app closes
  void cleanup() {
    _orderSubscription?.cancel();
    _messageSubscription?.cancel();
    _notificationSubscription?.cancel();
    _orderSubscription = null;
    _messageSubscription = null;
    _notificationSubscription = null;
    _isInitialized = false;
    AppLogger.debug('Notification listeners cleaned up');
  }
}
