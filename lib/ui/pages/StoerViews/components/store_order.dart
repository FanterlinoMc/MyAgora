// Ordering from the store's own page — business.html's per-tile "Add" and the
// "Your order" strip (2b and 4b, CTO approval 2026-11-22).
//
// ONE CART, NOT A SECOND ONE. A tile's Add calls product detail's own
// `addProductToCart` (`product_detail_actions.dart`): the same sign-in route,
// duplicate check, `addToCartSafe` write, in-flight guard and snackbars,
// including the one-store rule's `productCartOtherStore` with its Cart action.
// The strip reads commerce's `getCart` stream (the realtime `observeCart`),
// never a FutureProvider that the add would leave stale.
//
// WHO GETS A ONE-TAP ADD: exactly who product detail lets add. A sold-out
// product (`productIsSoldOut`) says so in the slot and has no button; a store
// known to be inactive (`productStoreRefusesOrders`, commerce's rule, never
// opening hours) and the owner on their own shop get no slot at all. The tile
// itself still opens product detail in every case.
//
// No product option exists on a marketplace product (`ProductModel` carries
// none, and product detail has no option step), so there is nothing to route
// to detail for options today.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../Models/product.dart';
import '../../../../Models/store.dart';
import '../../../../Widgets/design_tokens.dart';
import '../../../../helpers/localization_helper.dart';
import '../../../../helpers/streams_providers.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../checkout/checkout_data.dart' show CheckoutLine;
import '../../../store/products/components/product_detail_actions.dart'
    show addProductToCart, productCartWritesInFlight;
import '../../../store/products/components/product_detail_data.dart'
    show productIsSoldOut;
import '../../../store/products/components/product_detail_dock.dart'
    show productStoreRefusesOrders;
import 'store_profile_data.dart';

/// The tile's order slot: 8 above it, 44 high (the tap target).
const double storeTileOrderGap = 8;
const double storeTileOrderHeight = 44;

/// The height a tile adds for its order slot, or 0 when the grid has none.
double storeTileOrderExtent({required bool ordering}) =>
    ordering ? storeTileOrderGap + storeTileOrderHeight : 0;

/// Whether this page offers one-tap ordering at all: not on a store known to
/// be refusing orders, and not to its owner. Per store, so every tile in a
/// grid has the same height.
bool storeTakesTileOrders(WidgetRef ref, StoreModel store) =>
    !productStoreRefusesOrders(store) && !viewerOwnsStore(ref, store);

/// What the signed-in shopper's cart holds from one store.
class StoreCartSummary {
  /// Units, not lines: the cart page's Σ quantity.
  final int itemCount;

  /// Σ price × quantity, through `CheckoutLine` as the cart page sums it.
  final double subtotal;

  /// The products on those lines, for the tiles' "Added" state.
  final Set<String> productIds;

  const StoreCartSummary({
    required this.itemCount,
    required this.subtotal,
    required this.productIds,
  });
}

/// This store's lines in the cart, or null when there are none (signed out,
/// still loading, failed, or a cart holding only other stores' goods).
final storeCartSummaryProvider =
    Provider.autoDispose.family<StoreCartSummary?, String>((ref, storeId) {
  final id = storeId.trim();
  if (id.isEmpty) return null;

  final snapshot = ref.watch(getCart).valueOrNull;
  if (snapshot == null) return null;

  var itemCount = 0;
  var subtotal = 0.0;
  final productIds = <String>{};
  for (final doc in snapshot.docs) {
    final line = CheckoutLine.from(doc.data());
    if (line.storeId != id) continue;
    itemCount += line.quantity;
    subtotal += line.lineTotal;
    if (line.productId.isNotEmpty) productIds.add(line.productId);
  }
  if (productIds.isEmpty || itemCount <= 0) return null;

  return StoreCartSummary(
    itemCount: itemCount,
    subtotal: subtotal,
    productIds: productIds,
  );
});

/// The strip shows for a visitor with this store's goods in the cart.
StoreCartSummary? storeOrderStripSummary(WidgetRef ref, StoreModel store) {
  if (viewerOwnsStore(ref, store)) return null;
  return ref.watch(storeCartSummaryProvider(store.id));
}

/// Under a tile's price: Add, Added (opens the cart), or "Out of stock".
///
/// Drawn only where [storeTakesTileOrders] holds; the grid reserves
/// [storeTileOrderExtent] for it.
class StoreTileOrderSlot extends ConsumerWidget {
  final ProductModel product;

  const StoreTileOrderSlot({super.key, required this.product});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;

    if (productIsSoldOut(product)) {
      // Product detail's own label for the same state. Not a button: the
      // tile above it already opens the product.
      return SizedBox(
        height: storeTileOrderHeight,
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          child: Text(
            l10n.outOfStock,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: ref
                .localizedStyle(AgoraTokens.label12)
                .copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
        ),
      );
    }

    final inCart = ref.watch(
      storeCartSummaryProvider(product.storeId).select(
        (summary) => summary?.productIds.contains(product.id) ?? false,
      ),
    );

    return ValueListenableBuilder<Set<String>>(
      valueListenable: productCartWritesInFlight,
      builder: (context, inFlight, _) {
        final busy = inFlight.contains(product.id);
        return _TileOrderButton(
          label: inCart ? l10n.storeAddedToOrder : l10n.storeAddToOrder,
          semanticLabel: inCart
              ? l10n.storeItemInOrderLabel(product.name)
              : l10n.storeAddItemLabel(product.name),
          icon: inCart ? Icons.check_rounded : Icons.add_rounded,
          chosen: inCart,
          busy: busy,
          onTap: inCart
              ? () => context.push('/CartPage')
              : () => addProductToCart(context, ref, product),
        );
      },
    );
  }
}

/// The redesign's secondary button at the tile's start edge: card fill,
/// control edge, plum label; chosen ("Added") takes the selected-chip fill.
class _TileOrderButton extends ConsumerWidget {
  final String label;
  final String semanticLabel;
  final IconData icon;
  final bool chosen;
  final bool busy;
  final VoidCallback onTap;

  const _TileOrderButton({
    required this.label,
    required this.semanticLabel,
    required this.icon,
    required this.chosen,
    required this.busy,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final foreground = scheme.primary;

    return SizedBox(
      height: storeTileOrderHeight,
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: Semantics(
          button: true,
          label: semanticLabel,
          excludeSemantics: true,
          onTap: busy ? null : onTap,
          child: Material(
            color: chosen ? scheme.primaryContainer : scheme.surfaceContainerLow,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AgoraTokens.r12),
              side: BorderSide(
                color: chosen ? scheme.primary : scheme.outline,
                width: AgoraTokens.hairlineWidth,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: busy ? null : onTap,
              child: SizedBox(
                height: storeTileOrderHeight,
                child: Padding(
                  padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: 12,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      if (busy)
                        SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: foreground,
                          ),
                        )
                      else
                        Icon(icon, size: AgoraTokens.icon17, color: foreground),
                      const SizedBox(width: 6),
                      // The label gives way, not the box: 4b's tightest column
                      // is about 131 wide.
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            label,
                            maxLines: 1,
                            style: ref
                                .localizedStyle(AgoraTokens.title14)
                                .copyWith(color: foreground),
                          ),
                        ),
                      ),
                    ],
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

/// "Your order": the count, the subtotal and one way into the existing cart,
/// where the shopper picks delivery or pickup and checks out. While it shows,
/// its button is the page's one filled primary.
class StoreOrderStrip extends ConsumerWidget {
  final StoreCartSummary summary;

  /// Room under the strip: the safe area on 2b, a fixed margin on 4b.
  final double bottomPadding;

  /// Inset at the start and end; 2b's page inset, none on 4b's catalogue.
  final double horizontalPadding;

  const StoreOrderStrip({
    super.key,
    required this.summary,
    this.bottomPadding = 8,
    this.horizontalPadding = AgoraTokens.mobilePageInset,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;
    final items = l10n.checkoutItemCount(
      summary.itemCount,
      localeInt(context, summary.itemCount),
    );

    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(
        horizontalPadding,
        8,
        horizontalPadding,
        bottomPadding,
      ),
      child: Semantics(
        container: true,
        liveRegion: true,
        child: Container(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 12, 12),
          decoration: BoxDecoration(
            color: scheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(AgoraTokens.r16),
            border: Border.all(color: scheme.primary, width: 2),
          ),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Flexible(
                          child: Text(
                            l10n.storeOrderTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: ref
                                .localizedStyle(AgoraTokens.title15)
                                .copyWith(color: scheme.onSurface),
                          ),
                        ),
                        const SizedBox(width: 8),
                        // Western digits in both languages, as every price.
                        Text.rich(
                          TextSpan(
                            children: <InlineSpan>[
                              TextSpan(
                                text: latinPrice(summary.subtotal),
                                style: AgoraTokens.numerals(AgoraTokens.title15),
                              ),
                              const TextSpan(text: ' '),
                              TextSpan(
                                text: l10n.egp,
                                style:
                                    ref.localizedStyle(AgoraTokens.label12),
                              ),
                            ],
                          ),
                          maxLines: 1,
                          textDirection: TextDirection.ltr,
                          style: TextStyle(color: scheme.onSurface),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      l10n.checkoutSubtotalItems(items),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ref
                          .localizedStyle(AgoraTokens.label12)
                          .copyWith(color: scheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              SizedBox(
                height: storeTileOrderHeight,
                child: FilledButton.icon(
                  // The cart, not checkout: the cart reconciles the lines and
                  // is where delivery or pickup is chosen. It says Cart, as the
                  // add snackbar's action does.
                  onPressed: () => context.push('/CartPage'),
                  icon: const Icon(
                    Icons.shopping_bag_outlined,
                    size: AgoraTokens.icon17,
                  ),
                  label: Text(
                    l10n.cart,
                    maxLines: 1,
                    style: ref
                        .localizedStyle(AgoraTokens.title14)
                        .copyWith(color: scheme.onPrimary),
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: scheme.primary,
                    foregroundColor: scheme.onPrimary,
                    padding: const EdgeInsetsDirectional.symmetric(
                      horizontal: 16,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AgoraTokens.r12),
                    ),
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
