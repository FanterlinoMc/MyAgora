import 'package:cache_manager/cache_manager.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../helpers/app_logger.dart';
import '../services/marketplace/operation_result.dart';
import '../services/supabase/supabase_client.dart';
import '../services/supabase/database/repositories/message_repository.dart';
import '../services/supabase/database/repositories/notification_repository.dart';
import 'repository_providers.dart';
import 'supabase_auth_providers.dart' show currentUserIdProvider;

/// Compatibility message manager used by legacy UI during migration.
class MessagesPro {
  final MessageRepository _repo;
  final NotificationRepository _notificationRepository;
  final String? _userId;
  final Map<String, dynamic> _pending = <String, dynamic>{};

  MessagesPro(this._repo, this._notificationRepository, this._userId);

  String get name => _pending['name']?.toString() ?? 'Store';

  Future<MarketplaceOperationResult<Map<String, dynamic>>> sendMessage({
    required String chatRoomId,
    required String text,
    String? idempotencyKey,
  }) async {
    try {
      if (_userId == null || _userId!.isEmpty) {
        return MarketplaceOperationResult.failure(
          code: 'user_not_authenticated',
          message: 'You need to sign in before sending a message.',
          action: 'Sign in and reopen the chat.',
        );
      }

      final result = await _repo.sendMessageSafe(
        conversationId: chatRoomId,
        senderId: _userId!,
        content: text,
        idempotencyKey: idempotencyKey,
      );

      if (!result.success) {
        AppLogger.error('Failed to send message: ${result.error?.message}');
      } else if (result.data != null) {
        await _notifyConversationRecipient(
          chatRoomId: chatRoomId,
          messageId: result.data!['id']?.toString() ?? '',
        );
      }

      return result;
    } catch (error, stackTrace) {
      AppLogger.error('Failed to send message: $error', error, stackTrace);
      return MarketplaceOperationResult.failure(
        code: 'message_send_failed',
        message: 'The message could not be sent.',
        action: 'Retry sending after refreshing the chat.',
      );
    }
  }

  Future<void> _notifyConversationRecipient({
    required String chatRoomId,
    required String messageId,
  }) async {
    if (_userId == null || _userId!.isEmpty || messageId.trim().isEmpty) {
      return;
    }

    try {
      final target = await _repo.getConversationNotificationTarget(
        conversationId: chatRoomId,
        senderId: _userId!,
      );
      if (target == null) {
        return;
      }

      final recipientId = target['recipientId']?.trim() ?? '';
      if (recipientId.isEmpty || recipientId == _userId) {
        return;
      }

      // The sender as the recipient knows them: the store's name when the
      // store side writes, the shopper's public profile name otherwise
      // (`getConversationNotificationTarget`). Without it the title was always
      // "New message".
      final senderName = target['senderName']?.trim() ?? '';
      await _notificationRepository.sendNewMessageNotification(
        recipientId: recipientId,
        senderId: _userId!,
        messageId: messageId,
        senderName: senderName.isEmpty ? null : senderName,
        conversationId: target['conversationId'],
        storeId: target['storeId'],
      );
    } catch (error, stackTrace) {
      AppLogger.error(
        'Failed to enqueue message notification: $error',
        error,
        stackTrace,
      );
    }
  }

  void updateMessageDetails({
    String? roomId,
    String? name,
    String? message,
    String? photoUrl,
    String? storeId,
  }) {
    if (roomId != null) {
      _pending['roomId'] = roomId;
    }
    if (name != null) {
      _pending['name'] = name;
    }
    if (message != null) {
      _pending['message'] = message;
    }
    if (photoUrl != null) {
      _pending['photoUrl'] = photoUrl;
    }
    if (storeId != null) {
      _pending['storeId'] = storeId;
    }
  }

  Future<void> createChatRoom({
    required String roomId,
    required String message,
    String? name,
    String? idempotencyKey,
  }) async {
    final result = await sendMessage(
      chatRoomId: roomId,
      text: message,
      idempotencyKey: idempotencyKey,
    );
    if (!result.success) {
      throw Exception(result.error?.message ?? 'Unable to send the message.');
    }
  }

  void updateRoom({required String senderId, required String message}) {
    _pending['senderId'] = senderId;
    _pending['message'] = message;
  }

  void determineMessageSender(String userId) {
    _pending['senderId'] = userId;
  }

  void generateNewRoomId() {
    // Conversation IDs come from Supabase. Legacy UI still calls this method,
    // so we keep it as a harmless no-op.
  }

  Future<Map<String, dynamic>> saveRoom({
    required String senderId,
    required String roomId,
    required String photoUrl,
    required String userName,
    required String storeName,
  }) async {
    if (_userId == null || _userId!.isEmpty) {
      throw Exception('You need to sign in before opening chat.');
    }

    final storeId = roomId;
    final conversation = await _repo.getOrCreateStoreConversation(
      userId: _userId!,
      storeId: storeId,
    );

    if (!conversation.success || conversation.data == null) {
      throw Exception(
        conversation.error?.message ?? 'Unable to open the chat thread.',
      );
    }

    final conversationId = conversation.data!['id']?.toString() ?? '';
    if (conversationId.isEmpty) {
      throw Exception('Chat thread could not be resolved.');
    }

    _pending
      ..['roomId'] = conversationId
      ..['senderId'] = senderId
      ..['storeId'] = storeId
      ..['name'] = storeName
      ..['photoUrl'] = photoUrl;

    await WriteCache.setString(key: 'roomId', value: conversationId);
    await WriteCache.setString(key: 'senderId', value: senderId);
    await WriteCache.setString(key: 'userId', value: _userId!);
    await WriteCache.setString(key: 'name', value: userName);
    await WriteCache.setString(key: 'photoUrl', value: photoUrl);
    await WriteCache.setString(key: 'storeId', value: storeId);

    return {
      'roomId': conversationId,
      'senderId': senderId,
      'storeId': storeId,
      'photoUrl': photoUrl,
      'name': storeName,
      'userId': _userId!,
    };
  }

  Future<List<Map<String, dynamic>>> getChatMessages(String chatRoomId) async {
    try {
      return await _repo.getConversationMessages(chatRoomId);
    } catch (error, stackTrace) {
      AppLogger.error('Failed to fetch messages: $error', error, stackTrace);
      return <Map<String, dynamic>>[];
    }
  }

  Future<List<Map<String, dynamic>>> getUserChatRooms() async {
    try {
      if (_userId == null || _userId!.isEmpty) {
        return <Map<String, dynamic>>[];
      }

      return await _repo.getUserConversations(_userId!);
    } catch (error, stackTrace) {
      AppLogger.error('Failed to fetch chat rooms: $error', error, stackTrace);
      return <Map<String, dynamic>>[];
    }
  }
}

/// Rebuilt whenever the signed-in account changes, so a sign-out and sign-in
/// as someone else in one session never sends as the previous user.
///
/// `currentUserIdProvider` is null until the auth stream's first event, so
/// the client's synchronous current user covers that cold-start window, as it
/// did before; once the stream emits, the watch is what keeps this current.
final messagesProvider = Provider<MessagesPro>((ref) {
  final repo = ref.watch(messageRepositoryProvider);
  final notificationRepo = ref.watch(notificationRepositoryProvider);
  final userId =
      ref.watch(currentUserIdProvider) ?? SupabaseClientManager().userId;
  return MessagesPro(repo, notificationRepo, userId);
});
