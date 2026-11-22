import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../Widgets/design_tokens.dart';
import '../../helpers/localization_helper.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/feed_providers.dart';
import '../../providers/notification_provider.dart';
import '../../providers/store_follows_provider.dart';
import 'feed/feed_desktop_page.dart';
import 'feed/feed_icon_button.dart';
import 'feed/feed_post_list.dart';

/// The feed — spec screens 2a (mobile) and 4d (desktop), and the app's second
/// tab on both shells.
///
/// Chrome is deliberately thin: a 22/900 title, two 34 r10 icon buttons, and
/// the three tabs. Everything else on the screen is a post. The guidance bar
/// that used to sit above the first post is gone — it repeated what the tabs
/// now say, and it cost a full post's worth of the 764-high frame.
///
/// Which composition renders is decided from the width the page is *given*,
/// not from `MediaQuery`: this page is a child of the web shell's tab view, and
/// a screen-sized measurement would be wrong the moment anything sits beside
/// it.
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
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;

            // 1272 = 1208 of columns + the 32 inset on both sides. Below it the
            // movement rail is dropped (920 = rail + gap + feed column + inset)
            // and below that the desktop composition is abandoned altogether —
            // a 620 column cannot be squeezed into a phone.
            if (width >= AgoraTokens.webFeedTwoColumnMin) {
              return FeedDesktopPage(
                showAside: width >= AgoraTokens.webFeedThreeColumnMin,
              );
            }

            return Center(
              // The frame the spec was drawn at. Clamped rather than stretched:
              // full-bleed 392-high media across a 1440 desktop would be a
              // different design, and 4d above is where that design lives.
              child: SizedBox(
                width: AgoraTokens.mobileFrame.width,
                child: Column(
                  children: <Widget>[
                    const _FeedHeader(),
                    const _FeedTabs(),
                    Expanded(child: FeedPostList(tab: tab)),
                  ],
                ),
              ),
            );
          },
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
          FeedIconButton(
            icon: Icons.search_rounded,
            tooltip: ref.l((l) => l.searchAction),
            onTap: () => context.push('/SearchScreen'),
          ),
          const SizedBox(width: AgoraTokens.s10),
          FeedIconButton(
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

    // A hard height clips the chip once the user's text scale grows; the strip is
    // a horizontal list, so its cross-axis extent has to be bounded and cannot
    // simply size to content.
    final stripHeight = MediaQuery.textScalerOf(context).scale(52);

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

/// The redesign's chip (`.ma-chip`): a pill on the card surface with a 1px
/// `outlineVariant` rule; selected is the primary tint with a primary rule
/// and primary label. At least 44 tall, the prototype's tap target, growing
/// with the text scale.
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
    final scheme = Theme.of(context).colorScheme;
    final radius = BorderRadius.circular(AgoraTokens.pill);

    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected
            ? scheme.primaryContainer
            : scheme.surfaceContainerLowest,
        borderRadius: radius,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: Container(
            // No `alignment:`: it would make the chip fill the whole strip.
            constraints: BoxConstraints(
              minHeight: MediaQuery.textScalerOf(context).scale(44),
            ),
            decoration: BoxDecoration(
              borderRadius: radius,
              border: Border.all(
                color: selected ? scheme.primary : scheme.outlineVariant,
                width: AgoraTokens.hairlineWidth,
              ),
            ),
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: AgoraTokens.s16,
              vertical: 6,
            ),
            child: Center(
              widthFactor: 1,
              heightFactor: 1,
              child: Text(
                label,
                maxLines: 1,
                style: labelStyle.copyWith(
                  color: selected ? scheme.primary : scheme.onSurface,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
