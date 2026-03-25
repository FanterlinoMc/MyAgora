import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../Widgets/adaptive_appbar.dart';
import '../../Widgets/state_builders.dart';
import '../../Widgets/text_styles.dart';
import '../../helpers/error_mapper.dart';
import '../../helpers/localization_helper.dart';
import '../../helpers/streams_providers.dart';
import '../../providers/auth_provider.dart';
import '../../providers/messages_pro.dart';
import '../../providers/repository_providers.dart';
import '../../providers/unified_favorites_provider.dart';
import '../Notification/favorite_heart_button.dart';

class ChatPageArgs {
  final String title;
  final String roomId;
  final String storeId;
  final String photoUrl;
  final String userId;
  final bool showFavoriteAction;
  final String returnRouteName;

  const ChatPageArgs({
    required this.title,
    required this.roomId,
    required this.storeId,
    required this.photoUrl,
    required this.userId,
    required this.showFavoriteAction,
    this.returnRouteName = '',
  });

  factory ChatPageArgs.fromExtra(Object? extra) {
    if (extra is ChatPageArgs) {
      return extra;
    }

    if (extra is Map) {
      return ChatPageArgs(
        title: extra['name']?.toString() ?? 'Chat',
        roomId: extra['roomId']?.toString() ?? '',
        storeId: extra['storeId']?.toString() ?? '',
        photoUrl: extra['photoUrl']?.toString() ?? '',
        userId: extra['userId']?.toString() ?? '',
        showFavoriteAction: extra['showFavoriteAction'] == true,
        returnRouteName: extra['returnRouteName']?.toString() ?? '',
      );
    }

    return ChatPageArgs(
      title: extra?.toString() ?? 'Chat',
      roomId: '',
      storeId: '',
      photoUrl: '',
      userId: '',
      showFavoriteAction: false,
      returnRouteName: '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': title,
      'roomId': roomId,
      'storeId': storeId,
      'photoUrl': photoUrl,
      'userId': userId,
      'showFavoriteAction': showFavoriteAction,
      'returnRouteName': returnRouteName,
    };
  }
}

class ChatPage extends ConsumerStatefulWidget {
  final ChatPageArgs args;

  const ChatPage({
    super.key,
    required this.args,
  });

  factory ChatPage.fromRouteExtra({
    Key? key,
    required Object? extra,
  }) {
    return ChatPage(
      key: key,
      args: ChatPageArgs.fromExtra(extra),
    );
  }

  @override
  ConsumerState<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends ConsumerState<ChatPage> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  static const _messagePadding = EdgeInsets.all(8.0);
  bool _isLoading = false;
  String _lastReadConversationId = '';
  String _lastRenderedMessageIdentity = '';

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

  void _scheduleScrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      _scrollToBottom();
    });
  }

  void _markConversationRead(String roomId) {
    final userId = ref.read(currentUserIdProvider);
    if (roomId.isEmpty || userId == null || _lastReadConversationId == roomId) {
      return;
    }

    _lastReadConversationId = roomId;
    Future.microtask(() async {
      try {
        await ref.read(messageRepositoryProvider).markConversationAsRead(
              conversationId: roomId,
              userId: userId,
            );
      } catch (_) {}
    });
  }

  @override
  Widget build(BuildContext context) {
    final isSmallScreen = MediaQuery.of(context).size.width < 600;
    final roomId = widget.args.roomId.trim();
    final messagePro = ref.watch(messagesProvider);

    if (roomId.isNotEmpty) {
      _markConversationRead(roomId);
    }

    return Scaffold(
      body: PopScope(
        canPop: Navigator.of(context).canPop(),
        onPopInvoked: (didPop) {
          if (!didPop && mounted) {
            _handleBackNavigation();
          }
        },
        child: Scaffold(
          backgroundColor: Theme.of(context).colorScheme.surface,
          appBar: _buildAppBar(),
          body: Center(
            child: SizedBox(
              width: isSmallScreen ? double.infinity : 640,
              child: roomId.isEmpty
                  ? _buildUnavailableState()
                  : _buildChatBody(messagePro, roomId),
            ),
          ),
        ),
      ),
    );
  }

  void _handleBackNavigation() {
    if (Navigator.of(context).canPop()) {
      context.pop();
      return;
    }

    if (widget.args.returnRouteName.trim().isNotEmpty) {
      context.goNamed(widget.args.returnRouteName);
      return;
    }

    context.goNamed('ChatList');
  }

  PreferredSizeWidget _buildAppBar() {
    final storeId = widget.args.storeId;
    final canFavorite = widget.args.showFavoriteAction && storeId.isNotEmpty;
    final isFavorited =
        canFavorite && ref.watch(isStoreFavoritedProvider(storeId));
    final isPending =
        canFavorite && ref.watch(isStoreFavoritePendingProvider(storeId));

    return AdaptiveAppBar(
      automaticallyImplyLeading: false,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back),
        onPressed: _handleBackNavigation,
      ),
      title: Text(widget.args.title),
      actions: [
        if (canFavorite)
          FavoriteHeartButton(
            isFavorited: isFavorited,
            isBusy: isPending,
            tooltip: 'Favorite this store',
            onPressed: () async {
              final result =
                  await ref.read(unifiedFavoritesProvider.notifier).toggleStore(
                        storeId: storeId,
                        storeName: widget.args.title,
                      );
              if (mounted) {
                showFavoriteFeedback(
                  context,
                  message: result.message,
                  isError: !result.success,
                );
              }
            },
          ),
      ],
    );
  }

  Widget _buildUnavailableState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          'This chat is no longer available. Please reopen it from your messages list.',
          textAlign: TextAlign.center,
          style: bodyLarge.copyWith(
            color: Theme.of(context).colorScheme.onSurface.withOpacity(0.7),
          ),
        ),
      ),
    );
  }

  Widget _buildChatBody(MessagesPro messagePro, String roomId) {
    return Stack(
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 78),
          child: _buildMessagesList(roomId),
        ),
        Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            _buildMessageInput(messagePro, roomId),
          ],
        ),
      ],
    );
  }

  Widget _buildMessagesList(String roomId) {
    final chatState = ref.watch(chatMessagesStreamProvider(roomId));
    final currentUserId = ref.watch(currentUserIdProvider);

    return AsyncValueBuilder<List<Map<String, dynamic>>>(
      value: chatState,
      loading: () => const Center(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: CircularProgressIndicator(),
        ),
      ),
      data: (list) {
        if (list.isEmpty) {
          return Center(
            child: Text(
              ref.l(
                (localizations) => localizations.noMessages ?? 'No messages',
              ),
              style: bodyLarge.copyWith(
                color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
              ),
            ),
          );
        }

        final sortedMessages = [...list]..sort((left, right) {
            final leftTime = _parseTimestamp(left['created_at']);
            final rightTime = _parseTimestamp(right['created_at']);
            final timestampComparison = rightTime.compareTo(leftTime);
            if (timestampComparison != 0) {
              return timestampComparison;
            }

            final leftId = left['id']?.toString() ?? '';
            final rightId = right['id']?.toString() ?? '';
            return rightId.compareTo(leftId);
          });
        final latestIdentity = sortedMessages.isEmpty
            ? ''
            : '${sortedMessages.first['id'] ?? ''}:${sortedMessages.first['updated_at'] ?? sortedMessages.first['created_at'] ?? ''}';
        if (latestIdentity.isNotEmpty &&
            latestIdentity != _lastRenderedMessageIdentity) {
          _lastRenderedMessageIdentity = latestIdentity;
          _scheduleScrollToBottom();
        }

        return ListView.builder(
          controller: _scrollController,
          reverse: true,
          itemCount: sortedMessages.length,
          itemBuilder: (context, index) {
            final message = sortedMessages[index];
            final isMe =
                message['sender_id']?.toString() == (currentUserId ?? '');
            return _buildMessageBubble(
              message: message['content']?.toString() ?? '',
              isMe: isMe,
              timestamp: message['created_at'],
            );
          },
        );
      },
      error: (error, stack) => ErrorRetryWidget(
        message: ErrorMapper.mapFirebaseException(error),
        onRetry: () => ref.refresh(chatMessagesStreamProvider(roomId)),
      ),
    );
  }

  Widget _buildMessageBubble({
    required String message,
    required bool isMe,
    required dynamic timestamp,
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
                            .withOpacity(0.7)
                        : Theme.of(context)
                            .colorScheme
                            .onPrimaryContainer
                            .withOpacity(0.7),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _formatTimestamp(dynamic timestamp) {
    if (timestamp == null) return '';

    if (timestamp is String) {
      final parsed = DateTime.tryParse(timestamp);
      if (parsed != null) {
        final local = parsed.toLocal();
        return '${local.hour}:${local.minute.toString().padLeft(2, '0')}';
      }
    }

    if (timestamp is DateTime) {
      final local = timestamp.toLocal();
      return '${local.hour}:${local.minute.toString().padLeft(2, '0')}';
    }

    return '';
  }

  DateTime _parseTimestamp(dynamic timestamp) {
    if (timestamp is DateTime) {
      return timestamp.toUtc();
    }

    if (timestamp is String) {
      return DateTime.tryParse(timestamp)?.toUtc() ??
          DateTime.fromMillisecondsSinceEpoch(0);
    }

    return DateTime.fromMillisecondsSinceEpoch(0);
  }

  BorderRadius _getBubbleRadius(bool isMe) {
    return BorderRadius.only(
      topLeft: const Radius.circular(16),
      topRight: const Radius.circular(16),
      bottomLeft: isMe ? const Radius.circular(16) : const Radius.circular(4),
      bottomRight: isMe ? const Radius.circular(4) : const Radius.circular(16),
    );
  }

  Widget _buildMessageInput(MessagesPro messagePro, String roomId) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 8.0),
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        boxShadow: [
          BoxShadow(
            offset: const Offset(0, -2),
            blurRadius: 4,
            color: Theme.of(context).shadowColor.withOpacity(0.1),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: TextFormField(
              controller: _messageController,
              enabled: !_isLoading,
              textDirection: TextDirection.ltr,
              decoration: InputDecoration(
                hintText: ref.l(
                  (localizations) =>
                      localizations.typeMessage ?? 'Type message',
                ),
                hintTextDirection: TextDirection.ltr,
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
                : Icon(
                    Icons.send_rounded,
                    color: Theme.of(context).colorScheme.primary,
                  ),
            onPressed: _isLoading
                ? null
                : () => _handleSendMessage(
                      messagePro: messagePro,
                      roomId: roomId,
                    ),
          ),
        ],
      ),
    );
  }

  Future<void> _handleSendMessage({
    required MessagesPro messagePro,
    required String roomId,
  }) async {
    final content = _messageController.text.trim();
    if (content.isEmpty || roomId.isEmpty) return;

    setState(() => _isLoading = true);

    try {
      final idempotencyKey =
          '$roomId:${content.hashCode}:${DateTime.now().microsecondsSinceEpoch}';
      final result = await messagePro.sendMessage(
        chatRoomId: roomId,
        text: content,
        idempotencyKey: idempotencyKey,
      );

      if (!result.success) {
        throw Exception(
          result.error?.message ?? 'The message could not be sent.',
        );
      }

      _messageController.clear();
      _scrollToBottom();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${ref.l((localizations) => localizations.error ?? 'Error')}: ${e.toString().replaceAll('Exception: ', '')}',
          ),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }
}
