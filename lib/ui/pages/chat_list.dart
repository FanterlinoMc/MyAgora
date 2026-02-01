import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../Widgets/adaptive_appbar.dart';
import '../../Widgets/text_styles.dart';
import '../../helpers/change_notifiiers.dart';
import '../../helpers/localization_helper.dart';
import '../../helpers/streams_providers.dart';

import '../../Widgets/state_builders.dart';
import '../../Widgets/empty_states.dart';
import '../../helpers/error_mapper.dart';

class ChatList extends ConsumerWidget {
  final dynamic senderInfo;
  const ChatList({super.key, this.senderInfo});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final chatState = ref.watch(messageList);
    final route = ref.read(cacheState);

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: AsyncValueBuilder<QuerySnapshot>(
        value: chatState,
        isEmpty: (value) => value.docs.isEmpty,
        empty: () => EmptyStates.noConversations(context),
        data: (value) {
          return CustomScrollView(
            slivers: [
              AdaptiveSliverAppBar(
                automaticallyImplyLeading: false,
                title: Text(ref.l(
                    (localizations) => localizations.chatList ?? 'Chat List')),
              ),
              SliverList(
                delegate: SliverChildBuilderDelegate(
                  (BuildContext context, int index) {
                    final doc = value.docs[index];
                    final data = doc.data() as Map<String, dynamic>;
                    final isMe = data['isMe'] ?? false;
                    final photoUrl = data['photoUrl'] ?? '';
                    final name = data['name'] ?? 'Store';
                    final message = data['message'] ?? '';

                    return ListTile(
                      onTap: () async {
                        route.chanageRoomId(data['roomId']);
                        route.chanageName(name);
                        route.chanageSenderId(data['senderId']);
                        route.chanageIsMe(isMe);
                        route.chanageUserId(data['userId']);
                        route.routeSates();
                        if (context.mounted) {
                          context.push('/ChatPage', extra: name);
                        }
                      },
                      leading: CircleAvatar(
                        radius: 20,
                        backgroundImage:
                            photoUrl.isNotEmpty ? NetworkImage(photoUrl) : null,
                        child:
                            photoUrl.isEmpty ? const Icon(Icons.person) : null,
                      ),
                      title: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            style: bodyLarge.copyWith(
                                color: Theme.of(context).colorScheme.onSurface),
                          ),
                          Text(
                            message,
                            style: bodyMedium.copyWith(
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurface
                                    .withOpacity(0.6)),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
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
    );
  }
}
