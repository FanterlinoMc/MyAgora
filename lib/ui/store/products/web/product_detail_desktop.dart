// DIRECTION CONTRACT — Product detail, desktop (spec 4a)
//
// THESIS: "Gallery and buy box split. The store card with its rank lives
//   inside the buy column, above the actions, so the trust signal is read on
//   the way to the button rather than below the fold." Desktop does not get a
//   wider 1d: the column that scrolls on a phone stands beside the photograph
//   here, and the order inside it — price, then who is selling and where they
//   stand, then the buttons — is the whole design.
// OWN-WORLD: Everything comes off `AgoraTokens`. The store card is 1d's navy
//   card, reused, for 1d's reason — a shop sign does not change colour when
//   the room does; the tiles, actions and prose around it follow the theme.
// SOURCED: rank and month-over-month movement come from 1d's
//   `ProductStoreStanding` (`storeRankStandingProvider`,
//   `storeMonthlyMovementProvider`); score and review count from
//   `storeReviewSummaryProvider`; distance from 1d's `productDistanceKm` over
//   the shopper's real location signal; "All N products" is the length of the
//   same `storeProfileProductsProvider` list screen 2b's grid renders. The
//   actions are 1d's own functions (`product_detail_actions.dart`), not a copy.
// HONESTY: The spec draws a thumb rail with "+2". `products` carries exactly
//   one image column (`photo_url`), so there is one hero and no rail — a rail
//   of one thumbnail would promise a gallery that does not exist.
// HONESTY: "▲ 2 today" is month-over-month movement, labelled as such by 1d's
//   standing line; no daily rank history exists. No arrow without movement.
// HONESTY: "Delivery 2–4 days" and "In-store pickup" are drawn side by side;
//   a product has one `product_type`, so one chip states the real one, with
//   no delivery window (none is recorded anywhere in the schema).
// HONESTY: "2.1 km from you" appears only with a real location signal. With
//   none, the third tile is 1d's CITY tile — the store's own city, captioned
//   as a city and not as a distance — so the two compositions cannot disagree
//   about one product and the row never re-flows from three tiles to two.
// HONESTY: The spec's "Ranked ›" crumb is omitted. The web shell opens on the
//   Feed tab and no route lands on its Ranked tab, so the crumb could only
//   link somewhere other than where it says.
//
// WIDTHS THIS WAS BUILT AGAINST
//   spine   = min(viewport − 2×32, 1200), centred.
//   split   = gallery flex · gap 28 · buy column 412 fixed.
//   gallery = spine − 440, which is ≥ 396 by construction: this composition
//             only engages at ≥ 900, where the spine is ≥ 836.
//   1440 → spine 1200 (capped) → hero 760 × 508. "More" tiles 286.5 wide.
//   1272 → spine 1200 (capped) → hero 760 × 508, same as the canvas.
//   1024 → spine  960 → hero 520 × 508, about square. Tiles 226.5.
//    900 → spine  836 → hero 396 × 508, about the spec's 4:5. Tiles 195.5.
//    899 → the mobile composition, 1d, unchanged (`detail_page.dart`).
//   The buy column is 412 at every one of those widths, so everything inside
//   it is laid out once: stat tiles (412 − 2×10) ÷ 3 = 130.7 each, 106.7
//   inner; primary action 412 − 150 − 10 = 252; store card text column
//   412 − 32 − 46 − 12 − 10 − 17 = 295.

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../Models/product.dart';
import '../../../../Models/store.dart';
import '../../../../Widgets/design_tokens.dart';
import '../../../../Widgets/shimmer_loading.dart';
import '../../../../helpers/change_notifiiers.dart';
import '../../../../helpers/localization_helper.dart';
import '../../../../helpers/remote_image_decode.dart';
import '../../../../helpers/router.dart' show productLocation;
import '../../../../helpers/streams_providers.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../Notification/commerce_ui.dart';
import '../../../pages/StoerViews/components/store_products_grid.dart';
import '../../../pages/StoerViews/components/store_profile_data.dart';
import '../components/product_detail_actions.dart';
import '../components/product_detail_data.dart';
import '../components/product_detail_dock.dart'
    show ProductOrderingNote, productStoreRefusesOrders;
import '../components/product_detail_facts.dart';
import '../components/product_detail_media.dart';
import '../components/product_detail_standing.dart';

/// The gap between the two actions. The page rhythm's smallest step.
const double _actionGap = AgoraTokens.s10;

/// "More from this store" media height — the top of the spec's product-media
/// scale, the same photograph size screen 3b's desktop grid uses.
const double _moreMediaHeight = AgoraTokens.productMedia186;

/// The spine at [maxWidth]. Written out rather than `clamp`, which returns
/// `num` and would not satisfy `BoxConstraints.maxWidth`.
double _spineFor(double maxWidth) {
  final double available = maxWidth - AgoraTokens.webContentInset * 2;
  if (available <= 0) return 0;
  return available > AgoraTokens.webSpineMin
      ? AgoraTokens.webSpineMin
      : available;
}

/// Screen 4a's body. `DetailPage` builds it from 900 up.
class ProductDetailDesktop extends ConsumerWidget {
  final ProductModel product;

  const ProductDetailDesktop({super.key, required this.product});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final storeValue =
        ref.watch(selectedStoreStream(product.storeId)).valueOrNull;
    final store = storeValue is StoreModel ? storeValue : null;

    final distanceKm = productDistanceKm(
      product,
      store,
      ref.watch(deliveryFeeNotifierProvider),
    );

    return SafeArea(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final double spine = _spineFor(constraints.maxWidth);

          return SingleChildScrollView(
            padding: const EdgeInsetsDirectional.fromSTEB(
              AgoraTokens.webContentInset,
              AgoraTokens.s18,
              AgoraTokens.webContentInset,
              AgoraTokens.s26 * 2,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: spine),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    _Breadcrumb(product: product, store: store),
                    const SizedBox(height: AgoraTokens.s18),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Expanded(child: _Hero(product: product)),
                        const SizedBox(width: AgoraTokens.webColumnGapMax),
                        SizedBox(
                          width: AgoraTokens.webBuyColumn412,
                          child: _BuyColumn(
                            product: product,
                            store: store,
                            distanceKm: distanceKm,
                          ),
                        ),
                      ],
                    ),
                    _MoreFromStore(product: product),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Back · Store name › Product name.
///
/// The page is a top-level route with no shell above it on web, so this row
/// is the page's only way back — it replaces the back button 1d floats on the
/// photograph.
class _Breadcrumb extends ConsumerWidget {
  final ProductModel product;
  final StoreModel? store;

  const _Breadcrumb({required this.product, required this.store});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;
    final storeName = _storeName();
    final crumbStyle = ref.localizedStyle(AgoraTokens.label13);

    return Row(
      children: <Widget>[
        Tooltip(
          message: l10n.back,
          child: Semantics(
            button: true,
            label: l10n.back,
            // An icon control: the card fill with a control edge.
            child: Material(
              color: colorScheme.surfaceContainerLow,
              shape: CircleBorder(
                side: BorderSide(
                  color: colorScheme.outline,
                  width: AgoraTokens.hairlineWidth,
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () {
                  if (Navigator.of(context).canPop()) {
                    Navigator.of(context).pop();
                  } else {
                    context.go('/');
                  }
                },
                child: SizedBox(
                  width: AgoraTokens.minTarget,
                  height: AgoraTokens.minTarget,
                  // Declared `matchTextDirection: true`, so it points the way
                  // back is in both languages.
                  child: Icon(
                    Icons.arrow_back,
                    size: AgoraTokens.icon19,
                    color: colorScheme.onSurface,
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: AgoraTokens.s14),
        if (storeName.isNotEmpty) ...<Widget>[
          Flexible(
            child: InkWell(
              onTap: product.storeId.isEmpty
                  ? null
                  : () => openProductStore(context, ref, product),
              borderRadius: BorderRadius.circular(AgoraTokens.r5),
              child: Padding(
                padding: const EdgeInsetsDirectional.symmetric(
                  vertical: 6,
                  horizontal: 2,
                ),
                child: Text(
                  storeName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: crumbStyle.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
          ),
          // Declared `matchTextDirection`, so it points at the product in both
          // directions.
          Icon(
            Icons.chevron_right_rounded,
            size: AgoraTokens.icon18,
            color: colorScheme.onSurfaceVariant,
          ),
        ],
        Flexible(
          child: Text(
            CommerceFallbacks.productName(product.name, localizations: l10n),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: crumbStyle.copyWith(color: colorScheme.onSurface),
          ),
        ),
      ],
    );
  }

  String _storeName() {
    final fromStore = store?.businessName.trim() ?? '';
    if (fromStore.isNotEmpty) return fromStore;
    return product.storeName?.trim() ?? '';
  }
}

/// "Hero 508 h r20 · overlay buttons 38 circle" — 1d's media, framed.
///
/// Share and save are 1d's own buttons at 4a's size, so the favourites and
/// deep-link wiring is the shipped wiring. Sold-out greyscale and the discount
/// badge come with it.
class _Hero extends StatelessWidget {
  final ProductModel product;

  const _Hero({required this.product});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(AgoraTokens.r20),
      child: ProductDetailMedia(
        product: product,
        height: AgoraTokens.productDetailMediaWeb,
        showBack: false,
        buttonSize: AgoraTokens.overlayButton38,
        overlayInset: AgoraTokens.s16,
      ),
    );
  }
}

/// Title, price, the store's standing, the actions, then the seller's copy.
class _BuyColumn extends ConsumerWidget {
  final ProductModel product;
  final StoreModel? store;
  final double? distanceKm;

  const _BuyColumn({
    required this.product,
    required this.store,
    required this.distanceKm,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final soldOut = productIsSoldOut(product);
    // 1d's rule (`productStoreRefusesOrders`): an inactive store refuses both
    // actions on the server, so they are disabled here with the reason above.
    final storeRefuses = productStoreRefusesOrders(store);
    final canOrder = !soldOut && !storeRefuses;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _Title(product: product),
        const SizedBox(height: AgoraTokens.s14),
        _PriceRow(product: product),
        const SizedBox(height: AgoraTokens.s22),
        // The trust signal, on the way to the button.
        ProductStoreStanding(
          product: product,
          store: store,
          padding: AgoraTokens.s16,
          onTap: () => openProductStore(context, ref, product),
        ),
        const SizedBox(height: AgoraTokens.s10),
        ProductStatTiles(
          storeId: product.storeId,
          store: store,
          distanceKm: distanceKm,
        ),
        const SizedBox(height: AgoraTokens.s22),
        if (storeRefuses) ...<Widget>[
          ProductOrderingNote(
            text: AppLocalizations.of(context)!.cartBlockedStoreClosed,
          ),
          const SizedBox(height: AgoraTokens.s10),
        ],
        Row(
          children: <Widget>[
            Expanded(
              // Rebuilt when this product's Add to cart write starts or ends:
              // progress in the button, and no second write.
              child: ValueListenableBuilder<Set<String>>(
                valueListenable: productCartWritesInFlight,
                builder: (_, inFlight, __) => _ActionButton(
                  label: ref.l((l) => soldOut ? l.outOfStock : l.addToCart),
                  icon: soldOut ? null : Icons.add_shopping_cart_rounded,
                  filled: true,
                  busy: inFlight.contains(product.id),
                  // Sold out, or a store not taking orders, is not a styling
                  // state: the taps genuinely do nothing, because the server
                  // would refuse them.
                  onTap: canOrder
                      ? () => addProductToCart(context, ref, product)
                      : null,
                ),
              ),
            ),
            const SizedBox(width: _actionGap),
            SizedBox(
              width: AgoraTokens.webSecondaryActionWidth,
              child: _ActionButton(
                // The spec's label. It is the direct-checkout path 1d's
                // "Buy now" takes — this product alone, bypassing the cart.
                label: ref.l((l) => l.checkout),
                filled: false,
                onTap: canOrder
                    ? () => buyProductNow(context, ref, product)
                    : null,
              ),
            ),
          ],
        ),
        const SizedBox(height: AgoraTokens.s14),
        ProductFulfilmentChip(product: product),
        const SizedBox(height: AgoraTokens.s26),
        _Description(product: product),
      ],
    );
  }
}

/// "Title 28/900", and the category it belongs to.
class _Title extends ConsumerWidget {
  final ProductModel product;

  const _Title({required this.product});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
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
          // Three lines, then it ellipsizes. A product name is seller-entered
          // free text; at 412 three lines of 28/900 is about 70 characters.
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
          style: ref
              .localizedStyle(AgoraTokens.displayWeb28)
              .copyWith(color: colorScheme.onSurface),
        ),
        if (category.isNotEmpty) ...<Widget>[
          const SizedBox(height: 6),
          Text(
            category,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: ref
                .localizedStyle(AgoraTokens.label13)
                .copyWith(color: colorScheme.onSurfaceVariant),
          ),
        ],
      ],
    );
  }
}

/// "500 EGP · In stock" — spec 4a puts the stock label on the price line.
///
/// A [Wrap], not a [Row]: a six-figure price with a strikethrough beside it,
/// then "Only 3 left" in Arabic at a raised text scale, does not fit 412 on
/// one line, and a Wrap drops the stock label under the price rather than
/// overflowing. The price itself takes 1d's exemption — a 34/900 plate does
/// not grow with text scale, and `FittedBox` shrinks it rather than clipping.
class _PriceRow extends ConsumerWidget {
  final ProductModel product;

  const _PriceRow({required this.product});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final soldOut = productIsSoldOut(product);
    final priceColour =
        soldOut ? colorScheme.onSurfaceVariant : colorScheme.onSurface;

    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.end,
      spacing: AgoraTokens.s14,
      runSpacing: 6,
      children: <Widget>[
        MediaQuery.withNoTextScaling(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: <Widget>[
                Text(
                  latinPrice(product.price),
                  // Western digits in both languages, as 1d renders them.
                  textDirection: TextDirection.ltr,
                  maxLines: 1,
                  style: AgoraTokens.numerals(AgoraTokens.numeral34)
                      .copyWith(color: priceColour),
                ),
                const SizedBox(width: 6),
                Padding(
                  padding: const EdgeInsetsDirectional.only(bottom: 3),
                  child: Text(
                    ref.l((l) => l.egp),
                    maxLines: 1,
                    style: ref
                        .localizedStyle(AgoraTokens.label13)
                        .copyWith(color: colorScheme.onSurfaceVariant),
                  ),
                ),
                if (productHasDiscount(product)) ...<Widget>[
                  const SizedBox(width: AgoraTokens.s10),
                  Padding(
                    padding: const EdgeInsetsDirectional.only(bottom: 3),
                    child: Text(
                      latinPrice(product.originalPrice),
                      textDirection: TextDirection.ltr,
                      maxLines: 1,
                      style: AgoraTokens.numerals(AgoraTokens.label13).copyWith(
                        color: colorScheme.onSurfaceVariant,
                        decoration: TextDecoration.lineThrough,
                        decorationColor: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsetsDirectional.only(bottom: 4),
          child: ProductStockLine(product: product),
        ),
      ],
    );
  }
}

/// "CTA: Add to cart flex 52 h r13 · Checkout 150×52".
///
/// The box height is fixed and the *label* gives way — `FittedBox` scales it
/// rather than letting Arabic at a raised text scale burst a 52-high button.
class _ActionButton extends ConsumerWidget {
  final String label;
  final IconData? icon;
  final bool filled;

  /// Null disables the action for real — not merely in appearance.
  final VoidCallback? onTap;

  /// Progress in place of the label, taps ignored, colours kept: the button
  /// is working, not disabled.
  final bool busy;

  const _ActionButton({
    required this.label,
    required this.filled,
    required this.onTap,
    this.icon,
    this.busy = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final enabled = onTap != null;

    final Color background;
    final Color foreground;
    // 1d's dock rule: filled is the page's one primary action (plum with
    // `onPrimary`); the other is the secondary (card fill, control edge, plum
    // label). Disabled, both take the inset fill and muted ink.
    if (filled) {
      background =
          enabled ? colorScheme.primary : colorScheme.surfaceContainer;
      foreground =
          enabled ? colorScheme.onPrimary : colorScheme.onSurfaceVariant;
    } else {
      background =
          enabled ? colorScheme.surfaceContainerLow : colorScheme.surfaceContainer;
      foreground = enabled ? colorScheme.primary : colorScheme.onSurfaceVariant;
    }

    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      child: Material(
        color: background,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AgoraTokens.r13),
          side: filled && enabled
              ? BorderSide.none
              : BorderSide(
                  color: enabled
                      ? colorScheme.outline
                      : colorScheme.outlineVariant,
                  width: AgoraTokens.hairlineWidth,
                ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: busy ? null : onTap,
          child: Container(
            height: AgoraTokens.primaryButtonMax,
            alignment: Alignment.center,
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: AgoraTokens.s14,
            ),
            child: busy
                ? SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: foreground,
                    ),
                  )
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      if (icon != null) ...<Widget>[
                        Icon(icon, size: AgoraTokens.icon17, color: foreground),
                        const SizedBox(width: 8),
                      ],
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            label,
                            maxLines: 1,
                            style: ref
                                .localizedStyle(AgoraTokens.title15)
                                .copyWith(color: foreground),
                          ),
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

/// "Description at desktop width" — the seller's copy with room to run.
///
/// At 412 the measure is already inside `webReadingColumnMax`; the cap is
/// still applied so the rule holds if the column is ever widened.
class _Description extends ConsumerWidget {
  final ProductModel product;

  const _Description({required this.product});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final heading = ref.l((l) => l.productDescription);

    return ConstrainedBox(
      constraints: const BoxConstraints(
        maxWidth: AgoraTokens.webReadingColumnMax,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            // Arabic is not a bicameral script, so it is left as written.
            AgoraTokens.isArabic(context) ? heading : heading.toUpperCase(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: ref
                .localizedStyle(AgoraTokens.eyebrow10)
                .copyWith(color: colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: AgoraTokens.s10),
          Text(
            CommerceFallbacks.subtitle(
              product.description,
              fallback: ref.l((l) => l.productNoDescription),
            ),
            style: ref
                .localizedStyle(AgoraTokens.body145)
                .copyWith(color: colorScheme.onSurface.withOpacity(0.8)),
          ),
        ],
      ),
    );
  }
}

/// "More from this store · All 34 products", then up to four of the store's
/// other active products.
///
/// Absent — not an empty row — while the list loads, when the product has no
/// store, and when this is the store's only product. When the load fails the
/// rail keeps its heading and says so in one compact line with Retry
/// (`_MoreFromStoreFailed`), so a failure cannot read as a store with nothing
/// else. The count is the length of the same list screen 2b's grid renders,
/// so the link promises exactly what the store page shows.
class _MoreFromStore extends ConsumerWidget {
  final ProductModel product;

  const _MoreFromStore({required this.product});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    // The tiles come from the filtered list; the failure and retry flags come
    // from the source family. `storeProfileProductsProvider` is derived with
    // `whenData`, so it is not relied on to carry an error across a reload.
    final sourceKey = (storeId: product.storeId, productType: '');
    final source = ref.watch(getProductsFamily(sourceKey));
    final async = ref.watch(storeProfileProductsProvider(product.storeId));
    final heading = ref.l((l) => l.productMoreFromStore);
    final headingText = Text(
      AgoraTokens.isArabic(context) ? heading : heading.toUpperCase(),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: ref
          .localizedStyle(AgoraTokens.eyebrow11)
          .copyWith(color: colorScheme.onSurfaceVariant),
    );

    // On `getProductsFamily` (a `FutureProvider`), a reload after a failure
    // keeps the previous error, so `hasError` stays true while the retry is
    // in flight: the line does not vanish and come back, and its button
    // shows progress instead.
    if (source.hasError && product.storeId.isNotEmpty) {
      return Padding(
        padding: const EdgeInsetsDirectional.only(top: AgoraTokens.s26 * 2),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            headingText,
            const SizedBox(height: AgoraTokens.s14),
            _MoreFromStoreFailed(
              retrying: source.isLoading,
              // The source family, not the derived provider: invalidating
              // `storeProfileProductsProvider` would re-map the cached error.
              onRetry: () => ref.invalidate(getProductsFamily(sourceKey)),
            ),
          ],
        ),
      );
    }

    final all = async.valueOrNull;
    if (all == null) return const SizedBox.shrink();

    final others = all
        .where((other) => other.id != product.id)
        .take(AgoraTokens.webGridColumns)
        .toList(growable: false);
    if (others.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsetsDirectional.only(top: AgoraTokens.s26 * 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(child: headingText),
              const SizedBox(width: AgoraTokens.s14),
              Flexible(
                child: _AllProductsLink(
                  label: ref.l(
                    (l) => l.productAllProductsCount(
                      localeInt(context, all.length),
                    ),
                  ),
                  onTap: product.storeId.isEmpty
                      ? null
                      : () => openProductStore(context, ref, product),
                ),
              ),
            ],
          ),
          const SizedBox(height: AgoraTokens.s14),
          // Always four slots, so one or two products keep a grid tile's width
          // rather than stretching into banners.
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              for (var i = 0; i < AgoraTokens.webGridColumns; i++) ...<Widget>[
                if (i > 0) const SizedBox(width: AgoraTokens.webGridGap),
                Expanded(
                  child: i < others.length
                      ? _MoreTile(product: others[i])
                      : const SizedBox.shrink(),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

/// The rail's failed load, in the rail's own space: one hairline box with the
/// reason on the start side and Retry on the end, not a full-page empty state.
class _MoreFromStoreFailed extends ConsumerWidget {
  final bool retrying;
  final VoidCallback onRetry;

  const _MoreFromStoreFailed({required this.retrying, required this.onRetry});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;

    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AgoraTokens.s16,
        AgoraTokens.s10,
        AgoraTokens.s10,
        AgoraTokens.s10,
      ),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AgoraTokens.r16),
        border: Border.all(
          color: AgoraTokens.hairlineOn(context),
          width: AgoraTokens.hairlineWidth,
        ),
      ),
      child: Row(
        children: <Widget>[
          Icon(
            Icons.cloud_off_rounded,
            size: AgoraTokens.icon18,
            color: colorScheme.onSurfaceVariant,
          ),
          const SizedBox(width: AgoraTokens.s10),
          Expanded(
            child: Text(
              l10n.productsLoadFailedBody,
              style: ref
                  .localizedStyle(AgoraTokens.label13)
                  .copyWith(color: colorScheme.onSurface),
            ),
          ),
          const SizedBox(width: AgoraTokens.s10),
          SizedBox(
            height: AgoraTokens.minTarget,
            child: TextButton(
              onPressed: retrying ? null : onRetry,
              child: retrying
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(l10n.retry),
            ),
          ),
        ],
      ),
    );
  }
}

/// "All 34 products →", to the store's own page.
class _AllProductsLink extends ConsumerWidget {
  final String label;
  final VoidCallback? onTap;

  const _AllProductsLink({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colour = Theme.of(context).colorScheme.primary;

    return Align(
      alignment: AlignmentDirectional.centerEnd,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AgoraTokens.r9),
        child: Padding(
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: 6,
            vertical: 6,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ref
                      .localizedStyle(AgoraTokens.label13)
                      .copyWith(color: colour),
                ),
              ),
              const SizedBox(width: 4),
              // Declared `matchTextDirection: true`, so it mirrors in Arabic.
              Icon(
                Icons.arrow_forward_rounded,
                size: AgoraTokens.icon15,
                color: colour,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One of the store's other products: media 186 r16, a one-line name, the
/// price. The photograph zooms a little on hover — "zoom on hover" — unless
/// the platform asks for reduced motion.
class _MoreTile extends ConsumerStatefulWidget {
  final ProductModel product;

  const _MoreTile({required this.product});

  @override
  ConsumerState<_MoreTile> createState() => _MoreTileState();
}

class _MoreTileState extends ConsumerState<_MoreTile> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;
    final product = widget.product;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final name = CommerceFallbacks.productName(
      product.name,
      localizations: l10n,
    );

    return Semantics(
      button: true,
      label: name,
      child: MouseRegion(
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: InkWell(
          // `productLocation` drops an empty store id instead of sending
          // `?storeId=` with nothing after it.
          onTap: () => context.push(
            productLocation(productId: product.id, storeId: product.storeId),
          ),
          borderRadius: BorderRadius.circular(AgoraTokens.r16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              ClipRRect(
                borderRadius: BorderRadius.circular(AgoraTokens.r16),
                child: SizedBox(
                  height: _moreMediaHeight,
                  width: double.infinity,
                  child: AnimatedScale(
                    scale: _hovered && !reduceMotion ? 1.04 : 1,
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOut,
                    child: _TileMedia(url: productImageUrl(product)),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: ref
                    .localizedStyle(AgoraTokens.label13)
                    .copyWith(color: colorScheme.onSurface),
              ),
              const SizedBox(height: 4),
              // Western digits in weight 900 in both languages; the currency
              // word beside them follows the locale.
              Text.rich(
                TextSpan(
                  children: <InlineSpan>[
                    TextSpan(
                      text: latinPrice(product.price),
                      style: AgoraTokens.numerals(AgoraTokens.title15),
                    ),
                    const TextSpan(text: ' '),
                    TextSpan(
                      text: l10n.egp,
                      style: ref.localizedStyle(AgoraTokens.label115),
                    ),
                  ],
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textDirection: TextDirection.ltr,
                style: TextStyle(color: colorScheme.onSurface),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A product photo, or a quiet block — never a broken-image glyph.
class _TileMedia extends StatelessWidget {
  final String url;

  const _TileMedia({required this.url});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final placeholder = ColoredBox(
      color: colorScheme.surfaceContainerHighest,
      child: Center(
        child: Icon(
          Icons.image_outlined,
          size: AgoraTokens.icon21,
          color: colorScheme.onSurfaceVariant.withOpacity(0.6),
        ),
      ),
    );

    final resolved = url.trim();
    if (resolved.isEmpty) return placeholder;

    // Decoded at the 186-high tile, not at camera size: see
    // `remote_image_decode.dart`. The 1.04 hover zoom can draw the photo up to
    // 4% past its decoded width, which at most softens it slightly.
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        return CachedNetworkImage(
          imageUrl: resolved,
          fit: BoxFit.cover,
          memCacheWidth: coverDecodeWidth(
            context,
            constraints.maxWidth,
            constraints.maxHeight,
          ),
          imageRenderMethodForWeb: remoteImageWebRender,
          placeholder: (_, __) => placeholder,
          errorWidget: (_, __, ___) => placeholder,
        );
      },
    );
  }
}

/// The desktop page's shape while the product is in flight — the crumb row,
/// the hero and the buy column's first blocks — so nothing jumps when it
/// lands.
class ProductDetailDesktopSkeleton extends StatelessWidget {
  const ProductDetailDesktopSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final double spine = _spineFor(constraints.maxWidth);

          // Scrollable but not scrolled: the skeleton is 564 tall, and a short
          // landscape window must clip it rather than overflow.
          return SingleChildScrollView(
            physics: const NeverScrollableScrollPhysics(),
            padding: const EdgeInsetsDirectional.fromSTEB(
              AgoraTokens.webContentInset,
              AgoraTokens.s18,
              AgoraTokens.webContentInset,
              0,
            ),
            child: Center(
              child: SizedBox(
                width: spine,
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    _SkeletonBlock(
                      height: AgoraTokens.minTarget,
                      width: AgoraTokens.minTarget * 5,
                    ),
                    SizedBox(height: AgoraTokens.s18),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Expanded(
                          child: _SkeletonBlock(
                            height: AgoraTokens.productDetailMediaWeb,
                            radius: AgoraTokens.r20,
                          ),
                        ),
                        SizedBox(width: AgoraTokens.webColumnGapMax),
                        SizedBox(
                          width: AgoraTokens.webBuyColumn412,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              _SkeletonBlock(height: 32, width: 300),
                              SizedBox(height: AgoraTokens.s14),
                              _SkeletonBlock(height: 34, width: 160),
                              SizedBox(height: AgoraTokens.s22),
                              _SkeletonBlock(height: 78),
                              SizedBox(height: AgoraTokens.s10),
                              _SkeletonBlock(height: 62),
                              SizedBox(height: AgoraTokens.s22),
                              _SkeletonBlock(
                                height: AgoraTokens.primaryButtonMax,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _SkeletonBlock extends StatelessWidget {
  final double height;

  /// Null stretches to the width the parent gives.
  final double? width;
  final double radius;

  const _SkeletonBlock({
    required this.height,
    this.width,
    this.radius = AgoraTokens.r11,
  });

  @override
  Widget build(BuildContext context) {
    return ThemedShimmer(
      child: Container(
        height: height,
        width: width ?? double.infinity,
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(radius),
        ),
      ),
    );
  }
}
