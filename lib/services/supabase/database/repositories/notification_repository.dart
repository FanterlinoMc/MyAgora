import 'package:uuid/uuid.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../Models/notification_model.dart';
import '../../../../helpers/app_logger.dart';
import 'store_repository.dart';
import '../db_service.dart';

/// Repository for notification operations.
class NotificationRepository {
  final SupabaseDBService _dbService = SupabaseDBService();
  final StoreRepository _storeRepository = StoreRepository();

  static const String _notificationsTable = 'notifications';

  Future<Map<String, dynamic>> createNotification({
    required String notificationId,
    required String userId,
    required String title,
    required String body,
    required String type,
    String? relatedEntityId,
    String? routeName,
    Map<String, dynamic>? routeParams,
    Map<String, dynamic>? data,
  }) async {
    final notification = NotificationModel(
      id: _normalizeNotificationId(notificationId),
      type: NotificationModel.parseType(type),
      title: title,
      body: body,
      recipientUserId: userId,
      relatedEntityId: relatedEntityId,
      routeName: routeName,
      routeParams: routeParams ?? const <String, dynamic>{},
      createdAt: DateTime.now().toUtc(),
      isRead: false,
      metadata: data ?? const <String, dynamic>{},
    );
    final notificationData = notification.toDatabaseMap();

    try {
      AppLogger.info('Creating notification for user: $userId');
      final result = await _dbService.rpc(
        functionName: 'marketplace_create_notification',
        params: {
          'p_notification_id': notificationData['id'],
          'p_user_id': notificationData['user_id'],
          'p_title': notificationData['title'],
          'p_body': notificationData['body'],
          'p_type': notificationData['type'],
          'p_data': notificationData['data'],
        },
      );

      AppLogger.info('Notification created: $notificationId');
      if (result is Map) {
        return Map<String, dynamic>.from(result);
      }
      return notificationData;
    } catch (e) {
      if (_canDirectInsertToOwnNotification(userId) &&
          _isMissingNotificationRpc(e)) {
        AppLogger.warning(
          'Notification RPC unavailable, falling back to direct insert for own notification.',
        );
        final fallback = await _dbService.insert(
          table: _notificationsTable,
          data: notificationData,
        );
        return fallback ?? notificationData;
      }
      AppLogger.error('Failed to create notification: $e');
      rethrow;
    }
  }

  Future<List<Map<String, dynamic>>> getUnreadNotifications(
      String userId) async {
    try {
      AppLogger.debug('Fetching unread notifications for user: $userId');

      final results = await _dbService.select(
        table: _notificationsTable,
        filters: {'user_id': userId, 'is_read': false},
        ordering: [OrderOption(column: 'created_at', ascending: false)],
      );

      return _dedupeRaw(results);
    } catch (e) {
      AppLogger.error('Failed to fetch unread notifications: $e');
      rethrow;
    }
  }

  Future<List<Map<String, dynamic>>> getUserNotifications({
    required String userId,
    int? limit,
    int? offset,
  }) async {
    try {
      AppLogger.debug('Fetching notifications for user: $userId');

      final results = await _dbService.select(
        table: _notificationsTable,
        filters: {'user_id': userId},
        ordering: [OrderOption(column: 'created_at', ascending: false)],
        limit: limit,
        offset: offset,
      );

      return _dedupeRaw(results);
    } catch (e) {
      AppLogger.error('Failed to fetch user notifications: $e');
      rethrow;
    }
  }

  Future<List<NotificationModel>> getUserNotificationModels({
    required String userId,
    int? limit,
    int? offset,
  }) async {
    final rows = await getUserNotifications(
      userId: userId,
      limit: limit,
      offset: offset,
    );
    return _dedupeModels(
      rows.map((row) => NotificationModel.fromMap(row)).toList(),
    );
  }

  Stream<List<NotificationModel>> watchUserNotifications(String userId) {
    if (userId.trim().isEmpty) {
      return Stream.value(const <NotificationModel>[]);
    }

    return _dbService.client
        .from(_notificationsTable)
        .stream(primaryKey: const ['id'])
        .eq('user_id', userId)
        .order('created_at', ascending: false)
        .map(
          (rows) => _dedupeModels(
            rows
                .map(
                  (row) => NotificationModel.fromMap(
                    Map<String, dynamic>.from(row),
                  ),
                )
                .toList(),
          ),
        );
  }

  Future<void> markAsRead(String notificationId) async {
    try {
      AppLogger.info('Marking notification as read: $notificationId');

      await _dbService.update(
        table: _notificationsTable,
        data: {'is_read': true},
        filters: {'id': notificationId},
        returnData: false,
      );

      AppLogger.info('Notification marked as read');
    } catch (e) {
      AppLogger.error('Failed to mark notification as read: $e');
      rethrow;
    }
  }

  Future<void> markAllAsRead(String userId) async {
    try {
      AppLogger.info('Marking all notifications as read for user: $userId');
      final unreadNotifications = await getUnreadNotifications(userId);

      for (final notification in unreadNotifications) {
        final notificationId = notification['id']?.toString();
        if (notificationId == null || notificationId.isEmpty) {
          continue;
        }

        await _dbService.update(
          table: _notificationsTable,
          data: {'is_read': true},
          filters: {'id': notificationId},
          returnData: false,
        );
      }

      AppLogger.info('All notifications marked as read');
    } catch (e) {
      AppLogger.error('Failed to mark all notifications as read: $e');
      rethrow;
    }
  }

  /// Marks every unread new-message notification of one conversation read, in
  /// one UPDATE filtered by user, type and the conversation id in `data`.
  ///
  /// - `data->>conversation_id` is the key `sendNewMessageNotification` writes
  ///   (and the one the RPC's `newmessage` arm reads first). Rows that carry
  ///   the id only under `route_params` or `room_id` are not matched.
  /// - `type` is matched with `ilike`, because the functions store `p_type`
  ///   verbatim (`'newMessage'`) and a case-sensitive `eq` against another
  ///   spelling would update nothing and look like success.
  /// - `is_read = false` keeps a repeat call from rewriting rows.
  ///
  /// RLS: `notifications_own` is `FOR ALL USING (auth.uid() = user_id)`
  /// (20260314_init_schema.sql), so the reader may update their own rows. It
  /// uses only columns from that migration, so it works on any database.
  Future<void> markConversationNotificationsAsRead({
    required String userId,
    required String conversationId,
  }) async {
    final String user = userId.trim();
    final String conversation = conversationId.trim();
    if (user.isEmpty || conversation.isEmpty) {
      return;
    }

    try {
      await _dbService.client
          .from(_notificationsTable)
          .update({'is_read': true})
          .eq('user_id', user)
          .ilike('type', NotificationType.newMessage.name)
          .eq('data->>conversation_id', conversation)
          .eq('is_read', false);
    } catch (e) {
      AppLogger.error(
        'Failed to mark conversation notifications as read: $e',
      );
      rethrow;
    }
  }

  /// Deletes every new-message notification of one conversation, in one
  /// DELETE filtered by user, type and the conversation id in `data`.
  ///
  /// The mirror of [markConversationNotificationsAsRead], for the swipe that
  /// removes a conversation's collapsed row from the inbox: without it the
  /// messages folded into that row come back as their own rows on the next
  /// refresh. The same three filters, for the same reasons — `data->>
  /// conversation_id` is the key the writer stores, `type` is matched with
  /// `ilike` because the RPC stores `p_type` verbatim, and RLS
  /// (`notifications_own`, FOR ALL on `auth.uid() = user_id`) allows the owner
  /// to delete their own rows. It uses only columns from
  /// `20260314_init_schema.sql`, so it works on any database.
  Future<void> deleteConversationNotifications({
    required String userId,
    required String conversationId,
  }) async {
    final String user = userId.trim();
    final String conversation = conversationId.trim();
    if (user.isEmpty || conversation.isEmpty) {
      return;
    }

    try {
      await _dbService.client
          .from(_notificationsTable)
          .delete()
          .eq('user_id', user)
          .ilike('type', NotificationType.newMessage.name)
          .eq('data->>conversation_id', conversation);
    } catch (e) {
      AppLogger.error(
        'Failed to delete conversation notifications: $e',
      );
      rethrow;
    }
  }

  Future<void> deleteNotification(String notificationId) async {
    try {
      AppLogger.info('Deleting notification: $notificationId');

      await _dbService.delete(
        table: _notificationsTable,
        filters: {'id': notificationId},
      );

      AppLogger.info('Notification deleted');
    } catch (e) {
      AppLogger.error('Failed to delete notification: $e');
      rethrow;
    }
  }

  Future<int> getUnreadCount(String userId) async {
    try {
      AppLogger.debug('Getting unread notification count for user: $userId');

      return await _dbService.count(
        table: _notificationsTable,
        filters: {'user_id': userId, 'is_read': false},
      );
    } catch (e) {
      AppLogger.error('Failed to get unread count: $e');
      rethrow;
    }
  }

  Future<List<Map<String, dynamic>>> getNotificationsByType({
    required String userId,
    required String notificationType,
  }) async {
    try {
      AppLogger.debug(
        'Fetching $notificationType notifications for user: $userId',
      );

      final results = await _dbService.select(
        table: _notificationsTable,
        filters: {'user_id': userId, 'type': notificationType},
        ordering: [OrderOption(column: 'created_at', ascending: false)],
      );

      return _dedupeRaw(results);
    } catch (e) {
      AppLogger.error('Failed to fetch notifications by type: $e');
      rethrow;
    }
  }

  Future<int> deleteOldNotifications({
    required String userId,
    required int daysOld,
  }) async {
    try {
      AppLogger.info('Deleting notifications older than $daysOld days');

      final cutoffDate =
          DateTime.now().toUtc().subtract(Duration(days: daysOld));
      final oldNotifications = await _dbService.select(
        table: _notificationsTable,
        filters: {'user_id': userId},
      );

      int deletedCount = 0;
      for (final notification in oldNotifications) {
        final createdAt =
            DateTime.tryParse(notification['created_at']?.toString() ?? '');
        if (createdAt != null && createdAt.isBefore(cutoffDate)) {
          await _dbService.delete(
            table: _notificationsTable,
            filters: {'id': notification['id']},
          );
          deletedCount++;
        }
      }

      AppLogger.info('Deleted $deletedCount old notifications');
      return deletedCount;
    } catch (e) {
      AppLogger.error('Failed to delete old notifications: $e');
      rethrow;
    }
  }

  Future<void> testNotification(String userId) async {
    await createNotification(
      notificationId: const Uuid().v4(),
      userId: userId,
      title: 'Test Notification',
      body: 'This is a test notification to verify the system is working.',
      type: NotificationType.test.name,
      routeName: '/NotificationsPage',
    );
  }

  /// Returns `false` when nothing was sent because the store has no valid
  /// owner id (including a store id that matches no store), `true` once the row
  /// is written. Throws when the write fails.
  Future<bool> sendNewOrderNotification({
    required String storeId,
    required String customerName,
    required String orderNumber,
    required double totalAmount,
    String? orderId,
    int? itemCount,
  }) async {
    try {
      final store = await _storeRepository.getStoreById(storeId);
      final ownerId = store?.ownerId.trim() ?? '';
      if (!_isValidUuid(ownerId)) {
        AppLogger.warning(
          'Skipping store notification for order $orderNumber because '
          'store owner "$ownerId" is not a valid Supabase user id.',
        );
        return false;
      }

      final itemText = itemCount == null ? '' : ' for $itemCount item(s)';
      await createNotification(
        notificationId: '${orderId ?? orderNumber}_new_order',
        userId: ownerId,
        title: 'New order $orderNumber',
        body:
            '$customerName placed an order$itemText worth ${totalAmount.toStringAsFixed(2)} EGP.',
        type: NotificationType.newOrder.name,
        relatedEntityId: orderId,
        routeName: '/OrderDetail',
        routeParams: {
          if (orderId != null && orderId.trim().isNotEmpty) 'extra': orderId,
        },
        data: {
          'order_id': orderId,
          'order_number': orderNumber,
          'store_id': storeId,
          'store_name': store?.businessName,
          'customer_name': customerName,
          'total_amount': totalAmount,
          'item_count': itemCount,
        },
      );
      return true;
    } catch (e) {
      AppLogger.error('Failed to create new order notification: $e');
      rethrow;
    }
  }

  Future<void> sendNewMessageNotification({
    required String recipientId,
    required String senderId,
    required String messageId,
    String? senderName,
    String? conversationId,
    String? storeId,
  }) async {
    await createNotification(
      notificationId: messageId,
      userId: recipientId,
      title: senderName?.trim().isNotEmpty == true
          ? 'New message from ${senderName!.trim()}'
          : 'New message',
      body: 'You have a new message.',
      type: NotificationType.newMessage.name,
      relatedEntityId: conversationId ?? messageId,
      routeName:
          conversationId?.trim().isNotEmpty == true ? '/chatPage' : '/ChatList',
      routeParams: {
        if (conversationId != null && conversationId.trim().isNotEmpty)
          'conversationId': conversationId,
        if (conversationId != null && conversationId.trim().isNotEmpty)
          'roomId': conversationId,
      },
      data: {
        'message_id': messageId,
        'sender_id': senderId,
        if (senderName?.trim().isNotEmpty == true) 'sender_name': senderName,
        if (conversationId != null && conversationId.trim().isNotEmpty)
          'conversation_id': conversationId,
        if (storeId != null && storeId.trim().isNotEmpty) 'store_id': storeId,
      },
    );
  }

  /// To the shopper who placed the order.
  ///
  /// The body is neutral on purpose: the raw `status` token ('out_for_delivery')
  /// printed inside an English sentence was what reached readers whose client
  /// could not re-compose it. The inbox and the banner localise the status from
  /// `data.status` at render (`notificationBodyOf`).
  ///
  /// The route is the shopper's own order history, `/UserOrders`, never the
  /// store-side `/OrderDetail`.
  /// [storeName], [orderType] and [tableId] are optional because the store's
  /// fulfilment ladder does not have them all to hand. They are what lets the
  /// shopper's row name the store and, for a café tab (`order_type` =
  /// `'in_store'`), what lets tapping it open that tab instead of the
  /// marketplace list. A row without them still reads correctly — the store
  /// line is simply left off — so nothing here is required and no caller
  /// breaks.
  Future<void> sendOrderStatusUpdateNotification({
    required String customerId,
    required String orderNumber,
    required String status,
    required String orderId,
    String? storeId,
    String? storeName,
    String? orderType,
    String? tableId,
  }) async {
    String? trimmed(String? value) {
      final String text = value?.trim() ?? '';
      return text.isEmpty ? null : text;
    }

    await createNotification(
      notificationId: '${orderId}_$status',
      userId: customerId,
      title: 'Order $orderNumber update',
      body: 'Your order status changed.',
      type: NotificationType.orderStatusUpdate.name,
      relatedEntityId: orderId,
      routeName: '/UserOrders',
      data: {
        'order_id': orderId,
        'order_number': orderNumber,
        'status': status,
        if (trimmed(storeId) != null) 'store_id': trimmed(storeId),
        if (trimmed(storeName) != null) 'store_name': trimmed(storeName),
        if (trimmed(orderType) != null)
          'order_type': trimmed(orderType)!.toLowerCase(),
        if (trimmed(tableId) != null) 'table_id': trimmed(tableId),
      },
    );
  }

  /// To the store owner, when the shopper cancelled their own order.
  ///
  /// Called by the shopper after the cancel has already happened, so nothing
  /// here may read as a failed cancel:
  /// - returns `false` when the store has no valid owner id (including a store
  ///   id that matches no store);
  /// - returns `false`, with a log line, when the server refuses the write
  ///   (42501). Backend's `ordercancelled` arm raises
  ///   `order_cancel_notification_forbidden`; a database without that arm
  ///   falls to the function's `ELSE` and raises
  ///   `cross_user_notification_forbidden`. Both are 42501, so the code is
  ///   matched, not the message;
  /// - returns `true` once the row is written;
  /// - rethrows anything else (network, timeout), like
  ///   [sendNewOrderNotification]. The caller guards it.
  ///
  /// The id is fixed per order, so a repeated send upserts one row. The stored
  /// title and body are English; readers see `notificationTitleOf` /
  /// `notificationBodyOf` (`chat_sections.dart`), composed from `data`.
  Future<bool> sendOrderCancelledByShopperNotification({
    required String storeId,
    required String orderId,
    required String orderNumber,
  }) async {
    try {
      final store = await _storeRepository.getStoreById(storeId);
      final ownerId = store?.ownerId.trim() ?? '';
      if (!_isValidUuid(ownerId)) {
        AppLogger.warning(
          'Skipping cancel notification for order $orderId because store '
          'owner "$ownerId" is not a valid Supabase user id.',
        );
        return false;
      }

      await createNotification(
        notificationId: '${orderId}_cancelled_by_shopper',
        userId: ownerId,
        title: 'Order $orderNumber cancelled',
        body: 'The shopper cancelled this order.',
        type: NotificationType.orderCancelled.name,
        relatedEntityId: orderId,
        routeName: '/OrderDetail',
        routeParams: {'extra': orderId},
        data: {
          'order_id': orderId,
          'order_number': orderNumber,
          'store_id': storeId,
          'status': 'cancelled',
        },
      );
      return true;
    } on PostgrestException catch (e) {
      if (e.code == '42501') {
        AppLogger.warning(
          'Store was not notified of the cancel of order $orderId: '
          '${e.message}',
        );
        return false;
      }
      AppLogger.error('Failed to create order cancelled notification: $e');
      rethrow;
    } catch (e) {
      AppLogger.error('Failed to create order cancelled notification: $e');
      rethrow;
    }
  }

  List<Map<String, dynamic>> _dedupeRaw(List<Map<String, dynamic>> rows) {
    final byId = <String, Map<String, dynamic>>{};
    for (final row in rows) {
      final id = row['id']?.toString();
      if (id == null || id.isEmpty) {
        continue;
      }

      final existing = byId[id];
      if (existing == null) {
        byId[id] = row;
        continue;
      }

      final existingDate =
          DateTime.tryParse(existing['created_at']?.toString() ?? '') ??
              DateTime.fromMillisecondsSinceEpoch(0);
      final nextDate = DateTime.tryParse(row['created_at']?.toString() ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0);
      if (nextDate.isAfter(existingDate)) {
        byId[id] = row;
      }
    }

    final values = byId.values.toList();
    values.sort((left, right) {
      final leftDate =
          DateTime.tryParse(left['created_at']?.toString() ?? '') ??
              DateTime.fromMillisecondsSinceEpoch(0);
      final rightDate =
          DateTime.tryParse(right['created_at']?.toString() ?? '') ??
              DateTime.fromMillisecondsSinceEpoch(0);
      return rightDate.compareTo(leftDate);
    });
    return values;
  }

  List<NotificationModel> _dedupeModels(List<NotificationModel> models) {
    final byId = <String, NotificationModel>{};
    for (final model in models) {
      if (model.id.trim().isEmpty) {
        continue;
      }

      final existing = byId[model.id];
      if (existing == null) {
        byId[model.id] = model;
        continue;
      }

      final preferred =
          model.createdAt.isAfter(existing.createdAt) ? model : existing;
      final mergedMetadata = <String, dynamic>{
        ...existing.metadata,
        ...model.metadata,
      };
      byId[model.id] = preferred.copyWith(
        isRead: existing.isRead || model.isRead,
        metadata: mergedMetadata,
        routeName: preferred.routeName ?? existing.routeName,
        routeParams: preferred.routeParams.isNotEmpty
            ? preferred.routeParams
            : existing.routeParams,
        relatedEntityId: preferred.relatedEntityId ?? existing.relatedEntityId,
      );
    }

    final values = byId.values.toList();
    values.sort((left, right) => right.createdAt.compareTo(left.createdAt));
    return values;
  }

  bool _isValidUuid(String value) {
    const pattern =
        r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$';
    return RegExp(pattern).hasMatch(value);
  }

  bool _canDirectInsertToOwnNotification(String userId) {
    final currentUserId = _dbService.userId?.trim() ?? '';
    return currentUserId.isNotEmpty && currentUserId == userId.trim();
  }

  bool _isMissingNotificationRpc(Object error) {
    return error is PostgrestException &&
        (error.code == '42883' ||
            error.code == 'PGRST202' ||
            error.message.toLowerCase().contains('marketplace_create_notification'));
  }

  String _normalizeNotificationId(String rawId) {
    final normalized = rawId.trim();
    if (normalized.isEmpty) {
      return const Uuid().v4();
    }
    if (_isValidUuid(normalized)) {
      return normalized;
    }
    return const Uuid().v5(Uuid.NAMESPACE_URL, normalized);
  }
}
