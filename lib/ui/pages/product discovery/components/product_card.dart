import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
// Shown, not exposed: `package:intl` also exports a `TextDirection` whose
// members are `LTR`/`RTL`, which shadows Flutter's and turns every
// `TextDirection.ltr` in this file into a compile error.
import 'package:intl/intl.dart' show NumberFormat;

import '../../../../Widgets/design_tokens.dart';
import '../../../../Widgets/store_rank_chip.dart';
import '../../../../helpers/localization_helper.dart';
import '../../../../helpers/media_url_resolver.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../providers/unified_favorites_provider.dart';
import '../../../Notification/commerce_ui.dart';

/// Below this, the card shows "Only N left" to signal scarcity honestly.
const int kLowStockThreshold = 5;

/// Product card for the search grid — spec 1c: "card r16 · media 132 h",
/// "add button 30×30 r9", "rank badge 3×7 r6, 10/700".
///
/// Uses fields that already exist in the `products` table but were previously
/// dropped by `ProductModel` and so could never be shown: `original_price`
/// (strikethrough + discount badge), `stock_count` and `is_available`
/// (availability). The wishlist button used to be a decorative icon with no
/// `onTap`; it is wired to `unifiedFavoritesProvider`, which already supports
/// products.
///
/// New in 1c: every card carries its store's rank badge. That is the screen's
/// thesis — a search result is not just a price, it is a price *from someone*,
/// and the ranking is how this app says who. The badge renders nothing when
/// the store has no ranking row; see [StoreRankChip].
class DiscoveryProductCard extends ConsumerWidget {
  final Map<String, dynamic> data;
  final VoidCallback onTap;
  final void Function(BuildContext, Map<String, dynamic>, WidgetRef)
      onAddToCart;

  /// Height of the photograph. Screen 1c's mobile grid is 132; screen 3b's
  /// desktop grid is 186, against a column half again as wide.
  ///
  /// Whatever is passed here must also be passed to [tileExtent], which is
  /// what the grid reserves — a disagreement of one pixel between the two is
  /// a RenderFlex overflow no analyzer can see. [SearchProductGrid] derives
  /// both from a single value for exactly that reason.
  final double mediaHeight;

  const DiscoveryProductCard({
    super.key,
    required this.data,
    required this.onTap,
    required this.onAddToCart,
    this.mediaHeight = AgoraTokens.productMedia132,
  });

  /// Prices render in Western digits regardless of UI language.
  ///
  /// `NumberFormat` under an `ar` locale emits Arabic-Indic digits (١٥٠٠).
  /// Egyptian storefronts overwhelmingly price in Western numerals, so the
  /// numeral is pinned to `en` while the currency label stays localized.
  static final NumberFormat _priceFormat = NumberFormat.decimalPattern('en');

  static String formatPrice(double value) {
    // Whole numbers read better without ".00" on a dense grid.
    if (value == value.roundToDouble()) {
      return _priceFormat.format(value.round());
    }
    return NumberFormat('#,##0.00', 'en').format(value);
  }

  // ── Vertical composition ──────────────────────────────────────────────────
  // The grid sizes tiles by a fixed main-axis extent rather than an aspect
  // ratio: the media is a fixed 132 and only the text under it moves, so
  // tying the whole tile to the column width would resize the photograph
  // every time the frame changed.

  static const double _mediaToName = 8;
  static const double _nameToMeta = 2;
  static const double _metaToPrice = 6;

  /// Two pixels against the strut. The price line mixes a 900-weight numeral
  /// with a currency word at a different size, and the line box the pair
  /// produces can round a fraction above the taller of the two.
  static const double _slack = 2;

  /// The tile height the grid must reserve.
  ///
  /// Computed for the *tallest* card, not for this one: the strikethrough
  /// line is budgeted whether or not this product is discounted, because one
  /// grid holds discounted and undiscounted products side by side and a
  /// per-card extent is not a thing a `SliverGrid` can express. The price
  /// block is also measured against the add button beside it, which is taller
  /// than the price line at small text scales and shorter at large ones.
  static double tileExtent(
    BuildContext context,
    WidgetRef ref, {
    double mediaHeight = AgoraTokens.productMedia132,
  }) {
    final scaler = MediaQuery.textScalerOf(context);

    // Roboto's own line box is about 1.17× its size; 1.35 leaves the
    // descender room a tight ratio would clip.
    double lineOf(TextStyle style) =>
        scaler.scale(style.fontSize ?? 14) * (style.height ?? 1.35);

    final priceBlock = lineOf(_strikeStyle) + lineOf(_priceStyle);

    return mediaHeight +
        _mediaToName +
        lineOf(ref.localizedStyle(AgoraTokens.title14)) +
        _nameToMeta +
        lineOf(ref.localizedStyle(AgoraTokens.label115)) +
        _metaToPrice +
        // The add button's *target* box, not its painted 30 — see
        // [_AddToCartButton].
        (priceBlock > AgoraTokens.minTarget
            ? priceBlock
            : AgoraTokens.minTarget) +
        _slack;
  }

  static const TextStyle _strikeStyle = TextStyle(
    fontSize: 10.5,
    fontWeight: FontWeight.w600,
    height: 1.35,
  );

  static final TextStyle _priceStyle =
      AgoraTokens.numerals(AgoraTokens.numeral17).copyWith(height: 1.35);

  static double _toDouble(Object? v) {
    if (v is num) return v.toDouble();
    return double.tryParse(v?.toString() ?? '') ?? 0.0;
  }

  static int _toInt(Object? v) {
    if (v is num) return v.toInt();
    return int.tryParse(v?.toString() ?? '') ?? 0;
  }

  /// Greyscales sold-out imagery, which reads faster than a badge alone at
  /// grid scale. Returns [child] untouched when not needed, so unsold cards
  /// keep their original single-layer render.
  static Widget _maybeDesaturate({
    required bool enabled,
    required Widget child,
  }) {
    if (!enabled) return child;
    return ColorFiltered(
      colorFilter: const ColorFilter.matrix(<double>[
        0.2126, 0.7152, 0.0722, 0, 0, //
        0.2126, 0.7152, 0.0722, 0, 0, //
        0.2126, 0.7152, 0.0722, 0, 0, //
        0, 0, 0, 1, 0, //
      ]),
      child: child,
    );
  }

  /// "Store name · 4.6", with the rating simply absent when the store has
  /// none. A 0.0 beside a shop's name is worse than no number at all.
  static String _metaLine(Map<String, dynamic> data) {
    final storeName = data['storeName']?.toString().trim() ?? '';
    final rating = _toDouble(data['storeRating'] ?? data['store_rating']);
    if (rating <= 0) return storeName;
    final score = rating.toStringAsFixed(1);
    return storeName.isEmpty ? score : '$storeName · $score';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l10n = AppLocalizations.of(context)!;

    final productId =
        data['productId']?.toString() ?? data['id']?.toString() ?? '';
    final productName = data['name']?.toString() ?? '';
    final storeId =
        data['storeId']?.toString() ?? data['store_id']?.toString() ?? '';
    final photoUrl = resolveMediaUrl(
      data['photoUrl'] ??
          data['photo_url'] ??
          data['productPhotoUrl'] ??
          data['imageUrl'],
      bucketCandidates: productImageBuckets,
    );

    final price = _toDouble(data['price']);
    final originalPrice =
        _toDouble(data['original_price'] ?? data['originalPrice']);

    // A discount only exists when the pre-discount price is genuinely higher.
    // `original_price` defaults to 0, so this also covers "never set". The
    // percentage is clamped so a malformed row cannot render a negative or
    // >100% saving.
    final hasDiscount = originalPrice > price && originalPrice > 0;
    final discountPercent = hasDiscount
        ? (((originalPrice - price) / originalPrice) * 100).round().clamp(1, 99)
        : 0;

    // Stock, not visibility: `is_active` governs whether a product is listed
    // and is already filtered server-side by `getDiscoveryProducts`.
    final isAvailable = (data['is_available'] ?? data['isAvailable']) != false;
    final stock = _toInt(data['stock_count'] ?? data['stockCount']);
    final quantity = _toInt(data['quantity']);
    // Some rows only maintain `quantity`; treat the larger as the truth rather
    // than declaring stocked products sold out.
    final effectiveStock = stock > quantity ? stock : quantity;
    final soldOut = !isAvailable || effectiveStock <= 0;
    final lowStock = !soldOut && effectiveStock <= kLowStockThreshold;

    final heroTag = '${photoUrl}_${productId}_${data['id'] ?? ''}';
    final meta = _metaLine(data);

    return Semantics(
      button: true,
      label:
          soldOut ? '$productName, ${ref.l((l) => l.outOfStock)}' : productName,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AgoraTokens.r16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            SizedBox(
              height: mediaHeight,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AgoraTokens.r16),
                child: Stack(
                  fit: StackFit.expand,
                  children: <Widget>[
                    Hero(
                      tag: heroTag,
                      // ColorFiltered only wraps the sold-out path. Applying
                      // it unconditionally with a no-op filter would add a
                      // compositing layer to every card in a scrolling grid
                      // for no visual effect.
                      child: _maybeDesaturate(
                        enabled: soldOut,
                        child: AdaptiveRemoteImage(
                          imageUrl: photoUrl,
                          fit: BoxFit.cover,
                          // Stated rather than left to the widget's own
                          // default, which is a different radius and would
                          // cut a second, mismatched corner inside the r16
                          // clip above.
                          borderRadius: BorderRadius.circular(AgoraTokens.r16),
                          placeholderIcon: Icons.photo_outlined,
                          errorIcon: Icons.broken_image_outlined,
                        ),
                      ),
                    ),
                    if (hasDiscount && !soldOut)
                      PositionedDirectional(
                        top: 8,
                        start: 8,
                        child: _Badge(
                          label: ref.l((l) => l.percentOff(discountPercent)),
                          color: colorScheme.error,
                          icon: Icons.local_offer_rounded,
                        ),
                      )
                    else if (data['hasOffer'] == true &&
                        (data['offerText']?.toString().isNotEmpty ?? false) &&
                        !soldOut)
                      PositionedDirectional(
                        top: 8,
                        start: 8,
                        child: _Badge(
                          label: data['offerText'].toString().toUpperCase(),
                          color: colorScheme.error,
                          icon: Icons.local_offer_rounded,
                        ),
                      ),
                    if (soldOut)
                      Container(
                        color: Colors.black.withOpacity(0.35),
                        alignment: Alignment.center,
                        child: _Badge(
                          label: ref.l((l) => l.outOfStock),
                          color: Colors.black.withOpacity(0.75),
                          // Sits on an opaque scrim; blurring it would cost a
                          // layer and change nothing.
                          blur: false,
                        ),
                      ),
                    // The rank badge and the scarcity badge share the bottom
                    // of the media. Both are `Flexible` inside a bounded row,
                    // so at 320dp — where the column is 135 wide — they
                    // ellipsise against each other instead of overflowing.
                    PositionedDirectional(
                      start: 8,
                      end: 8,
                      bottom: 8,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: <Widget>[
                          // Loose `Flexible`, not `Align`: an `Align` inside a
                          // bounded row expands to the whole row, and the two
                          // badges would then ask for more width than there
                          // is. Loose flex caps each at its share and lets it
                          // shrink to its own content below that.
                          Flexible(
                            child: StoreRankChip(
                              storeId: storeId,
                              dense: true,
                            ),
                          ),
                          if (lowStock)
                            Flexible(
                              child: _Badge(
                                label:
                                    ref.l((l) => l.onlyNLeft(effectiveStock)),
                                color: colorScheme.error,
                              ),
                            ),
                        ],
                      ),
                    ),
                    PositionedDirectional(
                      top: 4,
                      end: 4,
                      child: _WishlistButton(
                        productId: productId,
                        storeId: storeId,
                        productName: productName,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: _mediaToName),
            Text(
              productName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: ref
                  .localizedStyle(AgoraTokens.title14)
                  .copyWith(color: colorScheme.onSurface),
            ),
            const SizedBox(height: _nameToMeta),
            Text(
              meta,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: ref
                  .localizedStyle(AgoraTokens.label115)
                  .copyWith(color: colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: _metaToPrice),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      // The strikethrough slot is reserved on every card, not
                      // only discounted ones: the grid gives every tile the
                      // same height, and a price that jumps a line up when a
                      // product happens to be discounted misaligns the row.
                      SizedBox(
                        height: MediaQuery.textScalerOf(context)
                                .scale(_strikeStyle.fontSize!) *
                            _strikeStyle.height!,
                        child: hasDiscount
                            ? Text(
                                formatPrice(originalPrice),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textDirection: TextDirection.ltr,
                                style:
                                    AgoraTokens.numerals(_strikeStyle).copyWith(
                                  color:
                                      colorScheme.onSurface.withOpacity(0.45),
                                  decoration: TextDecoration.lineThrough,
                                ),
                              )
                            : null,
                      ),
                      Text.rich(
                        TextSpan(
                          children: <InlineSpan>[
                            TextSpan(
                              text: formatPrice(price),
                              style: _priceStyle,
                            ),
                            const TextSpan(text: ' '),
                            TextSpan(
                              text: l10n.egp,
                              style: ref
                                  .localizedStyle(AgoraTokens.label115)
                                  .copyWith(fontSize: 10),
                            ),
                          ],
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textDirection: TextDirection.ltr,
                        // Pinned, not inherited. With only a colour in
                        // `style`, the strut would come from the ambient
                        // `DefaultTextStyle`, and a theme whose body text is
                        // taller than 17 × 1.35 would grow this line past the
                        // height `tileExtent` reserved for it — an overflow
                        // no analyzer can see.
                        strutStyle: StrutStyle.fromTextStyle(
                          _priceStyle,
                          forceStrutHeight: true,
                        ),
                        style: TextStyle(
                          color: soldOut
                              ? colorScheme.onSurfaceVariant
                              : AgoraTokens.accentOn(context),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                _AddToCartButton(
                  enabled: !soldOut,
                  onPressed: () => onAddToCart(context, data, ref),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  final String label;
  final Color color;
  final IconData? icon;

  /// Frosted backdrop. Off for badges drawn over an opaque scrim, where
  /// blurring a solid wash costs a layer and changes nothing.
  final bool blur;

  const _Badge({
    required this.label,
    required this.color,
    this.icon,
    this.blur = true,
  });

  @override
  Widget build(BuildContext context) {
    final body = _body(context);
    if (!blur) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(AgoraTokens.r6),
        child: body,
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(AgoraTokens.r6),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
        child: body,
      ),
    );
  }

  Widget _body(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.85),
        borderRadius: BorderRadius.circular(AgoraTokens.r6),
        border: Border.all(color: Colors.white.withOpacity(0.2), width: 0.5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (icon != null) ...<Widget>[
            Icon(icon, color: Colors.white, size: 10),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AgoraTokens.localized(context, AgoraTokens.eyebrow10)
                  .copyWith(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}

/// Wishlist toggle backed by `unifiedFavoritesProvider`, which already holds
/// optimistic pending state for products. Previously this was a bare `Icon`
/// with no `onTap` — it looked interactive and did nothing.
class _WishlistButton extends ConsumerWidget {
  final String productId;
  final String storeId;
  final String productName;

  const _WishlistButton({
    required this.productId,
    required this.storeId,
    required this.productName,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (productId.isEmpty) return const SizedBox.shrink();

    final isFavorite = ref.watch(isProductFavoritedProvider(productId));
    final isPending = ref.watch(isProductFavoritePendingProvider(productId));

    return Semantics(
      button: true,
      label: ref.l((l) => isFavorite ? l.removeFromWishlist : l.addToWishlist),
      child: IconButton(
        // The spec's minimum target, not Material's 48: this is a secondary
        // action sitting on a 132px photograph.
        constraints: const BoxConstraints(
          minWidth: AgoraTokens.minTarget,
          minHeight: AgoraTokens.minTarget,
        ),
        padding: EdgeInsets.zero,
        visualDensity: VisualDensity.compact,
        tooltip:
            ref.l((l) => isFavorite ? l.removeFromWishlist : l.addToWishlist),
        onPressed: isPending
            ? null
            : () => ref.read(unifiedFavoritesProvider.notifier).toggleProduct(
                  productId: productId,
                  storeId: storeId,
                  productName: productName,
                ),
        icon: Container(
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(0.28),
            shape: BoxShape.circle,
          ),
          child: Icon(
            isFavorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
            color: isFavorite ? const Color(0xFFFF5A5F) : Colors.white,
            size: 16,
          ),
        ),
      ),
    );
  }
}

/// Spec 1c: "Add button 30×30 r9".
///
/// 30 is below the spec's own 38 minimum target. The painted box stays 30 and
/// the *tappable* box is 38, aligned so the visible square sits flush in the
/// tile's bottom-end corner and the extra 8px of target extends up and inward
/// over dead space. A control that looks small and *is* small is a control
/// that gets missed on a phone.
class _AddToCartButton extends ConsumerWidget {
  final bool enabled;
  final VoidCallback onPressed;

  const _AddToCartButton({required this.enabled, required this.onPressed});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    return Semantics(
      button: true,
      enabled: enabled,
      label: ref.l((l) => enabled ? l.addToCart : l.outOfStock),
      child: Tooltip(
        message: ref.l((l) => enabled ? l.addToCart : l.outOfStock),
        child: SizedBox(
          width: AgoraTokens.minTarget,
          height: AgoraTokens.minTarget,
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              // The ink covers the 38 target, not the 30 button, so it is a
              // circular response around the square — the shape an
              // `IconButton` uses for the same reason — rather than a
              // mismatched rounded square hanging off two of its edges.
              customBorder: const CircleBorder(),
              // A disabled control must not merely look disabled.
              onTap: enabled ? onPressed : null,
              child: Align(
                alignment: AlignmentDirectional.bottomEnd,
                child: Container(
                  width: AgoraTokens.iconButton30,
                  height: AgoraTokens.iconButton30,
                  decoration: BoxDecoration(
                    // A filled accent surface carries navy content, never
                    // white: white on #4FB8F0 measures 2.22:1.
                    color: enabled
                        ? AgoraTokens.accent
                        : theme.disabledColor.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(AgoraTokens.r9),
                  ),
                  child: Icon(
                    enabled
                        ? Icons.add_rounded
                        : Icons.remove_shopping_cart_rounded,
                    color: enabled
                        ? AgoraTokens.onAccent
                        : theme.colorScheme.onSurface.withOpacity(0.5),
                    size: enabled ? AgoraTokens.icon19 : AgoraTokens.icon15,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
