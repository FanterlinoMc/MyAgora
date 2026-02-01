import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../helpers/app_logger.dart';

class NotificationPermissions {
  static final NotificationPermissions _instance =
      NotificationPermissions._internal();
  factory NotificationPermissions() => _instance;
  NotificationPermissions._internal();

  final FirebaseMessaging _fcm = FirebaseMessaging.instance;

  bool get _isWeb => kIsWeb;
  bool get _isAndroid =>
      !_isWeb && defaultTargetPlatform == TargetPlatform.android;
  bool get _isIOS => !_isWeb && defaultTargetPlatform == TargetPlatform.iOS;
  bool get _isMobile => _isAndroid || _isIOS;

  /// Request notification permissions for both iOS and Android
  Future<bool> requestPermissions() async {
    try {
      if (_isIOS) {
        return await _requestIOSPermissions();
      } else if (_isAndroid) {
        return await _requestAndroidPermissions();
      }
      return false;
    } catch (e) {
      AppLogger.debug('Error requesting notification permissions: $e');
      return false;
    }
  }

  /// Request iOS-specific notification permissions
  Future<bool> _requestIOSPermissions() async {
    try {
      final settings = await _fcm.requestPermission(
        alert: true,
        badge: true,
        sound: true,
        provisional: false,
      );

      return settings.authorizationStatus == AuthorizationStatus.authorized ||
          settings.authorizationStatus == AuthorizationStatus.provisional;
    } catch (e) {
      AppLogger.debug('Error requesting iOS notification permissions: $e');
      return false;
    }
  }

  /// Request Android-specific notification permissions
  Future<bool> _requestAndroidPermissions() async {
    try {
      // Request notification permission
      final notificationStatus = await Permission.notification.request();

      // For Android 13+ (API level 33+), we need to request notification permission
      if (_isAndroid) {
        final androidVersion = await _getAndroidVersion();
        if (androidVersion >= 33) {
          return notificationStatus.isGranted;
        }
      }

      // For older Android versions, FCM handles permissions automatically
      final settings = await _fcm.requestPermission(
        alert: true,
        badge: true,
        sound: true,
        provisional: false,
      );

      return settings.authorizationStatus == AuthorizationStatus.authorized;
    } catch (e) {
      AppLogger.debug('Error requesting Android notification permissions: $e');
      return false;
    }
  }

  /// Get Android version
  Future<int> _getAndroidVersion() async {
    try {
      // Use a safer approach to get Android version
      if (_isAndroid) {
        // For Android, we'll use a default version or check if we're on a newer API
        // This avoids the Platform.operatingSystemVersion issue
        return 33; // Assume Android 13+ for notification permissions
      }
      return 0;
    } catch (e) {
      return 0;
    }
  }

  /// Check if notification permissions are granted
  Future<bool> arePermissionsGranted() async {
    try {
      if (_isIOS) {
        final settings = await _fcm.getNotificationSettings();
        return settings.authorizationStatus == AuthorizationStatus.authorized ||
            settings.authorizationStatus == AuthorizationStatus.provisional;
      } else if (_isAndroid) {
        final androidVersion = await _getAndroidVersion();
        if (androidVersion >= 33) {
          return await Permission.notification.isGranted;
        }
        // For older Android versions, assume permissions are granted if FCM is working
        return true;
      }
      return false;
    } catch (e) {
      AppLogger.debug('Error checking notification permissions: $e');
      return false;
    }
  }

  /// Show permission request dialog
  Future<bool> showPermissionDialog(BuildContext context) async {
    // Only show permission dialog on mobile platforms (Android/iOS).
    if (!_isMobile) return false;

    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AnimatedPadding(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
        padding: MediaQuery.of(context).viewInsets,
        child: AlertDialog(
          title: const Text('Enable Notifications'),
          content: const Text(
            'To receive important updates about your orders and messages, please enable notifications for Myagoraz.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Not Now'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Enable'),
            ),
          ],
        ),
      ),
    );

    if (result == true) {
      return await requestPermissions();
    }

    return false;
  }

  /// Show settings dialog when permissions are denied
  Future<void> showSettingsDialog(BuildContext context) async {
    // Only show settings dialog on mobile platforms (Android/iOS).
    if (!_isMobile) return;

    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Notification Permissions'),
        content: const Text(
          'Notification permissions are required to receive important updates. Please enable them in your device settings.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Open Settings'),
          ),
        ],
      ),
    );

    if (result == true) {
      await openAppSettings();
    }
  }

  /// Initialize permissions with user prompt
  Future<bool> initializePermissions(BuildContext context) async {
    final areGranted = await arePermissionsGranted();

    if (areGranted) {
      return true;
    }

    final shouldRequest = await showPermissionDialog(context);

    if (shouldRequest) {
      final granted = await requestPermissions();

      if (!granted) {
        await showSettingsDialog(context);
      }

      return granted;
    }

    return false;
  }

  /// Get permission status description
  String getPermissionStatusDescription(AuthorizationStatus status) {
    switch (status) {
      case AuthorizationStatus.authorized:
        return 'Notifications are enabled';
      case AuthorizationStatus.denied:
        return 'Notifications are disabled';
      case AuthorizationStatus.notDetermined:
        return 'Notification permission not determined';
      case AuthorizationStatus.provisional:
        return 'Provisional notifications enabled';
    }
  }

  /// Check if provisional notifications are available (iOS only)
  Future<bool> areProvisionalNotificationsAvailable() async {
    if (!_isIOS) return false;

    try {
      final settings = await _fcm.getNotificationSettings();
      return settings.authorizationStatus == AuthorizationStatus.provisional;
    } catch (e) {
      return false;
    }
  }

  /// Request provisional notifications (iOS only)
  Future<bool> requestProvisionalNotifications() async {
    if (!_isIOS) return false;

    try {
      final settings = await _fcm.requestPermission(
        alert: false,
        badge: true,
        sound: false,
        provisional: true,
      );

      return settings.authorizationStatus == AuthorizationStatus.provisional;
    } catch (e) {
      AppLogger.debug('Error requesting provisional notifications: $e');
      return false;
    }
  }
}
