import 'dart:convert';

import 'opening_hours.dart' show cairoUtcOffset;

enum NotificationType {
  newOrder,
  newMessage,
  orderStatusUpdate,

  /// To the store owner, when the shopper cancelled their own order.
  orderCancelled,

  /// To the counter, when a QR guest opens a tab at a table.
  ///
  /// Written by backend's `notify_store_on_new_order` trigger
  /// (`20260924_notify_store_on_new_order.sql`), not by any client. **The type
  /// strings are an assumption** until backend's report lands — see
  /// [NotificationModel.parseType], which folds every spelling the migration
  /// might use, and `notificationIsCafeTabEvent` (`chat_sections.dart`), which
  /// recognises the row from its `data` whatever the type says.
  cafeTabOpened,

  /// To the counter, when a table sends another round onto an open tab.
  cafeRound,
  dailySummary,
  general,
  test,
}

class NotificationModel {
  final String id;
  final NotificationType type;
  final String title;
  final String body;
  final String recipientUserId;
  final String? relatedEntityId;
  final String? routeName;
  final Map<String, dynamic> routeParams;
  final DateTime createdAt;
  final bool isRead;
  final Map<String, dynamic> metadata;

  const NotificationModel({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    required this.recipientUserId,
    required this.createdAt,
    this.relatedEntityId,
    this.routeName,
    this.routeParams = const <String, dynamic>{},
    this.isRead = false,
    this.metadata = const <String, dynamic>{},
  });

  Map<String, dynamic> get data => metadata;
  String get recipientId => recipientUserId;
  String? get senderId => _firstString([
        routeParams['senderId'],
        routeParams['sender_id'],
        metadata['sender_id'],
        metadata['senderId'],
      ]);
  String? get senderName => _firstString([
        routeParams['senderName'],
        routeParams['sender_name'],
        metadata['sender_name'],
        metadata['senderName'],
      ]);
  String? get storeId => _firstString([
        routeParams['storeId'],
        routeParams['store_id'],
        metadata['store_id'],
        metadata['storeId'],
      ]);
  String? get storeName => _firstString([
        routeParams['storeName'],
        routeParams['store_name'],
        metadata['store_name'],
        metadata['storeName'],
      ]);
  String? get orderId => _firstString([
        routeParams['orderId'],
        routeParams['order_id'],
        metadata['order_id'],
        metadata['orderId'],
        if (type == NotificationType.newOrder ||
            type == NotificationType.orderStatusUpdate ||
            type == NotificationType.orderCancelled ||
            type == NotificationType.cafeTabOpened ||
            type == NotificationType.cafeRound)
          relatedEntityId,
      ]);
  String? get orderNumber => _firstString([
        routeParams['orderNumber'],
        routeParams['order_number'],
        metadata['order_number'],
        metadata['orderNumber'],
      ]);
  /// `orders.order_type` as the row's writer stored it — `'in_store'` for a
  /// café tab. What tells a status notification which world it belongs to, and
  /// therefore which page opening it should land on.
  String? get orderType => _firstString([
        routeParams['orderType'],
        routeParams['order_type'],
        metadata['order_type'],
        metadata['orderType'],
      ]);

  /// The café table the order sits at. Only a table order has one.
  String? get tableId => _firstString([
        routeParams['tableId'],
        routeParams['table_id'],
        metadata['table_id'],
        metadata['tableId'],
      ]);

  /// The number printed on the table, as a guest reads it — never the uuid.
  ///
  /// `tables.table_number`, which only a writer that joined the table row can
  /// supply. Absent on every row written before backend's café trigger, and
  /// absent whenever the tab has no table; the copy then names the order
  /// instead of inventing a number. Never [tableId]: pos proved a uuid printed
  /// as a table number reads as "Table 3fa85f64 5717 …" (pos known issue 23).
  String? get tableNumber => _firstString([
        routeParams['tableNumber'],
        routeParams['table_number'],
        metadata['table_number'],
        metadata['tableNumber'],
      ]);

  /// Which round of a café tab this row is about: 1 is the tab opening, 2 and
  /// up are the rounds sent after it. `null` when the writer did not say.
  int? get roundNumber {
    final dynamic raw = metadata['round_number'] ??
        metadata['roundNumber'] ??
        routeParams['roundNumber'] ??
        routeParams['round_number'] ??
        metadata['round'];
    if (raw is int) return raw;
    if (raw is num) return raw.toInt();
    return int.tryParse(raw?.toString().trim() ?? '');
  }

  /// How many unread rows `NotificationCenterController` folded into this one
  /// when it collapsed a conversation's new-message rows, this row included.
  ///
  /// 0 when nothing is unread, 1 for a single message — the copy then reads as
  /// it always has. Written into `data` by the collapse, never by a writer.
  int get unreadInThread {
    final dynamic raw = metadata['collapsed_unread_count'];
    if (raw is int) return raw < 0 ? 0 : raw;
    if (raw is num) return raw < 0 ? 0 : raw.toInt();
    final int parsed = int.tryParse(raw?.toString().trim() ?? '') ?? 0;
    return parsed < 0 ? 0 : parsed;
  }

  /// The table's code from its QR link, when the writer carried it.
  ///
  /// Nothing writes it today and a guest's page falls back to the token it
  /// remembered for that table, so this is a pass-through, not a requirement.
  String? get tableQrToken => _firstString([
        routeParams['qr'],
        routeParams['qrToken'],
        routeParams['qr_token'],
        metadata['qr'],
        metadata['qr_token'],
        metadata['qrToken'],
      ]);

  /// Who made the change this row is about, when the writer recorded it.
  ///
  /// Backend's `notify_customer_on_order_status` trigger writes it
  /// (`data.changed_by`); a cron run or a hand fix leaves it absent, and so does
  /// every row written before that trigger. Only ever compared with the
  /// recipient — "the actor is me" — never printed.
  String? get changedBy => _firstString([
        routeParams['changedBy'],
        routeParams['changed_by'],
        metadata['changed_by'],
        metadata['changedBy'],
      ]);

  /// Other rows in `notifications` that say the same thing as this one.
  ///
  /// Written by `NotificationCenterController` when it collapses two writers'
  /// rows for one status change (the client's own write and the server-side
  /// trigger). Reading, deleting or marking this row has to cover them, or the
  /// twin comes back on the next refresh.
  List<String> get duplicateIds {
    final dynamic raw = metadata['duplicate_notification_ids'];
    if (raw is! List) return const <String>[];
    return <String>[
      for (final value in raw)
        if (value != null && value.toString().trim().isNotEmpty)
          value.toString().trim(),
    ];
  }

  String? get messageId => _firstString([
        routeParams['messageId'],
        routeParams['message_id'],
        metadata['message_id'],
        metadata['messageId'],
        if (type == NotificationType.newMessage) relatedEntityId,
      ]);
  String? get conversationId => _firstString([
        routeParams['conversationId'],
        routeParams['conversation_id'],
        routeParams['chatId'],
        routeParams['chat_id'],
        routeParams['roomId'],
        routeParams['room_id'],
        metadata['conversation_id'],
        metadata['conversationId'],
        metadata['chat_id'],
        metadata['chatId'],
        metadata['roomId'],
        metadata['room_id'],
      ]);
  String? get chatId => conversationId;
  String? get photoUrl => _firstString([
        routeParams['photoUrl'],
        routeParams['photo_url'],
        metadata['photo_url'],
        metadata['photoUrl'],
        metadata['sender_photo_url'],
        metadata['store_photo_url'],
      ]);
  String? get customerName => _firstString([
        routeParams['customerName'],
        routeParams['customer_name'],
        metadata['customer_name'],
        metadata['customerName'],
      ]);
  String? get productSummary => _firstString([
        routeParams['productSummary'],
        routeParams['product_summary'],
        metadata['product_summary'],
        metadata['productSummary'],
      ]);

  bool get hasRouteTarget =>
      (routeName?.trim().isNotEmpty ?? false) || relatedEntityId != null;

  List<String> get displayMetadata {
    final values = <String>[
      if (orderNumber != null && orderNumber!.trim().isNotEmpty)
        'Order $orderNumber',
      if (customerName != null && customerName!.trim().isNotEmpty)
        customerName!,
      if (senderName != null && senderName!.trim().isNotEmpty) senderName!,
      if (storeName != null && storeName!.trim().isNotEmpty) storeName!,
      if (productSummary != null && productSummary!.trim().isNotEmpty)
        productSummary!,
    ];
    return values.toSet().toList(growable: false);
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'type': type.name,
      'title': title,
      'body': body,
      'recipientUserId': recipientUserId,
      'recipientId': recipientUserId,
      'relatedEntityId': relatedEntityId,
      'routeName': routeName,
      'routeParams': routeParams,
      'createdAt': createdAt.toUtc().toIso8601String(),
      'created_at': createdAt.toUtc().toIso8601String(),
      'isRead': isRead,
      'is_read': isRead,
      'data': metadata,
      'metadata': metadata,
    };
  }

  Map<String, dynamic> toDatabaseMap() {
    final payload = <String, dynamic>{
      ...metadata,
      if (relatedEntityId != null && relatedEntityId!.trim().isNotEmpty)
        'related_entity_id': relatedEntityId,
      if (routeName != null && routeName!.trim().isNotEmpty)
        'route_name': routeName,
      if (routeParams.isNotEmpty) 'route_params': routeParams,
      if (orderId != null) 'order_id': orderId,
      if (messageId != null) 'message_id': messageId,
      if (senderId != null) 'sender_id': senderId,
      if (senderName != null) 'sender_name': senderName,
      if (storeId != null) 'store_id': storeId,
      if (storeName != null) 'store_name': storeName,
      if (customerName != null) 'customer_name': customerName,
      if (productSummary != null) 'product_summary': productSummary,
      if (orderNumber != null) 'order_number': orderNumber,
    };

    return {
      'id': id,
      'user_id': recipientUserId,
      'title': title,
      'body': body,
      'type': type.name,
      'is_read': isRead,
      'data': payload,
      'created_at': createdAt.toUtc().toIso8601String(),
    };
  }

  factory NotificationModel.fromMap(
    Map<String, dynamic> map, {
    String? fallbackRecipientUserId,
  }) {
    final dataMap = _parseDynamicMap(map['data']);
    final metadataMap = _parseDynamicMap(map['metadata']);
    final mergedMetadata = <String, dynamic>{...dataMap, ...metadataMap};

    final rawCreatedAt = map['createdAt'] ?? map['created_at'];
    final createdAt = _parseDateTime(rawCreatedAt);
    final resolvedType = parseType(map['type'] ?? mergedMetadata['type']);
    final title = _stringValue(map['title']) ?? 'Notification';
    final body = _stringValue(map['body']) ?? '';
    final recipientUserId = _stringValue(map['recipientUserId']) ??
        _stringValue(map['recipientId']) ??
        _stringValue(map['user_id']) ??
        fallbackRecipientUserId ??
        '';
    final relatedEntityId = _stringValue(map['relatedEntityId']) ??
        _stringValue(map['related_entity_id']) ??
        _stringValue(mergedMetadata['related_entity_id']) ??
        _stringValue(mergedMetadata['order_id']) ??
        _stringValue(mergedMetadata['message_id']);
    final routeName = _stringValue(map['routeName']) ??
        _stringValue(map['route_name']) ??
        _stringValue(mergedMetadata['routeName']) ??
        _stringValue(mergedMetadata['route_name']) ??
        _defaultRouteNameForType(resolvedType);
    final routeParams = _parseDynamicMap(
      map['routeParams'] ??
          map['route_params'] ??
          mergedMetadata['routeParams'] ??
          mergedMetadata['route_params'],
    );
    final isRead = _parseBool(map['isRead'] ?? map['is_read'] ?? map['read']);
    final normalizedOrderId = _firstString([
      map['orderId'],
      map['order_id'],
      mergedMetadata['orderId'],
      mergedMetadata['order_id'],
      if (resolvedType == NotificationType.newOrder ||
          resolvedType == NotificationType.orderStatusUpdate ||
          resolvedType == NotificationType.orderCancelled ||
          resolvedType == NotificationType.cafeTabOpened ||
          resolvedType == NotificationType.cafeRound)
        relatedEntityId,
    ]);
    final normalizedStoreId = _firstString([
      map['storeId'],
      map['store_id'],
      mergedMetadata['storeId'],
      mergedMetadata['store_id'],
    ]);
    final normalizedMessageId = _firstString([
      map['messageId'],
      map['message_id'],
      mergedMetadata['messageId'],
      mergedMetadata['message_id'],
      if (resolvedType == NotificationType.newMessage) relatedEntityId,
    ]);
    final normalizedConversationId = _firstString([
      map['conversationId'],
      map['conversation_id'],
      map['chatId'],
      map['chat_id'],
      map['roomId'],
      map['room_id'],
      mergedMetadata['conversationId'],
      mergedMetadata['conversation_id'],
      mergedMetadata['chatId'],
      mergedMetadata['chat_id'],
      mergedMetadata['roomId'],
      mergedMetadata['room_id'],
    ]);
    final normalizedSenderId = _firstString([
      map['senderId'],
      map['sender_id'],
      mergedMetadata['senderId'],
      mergedMetadata['sender_id'],
    ]);
    final normalizedUserId = _firstString([
      map['userId'],
      map['user_id'],
      mergedMetadata['userId'],
      mergedMetadata['user_id'],
    ]);
    final id = _stringValue(map['id']) ??
        _stringValue(map['notificationId']) ??
        _stringValue(map['notification_id']) ??
        _buildFallbackId(
          recipientUserId: recipientUserId,
          type: resolvedType,
          title: title,
          body: body,
          createdAtIdentity: _dateIdentity(rawCreatedAt),
          relatedEntityId: relatedEntityId,
        );

    final normalizedRouteParams = <String, dynamic>{
      ...routeParams,
      'notificationId': id,
      if (!routeParams.containsKey('notification_id')) 'notification_id': id,
      if (normalizedOrderId != null) 'orderId': normalizedOrderId,
      if (normalizedOrderId != null && !routeParams.containsKey('order_id'))
        'order_id': normalizedOrderId,
      if (normalizedStoreId != null) 'storeId': normalizedStoreId,
      if (normalizedStoreId != null && !routeParams.containsKey('store_id'))
        'store_id': normalizedStoreId,
      if (normalizedMessageId != null) 'messageId': normalizedMessageId,
      if (normalizedMessageId != null && !routeParams.containsKey('message_id'))
        'message_id': normalizedMessageId,
      if (normalizedConversationId != null)
        'conversationId': normalizedConversationId,
      if (normalizedConversationId != null &&
          !routeParams.containsKey('conversation_id'))
        'conversation_id': normalizedConversationId,
      if (normalizedConversationId != null &&
          !routeParams.containsKey('chatId'))
        'chatId': normalizedConversationId,
      if (normalizedConversationId != null &&
          !routeParams.containsKey('chat_id'))
        'chat_id': normalizedConversationId,
      if (normalizedConversationId != null &&
          !routeParams.containsKey('roomId'))
        'roomId': normalizedConversationId,
      if (normalizedConversationId != null &&
          !routeParams.containsKey('room_id'))
        'room_id': normalizedConversationId,
      if (normalizedSenderId != null) 'senderId': normalizedSenderId,
      if (normalizedSenderId != null && !routeParams.containsKey('sender_id'))
        'sender_id': normalizedSenderId,
      if (normalizedUserId != null) 'userId': normalizedUserId,
      if (normalizedUserId != null && !routeParams.containsKey('user_id'))
        'user_id': normalizedUserId,
      if (routeName == '/OrderDetail' &&
          !routeParams.containsKey('extra') &&
          normalizedOrderId != null &&
          normalizedOrderId.trim().isNotEmpty)
        'extra': normalizedOrderId,
    };

    return NotificationModel(
      id: id,
      type: resolvedType,
      title: title,
      body: body,
      recipientUserId: recipientUserId,
      relatedEntityId: relatedEntityId,
      routeName: routeName,
      routeParams: normalizedRouteParams,
      createdAt: createdAt,
      isRead: isRead,
      metadata: mergedMetadata,
    );
  }

  factory NotificationModel.fromPayload(
    Map<String, dynamic> payload, {
    String? fallbackTitle,
    String? fallbackBody,
    String? fallbackRecipientUserId,
  }) {
    final mergedPayload = <String, dynamic>{
      ...payload,
      if ((payload['title'] == null || payload['title'].toString().isEmpty) &&
          fallbackTitle != null)
        'title': fallbackTitle,
      if ((payload['body'] == null || payload['body'].toString().isEmpty) &&
          fallbackBody != null)
        'body': fallbackBody,
      if (fallbackRecipientUserId != null &&
          (payload['recipientUserId'] == null &&
              payload['recipientId'] == null &&
              payload['user_id'] == null))
        'recipientUserId': fallbackRecipientUserId,
    };
    return NotificationModel.fromMap(
      mergedPayload,
      fallbackRecipientUserId: fallbackRecipientUserId,
    );
  }

  String toJson() => json.encode(toMap());

  factory NotificationModel.fromJson(String source) {
    final decoded = json.decode(source);
    if (decoded is Map<String, dynamic>) {
      return NotificationModel.fromMap(decoded);
    }
    if (decoded is Map) {
      return NotificationModel.fromMap(Map<String, dynamic>.from(decoded));
    }
    return NotificationModel.fromMap(const <String, dynamic>{});
  }

  NotificationModel copyWith({
    String? id,
    NotificationType? type,
    String? title,
    String? body,
    String? recipientUserId,
    String? relatedEntityId,
    String? routeName,
    Map<String, dynamic>? routeParams,
    DateTime? createdAt,
    bool? isRead,
    Map<String, dynamic>? metadata,
  }) {
    return NotificationModel(
      id: id ?? this.id,
      type: type ?? this.type,
      title: title ?? this.title,
      body: body ?? this.body,
      recipientUserId: recipientUserId ?? this.recipientUserId,
      relatedEntityId: relatedEntityId ?? this.relatedEntityId,
      routeName: routeName ?? this.routeName,
      routeParams: routeParams ?? this.routeParams,
      createdAt: createdAt ?? this.createdAt,
      isRead: isRead ?? this.isRead,
      metadata: metadata ?? this.metadata,
    );
  }

  static NotificationType parseType(dynamic rawType) {
    final normalized = (rawType?.toString() ?? '')
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z]'), '');

    switch (normalized) {
      case 'neworder':
      case 'ordercreated':
        return NotificationType.newOrder;
      case 'newmessage':
      case 'messagenew':
        return NotificationType.newMessage;
      case 'orderstatusupdate':
      case 'orderupdated':
        return NotificationType.orderStatusUpdate;
      // The RPC lowercases `p_type` only to choose its permission arm and
      // stores it verbatim ('orderCancelled'); the normalisation above matches
      // either spelling.
      case 'ordercancelled':
      case 'ordercanceled':
        return NotificationType.orderCancelled;
      // The café pair, written only by backend's `notify_store_on_new_order`
      // trigger. Its exact type strings were not published when this was
      // written, so every spelling the migration could plausibly use is folded
      // here rather than one guess. A spelling that still misses falls through
      // to `general`, where `notificationTitleOf` / `notificationBodyOf` pick
      // the row up from its `data` instead — the type is a convenience, not the
      // load-bearing path.
      case 'cafetabopened':
      case 'cafenewtab':
      case 'tabopened':
      case 'newtab':
      case 'cafetab':
        return NotificationType.cafeTabOpened;
      // `caferoundsent` is the spelling the trigger actually writes
      // (`20260924_notify_store_on_new_order.sql`); the rest are spellings a
      // future writer might reasonably choose. Lead, 2026-09-24: reconciled
      // against backend's contract after both batches landed.
      case 'caferoundsent':
      case 'caferound':
      case 'cafenewround':
      case 'newround':
      case 'roundadded':
      case 'anotherround':
      case 'orderround':
        return NotificationType.cafeRound;
      case 'dailysummary':
        return NotificationType.dailySummary;
      case 'test':
        return NotificationType.test;
      case 'general':
      default:
        return NotificationType.general;
    }
  }

  static DateTime _parseDateTime(dynamic rawValue) {
    if (rawValue is DateTime) {
      return rawValue.toUtc();
    }
    if (rawValue is String) {
      final parsed = DateTime.tryParse(rawValue);
      if (parsed != null) {
        return parsed.toUtc();
      }
    }
    if (rawValue is int) {
      return DateTime.fromMillisecondsSinceEpoch(rawValue, isUtc: true);
    }
    return DateTime.now().toUtc();
  }

  static bool _parseBool(dynamic rawValue) {
    if (rawValue is bool) {
      return rawValue;
    }
    if (rawValue is num) {
      return rawValue != 0;
    }
    final normalized = rawValue?.toString().trim().toLowerCase();
    return normalized == 'true' || normalized == '1' || normalized == 'yes';
  }

  static Map<String, dynamic> _parseDynamicMap(dynamic rawValue) {
    if (rawValue is Map<String, dynamic>) {
      return Map<String, dynamic>.from(rawValue);
    }
    if (rawValue is Map) {
      return rawValue.map(
        (key, value) => MapEntry(key.toString(), value),
      );
    }
    if (rawValue is String && rawValue.trim().isNotEmpty) {
      try {
        final decoded = json.decode(rawValue);
        if (decoded is Map<String, dynamic>) {
          return Map<String, dynamic>.from(decoded);
        }
        if (decoded is Map) {
          return decoded.map(
            (key, value) => MapEntry(key.toString(), value),
          );
        }
      } catch (_) {}
    }
    return <String, dynamic>{};
  }

  static String? _stringValue(dynamic rawValue) {
    if (rawValue == null) {
      return null;
    }
    final normalized = rawValue.toString().trim();
    return normalized.isEmpty ? null : normalized;
  }

  static String? _firstString(Iterable<dynamic> values) {
    for (final value in values) {
      final normalized = _stringValue(value);
      if (normalized != null) {
        return normalized;
      }
    }
    return null;
  }

  static String? _defaultRouteNameForType(NotificationType type) {
    switch (type) {
      // A new order goes to the store owner; a status update goes to the
      // shopper who placed it, whose order history is `/UserOrders`.
      case NotificationType.newOrder:
        return '/OrderDetail';
      case NotificationType.orderStatusUpdate:
        return '/UserOrders';
      // A shopper's cancel goes to the store owner, whose order page it is.
      case NotificationType.orderCancelled:
        return '/OrderDetail';
      // A tab or a round is read at the counter. The table detail is a panel
      // inside the floor, not a route, so the floor is where a tap can land.
      case NotificationType.cafeTabOpened:
      case NotificationType.cafeRound:
        return '/ManageTables';
      case NotificationType.newMessage:
        return '/ChatList';
      case NotificationType.dailySummary:
      case NotificationType.general:
      case NotificationType.test:
        return '/NotificationsPage';
    }
  }

  static String _buildFallbackId({
    required String recipientUserId,
    required NotificationType type,
    required String title,
    required String body,
    required String createdAtIdentity,
    String? relatedEntityId,
  }) {
    return [
      recipientUserId,
      type.name,
      relatedEntityId ?? '',
      createdAtIdentity,
      title,
      body,
    ].join('|');
  }

  static String _dateIdentity(dynamic rawValue) {
    if (rawValue is DateTime) {
      return rawValue.toUtc().toIso8601String();
    }
    if (rawValue is String && rawValue.trim().isNotEmpty) {
      return rawValue.trim();
    }
    if (rawValue is num) {
      return rawValue.toString();
    }
    return 'no-timestamp';
  }
}

// ── What the reader is TOLD ABOUT ───────────────────────────────────────────
//
// Two different questions live in this system and they must never be confused:
//
//   · `NotificationFilters` (notification_provider.dart) is **what I am shown
//     now** — a view filter over the inbox list, in memory, reset every launch.
//   · [NotificationAlertPreferences] is **what I am told about** — whether a
//     kind of notification may raise an OS/browser BANNER at all. It is stored
//     on the device and survives a restart.
//
// Nothing here ever drops a row. A switched-off kind, and anything that arrives
// inside quiet hours, still lands in `notifications`, still appears in the
// inbox and still counts in the badge: silently dropping a row would lose it.
//
// Replaced the dead `NotificationSettings` (2026-09-26), which was an in-memory
// model with per-type bools plus sound and vibration that nothing read. Sound
// and vibration are deliberately NOT carried over: on Android those belong to
// the channel, which `_channelForType` registers once at first use and which
// the OS — not this app — lets the reader change afterwards, so a switch here
// would gate nothing. That was the reason the old screen was deleted.

/// Which switch on the preferences screen governs a notification's banner.
///
/// One kind per thing a reader recognises, not one per [NotificationType]: a
/// shopper thinks "my orders", an owner thinks "orders at my store", and the
/// two order types plus both halves of `orderCancelled` divide along that line
/// rather than along the enum's.
enum NotificationAlertKind {
  /// An order arriving at a store the reader owns, or a shopper cancelling one.
  storeOrders,

  /// The reader's own order moving: confirmed, being prepared, on the way,
  /// delivered, cancelled.
  orderUpdates,

  /// A reply in a conversation.
  messages,

  /// A tab opened, or another round sent, at the reader's own tables.
  cafeEvents,

  /// Everything else a row can be — a general notice, or the developer test.
  other,
}

/// Per-kind banner switches and quiet hours, as stored on this device.
///
/// Defaults: every kind on, quiet hours off. A reader who never opens the
/// preferences screen sees exactly the behaviour that shipped before it.
class NotificationAlertPreferences {
  /// 22:00 Cairo — the default a reader sees when they first switch quiet
  /// hours on. It is not applied until they do.
  static const int defaultQuietFromMinute = 22 * 60;

  /// 07:00 Cairo.
  static const int defaultQuietToMinute = 7 * 60;

  static const int minutesPerDay = 24 * 60;

  final bool storeOrders;
  final bool orderUpdates;
  final bool messages;
  final bool cafeEvents;
  final bool other;

  final bool quietHoursEnabled;

  /// Minutes since Cairo midnight, 0 … 1439. Cairo, not the device zone: the
  /// rest of the app states opening hours, order times and the till's day in
  /// Cairo time, and a reader who sets 22:00 means 22:00 at home.
  final int quietFromMinute;
  final int quietToMinute;

  const NotificationAlertPreferences({
    this.storeOrders = true,
    this.orderUpdates = true,
    this.messages = true,
    this.cafeEvents = true,
    this.other = true,
    this.quietHoursEnabled = false,
    this.quietFromMinute = defaultQuietFromMinute,
    this.quietToMinute = defaultQuietToMinute,
  });

  /// May this kind raise a banner at all?
  bool allows(NotificationAlertKind kind) {
    switch (kind) {
      case NotificationAlertKind.storeOrders:
        return storeOrders;
      case NotificationAlertKind.orderUpdates:
        return orderUpdates;
      case NotificationAlertKind.messages:
        return messages;
      case NotificationAlertKind.cafeEvents:
        return cafeEvents;
      case NotificationAlertKind.other:
        return other;
    }
  }

  NotificationAlertPreferences withKind(
    NotificationAlertKind kind,
    bool value,
  ) {
    switch (kind) {
      case NotificationAlertKind.storeOrders:
        return copyWith(storeOrders: value);
      case NotificationAlertKind.orderUpdates:
        return copyWith(orderUpdates: value);
      case NotificationAlertKind.messages:
        return copyWith(messages: value);
      case NotificationAlertKind.cafeEvents:
        return copyWith(cafeEvents: value);
      case NotificationAlertKind.other:
        return copyWith(other: value);
    }
  }

  /// True when [instant] falls inside the quiet window, so a banner is held
  /// back. The row itself is never held back — see the note above this class.
  ///
  /// False whenever the answer is not certain: quiet hours off, or Cairo's UTC
  /// offset unknown for that instant ([cairoUtcOffset] answers only from 2023).
  /// Silence is the thing a reader did not ask for, so an unknown never buys
  /// it.
  bool holdsBannerAt(DateTime instant) {
    if (!quietHoursEnabled) return false;
    final Duration? offset = cairoUtcOffset(instant);
    if (offset == null) return false;
    final DateTime cairo = instant.toUtc().add(offset);
    return quietWindowHolds(
      cairo.hour * 60 + cairo.minute,
      quietFromMinute,
      quietToMinute,
    );
  }

  /// Is Cairo [minute] inside the window `[from, to)`?
  ///
  /// `from` later than `to` wraps midnight, which is the ordinary case for a
  /// night: 22:00 → 07:00 holds 23:30 and 06:00 and releases 08:00. `from`
  /// equal to `to` is no window at all rather than a whole silent day — the
  /// preferences screen cannot produce it (each picker excludes the other
  /// endpoint), and a stored blob that says it must not silence the app.
  static bool quietWindowHolds(int minute, int from, int to) {
    if (from == to) return false;
    if (from < to) return minute >= from && minute < to;
    return minute >= from || minute < to;
  }

  // A minute is drawn with `formatOpeningMinute` (`opening_hours.dart`), the
  // same `22:00` the store's opening hours print — Western digits, zero-padded,
  // never the device locale's. Pin `TextDirection.ltr` wherever it is drawn: a
  // clock built from two numbers and a colon reverses under RTL layout if it is
  // allowed to.

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'storeOrders': storeOrders,
      'orderUpdates': orderUpdates,
      'messages': messages,
      'cafeEvents': cafeEvents,
      'other': other,
      'quietHoursEnabled': quietHoursEnabled,
      'quietFromMinute': quietFromMinute,
      'quietToMinute': quietToMinute,
    };
  }

  /// A key that is missing, or holds anything but `false`, reads as ON, and a
  /// bad minute reads as its default. So a blob written by an older build — or
  /// one that predates a kind added later — still means "tell me everything",
  /// which is this screen's default and the behaviour before it existed.
  factory NotificationAlertPreferences.fromMap(Map<String, dynamic> map) {
    bool on(String key) => map[key] != false;
    int minute(String key, int fallback) {
      final dynamic raw = map[key];
      final int? parsed =
          raw is int ? raw : int.tryParse(raw?.toString().trim() ?? '');
      if (parsed == null || parsed < 0 || parsed >= minutesPerDay) {
        return fallback;
      }
      return parsed;
    }

    return NotificationAlertPreferences(
      storeOrders: on('storeOrders'),
      orderUpdates: on('orderUpdates'),
      messages: on('messages'),
      cafeEvents: on('cafeEvents'),
      other: on('other'),
      // The one field whose default is OFF, so it is read the other way round.
      quietHoursEnabled: map['quietHoursEnabled'] == true,
      quietFromMinute: minute('quietFromMinute', defaultQuietFromMinute),
      quietToMinute: minute('quietToMinute', defaultQuietToMinute),
    );
  }

  String toJson() => json.encode(toMap());

  /// Anything unreadable is the defaults: everything on, quiet hours off.
  factory NotificationAlertPreferences.fromJson(String source) {
    try {
      final dynamic decoded = json.decode(source);
      if (decoded is Map<String, dynamic>) {
        return NotificationAlertPreferences.fromMap(decoded);
      }
      if (decoded is Map) {
        return NotificationAlertPreferences.fromMap(
          decoded.map((key, value) => MapEntry(key.toString(), value)),
        );
      }
    } catch (_) {}
    return const NotificationAlertPreferences();
  }

  NotificationAlertPreferences copyWith({
    bool? storeOrders,
    bool? orderUpdates,
    bool? messages,
    bool? cafeEvents,
    bool? other,
    bool? quietHoursEnabled,
    int? quietFromMinute,
    int? quietToMinute,
  }) {
    return NotificationAlertPreferences(
      storeOrders: storeOrders ?? this.storeOrders,
      orderUpdates: orderUpdates ?? this.orderUpdates,
      messages: messages ?? this.messages,
      cafeEvents: cafeEvents ?? this.cafeEvents,
      other: other ?? this.other,
      quietHoursEnabled: quietHoursEnabled ?? this.quietHoursEnabled,
      quietFromMinute: quietFromMinute ?? this.quietFromMinute,
      quietToMinute: quietToMinute ?? this.quietToMinute,
    );
  }
}
