// DIRECTION CONTRACT — Messages, the conversation list (`/ChatList`)
//
// NO SPEC SCREEN COVERS THIS — the specification is 26 screens and none of
// them is a chat. The list therefore EXTENDS the system: it is screen 2f's
// page built out of 2f's parts, with the `AgoraTokens` measurements it already
// defines. `chat_sections.dart` carries the shared reasoning, the RTL rule and
// the honesty notes; this file is the page.
//
// THESIS: a conversation list is an index, not a destination. Every row is one
//   store, the last thing said, when it was said, and whether anything is
//   waiting — and nothing else, because the only question this page answers is
//   which conversation to open.
//
// WHY THE DESKTOP SPLIT IS SHAPED THIS WAY
//   `/chatPage` is a first-class route: the router opens it directly from a
//   message notification, from an order card's "Message the store", and from a
//   store profile's chat pill, each with its own `ChatPageArgs`. A conversation
//   must therefore be complete on its own — it can be the first thing a
//   session ever renders. So the split is not a parent that owns two children:
//   BOTH pages draw the same rail above 900 and each is self-sufficient. This
//   page draws the rail beside an invitation to pick something; `ChatPage`
//   draws the rail beside the thread it was opened with. A row tap does
//   exactly what it did before — `pushNamed('chatPage')` with an identical
//   arguments map — so a deep link and a tap land on one code path.
//   WHAT THAT DOES *NOT* BUY: the rail is not a persistent element across the
//   push. Each route builds its own, and `router.dart`'s
//   `_buildOptimizedTransition` animates the whole incoming page — a scale and
//   fade on web, a fade on mobile — so the rail animates with it rather than
//   standing still. The composition either side of the push is identical; the
//   continuity is in the layout, not in the pixels. Making it literally
//   continuous would mean a shell route owning both, which is the thing the
//   direct-open requirement above rules out.
//
// WIDTHS THIS WAS BUILT AGAINST
//   ≥900: rail 340 + a 1px rule + the pane. 900 → pane 559; 1024 → 683;
//        1272 → 931; 1440 → 1099. The rail's inside is 340 − 2 × 16 = 308, and
//        a row spends 48 on the avatar and 14 on the gap, leaving 246: the name
//        takes three fifths of it (141) against a clock's two (94), and the
//        preview takes the whole 246 less a 22 badge and its 10 gap.
//   ≤899: the frame the spec was drawn at, min(424, viewport). At 424 the page
//        inset leaves 388 and a row's text column is 296; at 320 it is 284 and
//        192. Every row is one fixed avatar and one `Expanded` column, so no
//        width from 320 up can burst it.
//
// REDESIGN PASS, 2026-11-22 (`docs/design/redesign/screens/chat.html`)
//   Same elements, same order, the prototype's look. Above 900 the rail and
//   the pane sit in ONE white card (`MessagingSplit`: `surfaceContainerLow`,
//   1px `outlineVariant`, r16) on the paper page, inset 32, so every width
//   above is 66 less than the window: 900 → pane 493. Below 900 the rows sit
//   in one bordered card with a rule between rows (`.ma-convlist`), and the
//   rail's rows are separate rounded rows, the open one plum-tinted.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../Widgets/design_tokens.dart';
import '../../helpers/localization_helper.dart';
import '../../helpers/streams_providers.dart';
import '../../l10n/app_localizations.dart';
import 'chat_sections.dart';

/// Screen: Messages — the list of conversations, `/ChatList`.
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

  /// Preserved verbatim. `/ChatList` is also opened *with* a room — the
  /// notification coordinator's fallback does it — and when it is, the
  /// conversation opens itself on the next frame. On desktop that push lands
  /// on `ChatPage`, which draws the same rail beside the thread, so the
  /// composition on the far side of the push is the one that was already
  /// there — with the route's own transition played over it.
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

  /// The one way a row opens a conversation, on every width.
  ///
  /// The same named route and the same arguments map the shipped list pushed —
  /// `name`, `roomId`, `storeId`, `photoUrl`, `userId`, `showFavoriteAction` —
  /// built once, in [ConversationEntry.toArgs].
  void _openConversation(ChatPageArgs args) {
    if (!mounted) {
      return;
    }
    context.pushNamed('chatPage', extra: args.toMap());
  }

  bool get _canGoBack =>
      Navigator.of(context).canPop() || _returnRouteName.isNotEmpty;

  void _handleBack() {
    if (Navigator.of(context).canPop()) {
      context.pop();
      return;
    }
    if (_returnRouteName.isNotEmpty) {
      context.goNamed(_returnRouteName);
      return;
    }
    context.go('/');
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final AppLocalizations l10n = AppLocalizations.of(context)!;

    // Both compositions are *described* here and only *chosen* inside the
    // layout callback: every `ref.watch` they make must run while this element
    // is building, not later during layout. Screen 2f's rule.
    final Widget mobile = _buildMobile(context);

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
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth >= AgoraTokens.webBreakpoint) {
            return Scaffold(
              backgroundColor: theme.colorScheme.surface,
              body: SafeArea(
                child: MessagingSplit(
                  rail: ConversationRail(
                    onOpen: _openConversation,
                    onBack: _canGoBack ? _handleBack : null,
                  ),
                  pane: MessagingNotice(
                    icon: Icons.forum_outlined,
                    title: l10n.chatPickConversation,
                    body: l10n.chatPickConversationBody,
                  ),
                ),
              ),
            );
          }
          return mobile;
        },
      ),
    );
  }

  Widget _buildMobile(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      body: SafeArea(
        bottom: false,
        child: Center(
          // The frame the spec was drawn at. `SizedBox` still honours the
          // incoming constraints, so this is min(424, viewport) — a clamp on a
          // tablet, a no-op on a 320 phone.
          child: SizedBox(
            width: AgoraTokens.mobileFrame.width,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                _ListHeader(onBack: _canGoBack ? _handleBack : null),
                Expanded(
                  child: ConversationListView(
                    onOpen: _openConversation,
                    framed: true,
                    padding: EdgeInsetsDirectional.fromSTEB(
                      AgoraTokens.mobilePageInset,
                      AgoraTokens.s14,
                      AgoraTokens.mobilePageInset,
                      AgoraTokens.s26 + MediaQuery.paddingOf(context).bottom,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The title, the count of what is waiting, and the way back.
class _ListHeader extends ConsumerWidget {
  final VoidCallback? onBack;

  const _ListHeader({required this.onBack});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData theme = Theme.of(context);
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final int unread = ref.watch(unreadMessagesCountProvider).valueOrNull ?? 0;
    final VoidCallback? back = onBack;

    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AgoraTokens.mobilePageInset,
        AgoraTokens.s10,
        AgoraTokens.mobilePageInset,
        0,
      ),
      child: Row(
        children: <Widget>[
          if (back != null) ...<Widget>[
            MessagingIconButton(
              icon: messagingBackIcon(context),
              tooltip: l10n.back,
              onTap: back,
            ),
            const SizedBox(width: AgoraTokens.s14),
          ],
          Expanded(
            child: Text(
              l10n.chatMessagesTitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: ref
                  .localizedStyle(AgoraTokens.displayMobile22)
                  .copyWith(color: theme.colorScheme.onSurface),
            ),
          ),
          if (unread > 0) ...<Widget>[
            const SizedBox(width: AgoraTokens.s10),
            UnreadBadge(count: unread),
          ],
        ],
      ),
    );
  }
}

/// The conversation list itself — the phone page's body and the desktop rail's
/// body are the same widget at two widths.
class ConversationListView extends ConsumerWidget {
  final ValueChanged<ChatPageArgs> onOpen;
  final EdgeInsetsGeometry padding;

  /// The room drawn as selected, on the desktop split. Empty on the phone,
  /// where the conversation is a page rather than a pane.
  final String selectedRoomId;

  /// The phone page's arrangement: every row inside one bordered card with a
  /// rule between rows. The desktop rail leaves it off and draws separate
  /// rounded rows, because the rail is already inside a card.
  final bool framed;

  const ConversationListView({
    super.key,
    required this.onOpen,
    required this.padding,
    this.selectedRoomId = '',
    this.framed = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final AsyncValue<List<ConversationEntry>> entries =
        ref.watch(conversationEntriesProvider);

    return entries.when(
      loading: () => const Center(
        child: SizedBox(
          width: AgoraTokens.icon24,
          height: AgoraTokens.icon24,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      ),
      // The provider's own failure text is English, whatever the reader's
      // language, so the sentence here is this app's rather than its.
      error: (error, stack) => MessagingNotice(
        icon: Icons.wifi_off_rounded,
        title: l10n.chatLoadFailed,
        actionLabel: l10n.tryAgain,
        onAction: () => ref.invalidate(messageList),
      ),
      data: (list) {
        if (list.isEmpty) {
          return MessagingNotice(
            icon: Icons.forum_outlined,
            title: l10n.noConversationsYet,
            body: l10n.startConversationMessage,
            actionLabel: l10n.findStores,
            onAction: () => GoRouter.of(context).go('/'),
            tinted: true,
          );
        }

        if (framed) {
          // One card, a rule between rows. A conversation list is short (each
          // row already costs its own reads in `messageList`), so the rows
          // are built together inside the card rather than lazily.
          final ThemeData theme = Theme.of(context);
          return RefreshIndicator(
            onRefresh: () async => ref.invalidate(messageList),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: padding,
              children: <Widget>[
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(AgoraTokens.r16),
                    border: Border.all(
                      color: AgoraTokens.hairlineOn(context),
                      width: AgoraTokens.hairlineWidth,
                    ),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(AgoraTokens.r16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        for (int index = 0; index < list.length; index++) ...<Widget>[
                          if (index > 0)
                            Divider(
                              height: AgoraTokens.hairlineWidth,
                              thickness: AgoraTokens.hairlineWidth,
                              color: AgoraTokens.hairlineOn(context),
                            ),
                          ConversationRow(
                            entry: list[index],
                            flush: true,
                            isSelected: selectedRoomId.isNotEmpty &&
                                selectedRoomId == list[index].roomId,
                            onTap: () => onOpen(
                              list[index].toArgs(
                                conversationNameLabel(
                                  l10n,
                                  list[index].rawName,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        }

        return RefreshIndicator(
          onRefresh: () async => ref.invalidate(messageList),
          child: ListView.builder(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: padding,
            itemCount: list.length,
            itemBuilder: (context, index) {
              final ConversationEntry entry = list[index];
              // The title the reader sees. The stored name is left alone —
              // only a value that is an English *placeholder* is replaced.
              final String title = conversationNameLabel(l10n, entry.rawName);
              // The rail's rows stand apart, a small gap between them
              // (`.ch-rail .ma-convlist`), no rule.
              return Padding(
                padding: const EdgeInsetsDirectional.only(bottom: 4),
                child: ConversationRow(
                  entry: entry,
                  isSelected: selectedRoomId.isNotEmpty &&
                      selectedRoomId == entry.roomId,
                  onTap: () => onOpen(entry.toArgs(title)),
                ),
              );
            },
          ),
        );
      },
    );
  }
}

/// The conversation index beside an open conversation, above 900.
///
/// Drawn by this page and by `ChatPage` alike — see the contract at the top of
/// the file for why each of them draws its own rather than sharing a parent.
class ConversationRail extends ConsumerWidget {
  final ValueChanged<ChatPageArgs> onOpen;
  final String selectedRoomId;
  final VoidCallback? onBack;

  const ConversationRail({
    super.key,
    required this.onOpen,
    this.selectedRoomId = '',
    this.onBack,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData theme = Theme.of(context);
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final int unread = ref.watch(unreadMessagesCountProvider).valueOrNull ?? 0;
    final VoidCallback? back = onBack;

    return SizedBox(
      width: AgoraTokens.webConversationRailWidth,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(
              AgoraTokens.s16,
              AgoraTokens.s18,
              AgoraTokens.s16,
              AgoraTokens.s14,
            ),
            child: Row(
              children: <Widget>[
                if (back != null) ...<Widget>[
                  MessagingIconButton(
                    icon: messagingBackIcon(context),
                    tooltip: l10n.back,
                    onTap: back,
                  ),
                  const SizedBox(width: AgoraTokens.s10),
                ],
                Expanded(
                  child: Text(
                    l10n.chatMessagesTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ref
                        .localizedStyle(AgoraTokens.title20)
                        .copyWith(color: theme.colorScheme.onSurface),
                  ),
                ),
                if (unread > 0) ...<Widget>[
                  const SizedBox(width: AgoraTokens.s10),
                  UnreadBadge(count: unread),
                ],
              ],
            ),
          ),
          Expanded(
            child: ConversationListView(
              onOpen: onOpen,
              selectedRoomId: selectedRoomId,
              padding: const EdgeInsetsDirectional.fromSTEB(
                AgoraTokens.s10,
                0,
                AgoraTokens.s10,
                AgoraTokens.s26,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The desktop messaging surface: the rail and the pane in one white card on
/// the paper page, a 1px rule between them (the prototype's `.ch` above 900).
///
/// Drawn by this page and by `ChatPage` alike, so a conversation opened
/// directly from a notification lands in the same card as the list.
class MessagingSplit extends StatelessWidget {
  final Widget rail;
  final Widget pane;

  const MessagingSplit({super.key, required this.rail, required this.pane});

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final BorderRadius radius = BorderRadius.circular(AgoraTokens.r16);

    return Padding(
      padding: const EdgeInsets.all(AgoraTokens.webContentInset),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerLow,
          borderRadius: radius,
          border: Border.all(
            color: AgoraTokens.hairlineOn(context),
            width: AgoraTokens.hairlineWidth,
          ),
        ),
        child: ClipRRect(
          borderRadius: radius,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              rail,
              VerticalDivider(
                width: AgoraTokens.hairlineWidth,
                thickness: AgoraTokens.hairlineWidth,
                color: AgoraTokens.hairlineOn(context),
              ),
              Expanded(child: pane),
            ],
          ),
        ),
      ),
    );
  }
}
