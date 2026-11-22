// The cover and the identity row — spec 2b, "the cover identifies the store".
//
// HONESTY: `stores` carries exactly one image column, so the cover and the logo
//   tile are the same photograph at two sizes. They were not: the tile used to
//   draw the monogram unconditionally, on the reasoning that one picture should
//   not be printed twice — but the owner's own dashboard tile has always drawn
//   the photograph, the setup form *requires* a photograph, and an owner who
//   uploaded one then found a bare initial on their public page read that as
//   the picture being broken. The monogram is now the fallback it reads as, not
//   the only state. Nothing here is rendered that the row cannot source: no
//   photo means the monogram, then the category mark; no hours means no hours
//   segment, no place means no place segment.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../Models/store.dart';
import '../../../../Widgets/design_tokens.dart';
import '../../../../Widgets/follow_store_button.dart';
import '../../../../helpers/localization_helper.dart';
import '../../../../l10n/app_localizations.dart';
import '../../explore/category_theme.dart';
import '../../explore/components/storefront.dart';
import 'store_profile_data.dart';

/// Full-bleed store photography, 216 high, with a back affordance over it.
///
/// The cover is edge-to-edge rather than inset: it is the page's identity, and
/// the 18 page inset starts with the identity row underneath it.
class StoreProfileCover extends ConsumerWidget {
  final StoreModel store;

  /// Whether to draw the back affordance over the cover.
  ///
  /// False when this storefront is a TAB rather than a pushed page — the
  /// owner's Business destination. There, `canPop()` is false and the button's
  /// fallback navigates to the location already showing, so it looked like a
  /// prominent control that did nothing. A cold shared link reports `canPop()`
  /// false too, which is why this is a parameter and not a `canPop` check: only
  /// the caller knows which of the two it is.
  final bool showBackButton;

  const StoreProfileCover({
    super.key,
    required this.store,
    this.showBackButton = true,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // The cover runs under the status bar, so the back button — not the cover
    // — is what has to clear it.
    final topInset = MediaQuery.paddingOf(context).top;

    return SizedBox(
      height: AgoraTokens.storeCoverMobile,
      width: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          StorefrontFrontage(
            imageUrl: store.photoUrl,
            category: storePrimaryCategory(store),
            // A 216-high cover carries a larger category mark than a card does.
            iconSize: AgoraTokens.icon24 * 1.75,
          ),
          // A scrim under the back button only. Vertical, so it does not
          // mirror; it stops short of the middle so the photograph is not
          // dimmed for the sake of one glyph.
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: <Color>[
                  Color(0x990F2A1D),
                  Color(0x000F2A1D),
                ],
                stops: <double>[0, 0.42],
              ),
            ),
          ),
          if (showBackButton)
            PositionedDirectional(
              top: topInset + AgoraTokens.s10,
              start: AgoraTokens.mobilePageInset,
              child: const _CoverBackButton(),
            ),
        ],
      ),
    );
  }
}

/// Back, over the cover.
///
/// Always present, because both of its outcomes are real. Opened from the feed
/// or the ranked board it pops. Opened from a shared link — the case this
/// screen exists for — there is nothing beneath it and `/p/:userId` sits
/// outside the tab shell, so the visitor would otherwise have no way into the
/// app at all; there it goes home instead.
class _CoverBackButton extends ConsumerWidget {
  const _CoverBackButton();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final label = ref.l((l) => l.back);

    return Semantics(
      button: true,
      label: label,
      child: Tooltip(
        message: label,
        child: Material(
          // Navy behind the glyph, because the surface underneath is an
          // arbitrary photograph rather than a themed page.
          color: AgoraTokens.navy.withOpacity(0.55),
          shape: const CircleBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () {
              if (Navigator.of(context).canPop()) {
                Navigator.of(context).pop();
              } else {
                context.go('/');
              }
            },
            child: const SizedBox(
              width: AgoraTokens.iconButton34,
              height: AgoraTokens.iconButton34,
              // `Icons.arrow_back` is declared `matchTextDirection: true`, so
              // it mirrors itself in Arabic. A directional glyph is one of the
              // few things that must flip.
              child: Icon(
                Icons.arrow_back,
                size: AgoraTokens.icon19,
                color: AgoraTokens.ink,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Logo · name · meta, with Follow at the end of the row.
///
/// Follow lives here rather than beside the Chat/Reviews/Map pills: it is the
/// one action on this page that changes what the shopper's feed contains, and
/// the profile is the control's natural home (see [FollowStoreButton]).
class StoreIdentityRow extends ConsumerWidget {
  final StoreModel store;

  const StoreIdentityRow({super.key, required this.store});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    // Structured hours are shown under this row (`StoreProfileAboutBlock`),
    // so the free text is not repeated here.
    final meta = storeMetaLine(
      AppLocalizations.of(context)!,
      store,
      includeHours: store.openingHours == null,
    );

    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AgoraTokens.mobilePageInset,
        AgoraTokens.s14,
        AgoraTokens.mobilePageInset,
        0,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: <Widget>[
          _StoreLogoTile(store: store),
          const SizedBox(width: 12),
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
                      .localizedStyle(AgoraTokens.title20)
                      .copyWith(color: theme.colorScheme.onSurface),
                ),
                if (meta.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 3),
                  Text(
                    meta,
                    // Two lines: the hours segment is the store owner's own
                    // free text and is routinely longer than "open until
                    // 22:00". It ellipsizes rather than pushing the row.
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: ref.localizedStyle(AgoraTokens.body125).copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                  ),
                ],
              ],
            ),
          ),
          // Not on your own shop: following it does nothing, and the storefront
          // is now where an owner's account destination lands.
          if (!viewerOwnsStore(ref, store)) ...<Widget>[
            const SizedBox(width: AgoraTokens.s10),
            FollowStoreButton(storeId: store.id),
          ],
        ],
      ),
    );
  }
}

/// 58 square, r16, 2px frame — spec 2b.
///
/// Carries the store's photograph, falling back to its initial on its category
/// colour when there is no picture or the picture will not load.
class _StoreLogoTile extends ConsumerWidget {
  final StoreModel store;

  const _StoreLogoTile({required this.store});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final categoryTheme =
        ref.watch(categoryThemeProvider(storePrimaryCategory(store)));
    final monogram = storeMonogram(store);

    return SizedBox(
      width: AgoraTokens.logoTile58,
      height: AgoraTokens.logoTile58,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: Color.alphaBlend(
            categoryTheme.primaryColor.withOpacity(0.18),
            theme.colorScheme.surfaceContainerHighest,
          ),
          borderRadius: BorderRadius.circular(AgoraTokens.r16),
          // The spec's 2px frame. On a themed page the rule is the theme's,
          // not the navy hairline.
          border: Border.all(
            color: AgoraTokens.hairlineOn(context),
            width: 2,
          ),
        ),
        child: StoreLogoMark(
          imageUrl: store.photoUrl,
          radius: AgoraTokens.r16,
          fallback: Center(
            child: monogram.isEmpty
                ? Icon(
                    categoryTheme.icon,
                    size: AgoraTokens.icon24,
                    color: categoryTheme.primaryColor,
                  )
                // The monogram is an identity mark, not a numeral, so it
                // follows the locale's typeface — but it is exempt from text
                // scaling, because a 58 tile cannot grow with it.
                : MediaQuery.withNoTextScaling(
                    child: Text(
                      monogram,
                      maxLines: 1,
                      style: ref.localizedStyle(AgoraTokens.title22).copyWith(
                            color: theme.colorScheme.onSurface,
                          ),
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
