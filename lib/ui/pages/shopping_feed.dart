import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../Widgets/design_tokens.dart';
import '../../Widgets/empty_states.dart';
import '../../helpers/localization_helper.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/feed_providers.dart';
import '../../providers/notification_provider.dart';
import '../../providers/store_follows_provider.dart';
import '../categroise/views/enhanced_feed.dart';

/// The feed — spec screen 2a, and the app's second tab.
///
/// Chrome is deliberately thin: a 22/900 title, two 34 r10 icon buttons, and
/// the three tabs. Everything else on the screen is a post. The guidance bar
/// that used to sit above the first post is gone — it repeated what the tabs
/// now say, and it cost a full post's worth of the 764-high frame.
class ShoppingFeed extends ConsumerWidget {
  const ShoppingFeed({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final tab = ref.watch(feedTabProvider);

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      body: SafeArea(
        bottom: false,
        child: Center(
          // The frame the spec was drawn at. Clamped rather than stretched:
          // full-bleed 392-high media across a 1440 desktop would be a
          // different design, and screens 3a–4h are where that design lives.
          child: SizedBox(
            width: AgoraTokens.mobileFrame.width,
            child: Column(
              children: <Widget>[
                const _FeedHeader(),
                const _FeedTabs(),
                Expanded(child: _FeedList(tab: tab)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Title 22/900 plus the two icon buttons, both of which go somewhere real:
/// search to `/SearchScreen`, the bell to `/NotificationsPage`.
class _FeedHeader extends ConsumerWidget {
  const _FeedHeader();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    // The 6px dot is driven by the real unread count. With nothing unread
    // there is no dot — a permanent badge is decoration, not a signal.
    final unread = ref.watch(notificationUnreadCountProvider);

    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AgoraTokens.mobilePageInset,
        AgoraTokens.s14,
        AgoraTokens.mobilePageInset,
        AgoraTokens.s10,
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text(
              ref.l((l) => l.navFeed),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: ref
                  .localizedStyle(AgoraTokens.displayMobile22)
                  .copyWith(color: theme.colorScheme.onSurface),
            ),
          ),
          _HeaderIconButton(
            icon: Icons.search_rounded,
            tooltip: ref.l((l) => l.searchAction),
            onTap: () => context.push('/SearchScreen'),
          ),
          const SizedBox(width: AgoraTokens.s10),
          _HeaderIconButton(
            icon: Icons.notifications_none_rounded,
            tooltip: ref.l((l) => l.notifications),
            showDot: unread > 0,
            onTap: () => context.push('/NotificationsPage'),
          ),
        ],
      ),
    );
  }
}

/// 34 square, r10, hairline. Under Material's 48dp, which the spec accepts for
/// secondary header actions.
class _HeaderIconButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final bool showDot;

  const _HeaderIconButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.showDot = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Semantics(
      button: true,
      label: tooltip,
      child: Tooltip(
        message: tooltip,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AgoraTokens.r10),
          child: Container(
            width: AgoraTokens.iconButton34,
            height: AgoraTokens.iconButton34,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AgoraTokens.r10),
              border: Border.all(
                color: AgoraTokens.hairline,
                width: AgoraTokens.hairlineWidth,
              ),
            ),
            child: Stack(
              children: <Widget>[
                Center(
                  child: Icon(
                    icon,
                    size: AgoraTokens.icon19,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
                if (showDot)
                  const PositionedDirectional(
                    top: 7,
                    end: 7,
                    child: _UnreadDot(),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _UnreadDot extends StatelessWidget {
  const _UnreadDot();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 6,
      height: 6,
      decoration: const BoxDecoration(
        color: AgoraTokens.accent,
        shape: BoxShape.circle,
      ),
    );
  }
}

/// For you · Following {n} · Top ranked.
///
/// Horizontally scrollable, because the Arabic labels are longer than the
/// English and a fixed three-up row overflows before it ellipsizes. The chips
/// keep their own width; the strip moves.
class _FeedTabs extends ConsumerWidget {
  const _FeedTabs();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(feedTabProvider);
    // Null when signed out or not yet loaded, in which case the tab shows no
    // number at all rather than an unverified zero.
    final followCount = ref.watch(followedStoreCountProvider);

    String labelFor(FeedTab tab, AppLocalizations l) {
      switch (tab) {
        case FeedTab.forYou:
          return l.feedTabForYou;
        case FeedTab.following:
          return (followCount != null && followCount > 0)
              ? '${l.feedTabFollowing} $followCount'
              : l.feedTabFollowing;
        case FeedTab.topRanked:
          return l.feedTabTopRanked;
      }
    }

    // Resolved here, not inside `itemBuilder`. `ref.l` watches the language
    // provider, and `itemBuilder` runs during sliver layout rather than during
    // build — reading a provider from there is a different lifecycle than
    // Riverpod expects.
    final labels = <FeedTab, String>{
      for (final tab in FeedTab.values) tab: ref.l((l) => labelFor(tab, l)),
    };
    final labelStyle = ref.localizedStyle(AgoraTokens.label125);

    // A hard 44 clips the chip once the user's text scale grows; the strip is
    // a horizontal list, so its cross-axis extent has to be bounded and cannot
    // simply size to content.
    final stripHeight = MediaQuery.textScalerOf(context).scale(44);

    return SizedBox(
      height: stripHeight,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: AgoraTokens.mobilePageInset,
        ),
        itemCount: FeedTab.values.length,
        separatorBuilder: (_, __) => const SizedBox(width: 7),
        itemBuilder: (context, index) {
          final tab = FeedTab.values[index];
          return Align(
            child: _TabChip(
              label: labels[tab]!,
              labelStyle: labelStyle,
              selected: tab == selected,
              onTap: () => ref.read(feedTabProvider.notifier).state = tab,
            ),
          );
        },
      ),
    );
  }
}

/// Chip 6×12 r9.
class _TabChip extends StatelessWidget {
  final String label;
  final TextStyle labelStyle;
  final bool selected;
  final VoidCallback onTap;

  const _TabChip({
    required this.label,
    required this.labelStyle,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected
            ? theme.colorScheme.onSurface.withOpacity(0.08)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(AgoraTokens.r9),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AgoraTokens.r9),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AgoraTokens.r9),
              border: Border.all(
                color: selected
                    ? AgoraTokens.hairlineStrong
                    : AgoraTokens.hairline,
                width: AgoraTokens.hairlineWidth,
              ),
            ),
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: 12,
              vertical: 6,
            ),
            child: Text(
              label,
              maxLines: 1,
              style: labelStyle.copyWith(
                color: selected
                    ? theme.colorScheme.onSurface
                    : theme.colorScheme.onSurface.withOpacity(0.6),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FeedList extends ConsumerWidget {
  final FeedTab tab;

  const _FeedList({required this.tab});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final postsState = ref.watch(feedPostsProvider(tab));

    return postsState.when(
      // The Following tab's future depends on the follow set and Top ranked's
      // on the rank stream, so both re-run whenever those change — every follow
      // tap, every ranking tick. Without this the whole list would blink back
      // to a spinner each time. The first load still shows one, because there
      // is no previous data to keep.
      skipLoadingOnReload: true,
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stack) => EmptyStates.noFeedPosts(
        context,
        onRetry: () => ref.invalidate(feedPostsProvider(tab)),
      ),
      data: (posts) {
        // The empty and error states are returned bare, without the
        // RefreshIndicator. `EmptyStates.noFeedPosts` already contains a
        // SingleChildScrollView, and nesting it inside another vertical
        // scrollable to give the indicator something to pull on hands it an
        // unbounded height — which throws rather than degrades. Each of these
        // states carries its own retry or CTA, so nothing is lost.
        if (posts.isEmpty) return _emptyState(context, ref);

        return RefreshIndicator(
          onRefresh: () async => ref.invalidate(feedPostsProvider(tab)),
          child: ListView.builder(
            padding: EdgeInsets.zero,
            physics: const AlwaysScrollableScrollPhysics(),
            itemCount: posts.length,
            itemBuilder: (context, index) => EnhancedFeedPost(
              post: posts[index],
              allPosts: posts,
              currentIndex: index,
              // No rule under the last post: it separates it from nothing.
              showDivider: index < posts.length - 1,
            ),
          ),
        );
      },
    );
  }

  /// The Following tab distinguishes three empties that mean different things:
  /// signed out, following nobody, and following stores that have not posted.
  /// The other two tabs have only one.
  Widget _emptyState(BuildContext context, WidgetRef ref) {
    if (tab != FeedTab.following) return EmptyStates.noFeedPosts(context);

    final follows = ref.watch(storeFollowsProvider);

    // Signed in but the follow set has not arrived yet. An empty set at this
    // point means "not loaded", not "follows nobody", and telling a user who
    // follows twelve stores that they follow none would be a lie that lasts
    // until the stream fires.
    if (follows.isSignedIn && !follows.isHydrated) {
      return const Center(child: CircularProgressIndicator());
    }

    if (!follows.isSignedIn) {
      return _FollowingEmpty(
        message: ref.l((l) => l.followingFeedSignedOut),
        actionLabel: ref.l((l) => l.signIn),
        onAction: () => context.push('/SignInPage'),
      );
    }

    if (follows.storeIds.isEmpty) {
      return _FollowingEmpty(
        message: ref.l((l) => l.followingFeedEmpty),
        actionLabel: ref.l((l) => l.exploreAction),
        onAction: () => context.push('/SearchScreen'),
      );
    }

    // Following stores, none of which has posted.
    return EmptyStates.noFeedPosts(context);
  }
}

class _FollowingEmpty extends ConsumerWidget {
  final String message;
  final String actionLabel;
  final VoidCallback onAction;

  const _FollowingEmpty({
    required this.message,
    required this.actionLabel,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AgoraTokens.s26),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              Icons.storefront_outlined,
              size: 44,
              color: theme.colorScheme.onSurface.withOpacity(0.35),
            ),
            const SizedBox(height: AgoraTokens.s16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: ref.localizedStyle(AgoraTokens.body135).copyWith(
                    color: theme.colorScheme.onSurface.withOpacity(0.65),
                  ),
            ),
            const SizedBox(height: AgoraTokens.s18),
            SizedBox(
              height: AgoraTokens.primaryButtonMin,
              child: FilledButton(
                onPressed: onAction,
                style: FilledButton.styleFrom(
                  backgroundColor: AgoraTokens.accent,
                  // Navy on accent, never white.
                  foregroundColor: AgoraTokens.onAccent,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AgoraTokens.r13),
                  ),
                ),
                child: Text(actionLabel),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
