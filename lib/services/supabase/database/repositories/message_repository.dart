import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../../../../helpers/app_logger.dart';
import '../../../marketplace/operation_result.dart';
import '../../../marketplace/realtime_merge.dart';
import '../../../marketplace/retry_queue_service.dart';
import '../db_service.dart';

/// Repository for marketplace chat threads and messages.
class MessageRepository {
  MessageRepository() {
    _registerRetryHandler();
  }

  final SupabaseDBService _dbService = SupabaseDBService();

  static const String _messagesTable = 'messages';
  static const String _conversationsTable = 'conversations';
  static bool _retryRegistered = false;

  Future<void> _registerRetryHandler() async {
    if (_retryRegistered) {
      return;
    }

    _retryRegistered = true;
    await MarketplaceRetryQueueService.instance.registerHandler(
      'send_message',
      (payload) => sendMessageSafe(
        conversationId: payload['conversation_id'].toString(),
        senderId: payload['sender_id'].toString(),
        content: payload['content'].toString(),
        idempotencyKey: payload['idempotency_key']?.toString(),
      ),
    );
  }

  Future<MarketplaceOperationResult<Map<String, dynamic>>>
      getOrCreateStoreConversation({
    required String userId,
    required String storeId,
    String? idempotencyKey,
  }) async {
    final safeKey = idempotencyKey ?? const Uuid().v4();

    try {
      final existing = await _findExistingStoreConversation(
        userId: userId,
        storeId: storeId,
      );
      if (existing != null) {
        return MarketplaceOperationResult.success(existing);
      }

      final response = await _dbService.rpc(
        functionName: 'marketplace_get_or_create_chat',
        params: {
          'p_user_id': userId,
          'p_store_id': storeId,
          'p_idempotency_key': safeKey,
        },
      );

      return MarketplaceOperationResult.fromMap(
        Map<String, dynamic>.from(response as Map),
        (rawData) => rawData == null
            ? null
            : _normalizeConversation(Map<String, dynamic>.from(rawData as Map)),
      );
    } catch (error, stackTrace) {
      final existing = await _findExistingStoreConversation(
        userId: userId,
        storeId: storeId,
      );
      if (existing != null) {
        return MarketplaceOperationResult.success(existing);
      }

      if (error is PostgrestException && error.code == '42P10') {
        final fallback = await _createStoreConversationFallback(
          userId: userId,
          storeId: storeId,
        );
        if (fallback != null) {
          return MarketplaceOperationResult.success(fallback);
        }
      }

      AppLogger.error(
        'Failed to get or create store conversation: $error',
        error,
        stackTrace,
      );

      return MarketplaceOperationResult.failure(
        code: 'conversation_create_failed',
        message: 'The chat thread could not be opened.',
        action: 'Refresh the page and try again.',
      );
    }
  }

  Future<Map<String, dynamic>> getOrCreateDirectConversation({
    required String conversationId,
    required String user1Id,
    required String user2Id,
  }) async {
    final existing = await _dbService.select(
      table: _conversationsTable,
      filters: {'id': conversationId},
      limit: 1,
    );

    if (existing.isNotEmpty) {
      return existing.first;
    }

    final orderedParticipants = [user1Id, user2Id]..sort();
    final rows = await _dbService.upsert(
      table: _conversationsTable,
      data: {
        'id': conversationId,
        'participant_ids': orderedParticipants,
        'last_message': '',
      },
      onConflict: 'id',
    );

    if (rows != null && rows.isNotEmpty) {
      return rows.first;
    }

    return {
      'id': conversationId,
      'participant_ids': orderedParticipants,
      'last_message': '',
    };
  }

  Future<List<Map<String, dynamic>>> getUserConversations(String userId) async {
    try {
      dynamic request = _dbService.client
          .from(_conversationsTable)
          .select()
          .order('last_message_at', ascending: false);

      if (_isUuid(userId)) {
        request = request.or('user_id.eq.$userId,participant_ids.cs.{$userId}');
      } else {
        request = request.eq('user_id', userId);
      }

      final response = await request;
      final results = List<Map<String, dynamic>>.from(response as List);

      return RealtimeMerge.dedupeByLatest(results);
    } catch (error, stackTrace) {
      AppLogger.error(
        'Failed to fetch user conversations: $error',
        error,
        stackTrace,
      );
      rethrow;
    }
  }

  Stream<List<Map<String, dynamic>>> onUserConversationsChange(String userId) {
    return _dbService.client
        .from(_conversationsTable)
        .stream(primaryKey: const ['id'])
        .order('last_message_at', ascending: false)
        .map(
          (rows) => RealtimeMerge.dedupeByLatest(
            rows.where((row) => _conversationBelongsToUser(row, userId)),
          ),
        );
  }

  Future<Map<String, dynamic>> sendMessage({
    required String messageId,
    required String conversationId,
    required String senderId,
    required String content,
    String? mediaUrl,
    String? mediaType,
  }) async {
    final result = await sendMessageSafe(
      conversationId: conversationId,
      senderId: senderId,
      content: content,
      mediaUrl: mediaUrl,
      mediaType: mediaType,
    );

    if (!result.success || result.data == null) {
      throw Exception(
        result.error?.message ?? 'Unable to send the message right now.',
      );
    }

    return result.data!;
  }

  Future<MarketplaceOperationResult<Map<String, dynamic>>> sendMessageSafe({
    required String conversationId,
    required String senderId,
    required String content,
    String? idempotencyKey,
    String? mediaUrl,
    String? mediaType,
  }) async {
    final safeKey = idempotencyKey ?? const Uuid().v4();

    if (content.trim().isEmpty && (mediaUrl == null || mediaUrl.isEmpty)) {
      return MarketplaceOperationResult.failure(
        code: 'empty_message',
        message: 'Cannot send an empty message.',
        action: 'Write a message or attach media before sending.',
      );
    }

    try {
      final response = await _dbService.rpc(
        functionName: 'marketplace_send_message',
        params: {
          'p_conversation_id': conversationId,
          'p_sender_id': senderId,
          'p_content': content.trim(),
          'p_media_url': mediaUrl,
          'p_media_type': mediaType,
          'p_idempotency_key': safeKey,
        },
      );

      return MarketplaceOperationResult.fromMap(
        Map<String, dynamic>.from(response as Map),
        (rawData) =>
            rawData == null ? null : Map<String, dynamic>.from(rawData as Map),
      );
    } catch (error, stackTrace) {
      if (error is PostgrestException && error.code == '42P10') {
        final fallback = await _sendMessageFallback(
          conversationId: conversationId,
          senderId: senderId,
          content: content,
          mediaUrl: mediaUrl,
          mediaType: mediaType,
          idempotencyKey: safeKey,
        );
        if (fallback != null) {
          return MarketplaceOperationResult.success(fallback);
        }
      }

      AppLogger.error(
          'Failed to send message safely: $error', error, stackTrace);

      if (_isTransientError(error)) {
        await MarketplaceRetryQueueService.instance.enqueue(
          QueuedMarketplaceWrite(
            type: 'send_message',
            idempotencyKey: safeKey,
            payload: {
              'conversation_id': conversationId,
              'sender_id': senderId,
              'content': content.trim(),
              'idempotency_key': safeKey,
            },
            attempts: 0,
            nextAttemptAt:
                DateTime.now().toUtc().add(const Duration(seconds: 2)),
          ),
        );

        return MarketplaceOperationResult.failure(
          code: 'message_queued',
          message:
              'The message was queued locally because the server is temporarily unreachable.',
          action:
              'Reconnect to the network to let the app retry automatically.',
          status: MarketplaceOperationStatus.stale,
        );
      }

      return MarketplaceOperationResult.failure(
        code: 'message_send_failed',
        message: 'The message could not be sent.',
        action: 'Retry sending after refreshing the chat.',
      );
    }
  }

  Future<List<Map<String, dynamic>>> getConversationMessages(
    String conversationId, {
    int limit = 50,
    int offset = 0,
  }) async {
    try {
      final results = await _dbService.select(
        table: _messagesTable,
        filters: {'conversation_id': conversationId},
        ordering: [OrderOption(column: 'created_at', ascending: false)],
        limit: limit,
        offset: offset,
      );

      return RealtimeMerge.dedupeByLatest(
        results,
        timestampKeys: const ['updated_at', 'created_at'],
      );
    } catch (error, stackTrace) {
      AppLogger.error(
        'Failed to fetch conversation messages: $error',
        error,
        stackTrace,
      );
      rethrow;
    }
  }

  Stream<List<Map<String, dynamic>>> onConversationMessagesChange(
    String conversationId,
  ) {
    return _dbService.client
        .from(_messagesTable)
        .stream(primaryKey: const ['id'])
        .eq('conversation_id', conversationId)
        .order('created_at', ascending: false)
        .map(
          (rows) => RealtimeMerge.dedupeByLatest(
            rows,
            timestampKeys: const ['updated_at', 'created_at'],
          ),
        );
  }

  Future<void> markMessageAsRead(String messageId) async {
    await _dbService.update(
      table: _messagesTable,
      data: {
        'is_read': true,
        'read_at': DateTime.now().toUtc().toIso8601String(),
      },
      filters: {'id': messageId},
      returnData: false,
    );
  }

  Future<int> getConversationUnreadCount({
    required String conversationId,
    required String userId,
  }) async {
    final messages = await getConversationMessages(conversationId, limit: 200);
    return messages.where((message) {
      return message['sender_id']?.toString() != userId &&
          message['is_read'] != true;
    }).length;
  }

  Future<void> markConversationAsRead({
    required String conversationId,
    required String userId,
  }) async {
    final messages = await getConversationMessages(conversationId, limit: 200);
    final unreadMessages = messages.where(
      (message) =>
          message['sender_id']?.toString() != userId &&
          message['is_read'] != true,
    );

    for (final message in unreadMessages) {
      final id = message['id']?.toString();
      if (id == null || id.isEmpty) {
        continue;
      }
      await markMessageAsRead(id);
    }
  }

  Future<int> getUnreadMessageCount(String userId) async {
    final conversations = await getUserConversations(userId);
    int totalUnread = 0;

    for (final conversation in conversations) {
      final conversationId = conversation['id']?.toString();
      if (conversationId == null || conversationId.isEmpty) {
        continue;
      }

      final messages = await getConversationMessages(conversationId);
      totalUnread += messages.where((message) {
        return message['sender_id']?.toString() != userId &&
            message['is_read'] != true;
      }).length;
    }

    return totalUnread;
  }

  Future<void> deleteMessage(String messageId) async {
    await _dbService.delete(
      table: _messagesTable,
      filters: {'id': messageId},
    );
  }

  Future<void> editMessage({
    required String messageId,
    required String newContent,
  }) async {
    await _dbService.update(
      table: _messagesTable,
      data: {'content': newContent},
      filters: {'id': messageId},
      returnData: false,
    );
  }

  Future<List<Map<String, dynamic>>> searchMessages({
    required String conversationId,
    required String query,
  }) async {
    final messages = await getConversationMessages(conversationId, limit: 200);
    return messages
        .where(
          (message) => (message['content']?.toString() ?? '')
              .toLowerCase()
              .contains(query.toLowerCase()),
        )
        .toList();
  }

  Future<void> archiveConversation(String conversationId) async {
    await _dbService.update(
      table: _conversationsTable,
      data: {'is_active': false},
      filters: {'id': conversationId},
      returnData: false,
    );
  }

  Future<Map<String, dynamic>?> getLastMessage(String conversationId) async {
    final messages = await getConversationMessages(conversationId, limit: 1);
    return messages.isNotEmpty ? messages.first : null;
  }

  Future<Map<String, String>?> getConversationNotificationTarget({
    required String conversationId,
    required String senderId,
  }) async {
    try {
      final rows = await _dbService.select(
        table: _conversationsTable,
        filters: {'id': conversationId},
        limit: 1,
      );
      if (rows.isEmpty) {
        return null;
      }

      final conversation = _normalizeConversation(rows.first);
      final customerId = conversation['user_id']?.toString() ?? '';
      final storeId = conversation['store_id']?.toString() ?? '';

      if (customerId.isNotEmpty && senderId == customerId) {
        if (storeId.isEmpty) {
          return null;
        }

        final stores = await _dbService.select(
          table: 'stores',
          filters: {'id': storeId},
          limit: 1,
        );
        if (stores.isEmpty) {
          return null;
        }

        final ownerId = stores.first['owner_id']?.toString() ?? '';
        if (!_isUuid(ownerId) || ownerId == senderId) {
          return null;
        }

        return {
          'recipientId': ownerId,
          'conversationId': conversationId,
          'storeId': storeId,
          // The shopper wrote, so the store owner is told the shopper's name.
          'senderName': await _customerDisplayName(senderId) ?? '',
        };
      }

      if (_isUuid(customerId) && customerId != senderId) {
        return {
          'recipientId': customerId,
          'conversationId': conversationId,
          'storeId': storeId,
          // The store side wrote, so the shopper is told the store's name.
          'senderName': await _storeDisplayName(storeId) ?? '',
        };
      }

      final participants = conversation['participant_ids'];
      if (participants is List) {
        for (final participant in participants) {
          final participantId = participant.toString();
          if (_isUuid(participantId) && participantId != senderId) {
            return {
              'recipientId': participantId,
              'conversationId': conversationId,
              'storeId': storeId,
              'senderName': await _storeDisplayName(storeId) ?? '',
            };
          }
        }
      }
    } catch (error, stackTrace) {
      AppLogger.error(
        'Failed to resolve conversation notification target: $error',
        error,
        stackTrace,
      );
    }

    return null;
  }

  /// A shopper's public display name, for a notification to the store owner.
  ///
  /// Read from `public_profiles` (name and photo, no contact details). Only
  /// when that view is missing, on a database without
  /// `20260912_protect_user_contact.sql`, is `users.name` read instead, and
  /// then only the sender's OWN row (this runs on the sender's device) and
  /// only the `name` column: no phone or email is selected. `null` when
  /// neither answers, and the title falls back to "New message".
  Future<String?> _customerDisplayName(String userId) async {
    if (!_isUuid(userId)) {
      return null;
    }
    try {
      final rows = await _dbService.select(
        table: 'public_profiles',
        columns: 'name',
        filters: {'id': userId},
        limit: 1,
      );
      return _nameOrNull(rows.isEmpty ? null : rows.first['name']);
    } catch (_) {
      try {
        final rows = await _dbService.select(
          table: 'users',
          columns: 'name',
          filters: {'id': userId},
          limit: 1,
        );
        return _nameOrNull(rows.isEmpty ? null : rows.first['name']);
      } catch (error) {
        AppLogger.warning('No display name for message sender $userId: $error');
        return null;
      }
    }
  }

  /// The store's public name, for a notification to the shopper.
  Future<String?> _storeDisplayName(String storeId) async {
    if (storeId.trim().isEmpty) {
      return null;
    }
    try {
      final rows = await _dbService.select(
        table: 'stores',
        columns: 'business_name',
        filters: {'id': storeId},
        limit: 1,
      );
      return _nameOrNull(rows.isEmpty ? null : rows.first['business_name']);
    } catch (error) {
      AppLogger.warning('No display name for store $storeId: $error');
      return null;
    }
  }

  static String? _nameOrNull(dynamic value) {
    final text = value?.toString().trim() ?? '';
    return text.isEmpty ? null : text;
  }

  bool _isTransientError(Object error) {
    if (error is TimeoutException) {
      return true;
    }

    if (error is PostgrestException) {
      return error.code == '08006' || error.code == '57014';
    }

    final message = error.toString().toLowerCase();
    return message.contains('socket') ||
        message.contains('network') ||
        message.contains('timed out');
  }

  Future<Map<String, dynamic>?> _findExistingStoreConversation({
    required String userId,
    required String storeId,
  }) async {
    try {
      final rows = await _dbService.select(
        table: _conversationsTable,
        filters: {
          'user_id': userId,
          'store_id': storeId,
        },
        ordering: [OrderOption(column: 'updated_at', ascending: false)],
        limit: 1,
      );

      if (rows.isEmpty) {
        return null;
      }

      return _normalizeConversation(rows.first);
    } catch (error, stackTrace) {
      AppLogger.error(
        'Failed to resolve existing conversation: $error',
        error,
        stackTrace,
      );
      return null;
    }
  }

  Map<String, dynamic> _normalizeConversation(Map<String, dynamic> raw) {
    final participantIds = raw['participant_ids'];
    return {
      ...raw,
      'participant_ids': participantIds is List
          ? participantIds.map((participant) => participant.toString()).toList()
          : const <String>[],
    };
  }

  Future<Map<String, dynamic>?> _createStoreConversationFallback({
    required String userId,
    required String storeId,
  }) async {
    try {
      final storeRows = await _dbService.select(
        table: 'stores',
        filters: {'id': storeId},
        limit: 1,
      );
      if (storeRows.isEmpty) {
        return null;
      }

      final store = storeRows.first;
      final ownerId = store['owner_id']?.toString() ?? '';
      final participants = <String>[userId];
      if (_isUuid(ownerId)) {
        participants.add(ownerId);
      }

      final created = await _dbService.insert(
        table: _conversationsTable,
        data: {
          'id': const Uuid().v4(),
          'user_id': userId,
          'store_id': storeId,
          'participant_ids': participants,
          'last_message': '',
          'is_active': true,
        },
      );

      if (created != null) {
        return _normalizeConversation(created);
      }
    } catch (error, stackTrace) {
      AppLogger.error(
        'Fallback conversation creation failed: $error',
        error,
        stackTrace,
      );
    }

    return _findExistingStoreConversation(userId: userId, storeId: storeId);
  }

  bool _isUuid(String value) {
    return RegExp(
      r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
    ).hasMatch(value);
  }

  bool _conversationBelongsToUser(
    Map<String, dynamic> conversation,
    String userId,
  ) {
    if (conversation['user_id']?.toString() == userId) {
      return true;
    }

    final participants = conversation['participant_ids'];
    if (participants is List) {
      return participants
          .any((participant) => participant.toString() == userId);
    }

    return false;
  }

  Future<Map<String, dynamic>?> _sendMessageFallback({
    required String conversationId,
    required String senderId,
    required String content,
    required String? mediaUrl,
    required String? mediaType,
    required String idempotencyKey,
  }) async {
    try {
      final existing = await _findExistingMessageByIdempotency(
        conversationId: conversationId,
        senderId: senderId,
        idempotencyKey: idempotencyKey,
      );
      if (existing != null) {
        return existing;
      }

      final inserted = await _dbService.insert(
        table: _messagesTable,
        data: {
          'id': const Uuid().v4(),
          'conversation_id': conversationId,
          'sender_id': senderId,
          'content': content.trim(),
          'media_url': mediaUrl,
          'media_type': mediaType,
          'idempotency_key': idempotencyKey,
        },
      );

      await _dbService.update(
        table: _conversationsTable,
        data: {
          'last_message': content.trim().isEmpty ? '[media]' : content.trim(),
          'last_message_at': DateTime.now().toUtc().toIso8601String(),
          'is_active': true,
        },
        filters: {'id': conversationId},
        returnData: false,
      );

      if (inserted != null) {
        return inserted;
      }
    } catch (error, stackTrace) {
      AppLogger.error(
        'Fallback message send failed: $error',
        error,
        stackTrace,
      );
    }

    return _findExistingMessageByIdempotency(
      conversationId: conversationId,
      senderId: senderId,
      idempotencyKey: idempotencyKey,
    );
  }

  Future<Map<String, dynamic>?> _findExistingMessageByIdempotency({
    required String conversationId,
    required String senderId,
    required String idempotencyKey,
  }) async {
    try {
      final rows = await _dbService.select(
        table: _messagesTable,
        filters: {
          'conversation_id': conversationId,
          'sender_id': senderId,
          'idempotency_key': idempotencyKey,
        },
        ordering: [OrderOption(column: 'created_at', ascending: false)],
        limit: 1,
      );
      if (rows.isEmpty) {
        return null;
      }
      return rows.first;
    } catch (_) {
      return null;
    }
  }
}
