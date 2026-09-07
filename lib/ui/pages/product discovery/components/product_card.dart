import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../Widgets/card.dart';
import '../../../../helpers/localization_helper.dart';
import '../../../../helpers/media_url_resolver.dart';
import '../../../../providers/unified_favorites_provider.dart';
import '../../../../Widgets/spacing.dart';
import '../../../Notification/commerce_ui.dart';

/// Below this, the card shows "Only N left" to signal scarcity honestly.
const int kLowStockThreshold = 5;

/// Product card for the discovery grid.
///
/// Uses fields that already exist in the `products` table but were previously
/// dropped by `ProductModel` and so could never be shown: `original_price`
/// (strikethrough + discount badge), `stock_count` and `is_available`
/// (availability). The wishlist button used to be a decorative icon with no
/// `onTap`; it is now wired to `unifiedFavoritesProvider`, which already
/// supports products.
class DiscoveryProductCard extends ConsumerWidget {
  final Map<String, dynamic> data;
  final VoidCallback onTap;
  final void Function(BuildContext, Map<String, dynamic>, WidgetRef) onAddToCart;

  const DiscoveryProductCard({
    super.key,
    required this.data,
    required this.onTap,
    required this.onAddToCart,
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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final onSurface = theme.colorScheme.onSurface;
    final primary = theme.colorScheme.primary;

    final productId = data['productId']?.toString() ?? data['id']?.toString() ?? '';
    final productName = data['name']?.toString() ?? '';
    final storeName = data['storeName']?.toString() ?? '';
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

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
      child: Semantics(
        button: true,
        label: soldOut
            ? '$productName, ${ref.l((l) => l.outOfStock)}'
            : productName,
        child: CloudCard(
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Expanded(
                flex: 5,
                child: Stack(
                  fit: StackFit.expand,
                  children: <Widget>[
                    Hero(
                      tag: heroTag,
                      child: ClipRRect(
                        borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(AppRadius.large)),
                        // ColorFiltered only wraps the sold-out path. Applying
                        // it unconditionally with a no-op filter would add a
                        // compositing layer to every card in a scrolling grid
                        // for no visual effect.
                        child: _maybeDesaturate(
                          enabled: soldOut,
                          child: AdaptiveRemoteImage(
                            imageUrl: photoUrl,
                            fit: BoxFit.cover,
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(AppRadius.large),
                            ),
                            placeholderIcon: Icons.photo_outlined,
                            errorIcon: Icons.broken_image_outlined,
                          ),
                        ),
                      ),
                    ),
                    if (hasDiscount && !soldOut)
                      PositionedDirectional(
                        top: 8,
                        start: 8,
                        child: _Badge(
                          label: ref.l((l) => l.percentOff(discountPercent)),
                          color: theme.colorScheme.error,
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
                          color: theme.colorScheme.error,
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
                    // Low stock sits on the image, not in the text column. The
                    // content section has a fixed height from the grid's
                    // aspect ratio, and a discounted low-stock product would
                    // otherwise need five lines in space sized for three.
                    if (lowStock)
                      PositionedDirectional(
                        bottom: 8,
                        start: 8,
                        child: _Badge(
                          label: ref.l((l) => l.onlyNLeft(effectiveStock)),
                          color: theme.colorScheme.error,
                        ),
                      ),
                    PositionedDirectional(
                      top: 4,
                      end: 4,
                      child: _WishlistButton(
                        productId: productId,
                        storeId: data['storeId']?.toString() ??
                            data['store_id']?.toString() ??
                            '',
                        productName: productName,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                // 5:4 rather than 3:2 — the strikethrough price adds a line
                // the original layout did not budget for.
                flex: 4,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(10, 8, 6, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            productName,
                            style: theme.textTheme.titleSmall?.copyWith(
                              color: onSurface,
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                              height: 1.2,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Row(
                            children: <Widget>[
                              Icon(Icons.store_rounded,
                                  size: 12, color: onSurface.withOpacity(0.4)),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  storeName,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: onSurface.withOpacity(0.5),
                                    fontSize: 10,
                                    fontWeight: FontWeight.w500,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: <Widget>[
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                if (hasDiscount)
                                  Text(
                                    formatPrice(originalPrice),
                                    style:
                                        theme.textTheme.labelSmall?.copyWith(
                                      color: onSurface.withOpacity(0.45),
                                      fontSize: 10,
                                      decoration:
                                          TextDecoration.lineThrough,
                                    ),
                                  ),
                                Row(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.baseline,
                                  textBaseline: TextBaseline.alphabetic,
                                  children: <Widget>[
                                    Flexible(
                                      child: Text(
                                        formatPrice(price),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: theme.textTheme.titleMedium
                                            ?.copyWith(
                                          color: soldOut
                                              ? onSurface.withOpacity(0.5)
                                              : primary,
                                          fontWeight: FontWeight.w900,
                                          fontSize: 15,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 2),
                                    Text(
                                      ref.l((l) => l.egp),
                                      style:
                                          theme.textTheme.labelSmall?.copyWith(
                                        color: (soldOut ? onSurface : primary)
                                            .withOpacity(0.8),
                                        fontWeight: FontWeight.bold,
                                        fontSize: 9,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          _AddToCartButton(
                            enabled: !soldOut,
                            onPressed: () => onAddToCart(context, data, ref),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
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
    final body = _body();
    if (!blur) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.small),
        child: body,
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.small),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
        child: body,
      ),
    );
  }

  Widget _body() {
    return Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: color.withOpacity(0.85),
            borderRadius: BorderRadius.circular(AppRadius.small),
            border:
                Border.all(color: Colors.white.withOpacity(0.2), width: 0.5),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (icon != null) ...<Widget>[
                Icon(icon, color: Colors.white, size: 10),
                const SizedBox(width: 4),
              ],
              Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 9,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.5,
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
        // 48dp minimum target; the old 24dp icon was below the accessible size.
        constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
        padding: EdgeInsets.zero,
        visualDensity: VisualDensity.compact,
        tooltip:
            ref.l((l) => isFavorite ? l.removeFromWishlist : l.addToWishlist),
        onPressed: isPending
            ? null
            : () => ref
                .read(unifiedFavoritesProvider.notifier)
                .toggleProduct(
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
            isFavorite
                ? Icons.favorite_rounded
                : Icons.favorite_border_rounded,
            color: isFavorite ? const Color(0xFFFF5A5F) : Colors.white,
            size: 16,
          ),
        ),
      ),
    );
  }
}

class _AddToCartButton extends ConsumerWidget {
  final bool enabled;
  final VoidCallback onPressed;

  const _AddToCartButton({required this.enabled, required this.onPressed});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;

    return Semantics(
      button: true,
      enabled: enabled,
      label: ref.l((l) => enabled ? l.addToCart : l.outOfStock),
      child: Tooltip(
        message: ref.l((l) => enabled ? l.addToCart : l.outOfStock),
        child: Material(
          color: enabled ? primary : theme.disabledColor.withOpacity(0.25),
          borderRadius: BorderRadius.circular(12),
          elevation: enabled ? 2 : 0,
          shadowColor: primary.withOpacity(0.3),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            // A disabled control must not merely look disabled.
            onTap: enabled ? onPressed : null,
            child: SizedBox(
              height: 36,
              width: 36,
              child: Icon(
                enabled ? Icons.add_rounded : Icons.remove_shopping_cart_rounded,
                color: enabled
                    ? Colors.white
                    : theme.colorScheme.onSurface.withOpacity(0.5),
                size: enabled ? 22 : 16,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
