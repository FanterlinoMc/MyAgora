import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../Widgets/adaptive_appbar.dart';
import '../../Widgets/text_styles.dart';
import '../../helpers/change_notifiiers.dart';
import '../../helpers/localization_helper.dart';
import '../../helpers/streams_providers.dart';

class ChatList extends ConsumerWidget {
  final dynamic senderInfo;
  const ChatList({super.key, this.senderInfo});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: Consumer(builder: (context, ref, child) {
        final chat = ref.watch(messageList);
        final route = ref.read(cacheState);
        return chat.when(
          data: (QuerySnapshot value) {
            return CustomScrollView(
              slivers: [
                AdaptiveSliverAppBar(
                  title: Text(ref.l((localizations) =>
                      localizations.chatList ?? 'Chat List')),
                ),
                SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (BuildContext context, int index) {
                      return ListTile(
                        onTap: () async {
                          route.chanageRoomId(value.docs[index]['roomId']);
                          route.chanageName(value.docs[index]['name']);
                          route.chanageSenderId(value.docs[index]['senderId']);
                          route.chanageIsMe(value.docs[index]['isMe']);
                          route.chanageUserId(value.docs[index]['userId']);
                          route.routeSates();
                          if (context.mounted) {
                            context.push('/ChatPage',
                                extra: value.docs[index]['name']);
                          }
                        },
                        leading: CircleAvatar(
                          maxRadius: 20,
                          minRadius: 15,
                          backgroundImage: NetworkImage(
                            value.docs[index]['isMe']
                                ? value.docs[index]['photoUrl']
                                : value.docs[index]['photoUrl'],
                          ),
                        ),
                        title: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              value.docs[index]['isMe']
                                  ? value.docs[index]['name']
                                  : value.docs[index]['name'],
                              style: bodyLarge.copyWith(
                                  color:
                                      Theme.of(context).colorScheme.onSurface),
                            ),
                            Text(
                              value.docs[index]['message'],
                              style: bodyMedium.copyWith(
                                  color:
                                      Theme.of(context).colorScheme.onSurface),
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
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (value, stack) => Center(
            child: Text(
                ref.l((localizations) =>
                    localizations.errorLoading ?? 'Error loading chats'),
                style: headingMedium),
          ),
        );
      }),
    );
  }
}
