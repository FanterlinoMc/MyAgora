import 'package:cache_manager/cache_manager.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../Widgets/adaptive_appbar.dart';
import '../../Widgets/button.dart';
import '../../Widgets/text_styles.dart';
import '../../helpers/change_notifiiers.dart';
import '../../helpers/localization_helper.dart';
import '../../helpers/streams_providers.dart';
import '../../providers/messages_pro.dart';

class ChatPage extends ConsumerStatefulWidget {
  final String messages;

  const ChatPage({
    super.key,
    required this.messages,
  });

  @override
  ConsumerState<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends ConsumerState<ChatPage> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  static const _messagePadding = EdgeInsets.all(8.0);
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        0.0,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isSmallScreen = MediaQuery.of(context).size.width < 600;
    final messagePro = ref.watch(sendMessageNotifer.notifier);

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: _buildAppBar(),
      body: Center(
        child: SizedBox(
            width: isSmallScreen ? double.infinity : 600,
            child: _buildChatBody(messagePro)),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AdaptiveAppBar(
      title: Text(widget.messages),
      leading: const SizedBox.shrink(),
    );
  }

  Widget _buildChatBody(MessagesPro messagePro) {
    return Stack(
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 70),
          child: _buildMessagesList(),
        ),
        Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            _buildMessageInput(messagePro),
          ],
        ),
      ],
    );
  }

  Widget _buildMessagesList() {
    return Consumer(
      builder: (context, ref, _) {
        final chat = ref.watch(getMessages);

        return chat.when(
          data: (QuerySnapshot value) {
            if (value.docs.isEmpty) {
              return Center(
                child: Text(
                  ref.l((localizations) =>
                      localizations.noMessages ?? 'No messages'),
                  style: bodyLarge.copyWith(
                      color: Theme.of(context)
                          .colorScheme
                          .onSurface
                          .withValues(alpha: 0.6)),
                ),
              );
            }

            return ListView.builder(
              controller: _scrollController,
              reverse: true,
              itemCount: value.docs.length,
              itemBuilder: (context, index) {
                final doc = value.docs[index];
                return _buildMessageBubble(
                  message: doc['message'] as String,
                  isMe: doc['isMe'] as bool,
                  timestamp: doc['newMassage'] as Timestamp,
                );
              },
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stackTrace) => Center(
            child: CloudButton(
              isPrimary: false,
              name:
                  ref.l((localizations) => localizations.refresh ?? 'Refresh'),
              onPressed: () => ref.refresh(getMessages),
            ),
          ),
        );
      },
    );
  }

  Widget _buildMessageBubble({
    required String message,
    required bool isMe,
    required Timestamp timestamp,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
      child: Column(
        crossAxisAlignment:
            isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          Container(
            constraints: BoxConstraints(
              maxWidth: MediaQuery.of(context).size.width * 0.7,
            ),
            decoration: BoxDecoration(
              color: isMe
                  ? Theme.of(context).colorScheme.primary
                  : Theme.of(context).colorScheme.primaryContainer,
              borderRadius: _getBubbleRadius(isMe),
            ),
            padding: _messagePadding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  message,
                  style: bodyLarge.copyWith(
                    color: isMe
                        ? Theme.of(context).colorScheme.onPrimary
                        : Theme.of(context).colorScheme.onPrimaryContainer,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _formatTimestamp(timestamp),
                  style: bodySmall.copyWith(
                    color: isMe
                        ? Theme.of(context)
                            .colorScheme
                            .onPrimary
                            .withValues(alpha: 0.7)
                        : Theme.of(context)
                            .colorScheme
                            .onPrimaryContainer
                            .withValues(alpha: 0.7),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _formatTimestamp(Timestamp timestamp) {
    final dateTime = timestamp.toDate();
    return '${dateTime.hour}:${dateTime.minute.toString().padLeft(2, '0')}';
  }

  BorderRadius _getBubbleRadius(bool isMe) {
    return BorderRadius.only(
      topLeft: const Radius.circular(16),
      topRight: const Radius.circular(16),
      bottomLeft: isMe ? const Radius.circular(16) : const Radius.circular(4),
      bottomRight: isMe ? const Radius.circular(4) : const Radius.circular(16),
    );
  }

  Widget _buildMessageInput(MessagesPro messagePro) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 8.0),
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        boxShadow: [
          BoxShadow(
            offset: const Offset(0, -2),
            blurRadius: 4,
            color: Theme.of(context).shadowColor.withValues(alpha: 0.1),
          ),
        ],
      ),
      child: Row(
        // crossAxisAlignment: CrossAxisAlignment.,
        // mainAxisAlignment: MainAxisAlignment.start,
        children: [
          Expanded(
            child: TextFormField(
              controller: _messageController,
              enabled: !_isLoading,
              textDirection: TextDirection.ltr, // Support RTL for Arabic
              decoration: InputDecoration(
                hintText: ref.l((localizations) =>
                    localizations.typeMessage ?? 'Type message'),
                hintTextDirection: TextDirection.ltr, // RTL hint text
                filled: true,
                fillColor: Theme.of(context).colorScheme.surfaceVariant,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(20),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
              ),
              onChanged: (value) =>
                  messagePro.updateMessageDetails(message: value),
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            icon: _isLoading
                ? const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Icon(Icons.send_rounded,
                    color: Theme.of(context).colorScheme.primary),
            onPressed: _isLoading ? null : () => _handleSendMessage(messagePro),
          ),
        ],
      ),
    );
  }

  Future<void> _handleSendMessage(MessagesPro messagePro) async {
    if (_messageController.text.trim().isEmpty) return;

    setState(() => _isLoading = true);

    try {
      final name = await ReadCache.getString(key: 'name');
      final senderId = await ReadCache.getString(key: 'senderId');
      final userId = await ReadCache.getString(key: 'userId');
      final roomId = await ReadCache.getString(key: 'roomId');

      if (roomId == null || senderId == null || userId == null) {
        throw Exception(ref.l((localizations) =>
            localizations.missingRequiredChatData ??
            'Missing required chat data'));
      }

      messagePro.updateMessageDetails(
        roomId: roomId,
        name: name,
        message: _messageController.text.trim(),
      );

      await messagePro.createChatRoom(
        roomId: roomId,
        message: _messageController.text.trim(),
        name: name,
      );
      messagePro.updateRoom(
        senderId: senderId,
        message: _messageController.text.trim(),
      );

      // Trigger notification for the recipient
      // final notificationService = LocalNotificationService();
      // await notificationService.triggerNewMessageNotification(
      // recipientId:
      // senderId, // senderId is actually the recipient in this context
      // senderId: userId, // userId is the actual sender
      // senderName: name ?? 'User',
      // messageId: '${userId}_${DateTime.now().millisecondsSinceEpoch}',
      //    );

      _messageController.clear();
      _scrollToBottom();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              '${ref.l((localizations) => localizations.error ?? 'Error')}: ${e.toString()}'),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    } finally {
      if (context.mounted) {
        setState(() => _isLoading = false);
      }
    }
  }
}
