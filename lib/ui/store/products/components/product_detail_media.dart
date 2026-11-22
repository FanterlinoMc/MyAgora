// The lead image — spec 1d, "Media full-bleed 330 h · overlay buttons 36
// circle".
//
// HONESTY: the spec draws page dots ("18×4 active / 4×4") under this image.
// `products` carries exactly one image column, so there is one photograph and
// nothing to page between. Dots over a single image would promise a gallery
// that does not exist, so there are none.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../Models/product.dart';
import '../../../../Widgets/design_tokens.dart';
import '../../../../core/deep_links/application/providers/deep_link_service.dart';
import '../../../../helpers/localization_helper.dart';
import '../../../../helpers/streams_providers.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../providers/unified_favorites_provider.dart';
import '../../../Notification/favorite_heart_button.dart';
import '../../../pages/explore/components/storefront.dart';
import 'product_detail_data.dart';

/// Full-bleed product photography with back, share and save over it.
class ProductDetailMedia extends ConsumerWidget {
  final ProductModel product;

  /// Null is screen 1d: the full-bleed 330 plus the status-bar inset. Screen
  /// 4a passes its own hero height, and the media then sits *on* the page
  /// rather than under the status bar, so no inset is added to the height or
  /// to the buttons — 900 also catches tablet landscape, where that inset is
  /// not zero and would otherwise push the buttons down a framed hero.
  final double? height;

  /// Screen 1d draws a back button on the media; screen 4a carries back in
  /// its breadcrumb row instead.
  final bool showBack;

  /// "overlay buttons 36 circle" on 1d, "38 circle" on 4a.
  final double buttonSize;

  /// How far the buttons and the discount badge sit from the media's edges.
  final double overlayInset;

  const ProductDetailMedia({
    super.key,
    required this.product,
    this.height,
    this.showBack = true,
    this.buttonSize = AgoraTokens.overlayButton36,
    this.overlayInset = AgoraTokens.mobilePageInset,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final soldOut = productIsSoldOut(product);
    final imageUrl = productImageUrl(product);

    // The media runs under the status bar; the buttons on it are what has to
    // clear the notch, so the inset is added to the height rather than padding
    // the photograph away from the top of the page.
    final fullBleed = height == null;
    final topInset = fullBleed ? MediaQuery.paddingOf(context).top : 0.0;
    final buttonTop =
        fullBleed ? topInset + AgoraTokens.s10 : overlayInset;

    return SizedBox(
      height: height ?? AgoraTokens.productDetailMedia + topInset,
      width: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          // No `Hero`. The page this replaced flew a hero tagged with the bare
          // image URL, while `DiscoveryProductCard` tags its thumbnail
          // "url_productId_id" — the tags never matched, so the transition
          // never ran. A hero that cannot find its partner is dead weight and a
          // latent duplicate-tag crash, so it is gone rather than guessed at.
          //
          // A sold-out shot is greyscaled, which reads before any badge does.
          // The filter wraps only that path: an identity matrix on every
          // product would add a compositing layer for no visual effect.
          _MaybeDesaturate(
            enabled: soldOut,
            child: StorefrontFrontage(
              imageUrl: imageUrl,
              category: productCategoryLabel(product),
              iconSize: AgoraTokens.icon24 * 2,
            ),
          ),
          // A scrim under the buttons only. Vertical, so it does not mirror,
          // and it stops well short of the middle so the product is not dimmed
          // for the sake of three glyphs.
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: <Color>[Color(0x990F2A1D), Color(0x000F2A1D)],
                stops: <double>[0, 0.38],
              ),
            ),
          ),
          if (soldOut) const ColoredBox(color: Color(0x590D1F17)),
          if (showBack)
            PositionedDirectional(
              top: buttonTop,
              start: overlayInset,
              child: _MediaBackButton(size: buttonSize),
            ),
          PositionedDirectional(
            top: buttonTop,
            end: overlayInset,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                _ShareButton(product: product, size: buttonSize),
                const SizedBox(width: AgoraTokens.s10),
                _SaveButton(product: product, size: buttonSize),
              ],
            ),
          ),
          if (productHasDiscount(product) && !soldOut)
            PositionedDirectional(
              bottom: AgoraTokens.s14,
              start: overlayInset,
              child: _DiscountBadge(percent: productDiscountPercent(product)),
            ),
        ],
      ),
    );
  }
}

/// Greyscale, for sold-out imagery. Returns [child] untouched otherwise.
class _MaybeDesaturate extends StatelessWidget {
  final bool enabled;
  final Widget child;

  const _MaybeDesaturate({required this.enabled, required this.child});

  @override
  Widget build(BuildContext context) {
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
}

/// Back, over the media.
///
/// Always present, and both of its outcomes are real: opened from the feed or a
/// grid it pops, and opened from a shared `/product/:productId` link — where
/// there is nothing beneath it — it goes home rather than stranding the
/// visitor. The page it replaced carried no back affordance at all.
class _MediaBackButton extends ConsumerWidget {
  final double size;

  const _MediaBackButton({required this.size});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return _OverlayButton(
      size: size,
      label: ref.l((l) => l.back),
      // `Icons.arrow_back` is declared `matchTextDirection: true`, so it
      // mirrors itself in Arabic. A directional glyph is one of the few things
      // that must flip.
      icon: Icons.arrow_back,
      onTap: () {
        if (Navigator.of(context).canPop()) {
          Navigator.of(context).pop();
        } else {
          context.go('/');
        }
      },
    );
  }
}

/// Copies a deep link to this product.
class _ShareButton extends ConsumerWidget {
  final ProductModel product;
  final double size;

  const _ShareButton({required this.product, required this.size});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return _OverlayButton(
      size: size,
      label: ref.l((l) => l.share),
      icon: Icons.ios_share_rounded,
      onTap: () => _share(context, ref),
    );
  }

  Future<void> _share(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);

    try {
      final link =
          await ref.read(deepLinkServiceProvider.notifier).generateProductLink(
                productId: product.id,
                storeId: product.storeId,
                title: product.name.isNotEmpty ? product.name : null,
                description:
                    product.description.isNotEmpty ? product.description : null,
                imageUrl: (product.photoUrl?.isNotEmpty ?? false)
                    ? product.photoUrl
                    : null,
              );

      await Clipboard.setData(ClipboardData(text: link));
      messenger.showSnackBar(
        SnackBar(
          content: Text(l10n.productLinkCopied),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (_) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(l10n.error),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }
}

/// The wishlist toggle, backed by `unifiedFavoritesProvider` — the same
/// provider the discovery grid's card writes through.
class _SaveButton extends ConsumerWidget {
  final ProductModel product;
  final double size;

  const _SaveButton({required this.product, required this.size});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (product.id.isEmpty) return const SizedBox.shrink();

    final isFavorited = ref.watch(isProductFavoritedProvider(product.id));
    final isPending = ref.watch(isProductFavoritePendingProvider(product.id));
    final label =
        ref.l((l) => isFavorited ? l.removeFromWishlist : l.addToWishlist);

    return Semantics(
      button: true,
      label: label,
      child: Material(
        // Navy behind the glyph: what is underneath is an arbitrary
        // photograph, not a themed page.
        color: AgoraTokens.navy.withOpacity(0.55),
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: SizedBox(
          width: size,
          height: size,
          child: FavoriteHeartButton(
            isFavorited: isFavorited,
            isBusy: isPending,
            size: AgoraTokens.icon19,
            iconColor: AgoraTokens.ink,
            backgroundColor: Colors.transparent,
            tooltip: label,
            onPressed: () => _toggle(context, ref),
          ),
        ),
      ),
    );
  }

  Future<void> _toggle(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context)!;

    if (ref.read(supabaseProvider).user == null) {
      showFavoriteFeedback(
        context,
        message: l10n.productSignInToSave,
        isError: true,
      );
      return;
    }

    final result =
        await ref.read(unifiedFavoritesProvider.notifier).toggleProduct(
              productId: product.id,
              storeId: product.storeId,
              productName: product.name,
            );

    if (!context.mounted) return;
    showFavoriteFeedback(
      context,
      message: result.message,
      isError: !result.success,
    );
  }
}

/// One circle over the photograph — 36 on 1d, 38 on 4a.
class _OverlayButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final double size;

  const _OverlayButton({
    required this.label,
    required this.icon,
    required this.onTap,
    required this.size,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: Tooltip(
        message: label,
        child: Material(
          color: AgoraTokens.navy.withOpacity(0.55),
          shape: const CircleBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: SizedBox(
              width: size,
              height: size,
              child: Icon(
                icon,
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

/// "20% OFF", on the media rather than beside the price.
///
/// The price line already carries the strikethrough; repeating the saving as a
/// second chip down there would spend two lines on one fact.
class _DiscountBadge extends ConsumerWidget {
  final int percent;

  const _DiscountBadge({required this.percent});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;

    // The redesign's sale badge: the danger role on its tint
    // (`--danger` on `--danger-tint`), not a plum fill.
    return Container(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: AgoraTokens.s10,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: colorScheme.errorContainer,
        borderRadius: BorderRadius.circular(AgoraTokens.r9),
      ),
      child: Text(
        ref.l((l) => l.percentOff(percent)),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: ref
            .localizedStyle(AgoraTokens.eyebrow11)
            .copyWith(color: colorScheme.onErrorContainer),
      ),
    );
  }
}
