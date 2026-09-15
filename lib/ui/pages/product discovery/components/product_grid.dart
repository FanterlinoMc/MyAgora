import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../Widgets/design_tokens.dart';
import '../../../../helpers/change_notifiiers.dart';
import '../../../../helpers/router.dart';
import '../../../../helpers/streams_providers.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../providers/order_cart_provider.dart';
import '../../../../providers/repository_providers.dart';
import 'product_card.dart';

/// The products half of the search — spec 1c: "Grid 2-col gap 13 · card r16 ·
/// media 132 h".
///
/// A sliver, not a `GridView` inside a `Column`: the promoted store strip and
/// the summary row scroll with the results rather than being pinned above a
/// second scrollable, which on a 764-tall frame is the difference between two
/// rows of products in the first viewport and one.
///
/// The client-side price / location / category re-filtering this widget used
/// to carry is gone. `discoveryProductsStreamProvider` already applies all
/// three, and a second implementation of the same filters is a second chance
/// for the grid and the count above it to disagree — which is exactly what
/// this screen exists to stop.
/// How many columns [gridWidth] of grid can carry — spec 3b: "Grid 4-col
/// gap 18" at the 1440 canvas.
///
/// Four is a ceiling, not a constant. The rail is a fixed 264, so every pixel
/// the viewport loses comes out of the grid.
///
/// Measured down the actual tree — spine 1376, less 2×32 page inset, less the
/// 264 rail and the 26 column gap:
///
/// | viewport | grid width | columns | card |
/// |---|---|---|---|
/// | 1440 | 1022 | 4 | 242 |
/// | 1200 |  846 | 3 | 270 |
/// |  900 |  546 | 2 | 264 |
///
/// Four columns at 900 would be 123 wide — a photograph narrower than the
/// price under it. The count steps down instead, and the card keeps a width it
/// can be read at.
int searchGridColumns(double gridWidth) {
  const double minCard = 210;
  final fit = ((gridWidth + AgoraTokens.webGridGap) /
          (minCard + AgoraTokens.webGridGap))
      .floor();
  return fit.clamp(1, AgoraTokens.webGridColumns);
}

class SearchProductGrid extends ConsumerWidget {
  final List<Map<String, dynamic>> products;

  /// Mobile is the spec's 2-up (screen 1c); the desktop composition passes the
  /// count [searchGridColumns] derives from its own measured width.
  final int columns;
  final double gap;

  /// Passed to both the card and the extent the grid reserves for it, so the
  /// two cannot drift — see [DiscoveryProductCard.mediaHeight].
  final double mediaHeight;
  final EdgeInsetsGeometry padding;

  const SearchProductGrid({
    super.key,
    required this.products,
    this.columns = AgoraTokens.mobileGridColumns,
    this.gap = AgoraTokens.mobileGridGapMax,
    this.mediaHeight = AgoraTokens.productMedia132,
    this.padding = const EdgeInsetsDirectional.fromSTEB(
      AgoraTokens.mobilePageInset,
      0,
      AgoraTokens.mobilePageInset,
      AgoraTokens.s26,
    ),
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SliverPadding(
      padding: padding,
      sliver: SliverGrid(
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: columns,
          crossAxisSpacing: gap,
          mainAxisSpacing: gap,
          // A height, not an aspect ratio: the media is a fixed 132 (186 on
          // desktop) and only the lines under it move, so tying the tile to
          // the column width would resize the photograph every time the frame
          // changed.
          mainAxisExtent: DiscoveryProductCard.tileExtent(
            context,
            ref,
            mediaHeight: mediaHeight,
          ),
        ),
        delegate: SliverChildBuilderDelegate(
          (context, index) {
            final data = products[index];
            return DiscoveryProductCard(
              data: data,
              mediaHeight: mediaHeight,
              onAddToCart: handleAddToCart,
              onTap: () {
                final router = ref.read(cacheState);
                router.chanageCollectionName(data['storeId']?.toString() ?? '');
                router.chanageDocId(data['productId']?.toString() ?? '');
                router.routeSates();
                if (context.mounted) {
                  context.push('/DetailPage');
                }
              },
            );
          },
          childCount: products.length,
        ),
      ),
    );
  }
}

/// Products currently being added, keyed by product id.
///
/// A tap calls [handleAddToCart] synchronously; the actual duplicate check
/// (`isProductInCart`) is async, so two taps on the same card before the
/// first `await` resolves both see "not in cart yet" and both write. This set
/// is claimed before that first `await` and released in every exit path, so a
/// second tap for the same product while one is in flight is refused before
/// it reaches the network at all — no change to what the first call writes.
final Set<String> _pendingAddToCart = <String>{};

/// The reader's-language sentence for a refused add, from the RPC's own
/// result code (`marketplace_add_to_cart`, `CartRepository.addToCartSafe`).
/// Mirrors `_cartFailureMessage` in
/// `lib/ui/store/products/components/product_detail_actions.dart` — same
/// codes, same strings — so a shopper reads the same refusal here as on the
/// product page.
String _cartFailureMessage(AppLocalizations l10n, String? code) {
  switch (code) {
    case 'store_unavailable':
      return l10n.cartBlockedStoreClosed;
    case 'mixed_store_cart':
      return l10n.productCartOtherStore;
    case 'out_of_stock':
      return l10n.outOfStock;
    case 'product_missing':
      return l10n.cartBlockedProductUnavailable;
    case 'queued_for_retry':
      return l10n.productCartQueued;
    default:
      return l10n.searchAddToCartFailed;
  }
}

/// Adds a product to the cart, or says plainly why it could not.
///
/// Moved here from `ProductGrid` unchanged in behaviour: it still checks the
/// session, refuses a product with no id, refuses a duplicate, writes through
/// `cartRepository` and keeps the legacy `cartNotifer` in sync — other
/// surfaces read that notifier, so dropping the confirmation banner this
/// screen used to show does not mean dropping the sync behind it.
///
/// What changed is the copy: the messages were hardcoded English inside a
/// bilingual app.
void handleAddToCart(
  BuildContext context,
  Map<String, dynamic> doc,
  WidgetRef ref,
) {
  final l10n = AppLocalizations.of(context)!;
  final authState = ref.read(authStateStraem);
  final addTOCart = ref.read(cartNotifer);

  final productId = doc['productId']?.toString() ?? '';
  if (productId.isNotEmpty) {
    if (_pendingAddToCart.contains(productId)) return;
    _pendingAddToCart.add(productId);
  }

  void notify(String message, {Color? background, SnackBarAction? action}) {
    // "Shown once": a queued snackbar from an earlier tap (a different
    // product, or this one before the guard above existed) must not stack
    // behind this one.
    final messenger = ScaffoldMessenger.of(context);
    messenger.clearSnackBars();
    messenger.showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: background,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AgoraTokens.r12),
        ),
        action: action,
      ),
    );
  }

  Future<void> run() async {
    // Typed, because the data branch is async and the other two were not:
    // `when` then inferred void, and awaiting it did not wait for the add.
    await authState.when<Future<void>>(
    data: (user) async {
      if (user == null) {
        // Returns the shopper to wherever they tapped Add to cart — Search
        // (its query lives in a provider, not the URL, so the bare route is
        // enough to restore it) or Favourites — instead of `go`'s old
        // `/SignInPage`, which discarded that route from the stack.
        final returnTo =
            signInLocation(from: GoRouterState.of(context).uri.toString());
        showDialog<void>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            backgroundColor: Theme.of(dialogContext).colorScheme.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AgoraTokens.r16),
            ),
            title: Text(l10n.loginRequired),
            content: Text(l10n.logInOrSignUpToContinueToCheckout),
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: Text(l10n.cancel),
              ),
              ElevatedButton(
                onPressed: () {
                  Navigator.of(dialogContext).pop();
                  if (context.mounted) context.push(returnTo);
                },
                child: Text(l10n.loginSignUp),
              ),
            ],
          ),
        );
        return;
      }

      if (productId.isEmpty) {
        notify(
          l10n.productMissingIdCannotBeAdded,
          background: Theme.of(context).colorScheme.error,
        );
        return;
      }

      final userId = user.uid;
      final cartRepository = ref.read(cartRepositoryProvider);

      double price = 0.0;
      final rawPrice = doc['price'];
      if (rawPrice is num) {
        price = rawPrice.toDouble();
      } else if (rawPrice is String) {
        price = double.tryParse(rawPrice) ?? 0.0;
      }

      final lat =
          (doc['latitude'] is num) ? (doc['latitude'] as num).toDouble() : 0.0;
      final lng = (doc['longitude'] is num)
          ? (doc['longitude'] as num).toDouble()
          : 0.0;
      // One unit per tap, as the product page adds. `doc['quantity']` is the
      // product's stock (`ProductModel.toMap`), and sending it carted the
      // whole stock from Favourites.
      const quantity = 1;

      try {
        // `isProductInCart` can rethrow a failed lookup
        // (`product_detail_actions.dart`'s `addProductToCart` documents the
        // same behaviour). It used to escape uncaught here, since `run()` is
        // fired and forgotten below rather than awaited by its caller, so a
        // failed lookup showed the shopper nothing at all.
        final alreadyInCart = await cartRepository.isProductInCart(
          userId: userId,
          productId: productId,
        );
        if (!context.mounted) return;
        if (alreadyInCart) {
          notify(l10n.productAlreadyInCartMessage);
          return;
        }

        // `addToCartSafe`, not the throwing `addToCart` wrapper: its result
        // carries the RPC's refusal code, which `_cartFailureMessage` turns
        // into the reader's-language sentence instead of the generic
        // `searchAddToCartFailed` every refusal used to show. Quantity and
        // the retry queue behind a transient failure are unchanged.
        final result = await cartRepository.addToCartSafe(
          userId: userId,
          productId: productId,
          quantity: quantity,
        );

        if (!context.mounted) return;
        if (!result.success) {
          notify(
            _cartFailureMessage(l10n, result.error?.code),
            background: Theme.of(context).colorScheme.error,
          );
          return;
        }

        ref.invalidate(cartItemsProvider(userId));
        ref.invalidate(cartTotalProvider(userId));
        ref.invalidate(cartItemCountProvider(userId));

        // The legacy local notifier still backs other surfaces; keep it in
        // step even though this screen no longer draws a banner from it.
        addTOCart.chnageProductName(doc['name'] ?? '');
        addTOCart.chnageProductPrice(price.toString());
        addTOCart.chnageProductPhotoUrl(doc['photoUrl'] ?? '');
        addTOCart.chnageStoreName(doc['storeName'] ?? '');
        addTOCart.chnagestoreId(doc['storeId'] ?? '');
        addTOCart.chnageProductId(doc['productId'] ?? '');
        addTOCart.chnageProductType(doc['productType'] ?? '');
        addTOCart.changeCity(doc['city'] ?? 'Cairo');
        addTOCart.changeDescription(doc['description'] ?? '');
        addTOCart.changeQuantity(quantity.toDouble());
        addTOCart.changeStorephotoUrl(doc['storephotoUrl'] ?? '');
        addTOCart.changeCoordinates(lat, lng);
      } catch (_) {
        if (!context.mounted) return;
        notify(
          l10n.searchAddToCartFailed,
          background: Theme.of(context).colorScheme.error,
        );
        return;
      }

      if (!context.mounted) return;
      notify(
        l10n.addedToCart,
        // `cart`, not `checkout`: the action opens `/CartPage`, and a label
        // naming the far side of a screen it does not open is its own
        // feedback bug.
        action: SnackBarAction(
          label: l10n.cart,
          onPressed: () {
            if (context.mounted) context.push('/CartPage');
          },
        ),
      );
    },
      loading: () async {
        notify(l10n.searchAddToCartPending);
      },
      error: (_, __) async {
        notify(
          l10n.searchAddToCartFailed,
          background: Theme.of(context).colorScheme.error,
        );
      },
    );
  }

  run().whenComplete(() => _pendingAddToCart.remove(productId));
}
