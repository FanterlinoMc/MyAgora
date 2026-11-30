// The side nav — spec 3c, "Side nav 236 w · rows pad 10/11 r10 · icon 19".
//
// OWN-WORLD (redesign 2026-11-22, `owner-insights.html` and the prototype's
//   owner side nav): a white rail (`surfaceContainerLow`) with a 1px
//   `outlineVariant` edge on its end side, theme roles throughout; the
//   selected row is the plum tint. The rows the prototype's owner nav names
//   (Page · What you offer · Orders · Insights) come first, in its order and
//   with its labels (Page · What you offer · Orders · Posts & chat ·
//   Insights): the store form (labelled "Edit store", `ownerEditStore`, as
//   the owner header names it; the owner nav's Page is the storefront), What
//   you offer the product manager
//   (`/EditProduct`, owner-scoped via `productRow`), Posts & chat the owner's
//   posts and conversations (`/OwnerPosts`, `owner_posts_page.dart`, which
//   draws this rail too, with its own row selected), Insights this dashboard.
//   The live rows the owner nav does not name (Reviews, Analytics, Tables)
//   follow.
// OWNER MODE (2026-11-30): the rail is drawn only OUTSIDE owner mode. In it,
//   `OwnerChrome` draws the shell's owner side nav around `/Dashboard` and
//   `/OwnerPosts`, both pages skip this rail, and 3c's masthead takes
//   Reviews, Analytics and Tables.
// HONESTY: Every row goes somewhere that exists and works for this owner.
//   · Products — `/ProductView` watches `allProductsStreamProvider`, the whole
//     marketplace's catalogue, not this store's, so it is not drawn. "What
//     you offer" opens the owner-scoped manager instead.
//   Tables is gated on the store's own category, exactly as 2h's action grid
//   gates it. Analytics is not in the spec's nav but is kept: 2h's grid offers
//   it, and dropping it here would make desktop the one place an owner could
//   not reach their own numbers.

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../Models/store.dart';
import '../../../Widgets/design_tokens.dart';
import '../../../config/app_config.dart';
import '../../../helpers/localization_helper.dart';
import '../../../helpers/remote_image_decode.dart';
import '../../../l10n/app_localizations.dart';
import '../../pages/StoerViews/components/store_profile_data.dart';
import '../../pages/explore/category_theme.dart' show localizedCategoryTitle;
import '../components/dashboard_data.dart';
import '../components/owner_chrome.dart';

/// Spec 3c: "rows pad 10/11" — 10 vertical, 11 horizontal, the
/// vertical/horizontal reading `store_stat_tiles.dart` gives "pad 11/12".
const double _rowPadVertical = AgoraTokens.s10;
const double _rowPadHorizontal = 11;

/// Identity tile at the top of the rail. The spec does not measure it; 42 is
/// the smallest logo tile on the scale, one step under 2h's 46 header tile,
/// because here it sits beside two lines of text in a 236 column rather than
/// anchoring a full-width band.
const double _logoTile = AgoraTokens.logoTile42;

/// The owner screens that draw this rail, so it can mark where the owner is.
enum DashboardNavDestination { insights, posts }

class DashboardDesktopNav extends ConsumerWidget {
  final StoreModel? store;

  /// Orders still open, or null when the stream has not answered. Drives the
  /// Orders row's count, which is dropped rather than shown as a zero nobody
  /// counted.
  final int? openOrders;

  /// The screen drawing the rail; its row is selected and inert.
  final DashboardNavDestination current;

  const DashboardDesktopNav({
    super.key,
    required this.store,
    required this.openOrders,
    this.current = DashboardNavDestination.insights,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final resolved = store;
    final onPosts = current == DashboardNavDestination.posts;

    final rows = <_NavRow>[
      // The spec's "Settings", then 2h's "Edit profile": the store's own
      // page and form (`/Settings` is the app's settings, not the store's).
      // "Edit store", not "Page": in the owner nav Page is the storefront,
      // and this row opens the form (audit C1, one name per destination).
      _NavRow(
        icon: Icons.storefront_outlined,
        label: l10n.ownerEditStore,
        onTap: () => context.push('/EditStoreProfilePage'),
      ),
      // The owner's own catalogue: `productRow` reads the signed-in owner's
      // store, never the marketplace (unlike the retired `/ProductView`).
      _NavRow(
        icon: Icons.inventory_2_outlined,
        label: l10n.ownerNavOffer,
        onTap: () => context.push('/EditProduct'),
      ),
      _NavRow(
        icon: Icons.receipt_long_outlined,
        label: l10n.orders,
        badge: (openOrders ?? 0) > 0 ? openOrders : null,
        onTap: () => context.push('/OrderPage'),
      ),
      _NavRow(
        icon: Icons.forum_outlined,
        label: l10n.ownerPostsTitle,
        selected: onPosts,
        onTap: onPosts ? null : () => context.push('/OwnerPosts'),
      ),
      _NavRow(
        icon: Icons.insights_outlined,
        label: l10n.ownerNavInsights,
        selected: !onPosts,
        // `/OwnerPosts` is opened from this dashboard (this rail, 2h's grid),
        // so going back is a pop; a cold link to it has nothing beneath and
        // goes to the dashboard instead.
        onTap: !onPosts
            ? null
            : () {
                if (Navigator.of(context).canPop()) {
                  Navigator.of(context).pop();
                } else {
                  context.go('/Dashboard');
                }
              },
      ),
      // The store's own reviews — screen 2c, keyed on the store id. Only once
      // the store has resolved; a row that opens an empty store id's reviews
      // would render somebody's empty state.
      _NavRow(
        icon: Icons.reviews_outlined,
        label: l10n.reviews,
        onTap: resolved == null
            ? null
            : () => context.pushNamed(
                  'storeReviews',
                  pathParameters: <String, String>{'storeId': resolved.id},
                ),
      ),
      // `/AnalyticsDashboard` reads its store id from `extra` and renders a
      // sign-in frame when that is empty — the same gate 2h applies.
      _NavRow(
        icon: Icons.bar_chart_rounded,
        label: l10n.dashboardAnalytics,
        onTap: resolved == null
            ? null
            : () => context.push('/AnalyticsDashboard', extra: resolved.id),
      ),
      if (resolved != null && dashboardHasInStoreService(resolved))
        _NavRow(
          icon: Icons.table_restaurant_outlined,
          label: l10n.dashboardTables,
          onTap: () => context.push('/ManageTables'),
        ),
    ];

    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      width: AgoraTokens.webSideNavWidth,
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLow,
        border: BorderDirectional(
          end: BorderSide(
            color: colorScheme.outlineVariant,
            width: AgoraTokens.hairlineWidth,
          ),
        ),
      ),
      // A column that holds its bottom row at the foot of the viewport, and
      // scrolls instead of overflowing when a raised text scale makes the
      // rows taller than a short window.
      child: CustomScrollView(
        slivers: <Widget>[
          SliverFillRemaining(
            hasScrollBody: false,
            child: Padding(
              padding: const EdgeInsetsDirectional.all(AgoraTokens.s18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  const _Wordmark(),
                  const SizedBox(height: AgoraTokens.s22),
                  _Identity(store: resolved),
                  const SizedBox(height: AgoraTokens.s22),
                  for (final row in rows) ...<Widget>[
                    row,
                    const SizedBox(height: 4),
                  ],
                  const Spacer(),
                  const SizedBox(height: AgoraTokens.s18),
                  _NavRow(
                    icon: Icons.shopping_bag_outlined,
                    label: l10n.navBackToShopping,
                    // Leaves owner mode, then lands on the shopper shell,
                    // the same as 2h's header and the owner strip: pops to
                    // the shell beneath, or `go('/')` on a cold link.
                    onTap: () => leaveOwnerMode(context, ref),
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

/// "Agora" over "BUSINESS MODE".
class _Wordmark extends ConsumerWidget {
  const _Wordmark();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(
          AppConfig.appName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          // The wordmark is Latin in both languages, so it keeps its Latin
          // size rather than taking the Arabic step down.
          style: AgoraTokens.title20.copyWith(
            color: colorScheme.onSurface,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          // Sentence case, as the redesign's eyebrows.
          l10n.dashboardModeEyebrow,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: ref.localizedStyle(AgoraTokens.label12).copyWith(
                color: colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ),
        ),
      ],
    );
  }
}

/// Logo · store name · "Fashion · Zamalek".
class _Identity extends ConsumerWidget {
  final StoreModel? store;

  const _Identity({required this.store});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    final resolved = store;
    final name = resolved == null ? '' : resolved.businessName.trim();
    final meta = resolved == null
        ? ''
        : <String>[
            if (storePrimaryCategory(resolved).isNotEmpty)
              localizedCategoryTitle(l10n, storePrimaryCategory(resolved)),
            if (storePlace(resolved).isNotEmpty) storePlace(resolved),
          ].join(' · ');

    return Row(
      children: <Widget>[
        _LogoTile(store: resolved),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                name.isEmpty ? l10n.dashboardYourStore : name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: ref
                    .localizedStyle(AgoraTokens.title14)
                    .copyWith(color: colorScheme.onSurface),
              ),
              if (meta.isNotEmpty) ...<Widget>[
                const SizedBox(height: 2),
                Text(
                  meta,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ref
                      .localizedStyle(AgoraTokens.label115)
                      .copyWith(color: colorScheme.onSurfaceVariant),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// The store's photograph, or its initial — never a stock storefront.
class _LogoTile extends StatelessWidget {
  final StoreModel? store;

  const _LogoTile({required this.store});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final resolved = store;
    final url = resolved?.photoUrl.trim() ?? '';
    final initial = resolved == null ? '' : dashboardMonogram(resolved);

    // The mint tint; the redesign wants the category's tint, which has no
    // role yet.
    final Widget fallback = Container(
      color: colorScheme.secondaryContainer,
      alignment: Alignment.center,
      child: initial.isEmpty
          ? Icon(
              Icons.storefront_outlined,
              size: AgoraTokens.icon19,
              color: colorScheme.onSecondaryContainer,
            )
          : Text(
              initial,
              // A mark, not prose: it cannot burst a 42px tile at any scale.
              textScaler: TextScaler.noScaling,
              style: AgoraTokens.title17
                  .copyWith(color: colorScheme.onSecondaryContainer),
            ),
    );

    return SizedBox(
      width: _logoTile,
      height: _logoTile,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AgoraTokens.r12),
        child: url.isEmpty
            ? fallback
            : CachedNetworkImage(
                imageUrl: url,
                fit: BoxFit.cover,
                // Decoded at the tile, not at camera size. See
                // `remote_image_decode.dart`.
                memCacheWidth: coverDecodeWidth(context, _logoTile, _logoTile),
                imageRenderMethodForWeb: remoteImageWebRender,
                placeholder: (_, __) => fallback,
                errorWidget: (_, __, ___) => fallback,
              ),
      ),
    );
  }
}

/// One row: a 19px glyph, the label, and an optional count.
///
/// The selected row is the plum tint with plum content (`primaryContainer`
/// / `onPrimaryContainer`), as the redesign's selected side-nav item; the
/// page's one filled plum is the masthead's Add product.
class _NavRow extends ConsumerWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final int? badge;

  /// Null on the selected row (it is where you are) and on a row whose
  /// destination is still resolving.
  final VoidCallback? onTap;

  const _NavRow({
    required this.icon,
    required this.label,
    this.selected = false,
    this.badge,
    this.onTap,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    final enabled = selected || onTap != null;
    final ink = selected
        ? colorScheme.onPrimaryContainer
        : (enabled
            ? colorScheme.onSurface
            : colorScheme.onSurfaceVariant.withOpacity(0.6));

    return Semantics(
      button: !selected,
      selected: selected,
      enabled: enabled,
      label: badge == null
          ? label
          : '$label, ${l10n.dashboardOpenOrders(dashboardCount(badge!))}',
      excludeSemantics: true,
      child: Material(
        color: selected ? colorScheme.primaryContainer : Colors.transparent,
        borderRadius: BorderRadius.circular(AgoraTokens.r10),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: selected ? null : onTap,
          child: Padding(
            padding: const EdgeInsetsDirectional.symmetric(
              vertical: _rowPadVertical,
              horizontal: _rowPadHorizontal,
            ),
            child: Row(
              children: <Widget>[
                Icon(icon, size: AgoraTokens.icon19, color: ink),
                const SizedBox(width: 11),
                Expanded(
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
                if (badge != null) ...<Widget>[
                  const SizedBox(width: 8),
                  _CountBadge(count: badge!),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The plum tint with plum content: a highlight, not a second filled plum.
class _CountBadge extends StatelessWidget {
  final int count;

  const _CountBadge({required this.count});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return MediaQuery.withNoTextScaling(
      child: Container(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: 7,
          vertical: 2,
        ),
        decoration: BoxDecoration(
          color: colorScheme.primaryContainer,
          borderRadius: BorderRadius.circular(AgoraTokens.pill),
          border: Border.all(color: colorScheme.primary),
        ),
        child: Text(
          dashboardCount(count),
          textDirection: TextDirection.ltr,
          maxLines: 1,
          style: AgoraTokens.numerals(AgoraTokens.label12)
              .copyWith(color: colorScheme.onPrimaryContainer),
        ),
      ),
    );
  }
}
