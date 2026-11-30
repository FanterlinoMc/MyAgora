// DIRECTION CONTRACT — the POS menu tile, and the arithmetic the menu grid is
// laid out by.
//
// THE SPEC DOES NOT COVER THIS SCREEN. `docs/design/SCREEN_SPECS.txt` is 29
// pages and exactly 26 marketplace screens (1a–1f, 2a–2i, 3a–3c, 4a–4h). There
// is no till, no menu, no table in it. This file therefore EXTENDS the design
// system rather than implementing a drawn frame: every measurement is an
// existing `AgoraTokens` value, the money treatment is the marketplace
// checkout's (`MoneyText` / `latinPrice`), and the tile is the 2e item row
// stood upright — media, name, meta, price — because that is the composition
// this product already uses for "a thing with a price".
//
// WHY THE OLD TILE WAS REPLACED RATHER THAN RESTYLED
//
//   * It printed `'${item.price} EGP'` — a raw `double` straight into a string.
//     A 12.5 EGP item read "12.5 EGP" and a 1200 EGP item read "1200.0 EGP".
//     Prices now go through `MoneyText`, which is Western digits, thousands
//     separated, ".00" dropped, currency word localised, one line, clamped
//     against the reader's text scale.
//   * Its grid delegate set BOTH `childAspectRatio` and `mainAxisExtent`.
//     `mainAxisExtent` wins, so `_calculateChildAspectRatio` was dead code —
//     and the two copies of it in the tree disagreed (2 here, 1.25 there).
//     There is now one extent, and it is computed, not guessed.
//   * That extent was a flat 260 whatever the reader's text setting. 260 − 16
//     card padding − 8 gap leaves ~236 for a 3:1 image/text split: about 59px
//     for a name, a description and a price row. That fits at scale 1.0 and
//     does not at 1.3, and `AgoraTokens.arabic` sets `height: 1.45`, so Arabic
//     is the taller case despite its −2px. [PosMenuMetrics.tileExtent] scales
//     the text budget with `MediaQuery.textScalerOf` and leaves the media
//     fixed, because an image does not grow with a text setting.
//
// NO AVAILABILITY BADGE. `MenuItem.isAvailable` is computed upstream as
// `isActive && quantity != 0`, which is not a fact this tile may draw — see the
// note on `CoffeeShopService._toMenuItem` in the screen file. This tile shows
// what it can source: a picture, a name, a description and a price.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../Widgets/cafe_palette.dart';
import '../../Widgets/design_tokens.dart';
import '../../helpers/localization_helper.dart';
import '../../ui/Notification/commerce_ui.dart';
import '../../ui/checkout/widgets/money_text.dart';
import '../cafe/cafe_floor_parts.dart' show CafeType, cafeProse;
import '../models.dart';

/// How a menu grid is sized, given the width of the pane it is actually in.
///
/// Every figure here is taken from the pane's own `LayoutBuilder` constraints,
/// never from `MediaQuery`. On the counter-tablet composition the menu shares
/// the window with a running-order rail, so window width overstates the grid by
/// the width of the other pane — which is how a four-column grid ends up
/// overflowing a three-column space.
class PosMenuMetrics {
  const PosMenuMetrics._();

  /// The tile width each composition aims for.
  ///
  /// A target rather than a minimum: the column count is the pane width divided
  /// by this and rounded, so tiles breathe either side of the target instead of
  /// leaving a ragged remainder. 180 on a phone is two columns inside
  /// `AgoraTokens.mobileFrame` (424 − 2×18 inset = 388 ⇒ 2 × 188); 220 on the
  /// counter tablet keeps a tile readable across the counter.
  static const double _mobileTileTarget = 180;
  static const double _wideTileTarget = 220;

  /// Media height. [AgoraTokens.productMedia132] is the marketplace's own
  /// "product thumbnail in a grid" height, which is exactly this role.
  static const double mediaHeight = AgoraTokens.productMedia132;

  /// The tile's own inset. Below the spec's spacing rhythm for the reason
  /// `cart_product_widget` gives for its 12: this is one card's padding on one
  /// screen, not a page-level step.
  static const double tilePad = 10;

  /// Columns for a pane [paneWidth] wide (the space INSIDE the page inset).
  ///
  /// Clamped to 1 at the bottom so a 320px phone gets one honest column rather
  /// than two 136px ones, and to 6 at the top so a 1440 canvas does not turn
  /// the menu into a contact sheet.
  static int columnsFor(double paneWidth, {required bool isWide}) {
    final target = isWide ? _wideTileTarget : _mobileTileTarget;
    if (paneWidth <= 0) return 1;
    final raw = (paneWidth / target).round();
    return raw.clamp(1, 6).toInt();
  }

  /// The gap between tiles, both axes.
  static double gapFor({required bool isWide}) =>
      isWide ? AgoraTokens.webGridGap : AgoraTokens.mobileGridGap;

  /// The reader's text scale as a plain multiplier, clamped.
  ///
  /// Clamped at the bottom to 1 (a reader who shrinks type does not get a
  /// shorter tile, because the media does not shrink with them) and at the top
  /// to 1.8, past which the tile would be taller than a phone and the grid
  /// stops being a grid. Text inside still ellipsises, so the clamp costs a
  /// line of description, never a price.
  static double textScaleOf(BuildContext context) =>
      (MediaQuery.textScalerOf(context).scale(100) / 100).clamp(1.0, 1.8).toDouble();

  /// Fixed main-axis extent for one tile.
  ///
  /// Budgeted line by line so the arithmetic is checkable: name (title14, one
  /// line ≈ 19), 2, description (label115, one line ≈ 16), 6, price
  /// (numeral17 ≈ 23) = 66 of type, which is the part that scales. Media and
  /// padding do not. 6 of slack absorbs the difference between a nominal font
  /// size and its rendered line box.
  ///
  ///   scale 1.0 → 132 + 10 + 66 + 20 + 6 = 234
  ///   scale 1.3 → 132 + 10 + 86 + 20 + 6 = 254
  ///   scale 1.8 → 132 + 10 + 119 + 20 + 6 = 287
  ///
  /// The tile's own column ends in a `Spacer`, so any surplus lands between the
  /// description and the price rather than overflowing off the bottom.
  static double tileExtent(BuildContext context) {
    const typeBudget = 19.0 + 2 + 16 + 6 + 23;
    return mediaHeight +
        AgoraTokens.s10 +
        (typeBudget * textScaleOf(context)) +
        (tilePad * 2) +
        6;
  }

  /// The grid delegate both the screen and [MenuGrid] lay out with.
  static SliverGridDelegate delegate(
    BuildContext context, {
    required double paneWidth,
    required bool isWide,
  }) {
    final gap = gapFor(isWide: isWide);
    return SliverGridDelegateWithFixedCrossAxisCount(
      crossAxisCount: columnsFor(paneWidth, isWide: isWide),
      crossAxisSpacing: gap,
      mainAxisSpacing: gap,
      // Stated alone. Setting `childAspectRatio` beside it is what made the
      // old ratio calculation dead code.
      mainAxisExtent: tileExtent(context),
    );
  }
}

/// One item on the menu.
///
/// Presentation only — the tap is the caller's, and what the tap does
/// (`ItemDetailsBottomSheet` → `CoffeeShopService.addItemToCart`) is unchanged.
class MenuItemCard extends ConsumerWidget {
  const MenuItemCard({
    super.key,
    required this.item,
    this.onTap,
  });

  final MenuItem item;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Café colours (redesign pass, 2026-09-21). The tile's one caller is the
    // guest menu, inside `CafeGuestSurface`, but the price took the shopper
    // app's `AgoraTokens.accentOn` and the border `AgoraTokens.hairlineOn`:
    // blue on a warm card. Spec §9: on a light ground a price is `accentDeep`
    // (`priceInk`). A caller outside a café theme now asserts in debug.
    final palette = CafePalette.of(context);
    final description = item.description.trim();

    return Material(
      color: palette.card,
      borderRadius: BorderRadius.circular(CafeMetrics.radiusCard),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsetsDirectional.all(PosMenuMetrics.tilePad),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(CafeMetrics.radiusCard),
            border: Border.all(
              color: palette.hairline(0.13),
              width: AgoraTokens.hairlineWidth,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              SizedBox(
                height: PosMenuMetrics.mediaHeight,
                width: double.infinity,
                child: AdaptiveRemoteImage(
                  imageUrl: item.imageUrl ?? '',
                  borderRadius: BorderRadius.circular(AgoraTokens.r12),
                  placeholderIcon: Icons.restaurant_menu_outlined,
                  errorIcon: Icons.broken_image_outlined,
                  backgroundColor: palette.fill,
                ),
              ),
              const SizedBox(height: AgoraTokens.s10),
              Text(
                item.name.trim(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: ref
                    .localizedStyle(AgoraTokens.title14)
                    .copyWith(color: palette.ink),
              ),
              if (description.isNotEmpty) ...<Widget>[
                const SizedBox(height: 2),
                Text(
                  description,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: cafeProse(ref, CafeType.label)
                      .copyWith(color: palette.inkMuted),
                ),
              ],
              const Spacer(),
              MoneyText(
                amount: item.price,
                numeralStyle: AgoraTokens.numeral17,
                currencyStyle: CafeType.label,
                color: palette.priceInk,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A menu grid that measures itself.
///
/// Kept because it is the reusable form of the screen's own grid; it now shares
/// [PosMenuMetrics] with the screen rather than carrying a second, disagreeing
/// copy of the column and ratio arithmetic.
class MenuGrid extends ConsumerWidget {
  const MenuGrid({
    super.key,
    required this.items,
    required this.onItemTap,
    this.padding,
    this.shrinkWrap = true,
    this.physics = const NeverScrollableScrollPhysics(),
  });

  final List<MenuItem> items;
  final void Function(MenuItem) onItemTap;
  final EdgeInsetsGeometry? padding;
  final bool shrinkWrap;
  final ScrollPhysics? physics;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= AgoraTokens.webBreakpoint;
        final inset = isWide
            ? AgoraTokens.webContentInset
            : AgoraTokens.mobilePageInset;
        final effectivePadding =
            padding ?? EdgeInsetsDirectional.all(inset);
        final paneWidth = (constraints.maxWidth - (inset * 2)).clamp(0.0, 4000.0).toDouble();

        return GridView.builder(
          padding: effectivePadding,
          shrinkWrap: shrinkWrap,
          physics: physics,
          gridDelegate: PosMenuMetrics.delegate(
            context,
            paneWidth: paneWidth,
            isWide: isWide,
          ),
          itemCount: items.length,
          itemBuilder: (context, index) => MenuItemCard(
            item: items[index],
            onTap: () => onItemTap(items[index]),
          ),
        );
      },
    );
  }
}
