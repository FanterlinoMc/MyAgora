import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';

enum NotificationType {
  newOrder,
  newMessage,
  orderStatusUpdate,
  dailySummary,
}

class NotificationModel {
  final String id;
  final String title;
  final String body;
  final NotificationType type;
  final Map<String, dynamic> data;
  final String recipientId;
  final String? senderId;
  final Timestamp createdAt;
  final bool isRead;
  final String? orderId;
  final String? messageId;
  final String? customerName;
  final String? productSummary;

  NotificationModel({
    required this.id,
    required this.title,
    required this.body,
    required this.type,
    required this.data,
    required this.recipientId,
    this.senderId,
    required this.createdAt,
    this.isRead = false,
    this.orderId,
    this.messageId,
    this.customerName,
    this.productSummary,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'body': body,
      'type': type.name,
      'data': data,
      'recipientId': recipientId,
      'senderId': senderId,
      'createdAt': createdAt,
      'isRead': isRead,
      'orderId': orderId,
      'messageId': messageId,
      'customerName': customerName,
      'productSummary': productSummary,
    };
  }

  factory NotificationModel.fromMap(Map<String, dynamic> map) {
    return NotificationModel(
      id: map['id'] ?? '',
      title: map['title'] ?? '',
      body: map['body'] ?? '',
      type: NotificationType.values.firstWhere(
        (e) => e.name == map['type'],
        orElse: () => NotificationType.newOrder,
      ),
      data: Map<String, dynamic>.from(map['data'] ?? {}),
      recipientId: map['recipientId'] ?? '',
      senderId: map['senderId'],
      createdAt: map['createdAt'] ?? Timestamp.now(),
      isRead: map['isRead'] ?? false,
      orderId: map['orderId'],
      messageId: map['messageId'],
      customerName: map['customerName'],
      productSummary: map['productSummary'],
    );
  }

  String toJson() => json.encode(toMap());

  factory NotificationModel.fromJson(String source) =>
      NotificationModel.fromMap(json.decode(source));

  NotificationModel copyWith({
    String? id,
    String? title,
    String? body,
    NotificationType? type,
    Map<String, dynamic>? data,
    String? recipientId,
    String? senderId,
    Timestamp? createdAt,
    bool? isRead,
    String? orderId,
    String? messageId,
    String? customerName,
    String? productSummary,
  }) {
    return NotificationModel(
      id: id ?? this.id,
      title: title ?? this.title,
      body: body ?? this.body,
      type: type ?? this.type,
      data: data ?? this.data,
      recipientId: recipientId ?? this.recipientId,
      senderId: senderId ?? this.senderId,
      createdAt: createdAt ?? this.createdAt,
      isRead: isRead ?? this.isRead,
      orderId: orderId ?? this.orderId,
      messageId: messageId ?? this.messageId,
      customerName: customerName ?? this.customerName,
      productSummary: productSummary ?? this.productSummary,
    );
  }
}

class NotificationSettings {
  final String userId;
  final bool newOrderNotifications;
  final bool newMessageNotifications;
  final bool orderStatusNotifications;
  final bool dailySummaryNotifications;
  final bool soundEnabled;
  final bool vibrationEnabled;

  NotificationSettings({
    required this.userId,
    this.newOrderNotifications = true,
    this.newMessageNotifications = true,
    this.orderStatusNotifications = true,
    this.dailySummaryNotifications = false,
    this.soundEnabled = true,
    this.vibrationEnabled = true,
  });

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'newOrderNotifications': newOrderNotifications,
      'newMessageNotifications': newMessageNotifications,
      'orderStatusNotifications': orderStatusNotifications,
      'dailySummaryNotifications': dailySummaryNotifications,
      'soundEnabled': soundEnabled,
      'vibrationEnabled': vibrationEnabled,
    };
  }

  factory NotificationSettings.fromMap(Map<String, dynamic> map) {
    return NotificationSettings(
      userId: map['userId'] ?? '',
      newOrderNotifications: map['newOrderNotifications'] ?? true,
      newMessageNotifications: map['newMessageNotifications'] ?? true,
      orderStatusNotifications: map['orderStatusNotifications'] ?? true,
      dailySummaryNotifications: map['dailySummaryNotifications'] ?? false,
      soundEnabled: map['soundEnabled'] ?? true,
      vibrationEnabled: map['vibrationEnabled'] ?? true,
    );
  }

  String toJson() => json.encode(toMap());

  factory NotificationSettings.fromJson(String source) =>
      NotificationSettings.fromMap(json.decode(source));

  NotificationSettings copyWith({
    String? userId,
    bool? newOrderNotifications,
    bool? newMessageNotifications,
    bool? orderStatusNotifications,
    bool? dailySummaryNotifications,
    bool? soundEnabled,
    bool? vibrationEnabled,
  }) {
    return NotificationSettings(
      userId: userId ?? this.userId,
      newOrderNotifications:
          newOrderNotifications ?? this.newOrderNotifications,
      newMessageNotifications:
          newMessageNotifications ?? this.newMessageNotifications,
      orderStatusNotifications:
          orderStatusNotifications ?? this.orderStatusNotifications,
      dailySummaryNotifications:
          dailySummaryNotifications ?? this.dailySummaryNotifications,
      soundEnabled: soundEnabled ?? this.soundEnabled,
      vibrationEnabled: vibrationEnabled ?? this.vibrationEnabled,
    );
  }
}







