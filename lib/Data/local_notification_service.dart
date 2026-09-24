import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:universal_html/html.dart' as html;

import '../Models/notification_model.dart';
import '../helpers/app_logger.dart';

typedef LocalNotificationTapHandler = Future<void> Function(
    Map<String, dynamic> payload);

class LocalNotificationService {
  static final LocalNotificationService _instance =
      LocalNotificationService._internal();
  factory LocalNotificationService() => _instance;
  LocalNotificationService._internal();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  static bool _initialized = false;
  static const String _androidNotificationIcon = 'ic_notification';
  static const String _androidLauncherIcon = '@mipmap/ic_launcher';
  final Set<String> _shownNotificationKeys = <String>{};
  final List<Map<String, dynamic>> _pendingTapPayloads =
      <Map<String, dynamic>>[];
  LocalNotificationTapHandler? _tapHandler;

  Future<void> initialize() async {
    if (_initialized) return;
    try {
      if (kIsWeb) {
        _initialized = true;
        AppLogger.info('✅ LocalNotificationService ready for web');
        return;
      }

      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings(_androidLauncherIcon),
          iOS: DarwinInitializationSettings(),
        ),
        onDidReceiveNotificationResponse: (NotificationResponse response) {
          unawaited(_handleTapPayload(response.payload));
        },
      );

      final launchDetails = await _plugin.getNotificationAppLaunchDetails();
      if (launchDetails?.didNotificationLaunchApp ?? false) {
        unawaited(
          _handleTapPayload(launchDetails?.notificationResponse?.payload),
        );
      }

      final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      if (androidPlugin != null) {
        final granted = await androidPlugin.requestNotificationsPermission();
        AppLogger.debug('Android local notification permission: $granted');
      }

      final iosPlugin = _plugin.resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin>();
      if (iosPlugin != null) {
        final granted = await iosPlugin.requestPermissions(
          alert: true,
          badge: true,
          sound: true,
        );
        AppLogger.debug('iOS local notification permission: $granted');
      }

      final macosPlugin = _plugin.resolvePlatformSpecificImplementation<
          MacOSFlutterLocalNotificationsPlugin>();
      if (macosPlugin != null) {
        final granted = await macosPlugin.requestPermissions(
          alert: true,
          badge: true,
          sound: true,
        );
        AppLogger.debug('macOS local notification permission: $granted');
      }

      _initialized = true;
      AppLogger.info('✅ LocalNotificationService ready');
    } catch (e) {
      AppLogger.error('Failed to initialize notifications: $e');
    }
  }

  Future<void> showNotification({
    required String title,
    required String body,
    int? notificationId,
    String? notificationKey,
    String? payload,
    String channelId = 'general_notifications',
    String channelName = 'General Notifications',
    String channelDescription = 'General app notifications',
  }) async {
    final dedupeKey = notificationKey ?? payload ?? '$title|$body';
    if (dedupeKey.trim().isNotEmpty && !_rememberNotificationKey(dedupeKey)) {
      return;
    }

    try {
      if (kIsWeb) {
        await _showWebNotification(
          title: title,
          body: body,
          notificationKey: dedupeKey,
          payload: payload,
        );
        return;
      }

      await initialize();
      await _plugin.show(
        id: notificationId ?? title.hashCode,
        title: title,
        body: body,
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            channelId,
            channelName,
            channelDescription: channelDescription,
            importance: Importance.max,
            priority: Priority.high,
            icon: _androidNotificationIcon,
            largeIcon: const DrawableResourceAndroidBitmap('ic_launcher'),
            visibility: NotificationVisibility.public,
            category: AndroidNotificationCategory.message,
            styleInformation: BigTextStyleInformation(body),
          ),
          iOS: const DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
          ),
        ),
        payload: payload,
      );
    } catch (e) {
      AppLogger.error('Failed to show notification: $e');
    }
  }

  static Future<void> showBackgroundRemoteMessageNotification({
    required String title,
    required String body,
    required Map<String, dynamic> payload,
    String channelId = 'general_notifications',
    String channelName = 'General Notifications',
    String channelDescription = 'General app notifications',
  }) async {
    if (kIsWeb) {
      return;
    }

    final plugin = FlutterLocalNotificationsPlugin();
    try {
      await plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings(_androidLauncherIcon),
          iOS: DarwinInitializationSettings(),
        ),
      );

      await plugin.show(
        id: payload['notificationId']?.hashCode ?? title.hashCode,
        title: title,
        body: body,
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            channelId,
            channelName,
            channelDescription: channelDescription,
            importance: Importance.max,
            priority: Priority.high,
            icon: _androidNotificationIcon,
            largeIcon: const DrawableResourceAndroidBitmap('ic_launcher'),
            visibility: NotificationVisibility.public,
            category: AndroidNotificationCategory.message,
            styleInformation: BigTextStyleInformation(body),
          ),
          iOS: const DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
          ),
        ),
        payload: json.encode(payload),
      );
    } catch (error, stackTrace) {
      AppLogger.error(
        'Failed to show background notification: $error',
        error,
        stackTrace,
      );
    }
  }

  /// [title] and [body] are the text to show, composed in the reader's
  /// language by the caller (`NotificationCenterController`). The stored
  /// `notification.title`/`body` are English and are only the fallback. The
  /// dedupe key stays the notification id, so the language cannot break it.
  Future<void> showModelNotification(
    NotificationModel notification, {
    String? title,
    String? body,
  }) async {
    final channel = _channelForType(notification.type);
    final String shownTitle =
        title?.trim().isNotEmpty == true ? title! : notification.title;
    final String shownBody = body ?? notification.body;
    await showNotification(
      title: shownTitle,
      body: shownBody,
      notificationId: notification.id.hashCode,
      notificationKey: notification.id,
      payload: json.encode(notification.toMap()),
      channelId: channel.id,
      channelName: channel.name,
      channelDescription: channel.description,
    );
  }

  Future<void> triggerNewOrderNotification({
    required String storeId,
    required String customerName,
    required String orderNumber,
    required double totalAmount,
  }) async {
    try {
      final title = 'New order: $orderNumber';
      final body =
          '$customerName placed an order worth ${totalAmount.toStringAsFixed(2)} EGP';
      await showNotification(
        title: title,
        body: body,
        payload: storeId,
        notificationKey: '$storeId:$orderNumber',
        channelId: 'order_notifications',
        channelName: 'Order Notifications',
        channelDescription: 'Alerts about new and updated orders',
      );
    } catch (e) {
      AppLogger.error('Failed to trigger new order notification: $e');
    }
  }

  Future<void> _showWebNotification({
    required String title,
    required String body,
    required String notificationKey,
    String? payload,
  }) async {
    if (!html.Notification.supported) {
      AppLogger.warning('Browser notifications are not supported here.');
      return;
    }

    var permission = html.Notification.permission;
    if (permission != 'granted') {
      permission = await html.Notification.requestPermission();
    }

    if (permission != 'granted') {
      AppLogger.warning(
        'Browser notification permission was not granted for $notificationKey.',
      );
      return;
    }

    final notification = html.Notification(
      title,
      body: body,
      tag: notificationKey,
    );
    notification.onClick.listen((_) {
      notification.close();
      unawaited(_handleTapPayload(payload));
    });
  }

  void setTapHandler(LocalNotificationTapHandler handler) {
    _tapHandler = handler;
    if (_pendingTapPayloads.isEmpty) {
      return;
    }

    final pendingPayloads =
        List<Map<String, dynamic>>.from(_pendingTapPayloads);
    _pendingTapPayloads.clear();
    for (final payload in pendingPayloads) {
      unawaited(_dispatchTapPayload(payload));
    }
  }

  void clearTapHandler() {
    _tapHandler = null;
  }

  Future<void> _handleTapPayload(String? rawPayload) async {
    if (rawPayload == null || rawPayload.trim().isEmpty) {
      AppLogger.debug('Notification tap received without payload.');
      return;
    }

    final payload = _decodePayload(rawPayload);
    if (payload == null || payload.isEmpty) {
      AppLogger.warning('Notification tap payload could not be decoded.');
      return;
    }

    if (_tapHandler == null) {
      _pendingTapPayloads.add(payload);
      if (_pendingTapPayloads.length > 20) {
        _pendingTapPayloads.removeAt(0);
      }
      return;
    }

    await _dispatchTapPayload(payload);
  }

  Future<void> _dispatchTapPayload(Map<String, dynamic> payload) async {
    final handler = _tapHandler;
    if (handler == null) {
      _pendingTapPayloads.add(payload);
      return;
    }

    try {
      await handler(payload);
    } catch (error, stackTrace) {
      AppLogger.error(
        'Failed to process local notification tap: $error',
        error,
        stackTrace,
      );
    }
  }

  Map<String, dynamic>? _decodePayload(String rawPayload) {
    try {
      final decoded = json.decode(rawPayload);
      if (decoded is Map<String, dynamic>) {
        return Map<String, dynamic>.from(decoded);
      }
      if (decoded is Map) {
        return decoded.map(
          (key, value) => MapEntry(key.toString(), value),
        );
      }
    } catch (error, stackTrace) {
      AppLogger.error(
        'Failed to decode notification payload: $error',
        error,
        stackTrace,
      );
    }
    return null;
  }

  bool _rememberNotificationKey(String key) {
    if (key.trim().isEmpty) {
      return true;
    }

    final added = _shownNotificationKeys.add(key);
    if (_shownNotificationKeys.length > 200) {
      _shownNotificationKeys.remove(_shownNotificationKeys.first);
    }
    return added;
  }

  _NotificationChannel _channelForType(NotificationType type) {
    switch (type) {
      case NotificationType.newOrder:
      case NotificationType.orderStatusUpdate:
      case NotificationType.orderCancelled:
        return const _NotificationChannel(
          id: 'order_notifications',
          name: 'Order Notifications',
          description: 'Alerts about new and updated orders',
        );
      // The counter's own channel, so a barista can leave table service on
      // and silence the marketplace (or the other way round) from the Android
      // settings. Channel names are the OS's own list and are not localised —
      // the plugin registers them once, before any locale is known.
      case NotificationType.cafeTabOpened:
      case NotificationType.cafeRound:
        return const _NotificationChannel(
          id: 'cafe_notifications',
          name: 'Table Service',
          description: 'Tabs opened and rounds sent at your tables',
        );
      case NotificationType.newMessage:
        return const _NotificationChannel(
          id: 'message_notifications',
          name: 'Message Notifications',
          description: 'Alerts about new chat messages',
        );
      case NotificationType.dailySummary:
      case NotificationType.general:
      case NotificationType.test:
        return const _NotificationChannel(
          id: 'general_notifications',
          name: 'General Notifications',
          description: 'General app notifications',
        );
    }
  }
}

class _NotificationChannel {
  final String id;
  final String name;
  final String description;

  const _NotificationChannel({
    required this.id,
    required this.name,
    required this.description,
  });
}
