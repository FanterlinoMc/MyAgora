// The navy header — spec 2h, "Navy header pad 16/18/18 · logo 46 r13".
//
// OWN-WORLD: navy in both themes, like screen 1a's signage band and 1d's store
//   card, and for the same reason — this band is the sign over the door of the
//   owner's own shop, and a sign does not change colour when the room does.
//   Content on it uses the `ink` roles and the raw `accent`, whose contrast is
//   measured against navy; `accentOn(context)` resolves to #0166A0 in light and
//   would die here. Everything below the band is on the themed page and uses
//   `hairlineOn(context)` instead.
// HONESTY: "Switch to shopping" leaves the dashboard — that is all it claims,
//   and that is exactly what it does. There is no reversible role switch in
//   this codebase (screen 2g established this), so the control is a way out of
//   a pushed route, not a toggle pretending to change who you are.

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../Models/store.dart';
import '../../../Widgets/design_tokens.dart';
import '../../../helpers/localization_helper.dart';
import '../../../helpers/remote_image_decode.dart';
import '../../../l10n/app_localizations.dart';
import '../../pages/StoerViews/components/store_profile_data.dart';
import '../../pages/explore/category_theme.dart' show localizedCategoryTitle;
import 'dashboard_data.dart';

/// Spec 2h: "Navy header pad 16/18/18" — 16 above the eyebrow, 18 at the
/// sides, 18 below the identity row. Read as top/horizontal/bottom, the way
/// `store_stat_tiles.dart` reads the spec's "pad 11/12" as vertical/horizontal.
const double _headerPadTop = AgoraTokens.s16;
const double _headerPadHorizontal = AgoraTokens.s18;
const double _headerPadBottom = AgoraTokens.s18;

/// BUSINESS MODE · Switch to shopping, then the store's own identity.
class DashboardHeader extends ConsumerWidget {
  final StoreModel? store;

  const DashboardHeader({super.key, required this.store});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // The band runs under the status bar, so its own padding has to clear it.
    final topInset = MediaQuery.paddingOf(context).top;

    return Container(
      width: double.infinity,
      color: AgoraTokens.navy,
      padding: EdgeInsetsDirectional.fromSTEB(
        _headerPadHorizontal,
        _headerPadTop + topInset,
        _headerPadHorizontal,
        _headerPadBottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const _ModeRow(),
          const SizedBox(height: AgoraTokens.s14),
          _IdentityRow(store: store),
        ],
      ),
    );
  }
}

/// The eyebrow and the way out.
class _ModeRow extends ConsumerWidget {
  const _ModeRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;

    // Both children are flexible and the row is `spaceBetween`, which is what
    // keeps this row from being the screen's RenderFlex overflow. With the
    // eyebrow `Expanded` and the button unconstrained, the button's intrinsic
    // width wins the layout: at a 320 frame and a raised text scale "Switch to
    // shopping" alone wants more than the 284 available, the eyebrow is handed
    // zero, and the row bursts. Flexible on both means each shrinks and
    // ellipsizes instead, and `spaceBetween` still parks the button on the
    // reading edge at 424 where both fit at their natural size.
    //
    // 2:3 rather than 1:1 because the two are not equals — "Switch to
    // shopping" is a control and must stay readable at 320, while the eyebrow
    // beside it is a label that can afford to clip.
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: <Widget>[
        Flexible(
          flex: 2,
          child: Text(
            // Arabic is not a bicameral script, so it is left as written.
            AgoraTokens.isArabic(context)
                ? l10n.dashboardModeEyebrow
                : l10n.dashboardModeEyebrow.toUpperCase(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: ref
                .localizedStyle(AgoraTokens.eyebrow10)
                .copyWith(color: AgoraTokens.accent),
          ),
        ),
        const SizedBox(width: AgoraTokens.s10),
        const Flexible(flex: 3, child: _LeaveBusinessMode()),
      ],
    );
  }
}

/// Back to shopping.
///
/// Pops when there is something beneath — the ordinary path, in from the You
/// tab's Business row. `/Dashboard` is also directly routable, and on a cold
/// open there is nothing to pop to, so it goes home instead. That is the same
/// pair of real outcomes screen 2b's cover back button carries; a pop-only
/// version would be dead on the deep link.
class _LeaveBusinessMode extends ConsumerWidget {
  const _LeaveBusinessMode();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;

    return Semantics(
      button: true,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(AgoraTokens.r11),
        child: InkWell(
          onTap: () {
            if (Navigator.of(context).canPop()) {
              Navigator.of(context).pop();
            } else {
              context.go('/');
            }
          },
          borderRadius: BorderRadius.circular(AgoraTokens.r11),
          child: Container(
            constraints: const BoxConstraints(minHeight: AgoraTokens.minTarget),
            padding: const EdgeInsetsDirectional.symmetric(horizontal: 11),
            alignment: AlignmentDirectional.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AgoraTokens.r11),
              // A plain hairline, not `hairlineOn(context)`: this rule sits on
              // navy signage, which is the surface that overlay was drawn for.
              border: Border.all(
                color: AgoraTokens.hairline,
                width: AgoraTokens.hairlineWidth,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Flexible(
                  child: Text(
                    l10n.dashboardSwitchToShopping,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ref
                        .localizedStyle(AgoraTokens.label12)
                        .copyWith(color: AgoraTokens.ink),
                  ),
                ),
                const SizedBox(width: 6),
                // Declared `matchTextDirection: true`, so it points the way the
                // reader is going in both languages.
                const Icon(
                  Icons.arrow_forward_rounded,
                  size: AgoraTokens.icon15,
                  color: AgoraTokens.inkMuted,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Logo · store name · "Fashion · Zamalek".
class _IdentityRow extends ConsumerWidget {
  final StoreModel? store;

  const _IdentityRow({required this.store});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final resolved = store;

    // The store row arrives a beat after the page. Until it does the row holds
    // its height with the tile alone rather than printing a placeholder name.
    final name = resolved == null ? '' : resolved.businessName.trim();
    final meta = resolved == null ? '' : _headerMeta(l10n, resolved);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: <Widget>[
        _LogoTile(store: resolved),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                name.isEmpty ? l10n.dashboardYourStore : name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: ref
                    .localizedStyle(AgoraTokens.title17)
                    .copyWith(color: AgoraTokens.ink),
              ),
              if (meta.isNotEmpty) ...<Widget>[
                const SizedBox(height: 3),
                Text(
                  meta,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ref
                      .localizedStyle(AgoraTokens.label115)
                      .copyWith(color: AgoraTokens.inkMuted),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  /// "Fashion · Zamalek", with either part absent when the store never
  /// recorded it.
  ///
  /// Deliberately shorter than `storeMetaLine`, which also appends
  /// `working_hours` verbatim. That belongs on the public profile, where a
  /// shopper is asking whether the store is open; the owner already knows
  /// their own hours, and the free-text field is arbitrarily long beside a
  /// 46px tile.
  String _headerMeta(AppLocalizations l10n, StoreModel store) {
    final category = storePrimaryCategory(store);
    return <String>[
      if (category.isNotEmpty) localizedCategoryTitle(l10n, category),
      if (storePlace(store).isNotEmpty) storePlace(store),
    ].join(' · ');
  }
}

/// 46 square, r13 — the store's photograph, or its initial.
///
/// The monogram rather than a generic storefront glyph, and on navy rather
/// than on the category tint `StorefrontFrontage` paints: that placeholder
/// blends against `colorScheme.surfaceContainerHighest`, which is a light tile
/// in the light theme and would sit on this navy band as a bright hole.
class _LogoTile extends StatelessWidget {
  final StoreModel? store;

  const _LogoTile({required this.store});

  @override
  Widget build(BuildContext context) {
    final resolved = store;
    final url = resolved?.photoUrl.trim() ?? '';
    final initial = resolved == null ? '' : dashboardMonogram(resolved);

    final Widget fallback = Container(
      color: AgoraTokens.accent.withOpacity(0.14),
      alignment: Alignment.center,
      child: initial.isEmpty
          ? const Icon(
              Icons.storefront_outlined,
              size: AgoraTokens.icon21,
              color: AgoraTokens.inkMuted,
            )
          : Text(
              initial,
              // A monogram is a mark, not prose: it keeps its size at any text
              // scale so it cannot burst a 46px tile.
              textScaler: TextScaler.noScaling,
              style: AgoraTokens.title20.copyWith(color: AgoraTokens.accent),
            ),
    );

    return SizedBox(
      width: AgoraTokens.logoTile46,
      height: AgoraTokens.logoTile46,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AgoraTokens.r13),
        child: url.isEmpty
            ? fallback
            : CachedNetworkImage(
                imageUrl: url,
                fit: BoxFit.cover,
                // Decoded at the tile, not at camera size. See
                // `remote_image_decode.dart`.
                memCacheWidth: coverDecodeWidth(
                  context,
                  AgoraTokens.logoTile46,
                  AgoraTokens.logoTile46,
                ),
                imageRenderMethodForWeb: remoteImageWebRender,
                placeholder: (_, __) => fallback,
                errorWidget: (_, __, ___) => fallback,
              ),
      ),
    );
  }
}
