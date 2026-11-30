// The identity header — spec 2h, "header pad 16/18/18 · logo 46 r13".
//
// REDESIGN (2026-11-22, `docs/design/redesign/screens/owner-insights.html`,
//   `.oi-band`): the navy signage band became a flat card on the paper page —
//   `surfaceContainerLow` (white in light), a 1px `outlineVariant` edge, no
//   shadow — and every colour on it is a theme role (`onSurface`,
//   `onSurfaceVariant`, `primary`). The monogram sits on the mint tint
//   (`secondaryContainer`): the redesign puts the category's tint there, and
//   there is no category-tint role yet. The prototype's shell draws "My
//   business" and the way back to browsing; the live app has no owner shell, so
//   the mode row stays, in the card.
// HONESTY: "Back to browsing" leaves owner mode (`ownerModeProvider`, the
//   session-only switch the shells read) and lands on the shopper shell. It
//   does not change the account's role. In owner mode the page is inside
//   `OwnerChrome`, whose strip already carries that exit, so the header drops
//   its own (2026-11-30); outside owner mode it is this screen's way out.

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../Models/store.dart';
import '../../../Widgets/design_tokens.dart';
import '../../../helpers/localization_helper.dart';
import '../../../helpers/remote_image_decode.dart';
import '../../../l10n/app_localizations.dart';
import '../../pages/StoerViews/components/store_profile_data.dart';
import '../../pages/explore/category_theme.dart' show localizedCategoryTitle;
import 'dashboard_data.dart';
import 'owner_chrome.dart';

/// Spec 2h: "header pad 16/18/18" — 16 above the eyebrow, 18 at the sides, 18
/// below the identity row. Read as top/horizontal/bottom, the way
/// `store_stat_tiles.dart` reads the spec's "pad 11/12" as vertical/horizontal.
const double _headerPadTop = AgoraTokens.s16;
const double _headerPadHorizontal = AgoraTokens.s18;
const double _headerPadBottom = AgoraTokens.s18;

/// BUSINESS MODE · Switch to shopping, then the store's own identity, in one
/// card on the page.
class DashboardHeader extends ConsumerWidget {
  final StoreModel? store;

  const DashboardHeader({super.key, required this.store});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    // The card sits below the status bar, so the page inset clears it.
    final topInset = MediaQuery.paddingOf(context).top;

    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(
        AgoraTokens.mobilePageInset,
        AgoraTokens.s14 + topInset,
        AgoraTokens.mobilePageInset,
        0,
      ),
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(AgoraTokens.r20),
          border: Border.all(
            color: colorScheme.outlineVariant,
            width: AgoraTokens.hairlineWidth,
          ),
        ),
        padding: const EdgeInsetsDirectional.fromSTEB(
          _headerPadHorizontal,
          _headerPadTop,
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
    final colorScheme = Theme.of(context).colorScheme;

    // Both children are flexible and the row is `spaceBetween`, which is what
    // keeps this row from being the screen's RenderFlex overflow. With the
    // eyebrow `Expanded` and the button unconstrained, the button's intrinsic
    // width wins the layout: at a 320 frame and a raised text scale "Switch to
    // shopping" alone wants more than the space available, the eyebrow is
    // handed zero, and the row bursts. Flexible on both means each shrinks and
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
            // Sentence case, as the redesign's eyebrows (`.oi-eyebrow`).
            l10n.dashboardModeEyebrow,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: ref
                .localizedStyle(AgoraTokens.label12)
                .copyWith(
                  color: colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
          ),
        ),
        // The owner strip under the page carries the exit in owner mode.
        if (!OwnerChromeScope.isActive(context)) ...<Widget>[
          const SizedBox(width: AgoraTokens.s10),
          const Flexible(flex: 3, child: _LeaveBusinessMode()),
        ],
      ],
    );
  }
}

/// Back to browsing (the owner strip's words, `navBackToShopping`).
///
/// Leaves owner mode, then lands on the shopper shell. Before 2026-11-30 it
/// only popped (or went home on a cold link) and never cleared
/// [ownerModeProvider], so the owner landed on the owner bar again, or on
/// another owner screen beneath this one. It now writes the provider the way
/// its other writers do (you_page.dart, account_desktop_rail.dart, both
/// shells) and always `go('/')`: a pop could land on `/EditProduct` or
/// `/OwnerPosts`, which are owner screens.
class _LeaveBusinessMode extends ConsumerWidget {
  const _LeaveBusinessMode();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;

    return Semantics(
      button: true,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(AgoraTokens.r11),
        child: InkWell(
          // Clears the flag, then pops to the shell beneath (its kept tabs
          // survive), or `go('/')` on a cold link.
          onTap: () => leaveOwnerMode(context, ref),
          borderRadius: BorderRadius.circular(AgoraTokens.r11),
          child: Container(
            constraints: const BoxConstraints(minHeight: AgoraTokens.minTarget),
            padding: const EdgeInsetsDirectional.symmetric(horizontal: 11),
            alignment: AlignmentDirectional.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AgoraTokens.r11),
              // A quiet control: the redesign's secondary edge (outline).
              border: Border.all(
                color: colorScheme.outline,
                width: AgoraTokens.hairlineWidth,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Flexible(
                  child: Text(
                    l10n.navBackToShopping,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ref
                        .localizedStyle(AgoraTokens.label12)
                        .copyWith(color: colorScheme.primary),
                  ),
                ),
                const SizedBox(width: 6),
                // Declared `matchTextDirection: true`, so it points the way the
                // reader is going in both languages.
                Icon(
                  Icons.arrow_forward_rounded,
                  size: AgoraTokens.icon15,
                  color: colorScheme.primary,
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
    final colorScheme = Theme.of(context).colorScheme;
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
                    .copyWith(color: colorScheme.onSurface),
              ),
              if (meta.isNotEmpty) ...<Widget>[
                const SizedBox(height: 3),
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

/// 46 square, r13 — the store's photograph, or its initial on the mint tint.
class _LogoTile extends StatelessWidget {
  final StoreModel? store;

  const _LogoTile({required this.store});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final resolved = store;
    final url = resolved?.photoUrl.trim() ?? '';
    final initial = resolved == null ? '' : dashboardMonogram(resolved);

    final Widget fallback = Container(
      color: colorScheme.secondaryContainer,
      alignment: Alignment.center,
      child: initial.isEmpty
          ? Icon(
              Icons.storefront_outlined,
              size: AgoraTokens.icon21,
              color: colorScheme.onSecondaryContainer,
            )
          : Text(
              initial,
              // A monogram is a mark, not prose: it keeps its size at any text
              // scale so it cannot burst a 46px tile.
              textScaler: TextScaler.noScaling,
              style: AgoraTokens.title20
                  .copyWith(color: colorScheme.onSecondaryContainer),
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
