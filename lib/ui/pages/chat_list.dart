import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../Widgets/adaptive_appbar.dart';
import '../../Widgets/empty_states.dart';
import '../../Widgets/state_builders.dart';
import '../../Widgets/text_styles.dart';
import '../../helpers/localization_helper.dart';
import '../../helpers/streams_providers.dart';
import '../../providers/unified_favorites_provider.dart';
import 'chat_screen.dart';

class ChatList extends ConsumerStatefulWidget {
  final dynamic senderInfo;
  const ChatList({super.key, this.senderInfo});

  @override
  ConsumerState<ChatList> createState() => _ChatListState();
}

class _ChatListState extends ConsumerState<ChatList> {
  bool _openedInitialChat = false;

  String get _returnRouteName =>
      ChatPageArgs.fromExtra(widget.senderInfo).returnRouteName.trim();

  @override
  void initState() {
    super.initState();
    _scheduleInitialChatOpen();
  }

  @override
  void didUpdateWidget(ChatList oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.senderInfo != widget.senderInfo) {
      _openedInitialChat = false;
      _scheduleInitialChatOpen();
    }
  }

  void _scheduleInitialChatOpen() {
    if (_openedInitialChat) {
      return;
    }

    final initialArgs = ChatPageArgs.fromExtra(widget.senderInfo);
    if (initialArgs.roomId.trim().isEmpty) {
      return;
    }

    _openedInitialChat = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }

      context.pushNamed(
        'chatPage',
        extra: initialArgs.toMap(),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final chatState = ref.watch(messageList);
    final favoriteStoreIds = ref.watch(favoriteStoreIdsProvider);

    return PopScope(
      canPop: Navigator.of(context).canPop(),
      onPopInvoked: (didPop) {
        if (!didPop && context.mounted) {
          if (_returnRouteName.isNotEmpty) {
            context.goNamed(_returnRouteName);
          } else {
            context.go('/ChatList');
          }
        }
      },
      child: Scaffold(
        backgroundColor: Theme.of(context).colorScheme.surface,
        body: AsyncValueBuilder<List<Map<String, dynamic>>>(
          value: chatState,
          isEmpty: (value) => value.isEmpty,
          empty: () => EmptyStates.noConversations(context),
          data: (list) {
            final sortedList = [...list]..sort((left, right) {
                final leftTimestamp = DateTime.tryParse(
                      left['timestamp']?.toString() ?? '',
                    ) ??
                    DateTime.fromMillisecondsSinceEpoch(0);
                final rightTimestamp = DateTime.tryParse(
                      right['timestamp']?.toString() ?? '',
                    ) ??
                    DateTime.fromMillisecondsSinceEpoch(0);
                return rightTimestamp.compareTo(leftTimestamp);
              });

            final value = toQuerySnapshotAdapter(sortedList);
            return CustomScrollView(
              slivers: [
                AdaptiveSliverAppBar(
                  title: Text(ref.l((localizations) =>
                      localizations.chatList ?? 'Chat List')),
                ),
                SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (BuildContext context, int index) {
                      final doc = value.docs[index];
                      final data = doc.data();
                      final photoUrl = data['photoUrl'] ?? '';
                      final name = data['name'] ?? 'Store';
                      final message = data['message'] ?? '';
                      final storeId = data['storeId']?.toString() ?? '';
                      final isFavorited = favoriteStoreIds.contains(storeId);
                      final unreadCount = data['unreadCount'] as int? ?? 0;
                      final timestamp = _formatTimestamp(data['timestamp']);

                      return ListTile(
                        onTap: () async {
                          if (context.mounted) {
                            context.pushNamed(
                              'chatPage',
                              extra: ChatPageArgs(
                                title: name,
                                roomId: data['roomId']?.toString() ?? '',
                                storeId: storeId,
                                photoUrl: photoUrl,
                                userId: data['userId']?.toString() ?? '',
                                showFavoriteAction:
                                    data['isCustomerView'] == true,
                              ).toMap(),
                            );
                          }
                        },
                        leading: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            CircleAvatar(
                              radius: 20,
                              backgroundImage: photoUrl.isNotEmpty
                                  ? NetworkImage(photoUrl)
                                  : null,
                              child: photoUrl.isEmpty
                                  ? const Icon(Icons.person)
                                  : null,
                            ),
                            if (isFavorited)
                              Positioned(
                                right: -3,
                                top: -2,
                                child: Container(
                                  padding: const EdgeInsets.all(2),
                                  decoration: BoxDecoration(
                                    color:
                                        Theme.of(context).colorScheme.surface,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    Icons.favorite_rounded,
                                    size: 14,
                                    color: Theme.of(context).colorScheme.error,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        title: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    name,
                                    style: bodyLarge.copyWith(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurface,
                                      fontWeight: unreadCount > 0 || isFavorited
                                          ? FontWeight.w700
                                          : FontWeight.w500,
                                    ),
                                  ),
                                ),
                                if (timestamp.isNotEmpty)
                                  Text(
                                    timestamp,
                                    style: bodySmall.copyWith(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurface
                                          .withOpacity(0.55),
                                    ),
                                  ),
                                if (isFavorited)
                                  Text(
                                    'Favorite',
                                    style: bodySmall.copyWith(
                                      color:
                                          Theme.of(context).colorScheme.error,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                              ],
                            ),
                            Text(
                              message,
                              style: bodyMedium.copyWith(
                                color: unreadCount > 0
                                    ? Theme.of(context).colorScheme.onSurface
                                    : Theme.of(context)
                                        .colorScheme
                                        .onSurface
                                        .withOpacity(0.6),
                                fontWeight: unreadCount > 0
                                    ? FontWeight.w600
                                    : FontWeight.w400,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                        trailing: unreadCount > 0
                            ? CircleAvatar(
                                radius: 12,
                                backgroundColor:
                                    Theme.of(context).colorScheme.primary,
                                child: Text(
                                  unreadCount > 9 ? '9+' : '$unreadCount',
                                  style: bodySmall.copyWith(
                                    color:
                                        Theme.of(context).colorScheme.onPrimary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              )
                            : null,
                      );
                    },
                    childCount: value.docs.length,
                  ),
                ),
              ],
            );
          },
          error: (error, stack) => ActionableErrorWidget(
            error: error,
            onRetry: () => ref.refresh(messageList),
          ),
        ),
      ),
    );
  }

  String _formatTimestamp(dynamic rawTimestamp) {
    if (rawTimestamp is String) {
      final parsed = DateTime.tryParse(rawTimestamp);
      if (parsed != null) {
        final local = parsed.toLocal();
        return '${local.hour}:${local.minute.toString().padLeft(2, '0')}';
      }
    }

    return '';
  }
}
