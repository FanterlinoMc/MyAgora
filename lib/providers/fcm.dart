// import 'package:firebase_messaging/firebase_messaging.dart';
// import 'package:flutter/material.dart';
// import 'package:flutter_local_notifications/flutter_local_notifications.dart';

// class FCMProvider extends ChangeNotifier {
//   static final FCMProvider _instance = FCMProvider._internal();
//   factory FCMProvider() => _instance;
//   FCMProvider._internal();

//   final FirebaseMessaging _fcm = FirebaseMessaging.instance;
//   final FlutterLocalNotificationsPlugin _localNotifications = FlutterLocalNotificationsPlugin();

//   static const _channel = AndroidNotificationChannel(
//     'high_importance_channel',
//     'High Importance Notifications',
//     description: 'This channel is used for important notifications.',
//     importance: Importance.high,
//     playSound: true,
//     enableVibration: true,
//   );

//   Future<void> initialize() async {
//     try {
//       // Request permission
//       final settings = await _fcm.requestPermission(
//         alert: true,
//         badge: true,
//         sound: true,
//         provisional: false,
//       );

//       if (settings.authorizationStatus == AuthorizationStatus.authorized) {
//         // Get FCM token
//         final token = await _fcm.getToken();
//         debugPrint('FCM Token: $token');

//         // Initialize local notifications
//         await _initializeLocalNotifications();

//         // Set up message handlers
//         _setupMessageHandlers();
//       }
//     } catch (e) {
//       debugPrint('FCM initialization error: $e');
//     }
//   }

//   Future<void> _initializeLocalNotifications() async {
//     const initializationSettingsAndroid = AndroidInitializationSettings('app_icon');
//     const initializationSettingsIOS = DarwinInitializationSettings(
//       requestAlertPermission: true,
//       requestBadgePermission: true,
//       requestSoundPermission: true,
//     );
//     const initializationSettings = InitializationSettings(
//       android: initializationSettingsAndroid,
//       iOS: initializationSettingsIOS,
//     );

//     await _localNotifications.initialize(
//       initializationSettings,
//       onDidReceiveNotificationResponse: _onNotificationTap,
//     );

//     await _localNotifications
//         .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
//         ?.createNotificationChannel(_channel);
//   }

//   void _setupMessageHandlers() {
//     // Handle foreground messages
//     FirebaseMessaging.onMessage.listen(_handleForegroundMessage);

//     // Handle background messages
//     FirebaseMessaging.onBackgroundMessage(_handleBackgroundMessage);

//     // Handle when app is opened from notification
//     FirebaseMessaging.onMessageOpenedApp.listen(_handleMessageOpenedApp);
//   }

//   Future<void> _handleForegroundMessage(RemoteMessage message) async {
//     final notification = message.notification;
//     final android = message.notification?.android;

//     if (notification != null && android != null) {
//       await _localNotifications.show(
//         notification.hashCode,
//         notification.title,
//         notification.body,
//         NotificationDetails(
//           android: AndroidNotificationDetails(
//             _channel.id,
//             _channel.name,
//             channelDescription: _channel.description,
//             icon: android.smallIcon,
//             importance: Importance.high,
//             priority: Priority.high,
//           ),
//           iOS: const DarwinNotificationDetails(
//             presentAlert: true,
//             presentBadge: true,
//             presentSound: true,
//           ),
//         ),
//         payload: message.data.toString(),
//       );
//     }
//   }

//   void _onNotificationTap(NotificationResponse response) {
//     if (response.payload != null) {
//       debugPrint('Notification tapped with payload: ${response.payload}');
//       // Handle notification tap
//     }
//   }

//   Future<void> sendNotification({
//     required String token,
//     required String title,
//     required String body,
//     Map<String, dynamic>? data,
//   }) async {
//     try {
//       await _fcm.sendMessage(
//         to: token,
//         data: {
//           'title': title,
//           'body': body,
//           ...?data,
//         },
//       );
//     } catch (e) {
//       debugPrint('Error sending notification: $e');
//     }
//   }

//   Future<String?> getToken() async {
//     try {
//       return await _fcm.getToken();
//     } catch (e) {
//       debugPrint('Error getting FCM token: $e');
//       return null;
//     }
//   }

//   void _handleMessageOpenedApp(RemoteMessage message) {
//     debugPrint('Message opened app: ${message.messageId}');
//     // Handle when user taps on notification and opens app
//   }
// }

// // This function must be top-level and static
// @pragma('vm:entry-point')
// Future<void> _handleBackgroundMessage(RemoteMessage message) async {
//   debugPrint('Handling background message: ${message.messageId}');
//   // Handle background message
// }
