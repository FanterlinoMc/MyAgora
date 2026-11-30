// RUN THE STORE — spec 2h, "Action grid 3-col gap 10 · pad 13/10 · r14 ·
// icon 20".
//
// HONESTY: Every tile here goes to a route that exists and works for this
//   owner. Tables is gated on the store's own category rather than on
//   `cacheState.randomMap`, which the old dashboard read — that is a UI cache
//   of the last map the user looked at, so an owner arriving by a different
//   path lost their POS and a shopper's stale cache could have shown it. The
//   Analytics tile is *un*gated, because `getStoreAnalytics` filters on
//   `store_id` alone and answers for any store that has orders; the old screen
//   gated it on the same stale cache and hid working analytics from every
//   non-café owner.
//   The Orders tile carries a count of the orders still open. When that count
//   cannot be sourced the tile keeps its label and drops the badge, rather
//   than showing a zero nobody counted.
// OWNER MODE (2026-11-30, audit C1/C5): inside `OwnerChrome` the owner bar
//   under this page already has What you offer, Orders (with the same count)
//   and Posts & chat, so the grid keeps only what the bar lacks. Reviews is a
//   tile in both modes: before this a phone owner reached their reviews only
//   through their Page. The store form is "Edit store" (`ownerEditStore`),
//   the owner header's word for it.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../Models/store.dart';
import '../../../Widgets/design_tokens.dart';
import '../../../helpers/localization_helper.dart';
import '../../../l10n/app_localizations.dart';
import 'dashboard_data.dart';
import 'owner_chrome.dart';

/// Spec 2h: "3-col gap 10 · pad 13/10 · r14 · icon 20". The padding is read as
/// vertical/horizontal, the reading `store_stat_tiles.dart` gives the spec's
/// "pad 11/12".
const double _gridGap = AgoraTokens.s10;
const double _tilePadVertical = 13;
const double _tilePadHorizontal = AgoraTokens.s10;
const int _columns = 3;

/// The things an owner does: nine, or eight for a store with no counter
/// service; in owner mode six or five, without the bar's three.
class DashboardActions extends ConsumerWidget {
  final StoreModel? store;

  /// Orders still open, or null when the stream has not answered.
  final int? openOrders;

  const DashboardActions({
    super.key,
    required this.store,
    required this.openOrders,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final resolved = store;
    // The owner bar is under this page: leave its destinations to it.
    final bool inOwnerChrome = OwnerChromeScope.isActive(context);

    final actions = <_Action>[
      _Action(
        icon: Icons.add_box_outlined,
        label: l10n.dashboardAddProduct,
        // The label promises the add form. It opened the product manager
        // (`/EditProduct`). `/AddProduct`'s route gate sends an owner with no
        // store to business setup and one with no groups to `/ProductType`,
        // and the form pushes the manager after a save, as the manager's own
        // Add button leads back here.
        route: '/AddProduct',
      ),
      // The owner's own catalogue, as the desktop rail's row and the owner
      // bar have it. Without this tile a phone owner on this screen had no way
      // to their products except listing a new one.
      if (!inOwnerChrome)
        _Action(
          icon: Icons.inventory_2_outlined,
          label: l10n.ownerNavOffer,
          route: '/EditProduct',
        ),
      if (!inOwnerChrome)
        _Action(
          icon: Icons.receipt_long_outlined,
          label: l10n.orders,
          route: '/OrderPage',
          // Nought open orders is a real and useful answer, but it is not
          // worth a badge — the badge exists to pull an owner toward work
          // waiting for them, and there is none.
          badge: (openOrders ?? 0) > 0 ? openOrders : null,
        ),
      _Action(
        icon: Icons.post_add_outlined,
        label: l10n.dashboardNewPost,
        route: '/AddPost',
      ),
      // The owner's own posts (edit caption, delete) and their customers'
      // conversations: `owner_posts_page.dart`. Beside New post rather than
      // replacing it, so writing a post stays one tap.
      if (!inOwnerChrome)
        _Action(
          icon: Icons.forum_outlined,
          label: l10n.ownerPostsTitle,
          route: '/OwnerPosts',
        ),
      _Action(
        icon: Icons.insights_outlined,
        label: l10n.dashboardAnalytics,
        // `/AnalyticsDashboard` reads its store id from `extra`, and renders
        // its own "sign in to view analytics" frame when that is empty. The
        // tile is therefore only offered once the owner's store has resolved.
        route: resolved == null ? null : '/AnalyticsDashboard',
        extra: resolved?.id,
      ),
      // The store's own reviews (screen 2c, the `storeReviews` route), as
      // the desktop rail and 3c's masthead offer them. Only once the store
      // has resolved: an empty id would open nobody's reviews.
      _Action(
        icon: Icons.reviews_outlined,
        label: l10n.reviews,
        route: resolved == null || resolved.id.isEmpty
            ? null
            : '/store/${resolved.id}/reviews',
      ),
      _Action(
        icon: Icons.storefront_outlined,
        label: l10n.ownerEditStore,
        route: '/EditStoreProfilePage',
      ),
      if (resolved != null && dashboardHasInStoreService(resolved))
        _Action(
          icon: Icons.table_restaurant_outlined,
          label: l10n.dashboardTables,
          route: '/ManageTables',
        ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        // Sentence case, as the redesign's `.oi-eyebrow`.
        Text(
          l10n.dashboardRunTheStore,
          style: ref.localizedStyle(AgoraTokens.label12).copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ),
        ),
        const SizedBox(height: 12),
        // Rows of three rather than a `GridView`: the grid is short and known,
        // and a sliver inside a scrolling column would need a height this
        // screen cannot predict once labels wrap at a raised text scale. Each
        // row is equalised to its own tallest tile, so a row containing a
        // two-line label does not stretch the rows above it.
        for (var start = 0; start < actions.length; start += _columns) ...[
          if (start > 0) const SizedBox(height: _gridGap),
          _ActionRow(
            actions: actions.sublist(
              start,
              (start + _columns).clamp(0, actions.length),
            ),
          ),
        ],
      ],
    );
  }
}

/// One row of up to three, always divided into three columns.
///
/// A trailing row of one keeps two empty columns rather than stretching that
/// tile across the page: a wide "Tables" under three narrow tiles would read
/// as a different, more important kind of control than it is.
class _ActionRow extends StatelessWidget {
  final List<_Action> actions;

  const _ActionRow({required this.actions});

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          for (var column = 0; column < _columns; column++) ...<Widget>[
            if (column > 0) const SizedBox(width: _gridGap),
            Expanded(
              child: column < actions.length
                  ? _ActionTile(action: actions[column])
                  : const SizedBox.shrink(),
            ),
          ],
        ],
      ),
    );
  }
}

class _Action {
  final IconData icon;
  final String label;

  /// Null disables the tile — used only while the owner's store row is still
  /// resolving, never as a permanent state.
  final String? route;
  final Object? extra;
  final int? badge;

  const _Action({
    required this.icon,
    required this.label,
    required this.route,
    this.extra,
    this.badge,
  });
}

/// One tile: a 20px glyph, an optional count beside it, and the label.
class _ActionTile extends ConsumerWidget {
  final _Action action;

  const _ActionTile({required this.action});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final enabled = action.route != null;
    final onSurface = enabled
        ? theme.colorScheme.onSurface
        : theme.colorScheme.onSurfaceVariant.withOpacity(0.5);
    // Redesign `.oi-act .ma-icon`: the glyph is plum on a white card.
    final glyphColor = enabled
        ? theme.colorScheme.primary
        : theme.colorScheme.onSurfaceVariant.withOpacity(0.5);

    return Semantics(
      button: true,
      enabled: enabled,
      label: action.badge == null
          ? action.label
          : '${action.label}, ${AppLocalizations.of(context)!.dashboardOpenOrders(
              dashboardCount(action.badge!),
            )}',
      excludeSemantics: true,
      child: Material(
        // Redesign `.oi-act`: a flat white card with a 1px line.
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AgoraTokens.r14),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: enabled
              ? () => context.push(action.route!, extra: action.extra)
              : null,
          child: Container(
            constraints: const BoxConstraints(
              minHeight: AgoraTokens.primaryButtonMin,
            ),
            padding: const EdgeInsetsDirectional.symmetric(
              vertical: _tilePadVertical,
              horizontal: _tilePadHorizontal,
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AgoraTokens.r14),
              border: Border.all(
                color: theme.colorScheme.outlineVariant,
                width: AgoraTokens.hairlineWidth,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Icon(action.icon, size: AgoraTokens.icon20, color: glyphColor),
                    if (action.badge != null) ...<Widget>[
                      const SizedBox(width: 6),
                      Flexible(child: _CountBadge(count: action.badge!)),
                    ],
                  ],
                ),
                const SizedBox(height: 9),
                Text(
                  action.label,
                  // Two lines, because at a 320-wide frame a column is about
                  // 68px of inner width and "Edit profile" does not fit one
                  // line there — nor does "تعديل الملف" beside it. The row is
                  // equalised to the tallest tile, so a wrapped label lifts
                  // its neighbours rather than clipping.
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: ref
                      .localizedStyle(AgoraTokens.label125)
                      .copyWith(color: onSurface),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The count of orders still open, beside the glyph.
///
/// The plum tint with plum content (`primaryContainer` /
/// `onPrimaryContainer`): a highlight, not a second filled plum.
class _CountBadge extends StatelessWidget {
  final int count;

  const _CountBadge({required this.count});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return MediaQuery.withNoTextScaling(
      child: Container(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: 6,
          vertical: 2,
        ),
        decoration: BoxDecoration(
          color: colorScheme.primaryContainer,
          borderRadius: BorderRadius.circular(AgoraTokens.r6),
        ),
        child: Text(
          dashboardCount(count),
          textDirection: TextDirection.ltr,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AgoraTokens.numerals(AgoraTokens.label12)
              .copyWith(color: colorScheme.onPrimaryContainer),
        ),
      ),
    );
  }
}
