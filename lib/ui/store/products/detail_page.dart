// DIRECTION CONTRACT — Product detail (spec 1d), the page a tap on any product
// opens.
//
// THESIS: The store's rank is the trust signal, so it sits directly beneath the
//   price — the two facts a buying decision is made from, in one eye movement.
//   Everything else on the page is downstream of that pairing.
// OWN-WORLD: The page is a themed surface; the store card on it is navy in both
//   themes, like screen 1a's signage band and for the same reason — a shop sign
//   does not change colour when the room does. Hairlines, no shadows, radius off
//   the 9/11/13/16/18 scale.
// STORY: A shopper arrives from a grid, a shared link or the feed, sees the
//   product at full bleed, sees what it costs and who is selling it and where
//   that seller stands, and buys — without the actions ever scrolling away.
// FIRST VIEWPORT (424 × 764): media 330, then title, price, stock, the store's
//   standing and the three tiles. The description and the fulfilment chip
//   continue below the fold; the 50-high dock is pinned outside the scroll view,
//   so a description of any length cannot push the actions off the page.
// HONESTY: An unranked store gets no rank, never "#—". A shopper with no
//   location signal gets the store's city, not a fabricated distance. Sold out
//   disables both actions for real, and so does a store known to be inactive,
//   with the cart's own sentence above them. The spec's page dots and its "2–4 days"
//   delivery estimate have nothing behind them in this schema and are absent.
// DESKTOP: from 900 up the body is screen 4a, `web/product_detail_desktop.dart`.
//   Both compositions call the same actions (`product_detail_actions.dart`)
//   and state stock and fulfilment from the same widgets
//   (`product_detail_facts.dart`), so they cannot disagree about a product.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../Models/product.dart';
import '../../../Models/store.dart';
import '../../../Widgets/design_tokens.dart';
import '../../../Widgets/shimmer_loading.dart';
import '../../../helpers/change_notifiiers.dart';
import '../../../helpers/localization_helper.dart';
import '../../../helpers/seo_meta.dart';
import '../../../helpers/streams_providers.dart';
import '../../../l10n/app_localizations.dart';
import '../../Notification/commerce_ui.dart';
import '../../pages/StoerViews/components/store_profile_data.dart';
import 'components/product_detail_actions.dart';
import 'components/product_detail_data.dart';
import 'components/product_detail_dock.dart';
import 'components/product_detail_facts.dart';
import 'components/product_detail_media.dart';
import 'components/product_detail_standing.dart';
import 'web/product_detail_desktop.dart';

/// Above this the composition stops growing and centres — the spec draws one
/// mobile frame, and a 1440-wide product page is not it.
const double _maxContentWidth = 600;

class DetailPage extends ConsumerWidget {
  final String? productId;
  final String? storeId;

  const DetailPage({super.key, this.productId, this.storeId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Route resolution is unchanged: `/DetailPage` arrives with the ids the
    // cache state carries, `/product/:productId` with the ids in the URL.
    final id = productId?.trim() ?? '';

    // No id means nothing identifies a product: `/DetailPage` with an empty
    // cache. This used to fall back to `getProductDetail`, the first row of an
    // unfiltered search, so the shopper saw an arbitrary product that was not
    // the one they opened. The page says the product is missing instead.
    if (id.isEmpty) {
      return Scaffold(
        backgroundColor: Theme.of(context).colorScheme.surface,
        body: LayoutBuilder(
          builder: (context, constraints) =>
              constraints.maxWidth >= AgoraTokens.webBreakpoint
                  ? const _CentredMissingState()
                  : Center(
                      child: ConstrainedBox(
                        constraints:
                            const BoxConstraints(maxWidth: _maxContentWidth),
                        child: const _MissingState(),
                      ),
                    ),
        ),
      );
    }

    final params = ProductDetailParams(productId: id, storeId: storeId);
    final productDetail = ref.watch(getProductDetailById(params));

    // Contract with platform: `getProductDetailById` surfaces a failed fetch
    // as an `AsyncError` and keeps `[]` only for a genuinely missing row, so
    // the two `_MissingState`s below are not the same message — `failed`
    // picks between them. Both offer Retry.
    void retry() => ref.invalidate(getProductDetailById(params));

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      // Composition is chosen from the width this page was actually given, not
      // from the window. At and above 900 the page hands its body to screen
      // 4a's desktop composition (web/product_detail_desktop.dart); below it,
      // everything is the 1d composition, unchanged. 900 also moves tablet
      // landscape to the desktop composition — that is the project's single
      // breakpoint and it is followed rather than second-guessed here.
      body: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth >= AgoraTokens.webBreakpoint) {
            return productDetail.when(
              data: (products) {
                if (products.isEmpty) {
                  return _CentredMissingState(onRetry: retry);
                }
                final product = products.first;
                _setSeoMeta(product);
                return ProductDetailDesktop(product: product);
              },
              loading: () => const ProductDetailDesktopSkeleton(),
              error: (_, __) =>
                  _CentredMissingState(failed: true, onRetry: retry),
            );
          }

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: _maxContentWidth),
              child: productDetail.when(
                data: (products) {
                  if (products.isEmpty) return _MissingState(onRetry: retry);
                  final product = products.first;
                  _setSeoMeta(product);
                  return _ProductDetailView(product: product);
                },
                loading: () => const _LoadingState(),
                error: (_, __) => _MissingState(failed: true, onRetry: retry),
              ),
            ),
          );
        },
      ),
    );
  }

  void _setSeoMeta(ProductModel product) {
    final name = CommerceFallbacks.productName(product.name);
    final description = CommerceFallbacks.subtitle(
      product.description,
      fallback: name,
    );
    final image = productImageUrl(product);
    final uri = Uri.base;

    SeoMetaHelper.setTitle('$name – Agora');
    SeoMetaHelper.setMeta(name: 'description', content: description);
    SeoMetaHelper.setProperty(property: 'og:title', content: name);
    SeoMetaHelper.setProperty(property: 'og:description', content: description);
    if (image.isNotEmpty) {
      SeoMetaHelper.setProperty(property: 'og:image', content: image);
    }
    SeoMetaHelper.setProperty(property: 'og:url', content: uri.toString());
    SeoMetaHelper.setCanonical(uri.toString());
    SeoMetaHelper.setJsonLd('product-${product.id}', <String, dynamic>{
      '@context': 'https://schema.org',
      '@type': 'Product',
      'name': name,
      'description': description,
      'image': <String>[if (image.isNotEmpty) image],
      'brand': <String, String>{
        '@type': 'Brand',
        'name': product.storeName ?? '',
      },
      'offers': <String, String>{
        '@type': 'Offer',
        'priceCurrency': 'EGP',
        'price': product.price.toStringAsFixed(2),
        'url': uri.toString(),
        // The page computes availability anyway; asserting InStock
        // unconditionally put a claim in the markup that the page itself
        // contradicts three lines further down.
        'availability': productIsSoldOut(product)
            ? 'https://schema.org/OutOfStock'
            : 'https://schema.org/InStock',
      },
    });
  }
}

/// Media, then the page, then the dock.
class _ProductDetailView extends ConsumerWidget {
  final ProductModel product;

  const _ProductDetailView({required this.product});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final storeValue =
        ref.watch(selectedStoreStream(product.storeId)).valueOrNull;
    final store = storeValue is StoreModel ? storeValue : null;

    final soldOut = productIsSoldOut(product);
    // A store known to be inactive refuses both actions on the server; see
    // `productStoreRefusesOrders` for the rule and where commerce applies it.
    final storeRefuses = productStoreRefusesOrders(store);
    final canOrder = !soldOut && !storeRefuses;
    final distanceKm = productDistanceKm(
      product,
      store,
      ref.watch(deliveryFeeNotifierProvider),
    );

    return Column(
      children: <Widget>[
        Expanded(
          child: CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: <Widget>[
              SliverToBoxAdapter(child: ProductDetailMedia(product: product)),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(
                    AgoraTokens.mobilePageInset,
                    AgoraTokens.s18,
                    AgoraTokens.mobilePageInset,
                    AgoraTokens.s26,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      _TitleBlock(product: product),
                      const SizedBox(height: AgoraTokens.s14),
                      _PriceLine(product: product),
                      const SizedBox(height: 6),
                      ProductStockLine(product: product),
                      const SizedBox(height: AgoraTokens.s18),
                      ProductStoreStanding(
                        product: product,
                        store: store,
                        onTap: () => _openStore(context, ref),
                      ),
                      const SizedBox(height: AgoraTokens.s14),
                      ProductStatTiles(
                        storeId: product.storeId,
                        store: store,
                        distanceKm: distanceKm,
                      ),
                      const SizedBox(height: AgoraTokens.s22),
                      _Description(product: product),
                      const SizedBox(height: AgoraTokens.s16),
                      ProductFulfilmentChip(product: product),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        // Rebuilt when this product's Add to cart write starts or ends, so
        // the dock shows progress and cannot start a second write.
        ValueListenableBuilder<Set<String>>(
          valueListenable: productCartWritesInFlight,
          builder: (_, inFlight, __) => ProductActionDock(
            soldOut: soldOut,
            busy: inFlight.contains(product.id),
            // The same sentence the cart and checkout show for this store.
            note: storeRefuses
                ? AppLocalizations.of(context)!.cartBlockedStoreClosed
                : null,
            // Sold out, or a store not taking orders, is not a styling state:
            // the taps genuinely do nothing, because the server would refuse.
            onAddToCart: canOrder ? () => _addToCart(context, ref) : null,
            onBuyNow: canOrder ? () => _buyNow(context, ref) : null,
          ),
        ),
      ],
    );
  }

  // The three actions live in `components/product_detail_actions.dart`, where
  // screen 4a's desktop buy column calls the same functions.
  void _openStore(BuildContext context, WidgetRef ref) =>
      openProductStore(context, ref, product);

  Future<void> _addToCart(BuildContext context, WidgetRef ref) =>
      addProductToCart(context, ref, product);

  void _buyNow(BuildContext context, WidgetRef ref) =>
      buyProductNow(context, ref, product);
}

/// The name, and the category it belongs to.
class _TitleBlock extends ConsumerWidget {
  final ProductModel product;

  const _TitleBlock({required this.product});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final category = productCategoryLabel(product);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(
          CommerceFallbacks.productName(
            product.name,
            localizations: AppLocalizations.of(context),
          ),
          // Two lines, then it ellipsizes. A product name is seller-entered
          // free text and routinely longer than "Ribbed knit tee".
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: ref
              .localizedStyle(AgoraTokens.title20)
              .copyWith(color: theme.colorScheme.onSurface),
        ),
        if (category.isNotEmpty) ...<Widget>[
          const SizedBox(height: 5),
          Text(
            category,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: ref.localizedStyle(AgoraTokens.label115).copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
          ),
        ],
      ],
    );
  }
}

/// "500 EGP", with the pre-discount price struck through beside it.
///
/// The saving as a percentage is on the media, not here: the strikethrough
/// already says a discount exists, and repeating it would spend a second line
/// on one fact.
class _PriceLine extends ConsumerWidget {
  final ProductModel product;

  const _PriceLine({required this.product});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final soldOut = productIsSoldOut(product);

    final priceColour = soldOut
        ? theme.colorScheme.onSurfaceVariant
        : theme.colorScheme.onSurface;

    // A 24/900 plate cannot grow with the user's text scale next to a currency
    // label and a strikethrough; `FittedBox` shrinks the whole line instead of
    // letting a six-figure price wrap or clip at a 320 frame.
    return MediaQuery.withNoTextScaling(
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              Text(
                latinPrice(product.price),
                // Prices stay Western digits in both languages, as
                // `DiscoveryProductCard` already renders them.
                textDirection: TextDirection.ltr,
                maxLines: 1,
                style: AgoraTokens.numerals(AgoraTokens.numeral24)
                    .copyWith(color: priceColour),
              ),
              const SizedBox(width: 5),
              Padding(
                padding: const EdgeInsetsDirectional.only(bottom: 2),
                child: Text(
                  ref.l((l) => l.egp),
                  maxLines: 1,
                  style: ref.localizedStyle(AgoraTokens.label12).copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                ),
              ),
              if (productHasDiscount(product)) ...<Widget>[
                const SizedBox(width: AgoraTokens.s10),
                Padding(
                  padding: const EdgeInsetsDirectional.only(bottom: 2),
                  child: Text(
                    latinPrice(product.originalPrice),
                    textDirection: TextDirection.ltr,
                    maxLines: 1,
                    style: AgoraTokens.numerals(AgoraTokens.label115).copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      decoration: TextDecoration.lineThrough,
                      decorationColor: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// The seller's own copy, given room to breathe.
class _Description extends ConsumerWidget {
  final ProductModel product;

  const _Description({required this.product});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    return Text(
      CommerceFallbacks.subtitle(
        product.description,
        // Was a hardcoded English sentence, which an Arabic reader saw in
        // English on a page that was otherwise entirely translated.
        fallback: ref.l((l) => l.productNoDescription),
      ),
      style: ref.localizedStyle(AgoraTokens.body135).copyWith(
            color: theme.colorScheme.onSurface.withOpacity(0.8),
          ),
    );
  }
}

/// The page's shape while the product is in flight, so nothing jumps when it
/// lands.
class _LoadingState extends StatelessWidget {
  const _LoadingState();

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        ThemedShimmer(
          child: Container(
            height: AgoraTokens.productDetailMedia + topInset,
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
          ),
        ),
        const Expanded(
          child: Padding(
            padding: EdgeInsetsDirectional.fromSTEB(
              AgoraTokens.mobilePageInset,
              AgoraTokens.s18,
              AgoraTokens.mobilePageInset,
              0,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                _SkeletonBar(height: 22, widthFactor: 0.7),
                SizedBox(height: AgoraTokens.s14),
                _SkeletonBar(height: 26, widthFactor: 0.4),
                SizedBox(height: AgoraTokens.s18),
                _SkeletonBar(height: 74, widthFactor: 1),
                SizedBox(height: AgoraTokens.s14),
                _SkeletonBar(height: 62, widthFactor: 1),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _SkeletonBar extends StatelessWidget {
  final double height;
  final double widthFactor;

  const _SkeletonBar({required this.height, required this.widthFactor});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: FractionallySizedBox(
        alignment: AlignmentDirectional.centerStart,
        widthFactor: widthFactor,
        child: ThemedShimmer(
          child: Container(
            height: height,
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(AgoraTokens.r11),
            ),
          ),
        ),
      ),
    );
  }
}

/// [_MissingState] on desktop: the same message at the width the mobile page
/// gives it, centred, rather than one line of copy stretched across 1440.
class _CentredMissingState extends StatelessWidget {
  final bool failed;
  final VoidCallback? onRetry;

  const _CentredMissingState({this.failed = false, this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: _maxContentWidth),
        child: _MissingState(failed: failed, onRetry: onRetry),
      ),
    );
  }
}

/// No product behind the id — a stale share link, or a listing that has been
/// taken down — or a load that failed. Offers Retry when there is something
/// to retry, and Back, rather than a dead end.
class _MissingState extends ConsumerWidget {
  /// The fetch failed, so the page must not claim the product was removed.
  final bool failed;

  /// Null when there is no request to repeat (no id at all).
  final VoidCallback? onRetry;

  const _MissingState({this.failed = false, this.onRetry});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final retry = onRetry;

    return Padding(
      padding: const EdgeInsetsDirectional.all(AgoraTokens.s26),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          Icon(
            Icons.inventory_2_outlined,
            size: AgoraTokens.avatar40,
            color: theme.colorScheme.onSurfaceVariant,
          ),
          const SizedBox(height: AgoraTokens.s16),
          Text(
            failed ? l10n.somethingWentWrong : l10n.productMissingTitle,
            textAlign: TextAlign.center,
            style: ref
                .localizedStyle(AgoraTokens.title17)
                .copyWith(color: theme.colorScheme.onSurface),
          ),
          if (!failed) ...<Widget>[
            const SizedBox(height: AgoraTokens.s10),
            Text(
              l10n.productMissingBody,
              textAlign: TextAlign.center,
              style: ref.localizedStyle(AgoraTokens.body135).copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
            ),
          ],
          const SizedBox(height: AgoraTokens.s22),
          if (retry != null) ...<Widget>[
            SizedBox(
              height: AgoraTokens.primaryButtonMin,
              child: FilledButton(
                onPressed: retry,
                style: FilledButton.styleFrom(
                  // The state's one primary action: plum with its own ink.
                  backgroundColor: theme.colorScheme.primary,
                  foregroundColor: theme.colorScheme.onPrimary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AgoraTokens.r13),
                  ),
                ),
                child: Text(l10n.retry),
              ),
            ),
            const SizedBox(height: AgoraTokens.s10),
          ],
          TextButton(
            onPressed: () {
              if (Navigator.of(context).canPop()) {
                Navigator.of(context).pop();
              } else {
                context.go('/');
              }
            },
            child: Text(l10n.back),
          ),
        ],
      ),
    );
  }
}
