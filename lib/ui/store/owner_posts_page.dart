// DIRECTION CONTRACT — My business: Posts & chat (`/OwnerPosts`)
//
// From the redesign's `docs/design/redesign/screens/owner-posts.html`: two
// tabs, Posts and Chat, on the themed paper page. Phone (<900) in the 424
// frame with a back arrow; desktop (>=900) beside the dashboard's own rail
// (`DashboardDesktopNav`, this screen's row selected), content centred at the
// feed column's 620, as the prototype's `.op-posts`. In owner mode the page is
// inside `OwnerChrome` (the shell's owner navigation, Posts & chat selected),
// so it draws neither the rail nor the phone back arrow (2026-11-30).
//
// EVERYTHING HERE IS SOMEBODY ELSE'S WORKING PART, NOT A COPY:
//   · New post opens the live composer, feed's `/AddPost` (`post_from.dart`).
//     It is opened, not embedded: `AddPost` draws its own page and pops itself
//     after a save, which inside this page would close this route. On return
//     the store's posts are re-read.
//   · Your posts are storefront's post slivers (`ProfileFeedSliver` on the
//     phone, `StoreDesktopFeedSliver` on desktop) over `getStorePostsFamily`,
//     which draw feed's `EnhancedFeedPost`. Its header puts the owner's menu
//     (`_PostOwnerMenu`: Edit caption, Delete, each confirmed, both through
//     `postOwnerActionsProvider`) in place of Follow on a post of the signed-
//     in owner's store (`ownedStoreIdProvider`). Nothing here deletes or edits.
//     Only the empty state is this page's: the slivers' own is the shopper's
//     "no posts", and this reader is the one who writes them.
//   · Chat is messaging's `conversationEntriesProvider` and `ConversationRow`,
//     and a tap opens the same `chatPage` route with the same arguments
//     `/ChatList` builds (`ConversationEntry.toArgs`). The list is filtered to
//     the conversations where this account is the store (`!isCustomerView`):
//     "Messages from customers". The owner's own shopper-side chats stay in
//     `/ChatList`. On desktop a tap pushes `ChatPage`, which draws its own
//     rail beside the thread; master-detail inside this page would fork it.
//   · Only the selected tab is built: posts carry video players and
//     visibility detectors, and a hidden mounted feed could keep playing.
// HONESTY: no likes or follower counts are added; the post card is the live
//   one, as the prototype says. The tab's unread figure is the sum of the
//   customer conversations' own unread counts, and is dropped at zero.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../Models/store.dart';
import '../../Widgets/design_tokens.dart';
import '../../helpers/localization_helper.dart';
import '../../helpers/streams_providers.dart'
    show getStorePostsFamily, messageList;
import '../../l10n/app_localizations.dart';
import '../../providers/auth_provider.dart';
import '../pages/StoerViews/profile_feed_view.dart';
import '../pages/StoerViews/web/store_profile_desktop_catalogue.dart'
    show StoreDesktopFeedSliver;
import '../pages/chat_sections.dart'
    show
        ConversationEntry,
        ConversationRow,
        MessagingNotice,
        UnreadBadge,
        conversationEntriesProvider,
        conversationNameLabel;
import 'components/dashboard_data.dart';
import 'components/owner_chrome.dart';
import 'web/dashboard_desktop_nav.dart';

enum _OwnerPostsTab { posts, chat }

/// The owner's posts and their customers' conversations.
class OwnerPostsPage extends ConsumerStatefulWidget {
  const OwnerPostsPage({super.key});

  @override
  ConsumerState<OwnerPostsPage> createState() => _OwnerPostsPageState();
}

class _OwnerPostsPageState extends ConsumerState<OwnerPostsPage> {
  _OwnerPostsTab _tab = _OwnerPostsTab.posts;

  /// Opens feed's composer, then re-reads this store's posts so a new one is
  /// on the list when the owner lands back here.
  Future<void> _newPost(StoreModel? store) async {
    await context.push('/AddPost');
    if (!mounted || store == null) return;
    ref.invalidate(
      getStorePostsFamily((storeId: store.id, ownerId: store.ownerId)),
    );
  }

  /// Opened from the dashboard, so back is a pop. A cold link has nothing
  /// beneath it, and a back arrow that does nothing at a shell is the trap
  /// CLAUDE.md names; it goes to the dashboard instead.
  void _back() {
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else {
      context.go('/Dashboard');
    }
  }

  void _select(_OwnerPostsTab tab) {
    if (tab == _tab) return;
    setState(() => _tab = tab);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final storeAsync = ref.watch(dashboardStoreProvider);
    final store = storeAsync.valueOrNull;
    final unread = ref.watch(conversationEntriesProvider).valueOrNull?.fold<int>(
              0,
              (sum, entry) =>
                  entry.isCustomerView ? sum : sum + entry.unreadCount,
            ) ??
        0;

    // Both compositions' parts are described here and only chosen in the
    // layout callback, so every watch runs while this element builds.
    Widget body(bool wide) => _tab == _OwnerPostsTab.posts
        ? _PostsTab(
            storeAsync: storeAsync,
            wide: wide,
            onNewPost: () => _newPost(store),
          )
        : _ChatTab(
            wide: wide,
            onWritePost: () {
              _select(_OwnerPostsTab.posts);
              _newPost(store);
            },
          );

    // Inside the owner navigation this is a destination of its own: the
    // owner bar or side nav is the way on, so no back arrow and no rail.
    final bool inOwnerChrome = OwnerChromeScope.isActive(context);

    Widget column(bool wide) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            _Header(
              wide: wide,
              onBack: wide || inOwnerChrome ? null : _back,
            ),
            _Tabs(
              wide: wide,
              current: _tab,
              unread: unread,
              onSelect: _select,
            ),
            Expanded(child: body(wide)),
          ],
        );

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= AgoraTokens.webBreakpoint) {
          return Scaffold(
            backgroundColor: theme.colorScheme.surface,
            body: SafeArea(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  if (!inOwnerChrome) _DesktopRail(store: store),
                  Expanded(child: column(true)),
                ],
              ),
            ),
          );
        }
        return Scaffold(
          backgroundColor: theme.colorScheme.surface,
          body: SafeArea(
            bottom: false,
            child: Center(
              // min(424, viewport), as every phone screen.
              child: SizedBox(
                width: AgoraTokens.mobileFrame.width,
                child: column(false),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// The dashboard's rail with this screen's row selected. Its own widget so
/// the open-orders stream is only watched where the rail is drawn.
class _DesktopRail extends ConsumerWidget {
  final StoreModel? store;

  const _DesktopRail({required this.store});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rows =
        ref.watch(dashboardOrdersProvider(store?.id ?? '')).valueOrNull;
    return DashboardDesktopNav(
      store: store,
      openOrders: rows == null ? null : dashboardOpenOrders(rows),
      current: DashboardNavDestination.posts,
    );
  }
}

/// "Posts & chat" and its one line, with the way back on phones.
class _Header extends ConsumerWidget {
  final bool wide;
  final VoidCallback? onBack;

  const _Header({required this.wide, required this.onBack});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    final back = onBack;
    final titleStyle = ref
        .localizedStyle(
          wide ? AgoraTokens.displayMobile30 : AgoraTokens.displayMobile22,
        )
        .copyWith(color: colorScheme.onSurface);

    return Padding(
      padding: wide
          ? const EdgeInsetsDirectional.fromSTEB(
              AgoraTokens.webContentInset,
              AgoraTokens.s26,
              AgoraTokens.webContentInset,
              AgoraTokens.s14,
            )
          // The narrow start inset makes room for the back arrow's own
          // padding; without the arrow (inside the owner navigation) the
          // title takes the page inset.
          : EdgeInsetsDirectional.fromSTEB(
              back == null ? AgoraTokens.mobilePageInset : AgoraTokens.s10,
              AgoraTokens.s10,
              AgoraTokens.mobilePageInset,
              AgoraTokens.s10,
            ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          if (back != null) ...<Widget>[
            IconButton(
              // Declares `matchTextDirection`: it points right in Arabic.
              icon: const Icon(Icons.arrow_back_rounded),
              tooltip: l10n.back,
              color: colorScheme.onSurface,
              onPressed: back,
            ),
            const SizedBox(width: 4),
          ],
          Expanded(
            child: Padding(
              padding: EdgeInsetsDirectional.only(top: back == null ? 0 : 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Semantics(
                    header: true,
                    child: Text(
                      l10n.ownerPostsTitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: titleStyle,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    l10n.ownerPostsIntro,
                    style: ref
                        .localizedStyle(AgoraTokens.body135)
                        .copyWith(color: colorScheme.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Posts | Chat, underlined in plum when selected (`.ma-tabs`).
class _Tabs extends StatelessWidget {
  final bool wide;
  final _OwnerPostsTab current;
  final int unread;
  final ValueChanged<_OwnerPostsTab> onSelect;

  const _Tabs({
    required this.wide,
    required this.current,
    required this.unread,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    final inset =
        wide ? AgoraTokens.webContentInset : AgoraTokens.mobilePageInset;

    return Container(
      padding: EdgeInsetsDirectional.symmetric(horizontal: inset),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: colorScheme.outlineVariant,
            width: AgoraTokens.hairlineWidth,
          ),
        ),
      ),
      child: Row(
        children: <Widget>[
          _TabButton(
            icon: Icons.dynamic_feed_outlined,
            label: l10n.ownerPostsTabPosts,
            selected: current == _OwnerPostsTab.posts,
            onTap: () => onSelect(_OwnerPostsTab.posts),
          ),
          const SizedBox(width: AgoraTokens.s18),
          _TabButton(
            icon: Icons.forum_outlined,
            label: l10n.ownerPostsTabChat,
            selected: current == _OwnerPostsTab.chat,
            badge: unread > 0 ? unread : null,
            onTap: () => onSelect(_OwnerPostsTab.chat),
          ),
        ],
      ),
    );
  }
}

class _TabButton extends ConsumerWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final int? badge;
  final VoidCallback onTap;

  const _TabButton({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
    this.badge,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final ink = selected ? colorScheme.primary : colorScheme.onSurfaceVariant;
    final count = badge;

    return Flexible(
      child: Semantics(
        button: true,
        selected: selected,
        child: InkWell(
          onTap: selected ? null : onTap,
          child: Container(
            constraints: const BoxConstraints(
              minHeight: AgoraTokens.secondaryButtonMin,
            ),
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: 4,
              vertical: AgoraTokens.s10,
            ),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  color: selected ? colorScheme.primary : Colors.transparent,
                  width: 2,
                ),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(icon, size: AgoraTokens.icon19, color: ink),
                const SizedBox(width: 7),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ref.localizedStyle(AgoraTokens.label13).copyWith(
                          color: ink,
                          fontWeight:
                              selected ? FontWeight.w700 : FontWeight.w600,
                        ),
                  ),
                ),
                if (count != null) ...<Widget>[
                  const SizedBox(width: 7),
                  UnreadBadge(count: count),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// "Your posts", New post, then the live post cards or the owner's empty
/// state.
class _PostsTab extends ConsumerWidget {
  final AsyncValue<StoreModel?> storeAsync;
  final bool wide;
  final VoidCallback onNewPost;

  const _PostsTab({
    required this.storeAsync,
    required this.wide,
    required this.onNewPost,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final store = storeAsync.valueOrNull;

    if (store == null) {
      if (storeAsync.hasError || !storeAsync.isLoading) {
        return MessagingNotice(
          icon: Icons.wifi_off_rounded,
          title: l10n.dashboardUnavailableTitle,
          body: l10n.dashboardUnavailableBody,
          actionLabel: l10n.retry,
          onAction: () => ref.invalidate(appStoreStreamProvider),
        );
      }
      return const _Spinner();
    }

    final key = (storeId: store.id, ownerId: store.ownerId);
    // The same family key the sliver below watches: one read, not two.
    final isEmpty = ref.watch(getStorePostsFamily(key)).valueOrNull?.isEmpty ==
        true;
    final inset =
        wide ? AgoraTokens.webContentInset : AgoraTokens.mobilePageInset;

    final scroll = RefreshIndicator(
      onRefresh: () async => ref.invalidate(getStorePostsFamily(key)),
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: <Widget>[
          SliverPadding(
            padding: EdgeInsetsDirectional.fromSTEB(
              wide ? 0 : inset,
              AgoraTokens.s18,
              wide ? 0 : inset,
              wide ? 0 : AgoraTokens.s10,
            ),
            sliver: SliverToBoxAdapter(
              child: _YourPostsHead(onNewPost: onNewPost),
            ),
          ),
          if (isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: MessagingNotice(
                icon: Icons.dynamic_feed_outlined,
                title: l10n.ownerPostsEmptyTitle,
                body: l10n.ownerPostsEmptyBody,
                tinted: true,
              ),
            )
          else if (wide)
            StoreDesktopFeedSliver(store: store)
          else
            ProfileFeedSliver(store: store),
          SliverToBoxAdapter(
            child: SizedBox(
              height: AgoraTokens.s26 + MediaQuery.paddingOf(context).bottom,
            ),
          ),
        ],
      ),
    );

    if (!wide) return scroll;
    // The prototype's `.op-posts`: one 620 column, centred.
    return Padding(
      padding: EdgeInsetsDirectional.symmetric(horizontal: inset),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: AgoraTokens.webFeedColumnWidth,
          ),
          child: scroll,
        ),
      ),
    );
  }
}

/// "Your posts" beside the page's one filled plum button.
class _YourPostsHead extends ConsumerWidget {
  final VoidCallback onNewPost;

  const _YourPostsHead({required this.onNewPost});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;

    return Wrap(
      // A Wrap, so at a raised text scale the button drops under the title
      // instead of crushing it.
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: AgoraTokens.s14,
      runSpacing: AgoraTokens.s10,
      children: <Widget>[
        Semantics(
          header: true,
          child: Text(
            l10n.ownerPostsYours,
            style: ref
                .localizedStyle(AgoraTokens.title20)
                .copyWith(color: colorScheme.onSurface),
          ),
        ),
        FilledButton.icon(
          onPressed: onNewPost,
          icon: const Icon(Icons.post_add_outlined, size: AgoraTokens.icon19),
          label: Text(
            l10n.dashboardNewPost,
            style: ref
                .localizedStyle(AgoraTokens.label13)
                .copyWith(color: colorScheme.onPrimary),
          ),
        ),
      ],
    );
  }
}

/// The conversations where this account is the store.
class _ChatTab extends ConsumerWidget {
  final bool wide;
  final VoidCallback onWritePost;

  const _ChatTab({required this.wide, required this.onWritePost});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    final entries = ref.watch(conversationEntriesProvider);

    return entries.when(
      loading: () => const _Spinner(),
      // The provider's own failure text is English; the sentence is ours.
      error: (_, __) => MessagingNotice(
        icon: Icons.wifi_off_rounded,
        title: l10n.chatLoadFailed,
        actionLabel: l10n.tryAgain,
        onAction: () => ref.invalidate(messageList),
      ),
      data: (all) {
        final list = <ConversationEntry>[
          for (final entry in all)
            if (!entry.isCustomerView) entry,
        ];
        if (list.isEmpty) {
          return MessagingNotice(
            icon: Icons.forum_outlined,
            title: l10n.ownerPostsChatEmpty,
            body: l10n.ownerPostsChatEmptyBody,
            actionLabel: l10n.ownerPostsChatEmptyCta,
            onAction: onWritePost,
            tinted: true,
          );
        }

        final inset =
            wide ? AgoraTokens.webContentInset : AgoraTokens.mobilePageInset;
        final listView = RefreshIndicator(
          onRefresh: () async => ref.invalidate(messageList),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsetsDirectional.fromSTEB(
              wide ? 0 : inset,
              AgoraTokens.s18,
              wide ? 0 : inset,
              AgoraTokens.s26 + MediaQuery.paddingOf(context).bottom,
            ),
            children: <Widget>[
              Text(
                l10n.ownerPostsChatIntro,
                style: ref
                    .localizedStyle(AgoraTokens.body135)
                    .copyWith(color: colorScheme.onSurfaceVariant),
              ),
              const SizedBox(height: AgoraTokens.s14),
              // `/ChatList`'s phone arrangement: one card, a rule between
              // rows, messaging's own row.
              DecoratedBox(
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(AgoraTokens.r16),
                  border: Border.all(
                    color: colorScheme.outlineVariant,
                    width: AgoraTokens.hairlineWidth,
                  ),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(AgoraTokens.r16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      for (var i = 0; i < list.length; i++) ...<Widget>[
                        if (i > 0)
                          Divider(
                            height: AgoraTokens.hairlineWidth,
                            thickness: AgoraTokens.hairlineWidth,
                            color: colorScheme.outlineVariant,
                          ),
                        ConversationRow(
                          entry: list[i],
                          flush: true,
                          // The route and arguments `/ChatList` opens with.
                          onTap: () => context.pushNamed(
                            'chatPage',
                            extra: list[i]
                                .toArgs(
                                  conversationNameLabel(l10n, list[i].rawName),
                                )
                                .toMap(),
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

        if (!wide) return listView;
        return Padding(
          padding: EdgeInsetsDirectional.symmetric(horizontal: inset),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: AgoraTokens.webFeedColumnWidth,
              ),
              child: listView,
            ),
          ),
        );
      },
    );
  }
}

class _Spinner extends StatelessWidget {
  const _Spinner();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: SizedBox(
        width: AgoraTokens.icon24,
        height: AgoraTokens.icon24,
        child: CircularProgressIndicator(strokeWidth: 2),
      ),
    );
  }
}
