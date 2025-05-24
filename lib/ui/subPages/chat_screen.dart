import 'package:cache_manager/cache_manager.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:clowdstores/helpers/change_notifiiers.dart';
import 'package:clowdstores/helpers/streams_providers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../Widgets/button.dart';
import '../../Widgets/text-styles.dart';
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
    final messagePro = ref.watch(sendMessageNotifer.notifier);

    return Scaffold(
      appBar: _buildAppBar(),
      body: _buildChatBody(messagePro),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: kIsWeb ? Colors.white : appBarColor,
      leading: const BackButton(
        color: kIsWeb ? appBarColor : Colors.white,
      ),
      title: Text(
        widget.messages,
        style: const TextStyle(
          color: kIsWeb ? appBarColor : Colors.white,
        ),
      ),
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
              return const Center(
                child: Text(
                  "No messages yet. Start the conversation!",
                  style: TextStyle(fontSize: 16, color: Colors.grey),
                ),
              );
            }

            return ListView.builder(
              controller: _scrollController,
              reverse: true,
              itemCount: value.docs.length,
              itemBuilder: (context, index) {
                final doc = value.docs[index];

                // Ensure the document contains the required fields
                // if (!doc.('message') ||
                // !doc.data().containsKey('isMe') ||
                // !doc.data().containsKey('timestamp')) {
                // return const SizedBox.shrink(); // Skip invalid documents
                // }

                return _buildMessageBubble(
                  message: doc["message"] as String,
                  isMe: doc['isMe'] as bool,
                  timestamp: doc['newMassage'] as Timestamp,
                );
              },
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stackTrace) => Center(
            child: CloudButton(
              name: "Refresh",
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
              color: isMe ? appBarColor : Colors.blue[100],
              borderRadius: _getBubbleRadius(isMe),
            ),
            padding: _messagePadding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  message,
                  style: TextStyle(
                    color: isMe ? Colors.white : Colors.black87,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _formatTimestamp(timestamp),
                  style: TextStyle(
                    fontSize: 10,
                    color: isMe ? Colors.white70 : Colors.black54,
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
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            offset: const Offset(0, -2),
            blurRadius: 4,
            color: Colors.black.withOpacity(0.1),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: TextFormField(
              controller: _messageController,
              enabled: !_isLoading,
              decoration: InputDecoration(
                hintText: 'Type a message...',
                filled: true,
                fillColor: Colors.grey[100],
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
                : const Icon(Icons.send_rounded, color: appBarColor),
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
      final name = await ReadCache.getString(key: "name");
      final senderId = await ReadCache.getString(key: "senderId");
      final userId = await ReadCache.getString(key: "userId");
      final roomId = await ReadCache.getString(key: "roomId");

      if (roomId == null || senderId == null || userId == null) {
        throw Exception('Missing required chat data');
      }

      messagePro.updateMessageDetails(
        message: _messageController.text.trim(),
      );

      // await messagePro.updateRoom(
      // roomId: roomId,
      // message: _messageController.text.trim(),
      // userId: senderId,`
      // senderId: userId,
      // );
      messagePro.determineMessageSender(senderId);
      await messagePro.createChatRoom(
        roomId: roomId,
        message: _messageController.text.trim(),
        name: name,
      );
      messagePro.updateRoom(
        senderId: senderId,
        message: _messageController.text.trim(),
      );
      _messageController.clear();
      _scrollToBottom();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }
}
