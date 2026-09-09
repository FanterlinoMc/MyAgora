import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import '../../../../Widgets/design_tokens.dart';
import '../../../../helpers/change_notifiiers.dart';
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
class SearchProductGrid extends ConsumerWidget {
  final List<Map<String, dynamic>> products;

  const SearchProductGrid({super.key, required this.products});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SliverPadding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AgoraTokens.mobilePageInset,
        0,
        AgoraTokens.mobilePageInset,
        AgoraTokens.s26,
      ),
      sliver: SliverGrid(
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: AgoraTokens.mobileGridColumns,
          crossAxisSpacing: AgoraTokens.mobileGridGapMax,
          mainAxisSpacing: AgoraTokens.mobileGridGapMax,
          // A height, not an aspect ratio: the media is a fixed 132 and only
          // the lines under it move, so tying the tile to the column width
          // would resize the photograph every time the frame changed.
          mainAxisExtent: DiscoveryProductCard.tileExtent(context, ref),
        ),
        delegate: SliverChildBuilderDelegate(
          (context, index) {
            final data = products[index];
            return DiscoveryProductCard(
              data: data,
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

  void notify(String message, {Color? background, SnackBarAction? action}) {
    ScaffoldMessenger.of(context).showSnackBar(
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

  authState.when(
    data: (user) async {
      if (user == null) {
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
                  if (context.mounted) context.go('/SignInPage');
                },
                child: Text(l10n.loginSignUp),
              ),
            ],
          ),
        );
        return;
      }

      final productId = doc['productId']?.toString() ?? '';
      if (productId.isEmpty) {
        notify(
          l10n.productMissingIdCannotBeAdded,
          background: Theme.of(context).colorScheme.error,
        );
        return;
      }

      final userId = user.uid;
      final cartRepository = ref.read(cartRepositoryProvider);
      final alreadyInCart = await cartRepository.isProductInCart(
        userId: userId,
        productId: productId,
      );
      if (!context.mounted) return;
      if (alreadyInCart) {
        notify(l10n.productAlreadyInCartMessage);
        return;
      }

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
      final quantity =
          (doc['quantity'] is num) ? (doc['quantity'] as num).toInt() : 1;

      try {
        await cartRepository.addToCart(
          cartId: const Uuid().v4(),
          userId: userId,
          productId: productId,
          quantity: quantity,
          price: price,
        );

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
        action: SnackBarAction(
          label: l10n.checkout,
          onPressed: () {
            if (context.mounted) context.push('/CartPage');
          },
        ),
      );
    },
    loading: () => notify(l10n.searchAddToCartPending),
    error: (_, __) => notify(
      l10n.searchAddToCartFailed,
      background: Theme.of(context).colorScheme.error,
    ),
  );
}
