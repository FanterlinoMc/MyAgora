import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../Models/store.dart';
import '../../../Widgets/design_tokens.dart';
import '../../../Widgets/follow_store_button.dart';
import '../../../config/app_config.dart';
import '../../../helpers/localization_helper.dart';
import '../../../helpers/remote_image_decode.dart';
import '../../../l10n/app_localizations.dart';
import '../../../providers/feed_providers.dart';
import '../../../providers/notification_provider.dart';
import '../../../providers/store_follows_provider.dart';
import '../../categroise/views/enhanced_feed.dart';
import '../explore/category_theme.dart'
    show categoryTintOf, localizedCategoryTitle;
import '../explore/components/storefront.dart';
import '../explore/monthly_movers_provider.dart';
import 'feed_icon_button.dart';
import 'feed_post_list.dart';
import 'feed_rail_providers.dart';

/// Screen 4d — the feed on the desktop canvas.
///
/// Three columns: navigation and follows at 210, a 620 post column that keeps
/// captions readable as prose, and live movement at 326. The middle column is
/// the same feed the mobile page shows, drawn as cards rather than as a
/// full-bleed stream; the rails are what the desktop canvas buys.
///
/// 210 + 26 + 620 + 26 + 326 = 1208, which is eight px wider than the spec's
/// generic 1200 spine — so this lays out at its own measured width rather than
/// being clamped to one that would overflow it.
///
/// The spec's top bar (wordmark, Ranked · Feed · Near me, search field) is not
/// built here: `lib/Widgets/tab.dart` owns the web shell and the brief reserves
/// it for the parent. What that costs is search and notifications, so both keep
/// the 34 r10 buttons they have on mobile — moved into the rail's header, since
/// this composition has no page header of its own.
class FeedDesktopPage extends ConsumerWidget {
  /// False between 920 and 1272, where the rail and the feed column fit but the
  /// movement rail does not. Dropped rather than narrowed: 326 is the panel
  /// width the "#7 → #3" row and the follow chip were measured against.
  final bool showAside;

  const FeedDesktopPage({super.key, required this.showAside});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tab = ref.watch(feedTabProvider);

    final contentWidth = showAside
        ? AgoraTokens.webFeedThreeColumnWidth
        : AgoraTokens.webFeedRailWidth +
            AgoraTokens.webColumnGap +
            AgoraTokens.webFeedColumnWidth;

    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AgoraTokens.webContentInset,
        AgoraTokens.s26,
        AgoraTokens.webContentInset,
        0,
      ),
      child: Center(
        child: SizedBox(
          width: contentWidth,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              const SizedBox(
                width: AgoraTokens.webFeedRailWidth,
                child: _FeedLeftRail(),
              ),
              const SizedBox(width: AgoraTokens.webColumnGap),
              SizedBox(
                width: AgoraTokens.webFeedColumnWidth,
                child: FeedPostList(
                  tab: tab,
                  variant: FeedPostVariant.card,
                ),
              ),
              if (showAside) ...<Widget>[
                const SizedBox(width: AgoraTokens.webColumnGap),
                const SizedBox(
                  width: AgoraTokens.webSideColumnMin,
                  child: _FeedRightRail(),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

// ── Left rail ───────────────────────────────────────────────────────────────

/// FEED · the three tabs · the stores you follow.
///
/// Scrolls on its own. A user following forty stores would otherwise push the
/// rail past the viewport, and a Row child cannot overflow vertically without
/// throwing.
class _FeedLeftRail extends ConsumerWidget {
  const _FeedLeftRail();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final selected = ref.watch(feedTabProvider);
    // Null when signed out or not yet loaded, in which case the item shows no
    // number at all rather than an unverified zero.
    final followCount = ref.watch(followedStoreCountProvider);
    // The 6px dot is driven by the real unread count. With nothing unread there
    // is no dot — a permanent badge is decoration, not a signal.
    final unread = ref.watch(notificationUnreadCountProvider);

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  ref.eyebrow(ref.l((l) => l.navFeed)),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ref.localizedStyle(AgoraTokens.eyebrow10).copyWith(
                        color: theme.colorScheme.onSurface.withOpacity(0.55),
                      ),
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
          const SizedBox(height: AgoraTokens.s14),
          for (final tab in FeedTab.values)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: _RailNavItem(
                icon: _tabIcon(tab),
                label: ref.l((l) => _tabLabel(tab, l)),
                // Only the Following item carries a count, and only once the
                // follow stream has actually said what it is.
                count: tab == FeedTab.following ? followCount : null,
                selected: tab == selected,
                onTap: () => ref.read(feedTabProvider.notifier).state = tab,
              ),
            ),
          const SizedBox(height: AgoraTokens.s22),
          Text(
            ref.eyebrow(ref.l((l) => l.storesYouFollow)),
            style: ref.localizedStyle(AgoraTokens.eyebrow10).copyWith(
                  color: theme.colorScheme.onSurface.withOpacity(0.55),
                ),
          ),
          const SizedBox(height: AgoraTokens.s10),
          const _FollowedStoresList(),
          const SizedBox(height: AgoraTokens.s26),
        ],
      ),
    );
  }

  IconData _tabIcon(FeedTab tab) {
    switch (tab) {
      case FeedTab.forYou:
        return Icons.auto_awesome_outlined;
      case FeedTab.following:
        return Icons.storefront_outlined;
      case FeedTab.topRanked:
        return Icons.leaderboard_outlined;
    }
  }

  String _tabLabel(FeedTab tab, AppLocalizations l) {
    switch (tab) {
      case FeedTab.forYou:
        return l.feedTabForYou;
      case FeedTab.following:
        return l.feedTabFollowing;
      case FeedTab.topRanked:
        return l.feedTabTopRanked;
    }
  }
}

/// One row of the rail's navigation. Selected is a filled-back row with a
/// hairline, the same treatment the mobile tab chips use — the rail is the
/// desktop form of that strip, not a different control.
class _RailNavItem extends ConsumerWidget {
  final IconData icon;
  final String label;
  final int? count;
  final bool selected;
  final VoidCallback onTap;

  const _RailNavItem({
    required this.icon,
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final onSurface = scheme.onSurface;
    // The prototype's rail item (`.fd-railitem`): muted until selected, then
    // the primary tint with a primary rule and primary label, the same
    // treatment the phone's tab chips get.
    final foreground = selected ? scheme.primary : scheme.onSurfaceVariant;

    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? scheme.primaryContainer : Colors.transparent,
        borderRadius: BorderRadius.circular(AgoraTokens.r12),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AgoraTokens.r12),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AgoraTokens.r12),
              border: Border.all(
                color: selected ? scheme.primary : Colors.transparent,
                width: AgoraTokens.hairlineWidth,
              ),
            ),
            // The row grows with the user's text scale rather than clipping,
            // and never sits under the spec's 38 minimum target.
            constraints: const BoxConstraints(minHeight: AgoraTokens.minTarget),
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: AgoraTokens.s10,
              vertical: 8,
            ),
            child: Row(
              children: <Widget>[
                Icon(icon, size: AgoraTokens.icon17, color: foreground),
                const SizedBox(width: AgoraTokens.s10),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ref.localizedStyle(AgoraTokens.label125).copyWith(
                          color: foreground,
                          fontWeight:
                              selected ? FontWeight.w600 : FontWeight.w500,
                        ),
                  ),
                ),
                if (count != null) ...<Widget>[
                  const SizedBox(width: 6),
                  Text(
                    '$count',
                    // Western digits at weight 900, per the spec's 1f page:
                    // counts and rank numerals do not take the locale's digits.
                    textDirection: TextDirection.ltr,
                    style: AgoraTokens.numerals(AgoraTokens.label115)
                        .copyWith(color: onSurface.withOpacity(0.55)),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The stores this user follows, by name.
///
/// `store_follows` stores ids, so this is the one place in the feed that has to
/// resolve them. The three states the Following tab distinguishes are the same
/// three here: signed out, not yet hydrated, and following nobody.
class _FollowedStoresList extends ConsumerWidget {
  const _FollowedStoresList();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final follows = ref.watch(storeFollowsProvider);

    if (!follows.isSignedIn) {
      return _RailNote(
        message: ref.l((l) => l.followingFeedSignedOut),
        onTap: () => context.push('/SignInPage'),
      );
    }

    // An empty set before the stream fires means "not loaded", not "follows
    // nobody" — saying the second would be a lie that lasts until it arrives.
    if (!follows.isHydrated) return const _RailSpinner();

    final storesAsync = ref.watch(followedStoresProvider);

    return storesAsync.when(
      skipLoadingOnReload: true,
      loading: () => const _RailSpinner(),
      // A failed lookup is not "you follow nobody". The rail says nothing
      // rather than asserting the wrong one of those two.
      error: (_, __) => const SizedBox.shrink(),
      data: (stores) {
        if (stores.isEmpty) {
          return _RailNote(
            message: ref.l((l) => l.followingFeedEmpty),
            onTap: () => context.push('/SearchScreen'),
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            for (final store in stores)
              _FollowedStoreRow(store: store),
          ],
        );
      },
    );
  }
}

class _FollowedStoreRow extends ConsumerWidget {
  final StoreModel store;

  const _FollowedStoreRow({required this.store});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    // The storefront route is keyed on the owner's profile, not on the store
    // id — the same target `rank_ladder` and the movers list open.
    final profileId = store.ownerId.trim();

    return InkWell(
      onTap:
          profileId.isEmpty ? null : () => openStorefront(context, profileId),
      borderRadius: BorderRadius.circular(AgoraTokens.r11),
      child: Padding(
        padding: const EdgeInsetsDirectional.symmetric(vertical: 6),
        child: Row(
          children: <Widget>[
            _StoreAvatar(store: store, size: AgoraTokens.avatar32),
            const SizedBox(width: AgoraTokens.s10),
            Expanded(
              child: Text(
                store.businessName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: ref
                    .localizedStyle(AgoraTokens.label125)
                    .copyWith(color: theme.colorScheme.onSurface),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Right rail ──────────────────────────────────────────────────────────────

/// Movement, then the stores that have not had a chance to move yet.
///
/// The movement panel is month-over-month and sits behind
/// `AppConfig.showMonthlyRankMovement`, off by founder decision M-15 (D-10c).
/// Off, the panel and its gap go and `monthlyMoversProvider` is never watched;
/// the panel's "Open the board" link stays, on its own, because it does not
/// depend on the movers query — and because `_NewStoresPanel` renders nothing
/// while it loads or when it is empty, which would otherwise leave this column
/// blank.
class _FeedRightRail extends StatelessWidget {
  const _FeedRightRail();

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (AppConfig.showMonthlyRankMovement) ...const <Widget>[
            _MovementPanel(),
            SizedBox(height: AgoraTokens.s18),
          ] else ...const <Widget>[
            _OpenBoardLink(),
            SizedBox(height: AgoraTokens.s18),
          ],
          const _NewStoresPanel(),
          const SizedBox(height: AgoraTokens.s26),
        ],
      ),
    );
  }
}

/// The spec draws this panel as "Moving now · last hour".
///
/// There is no hourly movement in this product and nothing that could produce
/// one: rank movement is derived from `ranking_snapshots`, which
/// `capture_monthly_ranking_snapshot()` writes once per calendar month. So the
/// panel is labelled with the window the data actually covers — the same copy
/// the Ranked board's movers section uses — rather than with a claim of
/// liveness the numbers cannot support.
///
/// Expect the explainer rather than rows today: `20260907_add_monthly_movers`
/// is still unapplied, so `get_monthly_movers` 404s and the repository returns
/// an empty list. That is the honest state, not a defect in this screen.
class _MovementPanel extends ConsumerWidget {
  const _MovementPanel();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // 'All' rather than the board's selected category: the feed is not filtered
    // by category, so neither is the movement beside it.
    final moversAsync = ref.watch(monthlyMoversProvider('All'));

    return _RailPanel(
      title: ref.l((l) => l.monthlyMovers),
      subtitle: ref.l((l) => l.monthlyMoversSubtitle),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          moversAsync.when(
            loading: () => const _RailSpinner(),
            // A read failure is indistinguishable to the user from "no movement
            // yet", and this is a secondary surface — the same quiet explainer
            // rather than an error they cannot act on.
            error: (_, __) => _RailNote(
              message: ref.l((l) => l.monthlyMoversEmpty),
            ),
            data: (movers) {
              if (movers.isEmpty) {
                return _RailNote(
                  message: ref.l((l) => l.monthlyMoversEmpty),
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  for (final mover in movers.take(4))
                    _MoverRow(mover: mover),
                ],
              );
            },
          ),
          const SizedBox(height: AgoraTokens.s10),
          // Shown in every state, because it does not depend on the movers
          // query: the board exists whether or not this month has movement.
          const _OpenBoardLink(),
        ],
      ),
    );
  }
}

/// "Open the board →". Inside the movement panel when monthly movement is
/// shown; on its own at the top of the rail when it is not.
class _OpenBoardLink extends ConsumerWidget {
  const _OpenBoardLink();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return InkWell(
      onTap: () => context.push('/Ranked'),
      borderRadius: BorderRadius.circular(AgoraTokens.r9),
      child: Padding(
        padding: const EdgeInsetsDirectional.symmetric(vertical: 6),
        child: Row(
          children: <Widget>[
            Flexible(
              child: Text(
                ref.l((l) => l.openTheBoard),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: ref
                    .localizedStyle(AgoraTokens.label125)
                    .copyWith(color: AgoraTokens.accentOn(context)),
              ),
            ),
            const SizedBox(width: 6),
            Icon(
              // Mirrors itself in Arabic: `matchTextDirection` is set on the
              // Material arrow icons, so "onward" points the way the page
              // reads.
              Icons.arrow_forward_rounded,
              size: AgoraTokens.icon15,
              color: AgoraTokens.accentOn(context),
            ),
          ],
        ),
      ),
    );
  }
}

class _MoverRow extends ConsumerWidget {
  final MonthlyMover mover;

  const _MoverRow({required this.mover});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final onSurface = theme.colorScheme.onSurface;
    final rawCategory = (mover.category ?? '').trim();
    final category = rawCategory.isEmpty
        ? ''
        : localizedCategoryTitle(AppLocalizations.of(context)!, rawCategory);

    return InkWell(
      onTap: mover.profileId.isEmpty
          ? null
          : () => openStorefront(context, mover.profileId),
      borderRadius: BorderRadius.circular(AgoraTokens.r11),
      child: Padding(
        padding: const EdgeInsetsDirectional.symmetric(vertical: 7),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    mover.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ref
                        .localizedStyle(AgoraTokens.label125)
                        .copyWith(color: onSurface),
                  ),
                  // The category line is dropped when the snapshot did not
                  // carry one, rather than printed as an empty row.
                  if (category.isNotEmpty)
                    Text(
                      category,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ref
                          .localizedStyle(AgoraTokens.body125)
                          .copyWith(color: onSurface.withOpacity(0.6)),
                    ),
                ],
              ),
            ),
            const SizedBox(width: AgoraTokens.s10),
            _RankTransition(
              previous: mover.previousRank,
              current: mover.currentRank,
              climbing: mover.isClimbing,
            ),
          ],
        ),
      ),
    );
  }
}

/// "#7 → #3".
///
/// The arrow is a widget, never part of a translated string: an arrow inside a
/// sentence ends up on the wrong side of it in Arabic, which is the bug screen
/// 2c had to fix. Here the row itself reverses in RTL — so the old rank stays
/// where reading starts — and the glyph mirrors with it.
class _RankTransition extends StatelessWidget {
  final int previous;
  final int current;
  final bool climbing;

  const _RankTransition({
    required this.previous,
    required this.current,
    required this.climbing,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // Success / danger by role (BRIEF 1d: movementUp/Down -> --success /
    // --danger). The two movement constants are dark-signage values: mint and
    // pale red are illegible as text on the light page.
    final movement =
        climbing ? theme.colorScheme.secondary : theme.colorScheme.error;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        _rankText(
          previous,
          AgoraTokens.numerals(AgoraTokens.label115).copyWith(
            color: theme.colorScheme.onSurface.withOpacity(0.5),
          ),
        ),
        const SizedBox(width: 5),
        Icon(
          // Mirrors itself in Arabic — `matchTextDirection` is set on the
          // Material arrows — and the row reverses with it, so the old rank
          // stays where reading starts.
          Icons.arrow_forward_rounded,
          size: AgoraTokens.icon13,
          color: movement,
        ),
        const SizedBox(width: 5),
        _rankText(
          current,
          AgoraTokens.numerals(AgoraTokens.label125).copyWith(color: movement),
        ),
      ],
    );
  }

  /// Forced LTR: `#` is a directionally neutral character, so in an Arabic
  /// paragraph "#3" would otherwise be laid out as "3#".
  Widget _rankText(int rank, TextStyle style) => Text(
        '#$rank',
        textDirection: TextDirection.ltr,
        style: style,
      );
}

/// "New stores worth a look" — the newest active stores, with the review count
/// they have so far and a follow chip that does the real thing.
///
/// Hidden entirely when there is nothing to show. An empty panel under a
/// heading that promises stores reads as breakage; a rail with one panel does
/// not.
class _NewStoresPanel extends ConsumerWidget {
  const _NewStoresPanel();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final storesAsync = ref.watch(newStoresProvider);
    // Filtered here rather than in the query, so following a store from this
    // panel does not re-run it.
    final followed = ref.watch(followedStoreIdsProvider);
    final viewerId =
        ref.watch(storeFollowsProvider.select((s) => s.userId ?? ''));

    final stores = storesAsync.maybeWhen(
      data: (all) => all
          .where((store) => !followed.contains(store.id))
          // Never offer a store owner their own shop with a Follow chip on it.
          // `stores.owner_id` is TEXT and may still hold a legacy Firebase UID
          // where the follow row's `user_id` is a `users.id` UUID, so this can
          // miss on an old store — it degrades to showing the row, which is
          // what it did before, rather than hiding the wrong one.
          .where((store) =>
              viewerId.isEmpty || store.ownerId.trim() != viewerId)
          .take(4)
          .toList(growable: false),
      orElse: () => const <StoreModel>[],
    );
    if (stores.isEmpty) return const SizedBox.shrink();

    return _RailPanel(
      title: ref.l((l) => l.newStoresWorthALook),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          for (final store in stores) _NewStoreRow(store: store),
        ],
      ),
    );
  }
}

class _NewStoreRow extends ConsumerWidget {
  final StoreModel store;

  const _NewStoreRow({required this.store});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final onSurface = theme.colorScheme.onSurface;
    final profileId = store.ownerId.trim();
    // `stores.categories` is a comma-separated list; only the first segment
    // is shown, localised, and 'All' is a filter value rather than a category.
    final firstCategory = store.categories.split(',').first.trim();
    final category = firstCategory.isEmpty || firstCategory == 'All'
        ? ''
        : localizedCategoryTitle(AppLocalizations.of(context)!, firstCategory);

    // "Fashion · 4 reviews so far", with either half dropped when the store
    // does not carry it. `stores.review_count` is maintained by the trigger in
    // 20260317_fix_top_ranks_and_rls, so the number is real.
    final reviews = ref.l(
      (l) => l.newStoreReviewsSoFar(store.reviewCount.toString()),
    );
    final meta = category.isEmpty ? reviews : '$category · $reviews';

    return InkWell(
      onTap:
          profileId.isEmpty ? null : () => openStorefront(context, profileId),
      borderRadius: BorderRadius.circular(AgoraTokens.r11),
      child: Padding(
        padding: const EdgeInsetsDirectional.symmetric(vertical: 7),
        child: Row(
          children: <Widget>[
            _StoreAvatar(store: store, size: AgoraTokens.avatar32),
            const SizedBox(width: AgoraTokens.s10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    store.businessName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ref
                        .localizedStyle(AgoraTokens.label125)
                        .copyWith(color: onSurface),
                  ),
                  Text(
                    meta,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ref
                        .localizedStyle(AgoraTokens.body125)
                        .copyWith(color: onSurface.withOpacity(0.6)),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AgoraTokens.s10),
            FollowStoreButton(storeId: store.id),
          ],
        ),
      ),
    );
  }
}

// ── Rail furniture ──────────────────────────────────────────────────────────

/// A rail panel in the redesign's flat card (`.fd-panel`): pad 16, the card
/// surface, a 1px `outlineVariant` rule, r16.
class _RailPanel extends ConsumerWidget {
  final String title;
  final String? subtitle;
  final Widget child;

  const _RailPanel({
    required this.title,
    this.subtitle,
    required this.child,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(AgoraTokens.s16),
      // The prototype's `.fd-panel`: card surface, 1px `outlineVariant`, r16.
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AgoraTokens.r16),
        border: Border.all(
          color: theme.colorScheme.outlineVariant,
          width: AgoraTokens.hairlineWidth,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            title,
            style: ref
                .localizedStyle(AgoraTokens.title14)
                .copyWith(color: theme.colorScheme.onSurface),
          ),
          if (subtitle != null) ...<Widget>[
            const SizedBox(height: 2),
            Text(
              subtitle!,
              style: ref.localizedStyle(AgoraTokens.body125).copyWith(
                    color: theme.colorScheme.onSurface.withOpacity(0.6),
                  ),
            ),
          ],
          const SizedBox(height: AgoraTokens.s10),
          child,
        ],
      ),
    );
  }
}

/// A quiet sentence in a rail — an empty state or an explainer. Tappable when
/// there is something to do about it.
class _RailNote extends ConsumerWidget {
  final String message;
  final VoidCallback? onTap;

  const _RailNote({required this.message, this.onTap});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    final text = Text(
      message,
      style: ref.localizedStyle(AgoraTokens.body125).copyWith(
            color: theme.colorScheme.onSurface.withOpacity(0.6),
          ),
    );

    if (onTap == null) return text;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AgoraTokens.r11),
      child: Padding(
        padding: const EdgeInsetsDirectional.symmetric(vertical: 4),
        child: text,
      ),
    );
  }
}

class _RailSpinner extends StatelessWidget {
  const _RailSpinner();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: AgoraTokens.s14),
      child: Center(
        child: SizedBox(
          width: AgoraTokens.icon18,
          height: AgoraTokens.icon18,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      ),
    );
  }
}

/// The store's photograph, or its monogram — never a stand-in logo.
class _StoreAvatar extends StatelessWidget {
  final StoreModel store;
  final double size;

  const _StoreAvatar({required this.store, required this.size});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final photo = store.photoUrl.trim();
    final name = store.businessName.trim();
    // `characters.first`, not `runes.first`: a name opening with an emoji or a
    // combining mark is one grapheme cluster over several runes, and taking the
    // first rune alone splits it into mojibake.
    final monogram =
        name.isEmpty ? '' : name.characters.first.toUpperCase();

    // One mark for every state that is not a loaded photograph. The error and
    // loading states used to be a bare grey disc, so a store whose photo URL
    // was dead lost its identity here while the same store kept its monogram
    // everywhere else — and a blank disc reads as the feed being broken.
    // On the store's first category's tint, as every business avatar in the
    // redesign (`.ma-avatar--biz`).
    final Widget fallback = Container(
      color: categoryTintOf(context, store.categories.split(',').first.trim()),
      alignment: Alignment.center,
      child: Text(
        monogram,
        // A monogram is a mark, not prose: it keeps its size at any
        // text scale, and it is the store's own initial rather than
        // an invented glyph.
        textScaler: TextScaler.noScaling,
        style: AgoraTokens.title14.copyWith(
          color: theme.colorScheme.onSurface,
        ),
      ),
    );

    return ClipOval(
      child: SizedBox(
        width: size,
        height: size,
        child: photo.isEmpty
            ? fallback
            // Store photos are often full camera images: decoded at the
            // avatar's box, not at 4608 px. See `remote_image_decode.dart`.
            : CachedNetworkImage(
                imageUrl: photo,
                width: size,
                height: size,
                fit: BoxFit.cover,
                memCacheWidth: coverDecodeWidth(context, size, size),
                imageRenderMethodForWeb: remoteImageWebRender,
                placeholder: (context, url) => fallback,
                errorWidget: (context, url, error) => fallback,
              ),
      ),
    );
  }
}
