// DIRECTION CONTRACT — The conversation (`/chatPage`)
//
// NO SPEC SCREEN COVERS THIS — the specification is 26 screens and none of
// them is a chat. The conversation therefore EXTENDS the system rather than
// following a drawing; `chat_sections.dart` carries the shared reasoning, the
// RTL rule and the honesty notes, and this file is the page.
//
// THESIS: the thread is the page. Everything else — who you are talking to,
//   the way back, the one action worth keeping (favourite this store) — is a
//   single header line, because a conversation that has to compete with
//   furniture is a conversation nobody reads.
//
// WHY THE DESKTOP SPLIT IS SHAPED THIS WAY
//   This route is opened *directly*: by a new-message notification, by an
//   order card's "Message the store", by a store profile's chat pill. It can
//   be the first thing a session renders, with nothing beneath it in the
//   stack. So above 900 it draws the conversation rail itself rather than
//   depending on `/ChatList` to have drawn one — a deep link lands in a whole
//   messaging surface instead of one column of bubbles in 1100px of empty
//   page. Switching conversations from the rail uses `pushReplacementNamed`
//   rather than `pushNamed`: the rail is already the way back to the index, so
//   stacking a route per conversation read would only lengthen the road out.
//
// BEHAVIOUR PRESERVED VERBATIM — everything below is the shipped logic, moved
// but not changed: the realtime `chatMessagesStreamProvider` subscription; the
// read marking through `markConversationAsRead` (since 2026-09-14 it runs
// whenever the thread holds an unread message from the other party, not once
// per room, and refreshes `messageList` after; see `_markReadIfNeeded`); the
// newest-first sort
// with its id tie-break; the `_lastRenderedMessageIdentity` comparison that
// scrolls to the bottom only when the newest message actually changes; the
// reversed list; and the send path with its `roomId:hash:microseconds`
// idempotency key, its failure leaving the text in the field.
//
// TWO DELIBERATE CHANGES, BOTH BILINGUAL BUGS
//   · The composer pinned `TextDirection.ltr` on the field and its hint. That
//     is a shipped bug, not a behaviour to preserve: it laid out Arabic input
//     left-to-right, so an Arabic sentence typed into it read backwards as it
//     was written. The field now follows the reader.
//   · A failed send printed `l10n.error` — a key with no English entry, so the
//     prefix was blank in English — followed by the repository's own English
//     sentence. It is one localised sentence now.
//
// WIDTHS THIS WAS BUILT AGAINST
//   ≥900: rail 340 + 1px rule + pane. The thread is centred in the pane at
//        min(pane − 64, 720) — messages are user-written text and take 4g's
//        prose measure. 900 → 495; 1024 → 619; 1272 and 1440 → 720. A bubble
//        is 72% of that: 356 / 445 / 518.
//   ≤899: the 424 frame less its 18 insets is 388, and a bubble 279; at 320 it
//        is 284 and 204. A bubble is a `ConstrainedBox` around a `Column` of
//        `Text`, so it wraps rather than overflowing at any text scale, and the
//        28% it leaves on the other side is what makes the sender legible at a
//        glance.
//   The composer at 320: 284 less a 46 send button and a 10 gap leaves 228 for
//        the field, which is a field and not a label — it cannot overflow.
//
// REDESIGN PASS, 2026-11-22 (`docs/design/redesign/screens/chat.html`)
//   Same elements, same order. Below 900 the conversation is one white card
//   (`.ma-chat`: `surfaceContainerLow`, 1px `outlineVariant`, r16) inset 18 on
//   the paper page: the header with a rule under it, the thread, the composer
//   with a rule over it. Its inside is 14 narrower a side, so at the 424 frame
//   the thread is 358 and a bubble 258; at 320, 254 and 183. Above 900 the
//   pane sits in `MessagingSplit`'s card (chat_list.dart), the header and the
//   composer drawn flat with the same two rules. The own bubble and the send
//   button are `primary` with `onPrimary`; the field is the quiet fill with an
//   `outline` focus edge in `primary`.

import 'dart:async' show unawaited;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../Widgets/design_tokens.dart';
import '../../helpers/localization_helper.dart';
import '../../helpers/streams_providers.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/auth_provider.dart';
import '../../providers/messages_pro.dart';
import '../../providers/notification_provider.dart'
    show notificationCenterProvider;
import '../../providers/repository_providers.dart';
import '../../providers/unified_favorites_provider.dart';
import '../Notification/favorite_heart_button.dart';
import 'chat_list.dart';
import 'chat_sections.dart';

/// `ChatPageArgs` lives in `chat_sections.dart` now, so the rail can build one
/// without importing this page. It is re-exported here because seven call
/// sites already import it through this file and the arguments map they build
/// must not change spelling.
export 'chat_sections.dart' show ChatPageArgs;

/// How much of the thread's width one bubble may take.
///
/// The 28% it leaves on the opposite side is not decoration: it is what makes
/// the sender readable without reading the text, which is the whole reason
/// bubbles are aligned at all.
const double _bubbleWidthFraction = 0.72;

/// Between two bubbles from the same side.
const double _bubbleGap = 6;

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
  bool _isLoading = false;
  String _lastRenderedMessageIdentity = '';

  /// The room this page has put in [OpenConversationRegistry], or '' while it
  /// is not the route on top.
  String _registeredRoomId = '';

  /// Read marking. See [_markReadIfNeeded].
  bool _markInFlight = false;
  final Set<String> _attemptedUnreadIds = <String>{};
  Set<String> _latestUnreadIds = const <String>{};

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // `ModalRoute.of` makes this re-run when another route covers this one or
    // is popped off it, so banners are held back only while the thread is
    // actually the page on screen.
    final bool isCurrent = ModalRoute.of(context)?.isCurrent ?? true;
    final String wanted = isCurrent ? widget.args.roomId.trim() : '';
    if (wanted == _registeredRoomId) {
      return;
    }
    if (_registeredRoomId.isNotEmpty) {
      OpenConversationRegistry.close(_registeredRoomId);
    }
    if (wanted.isNotEmpty) {
      OpenConversationRegistry.open(wanted);
      // Opening the chat reads its notifications too, whether the reader came
      // from the notification or not. A no-op (no request) when none is
      // unread, which is the case when the coordinator already marked the one
      // that was tapped. After this frame: a provider cannot change mid-build.
      final notifications = ref.read(notificationCenterProvider.notifier);
      Future.microtask(() => notifications.markConversationRead(wanted));
    }
    _registeredRoomId = wanted;
  }

  @override
  void dispose() {
    if (_registeredRoomId.isNotEmpty) {
      OpenConversationRegistry.close(_registeredRoomId);
      _registeredRoomId = '';
    }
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

  /// Marks the room read whenever the thread holds a message from the other
  /// party that is still unread: on opening it, and again when one arrives
  /// while it is open. Before this, the room was marked once per visit, so
  /// everything that arrived while reading stayed unread.
  ///
  /// Called with each emission of the thread. It cannot storm:
  /// - it runs only when [unreadIds] (the other party's unread messages)
  ///   holds an id no earlier mark has already tried. The emissions a mark's
  ///   own updates cause, early or late, carry only tried ids, so they start
  ///   nothing;
  /// - one mark runs at a time. A message that arrives while one runs is an
  ///   untried id, and gets one follow-up mark when it finishes;
  /// - a failed mark is not retried in a loop: its ids count as tried, and
  ///   the next new message marks them too (`markConversationAsRead` marks
  ///   every unread message, not only the new one).
  ///
  /// After a successful mark, `messageList` is invalidated: it re-emits only
  /// on `conversations` changes, so the list's and the tabs' unread counts
  /// stayed stale (`streams_providers.dart` documents the mechanism).
  void _markReadIfNeeded(String roomId, Set<String> unreadIds) {
    _latestUnreadIds = unreadIds;
    if (roomId.isEmpty || _markInFlight || !_hasUntriedUnread()) {
      return;
    }
    final String? userId = ref.read(currentUserIdProvider);
    if (userId == null) {
      return;
    }

    _markInFlight = true;
    _attemptedUnreadIds.addAll(unreadIds);
    // The container outlives this page, so the list is still refreshed when
    // the reader leaves before the writes finish.
    final ProviderContainer container =
        ProviderScope.containerOf(context, listen: false);

    Future.microtask(() async {
      try {
        await container.read(messageRepositoryProvider).markConversationAsRead(
              conversationId: roomId,
              userId: userId,
            );
        container.invalidate(messageList);
        // And the chat's notifications, for rows that arrived after the open.
        // A no-op when none is unread.
        unawaited(container
            .read(notificationCenterProvider.notifier)
            .markConversationRead(roomId));
      } catch (_) {
        // Left unread; the next message from the other party tries again.
      } finally {
        _markInFlight = false;
      }

      if (mounted && _hasUntriedUnread()) {
        _markReadIfNeeded(roomId, _latestUnreadIds);
      }
    });
  }

  bool _hasUntriedUnread() =>
      _latestUnreadIds.any((id) => !_attemptedUnreadIds.contains(id));

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final String roomId = widget.args.roomId.trim();
    final MessagesPro messagePro = ref.watch(messagesProvider);

    return PopScope(
      canPop: Navigator.of(context).canPop(),
      onPopInvoked: (didPop) {
        if (!didPop && mounted) {
          _handleBackNavigation();
        }
      },
      child: LayoutBuilder(
        builder: (context, constraints) {
          final bool isWide = constraints.maxWidth >= AgoraTokens.webBreakpoint;

          if (isWide) {
            return Scaffold(
              backgroundColor: theme.colorScheme.surface,
              body: SafeArea(
                child: MessagingSplit(
                  rail: ConversationRail(
                    selectedRoomId: roomId,
                    onOpen: _switchConversation,
                    onBack: _handleBackNavigation,
                  ),
                  pane: _ConversationPane(
                    args: widget.args,
                    roomId: roomId,
                    messagePro: messagePro,
                    isWide: true,
                    showBack: false,
                    state: this,
                  ),
                ),
              ),
            );
          }

          return Scaffold(
            backgroundColor: theme.colorScheme.surface,
            body: SafeArea(
              bottom: false,
              child: Center(
                // min(424, viewport) — the frame the spec was drawn at.
                child: SizedBox(
                  width: AgoraTokens.mobileFrame.width,
                  child: _ConversationPane(
                    args: widget.args,
                    roomId: roomId,
                    messagePro: messagePro,
                    isWide: false,
                    showBack: true,
                    state: this,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  /// Reading another conversation from the rail, on the desktop split.
  ///
  /// `pushReplacement` rather than `push`: the rail is the way back to the
  /// index, so a route per conversation read would stack up behind the reader
  /// for no benefit. The arguments map is unchanged.
  void _switchConversation(ChatPageArgs args) {
    if (!mounted || args.roomId.trim() == widget.args.roomId.trim()) {
      return;
    }
    context.pushReplacementNamed('chatPage', extra: args.toMap());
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

  Future<void> _handleSendMessage({
    required MessagesPro messagePro,
    required String roomId,
  }) async {
    final content = _messageController.text.trim();
    if (content.isEmpty || roomId.isEmpty) return;

    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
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

      // Only on success — a failed send leaves the text where the sender can
      // try it again, which is the shipped behaviour.
      _messageController.clear();
      _scrollToBottom();
    } catch (_) {
      if (!mounted) return;
      // The repository's own message is English whatever the reader's
      // language, so it is not printed; this sentence says the same thing in
      // both.
      messenger.showSnackBar(
        SnackBar(
          content: Text(l10n.chatMessageNotSent),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }
}

/// The header, the thread and the composer — one pane, at two widths.
class _ConversationPane extends ConsumerWidget {
  final ChatPageArgs args;
  final String roomId;
  final MessagesPro messagePro;
  final bool isWide;
  final bool showBack;
  final _ChatPageState state;

  const _ConversationPane({
    required this.args,
    required this.roomId,
    required this.messagePro,
    required this.isWide,
    required this.showBack,
    required this.state,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;

    final ThemeData theme = Theme.of(context);
    final Widget rule = Divider(
      height: AgoraTokens.hairlineWidth,
      thickness: AgoraTokens.hairlineWidth,
      color: AgoraTokens.hairlineOn(context),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final double inset =
            isWide ? AgoraTokens.webContentInset : AgoraTokens.mobilePageInset;
        final double raw = constraints.maxWidth - inset * 2;
        // Written out rather than `clamp`, which returns `num`.
        final double available = raw <= 0 ? constraints.maxWidth : raw;
        final double content =
            isWide && available > AgoraTokens.webReadingColumnMax
                ? AgoraTokens.webReadingColumnMax
                : available;
        // On the phone the column is a card, and its rows sit 14 inside it.
        final double innerPad = isWide ? 0 : AgoraTokens.s14;
        final double innerWidth = content - innerPad * 2 - 2;
        final double threadWidth = innerWidth <= 0 ? content : innerWidth;
        final double bottomSafe = MediaQuery.paddingOf(context).bottom;

        final Widget column = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Padding(
              padding: EdgeInsetsDirectional.symmetric(horizontal: innerPad),
              child: _ConversationHeader(
                args: args,
                showBack: showBack,
                onBack: state._handleBackNavigation,
              ),
            ),
            rule,
            Expanded(
              child: Padding(
                padding: EdgeInsetsDirectional.symmetric(horizontal: innerPad),
                child: roomId.isEmpty
                    ? MessagingNotice(
                        icon: Icons.chat_bubble_outline_rounded,
                        title: l10n.chatRoomUnavailable,
                      )
                    : _MessageThread(
                        roomId: roomId,
                        state: state,
                        bubbleMaxWidth: threadWidth * _bubbleWidthFraction,
                      ),
              ),
            ),
            if (roomId.isNotEmpty) ...<Widget>[
              rule,
              Padding(
                padding: EdgeInsetsDirectional.symmetric(horizontal: innerPad),
                child: _Composer(
                  roomId: roomId,
                  messagePro: messagePro,
                  state: state,
                  // The phone card keeps the safe area outside itself.
                  bottomInset: isWide ? bottomSafe : 0,
                ),
              ),
            ],
          ],
        );

        if (isWide) {
          return Center(child: SizedBox(width: content, child: column));
        }

        final BorderRadius radius = BorderRadius.circular(AgoraTokens.r16);
        return Center(
          child: SizedBox(
            width: content,
            child: Padding(
              padding: EdgeInsetsDirectional.only(
                top: AgoraTokens.s10,
                bottom: AgoraTokens.s10 + bottomSafe,
              ),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerLow,
                  borderRadius: radius,
                  border: Border.all(
                    color: AgoraTokens.hairlineOn(context),
                    width: AgoraTokens.hairlineWidth,
                  ),
                ),
                child: ClipRRect(borderRadius: radius, child: column),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Who this is with, the way back, and the one action worth the space.
class _ConversationHeader extends ConsumerWidget {
  final ChatPageArgs args;
  final bool showBack;
  final VoidCallback onBack;

  const _ConversationHeader({
    required this.args,
    required this.showBack,
    required this.onBack,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData theme = Theme.of(context);
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final String storeId = args.storeId;
    final bool canFavorite = args.showFavoriteAction && storeId.isNotEmpty;
    final bool isFavorited =
        canFavorite && ref.watch(isStoreFavoritedProvider(storeId));
    final bool isPending =
        canFavorite && ref.watch(isStoreFavoritePendingProvider(storeId));
    // The title arrives resolved from the list, the order card or the store
    // profile. An English placeholder that reached it through an older route
    // is still mapped here rather than printed.
    final String title = conversationNameLabel(l10n, args.title);

    return Padding(
      padding: const EdgeInsetsDirectional.symmetric(
        vertical: AgoraTokens.s10,
      ),
      child: Row(
        children: <Widget>[
          if (showBack) ...<Widget>[
            MessagingIconButton(
              icon: messagingBackIcon(context),
              tooltip: l10n.back,
              onTap: onBack,
            ),
            const SizedBox(width: AgoraTokens.s14),
          ],
          ConversationAvatar(
            photoUrl: args.photoUrl,
            name: title,
            size: AgoraTokens.avatar38,
          ),
          const SizedBox(width: AgoraTokens.s10),
          // The only flexible child, against two fixed boxes: the name absorbs
          // every width from 320 up and the row cannot overflow.
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: ref
                  .localizedStyle(AgoraTokens.title17)
                  .copyWith(color: theme.colorScheme.onSurface),
            ),
          ),
          if (canFavorite)
            FavoriteHeartButton(
              isFavorited: isFavorited,
              isBusy: isPending,
              tooltip: l10n.chatFavoriteStoreTooltip,
              onPressed: () async {
                final result = await ref
                    .read(unifiedFavoritesProvider.notifier)
                    .toggleStore(
                      storeId: storeId,
                      // The store's name as this reader sees it, for a
                      // snackbar. `toggleStore` does not persist it — the
                      // favourites row carries ids only.
                      storeName: title,
                    );
                if (context.mounted) {
                  showFavoriteFeedback(
                    context,
                    message: result.message,
                    isError: !result.success,
                  );
                }
              },
            ),
        ],
      ),
    );
  }
}

/// The messages, newest at the bottom.
class _MessageThread extends ConsumerWidget {
  final String roomId;
  final _ChatPageState state;
  final double bubbleMaxWidth;

  const _MessageThread({
    required this.roomId,
    required this.state,
    required this.bubbleMaxWidth,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final AsyncValue<List<Map<String, dynamic>>> chatState =
        ref.watch(chatMessagesStreamProvider(roomId));
    final String? currentUserId = ref.watch(currentUserIdProvider);

    return chatState.when(
      loading: () => const Center(
        child: SizedBox(
          width: AgoraTokens.icon24,
          height: AgoraTokens.icon24,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      ),
      error: (error, stack) => MessagingNotice(
        icon: Icons.wifi_off_rounded,
        title: l10n.chatThreadLoadFailed,
        actionLabel: l10n.tryAgain,
        onAction: () => ref.invalidate(chatMessagesStreamProvider(roomId)),
      ),
      data: (list) {
        if (list.isEmpty) {
          return MessagingNotice(
            icon: Icons.chat_bubble_outline_rounded,
            title: l10n.noMessages,
          );
        }

        // Newest first, with the id as a tie-break for two rows written in the
        // same microsecond — the shipped comparison, unchanged.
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
            latestIdentity != state._lastRenderedMessageIdentity) {
          state._lastRenderedMessageIdentity = latestIdentity;
          state._scheduleScrollToBottom();
        }

        // Only while this thread is the route on screen: a page covered by
        // another route is not being read. `ModalRoute.of` rebuilds this when
        // the reader comes back, which marks what arrived meanwhile.
        final bool isOnScreen = ModalRoute.of(context)?.isCurrent ?? true;
        if (isOnScreen && currentUserId != null) {
          final Set<String> unreadFromOther = <String>{
            for (final message in sortedMessages)
              if (message['sender_id']?.toString() != currentUserId &&
                  message['is_read'] != true &&
                  (message['id']?.toString() ?? '').isNotEmpty)
                message['id'].toString(),
          };
          state._markReadIfNeeded(roomId, unreadFromOther);
        }

        return ListView.builder(
          controller: state._scrollController,
          reverse: true,
          padding: const EdgeInsetsDirectional.only(
            top: AgoraTokens.s14,
            bottom: AgoraTokens.s14,
          ),
          itemCount: sortedMessages.length,
          itemBuilder: (context, index) {
            final message = sortedMessages[index];
            final bool isMine =
                message['sender_id']?.toString() == (currentUserId ?? '');
            return Padding(
              padding: const EdgeInsetsDirectional.only(bottom: _bubbleGap),
              child: ChatBubble(
                message: message['content']?.toString() ?? '',
                attachmentUrl: _attachmentUrl(message['media_url']),
                isMine: isMine,
                timestamp: message['created_at'],
                maxWidth: bubbleMaxWidth,
              ),
            );
          },
        );
      },
    );
  }

  /// An attachment, only when the column already holds one that can be
  /// fetched. No storage bucket is guessed for a value that is not a URL.
  static String _attachmentUrl(dynamic raw) {
    final String value = raw?.toString().trim() ?? '';
    return value.startsWith('http://') || value.startsWith('https://')
        ? value
        : '';
  }

  static DateTime _parseTimestamp(dynamic timestamp) {
    if (timestamp is DateTime) {
      return timestamp.toUtc();
    }

    if (timestamp is String) {
      return DateTime.tryParse(timestamp)?.toUtc() ??
          DateTime.fromMillisecondsSinceEpoch(0);
    }

    return DateTime.fromMillisecondsSinceEpoch(0);
  }
}

/// The field and the one button beside it.
///
/// The field is the only flexible child against a fixed 46 square, so the row
/// holds at 320. It no longer pins `TextDirection.ltr`: an Arabic sentence
/// typed into a left-to-right field is laid out backwards as it is written,
/// which was a bilingual bug rather than a behaviour worth preserving.
class _Composer extends ConsumerWidget {
  final String roomId;
  final MessagesPro messagePro;
  final _ChatPageState state;

  /// The system inset under the composer: the window's on the desktop pane,
  /// none on the phone, where the card around it keeps the inset outside.
  final double bottomInset;

  const _Composer({
    required this.roomId,
    required this.messagePro,
    required this.state,
    required this.bottomInset,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData theme = Theme.of(context);
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final bool isBusy = state._isLoading;

    void send() => state._handleSendMessage(
          messagePro: messagePro,
          roomId: roomId,
        );

    return Padding(
      padding: EdgeInsetsDirectional.only(
        top: AgoraTokens.s10,
        bottom: AgoraTokens.s10 + bottomInset,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: <Widget>[
          Expanded(
            child: TextField(
              controller: state._messageController,
              enabled: !isBusy,
              minLines: 1,
              maxLines: 4,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => send(),
              style: ref
                  .localizedStyle(AgoraTokens.body135)
                  .copyWith(color: theme.colorScheme.onSurface),
              decoration: InputDecoration(
                hintText: l10n.typeMessage,
                hintStyle: ref
                    .localizedStyle(AgoraTokens.body135)
                    .copyWith(color: theme.colorScheme.onSurfaceVariant),
                filled: true,
                // The prototype's composer: the quiet fill, a control edge,
                // and the plum edge while typing.
                fillColor: AgoraTokens.controlSurfaceOn(context),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AgoraTokens.r14),
                  borderSide: BorderSide(
                    color: theme.colorScheme.outline,
                    width: AgoraTokens.hairlineWidth,
                  ),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AgoraTokens.r14),
                  borderSide: BorderSide(
                    color: theme.colorScheme.outline,
                    width: AgoraTokens.hairlineWidth,
                  ),
                ),
                disabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AgoraTokens.r14),
                  borderSide: BorderSide(
                    color: AgoraTokens.hairlineOn(context),
                    width: AgoraTokens.hairlineWidth,
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AgoraTokens.r14),
                  borderSide: BorderSide(
                    color: theme.colorScheme.primary,
                    width: AgoraTokens.focusRingWidth,
                  ),
                ),
                contentPadding: const EdgeInsetsDirectional.symmetric(
                  horizontal: AgoraTokens.s16,
                  vertical: AgoraTokens.s10,
                ),
              ),
            ),
          ),
          const SizedBox(width: AgoraTokens.s10),
          Semantics(
            button: true,
            enabled: !isBusy,
            label: l10n.chatSendLabel,
            child: Tooltip(
              message: l10n.chatSendLabel,
              child: Material(
                color: isBusy
                    ? AgoraTokens.controlSurfaceOn(context)
                    : theme.colorScheme.primary,
                borderRadius: BorderRadius.circular(AgoraTokens.r14),
                child: InkWell(
                  onTap: isBusy ? null : send,
                  borderRadius: BorderRadius.circular(AgoraTokens.r14),
                  child: SizedBox(
                    // The field's own height, so the composer reads as one bar
                    // rather than a button parked beside a box.
                    width: AgoraTokens.textInputMax,
                    height: AgoraTokens.textInputMax,
                    child: isBusy
                        ? const Padding(
                            padding: EdgeInsets.all(AgoraTokens.s14),
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        // A send glyph points the way the text runs, so it is
                        // one of the icons that must mirror — like 2f's back
                        // chevron and unlike 1a's vertical rank arrows.
                        // `Icons.send_rounded` declares `matchTextDirection`,
                        // so `Icon` mirrors it under RTL by itself. It is not
                        // flipped here: a second, manual flip pointed it the
                        // wrong way in Arabic.
                        : Icon(
                            Icons.send_rounded,
                            size: AgoraTokens.icon19,
                            color: theme.colorScheme.onPrimary,
                          ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
