# Agora Notification System

This document describes the comprehensive real-time notification system implemented for the Myagorazorm.

## Overview

The notification system provides real-time alerts to store owners when they receive new orders or messages from customers. It uses Firebase Cloud Messaging (FCM) for push notifications and includes both in-app and background notification handling.

## Features

### ✅ Core Features

- **Real-time push notifications** using Firebase Cloud Messaging
- **Background notification handling** when app is closed or in background
- **In-app notifications** using snackbars and custom overlays
- **Notification management** with read/unread status
- **Notification settings** with granular control
- **Notification filtering** by type and read status
- **Navigation** from notifications to relevant screens

### ✅ Notification Types

1. **New Orders** - Alert store owners when customers place orders
2. **New Messages** - Alert store owners when customers send messages
3. **Order Status Updates** - Alert customers when order status changes
4. **Daily Summaries** - Daily summary of orders and messages

### ✅ Optional Enhancements

- **Grouped notifications** by type
- **Notification settings** with enable/disable toggles
- **Daily summary notifications** when real-time alerts are disabled
- **Permission handling** for iOS and Android

## Architecture

### Models

- `NotificationModel` - Core notification data structure
- `NotificationSettings` - User notification preferences

### Services

- `NotificationService` - Core notification handling and FCM integration
- `NotificationTriggers` - Automatic notification triggers for orders/messages
- `NotificationPermissions` - Permission handling for iOS/Android

### Providers (Riverpod)

- `notificationServiceProvider` - Notification service instance
- `userNotificationsProvider` - Stream of user notifications
- `unreadNotificationsCountProvider` - Unread notification count
- `notificationSettingsProvider` - User notification settings
- `notificationActionsProvider` - Notification actions (mark as read, delete, etc.)
- `notificationFiltersProvider` - Notification filtering
- `filteredNotificationsProvider` - Filtered notifications stream

### UI Components

- `NotificationBadge` - Badge showing unread count
- `NotificationTile` - Individual notification display
- `NotificationSnackBar` - In-app notification snackbar
- `NotificationOverlay` - Floating notification overlay
- `NotificationsPage` - Full notifications management page

## Setup Instructions

### 1. Dependencies

Add the following to `pubspec.yaml`:

```yaml
dependencies:
  firebase_messaging: ^15.2.1
  flutter_local_notifications: ^16.1.0
  permission_handler: ^11.3.1
```

### 2. Firebase Configuration

Ensure Firebase is properly configured in your project:

- Add `google-services.json` (Android)
- Add `GoogleService-Info.plist` (iOS)
- Configure Firebase project with FCM enabled

### 3. Android Configuration

Add to `android/app/src/main/AndroidManifest.xml`:

```xml
<uses-permission android:name="android.permission.INTERNET" />
<uses-permission android:name="android.permission.VIBRATE" />
<uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED" />
<uses-permission android:name="android.permission.WAKE_LOCK" />
<uses-permission android:name="android.permission.USE_FULL_SCREEN_INTENT" />
<uses-permission android:name="android.permission.POST_NOTIFICATIONS" />
```

### 4. iOS Configuration

Add to `ios/Runner/Info.plist`:

```xml
<key>UIBackgroundModes</key>
<array>
    <string>fetch</string>
    <string>remote-notification</string>
</array>
```

### 5. Initialize Notification Service

In `lib/main.dart`:

```dart
import 'Data/notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Initialize notification service
  await NotificationService().initialize();

  runApp(const ProviderScope(child: MyApp()));
}
```

## Usage

### Basic Usage

#### 1. Add Notification Badge to Navigation

```dart
NotificationBadge(
  child: IconButton(
    icon: const Icon(Icons.notifications),
    onPressed: () => Navigator.pushNamed(context, '/notifications'),
  ),
)
```

#### 2. Show In-App Notification

```dart
NotificationSnackBarService.showCustomSnackBar(
  context,
  title: 'New Order',
  message: 'Order #123 from John Doe',
  type: NotificationType.newOrder,
  onTap: () => Navigator.pushNamed(context, '/order/123'),
);
```

#### 3. Navigate to Notifications Page

```dart
Navigator.push(
  context,
  MaterialPageRoute(builder: (context) => const NotificationsPage()),
);
```

### Advanced Usage

#### 1. Send Custom Notification

```dart
final notificationActions = ref.read(notificationActionsProvider);

await notificationActions.sendNewOrderNotification(
  storeOwnerId: 'store123',
  orderId: 'order456',
  customerName: 'John Doe',
  productSummary: 'iPhone 14 Pro - $999',
);
```

#### 2. Handle Notification Taps

```dart
void _handleNotificationTap(NotificationModel notification) {
  switch (notification.type) {
    case NotificationType.newOrder:
      Navigator.pushNamed(context, '/order/${notification.orderId}');
      break;
    case NotificationType.newMessage:
      Navigator.pushNamed(context, '/chat/${notification.messageId}');
      break;
  }
}
```

#### 3. Customize Notification Settings

```dart
final settingsNotifier = ref.read(notificationSettingsProvider.notifier);

await settingsNotifier.toggleNotificationType('newOrder', false);
await settingsNotifier.toggleNotificationType('newMessage', true);
```

## Database Schema

### Notifications Collection

```javascript
{
  id: "string",
  title: "string",
  body: "string",
  type: "newOrder|newMessage|orderStatusUpdate|dailySummary",
  data: {
    orderId: "string",
    customerName: "string",
    productSummary: "string",
    // ... other data
  },
  recipientId: "string",
  senderId: "string",
  createdAt: "timestamp",
  isRead: "boolean",
  orderId: "string",
  messageId: "string",
  customerName: "string",
  productSummary: "string"
}
```

### Notification Settings Collection

```javascript
{
  userId: "string",
  newOrderNotifications: "boolean",
  newMessageNotifications: "boolean",
  orderStatusNotifications: "boolean",
  dailySummaryNotifications: "boolean",
  soundEnabled: "boolean",
  vibrationEnabled: "boolean"
}
```

### Users Collection (Updated)

```javascript
{
  // ... existing user fields
  fcmToken: "string",
  lastTokenUpdate: "timestamp"
}
```

## Testing

### Manual Testing

1. **Test Push Notifications**: Use Firebase Console to send test messages
2. **Test In-App Notifications**: Use the notification trigger methods
3. **Test Background Notifications**: Close app and send notifications
4. **Test Navigation**: Tap notifications to verify navigation

### Automated Testing

```dart
// Test notification service
test('should send notification', () async {
  final service = NotificationService();
  await service.sendNotification(
    recipientId: 'test-user',
    title: 'Test',
    body: 'Test notification',
    type: NotificationType.newOrder,
  );
});

// Test notification providers
testWidgets('should display notification badge', (tester) async {
  await tester.pumpWidget(
    ProviderScope(
      child: MaterialApp(
        home: NotificationBadge(
          child: Icon(Icons.notifications),
        ),
      ),
    ),
  );
});
```

## Troubleshooting

### Common Issues

1. **Notifications not showing on Android 13+**
   - Ensure `POST_NOTIFICATIONS` permission is requested
   - Check notification channel configuration

2. **iOS notifications not working**
   - Verify APNs configuration in Firebase Console
   - Check iOS notification permissions

3. **Background notifications not working**
   - Ensure background message handler is properly registered
   - Check Firebase configuration

4. **FCM token not updating**
   - Verify Firebase initialization
   - Check network connectivity

### Debug Commands

```dart
// Check FCM token
final token = await FirebaseMessaging.instance.getToken();
print('FCM Token: $token');

// Check notification permissions
final settings = await FirebaseMessaging.instance.getNotificationSettings();
print('Authorization Status: ${settings.authorizationStatus}');

// Test notification trigger
NotificationTriggers().triggerNewOrderNotification(
  storeOwnerId: 'test-store',
  orderId: 'test-order',
  customerName: 'Test Customer',
  productSummary: 'Test Product',
);
```

## Security Considerations

1. **FCM Token Security**: Store tokens securely in Firebase
2. **Notification Content**: Sanitize user input in notification content
3. **Permission Handling**: Respect user privacy choices
4. **Data Validation**: Validate all notification data before sending

## Performance Considerations

1. **Notification Limits**: Limit notifications per user to prevent spam
2. **Cleanup**: Implement automatic cleanup of old notifications
3. **Batching**: Batch multiple notifications when possible
4. **Caching**: Cache notification settings to reduce database calls

## Future Enhancements

1. **Rich Notifications**: Add images and action buttons
2. **Notification Groups**: Group related notifications
3. **Scheduled Notifications**: Send notifications at specific times
4. **Analytics**: Track notification engagement
5. **A/B Testing**: Test different notification content
6. **Multi-language**: Support multiple languages in notifications

## Support

For issues or questions about the notification system:

1. Check the troubleshooting section above
2. Review Firebase Console logs
3. Test with the provided debug commands
4. Verify all configuration steps are completed

---

**Note**: This notification system is designed to work with the existing Myagorazorm and integrates seamlessly with the current order and messaging systems.
