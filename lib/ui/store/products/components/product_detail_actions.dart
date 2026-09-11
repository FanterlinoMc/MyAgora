// The product detail's three actions — open the store, add to cart, buy now.
//
// Lifted verbatim out of `detail_page.dart` so screen 1d's dock and screen
// 4a's desktop buy column call the *same* functions. Two copies of cart logic
// would drift; one cannot.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../Models/product.dart';
import '../../../../helpers/change_notifiiers.dart';
import '../../../../helpers/router.dart';
import '../../../../helpers/streams_providers.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../providers/direct_checkout_provider.dart';
import '../../../../providers/repository_providers.dart';

/// Opens the profile of the store selling [product].
void openProductStore(
  BuildContext context,
  WidgetRef ref,
  ProductModel product,
) {
  if (product.storeId.isEmpty) return;

  ref.read(cacheState)
    ..chanageRandomString(product.storeId)
    ..routeSates();
  context.push(profileLocation(product.storeId));
}

/// The established cart flow, unchanged: check for a duplicate, add through
/// `addToCartSafe`, clear the direct-checkout and cart-checkout state the
/// cart page reads, then open the cart.
///
/// Signed out this routes to sign-in, as screen 2b's action pills do. It
/// previously opened a bottom sheet whose title was a hardcoded English
/// string — untranslated chrome in front of a destination the shopper was
/// going to anyway.
Future<void> addProductToCart(
  BuildContext context,
  WidgetRef ref,
  ProductModel product,
) async {
  final l10n = AppLocalizations.of(context)!;
  final messenger = ScaffoldMessenger.of(context);
  final user = ref.read(authStateStraem).valueOrNull;

  if (user == null) {
    context.push('/SignInPage');
    return;
  }

  final cartRepo = ref.read(cartRepositoryProvider);

  if (await cartRepo.isProductInCart(
    userId: user.uid,
    productId: product.id,
  )) {
    messenger.showSnackBar(
      SnackBar(
        content: Text(l10n.productAlreadyInCart),
        behavior: SnackBarBehavior.floating,
      ),
    );
    return;
  }

  final result = await cartRepo.addToCartSafe(
    userId: user.uid,
    productId: product.id,
    quantity: 1,
  );

  if (!result.success) {
    messenger.showSnackBar(
      SnackBar(
        content: Text(result.error?.message ?? l10n.error),
        behavior: SnackBarBehavior.floating,
      ),
    );
    return;
  }

  ref.read(directCheckoutProvider.notifier).clear();
  ref.read(cartCheckoutProvider.notifier).clearLocalState();

  if (!context.mounted) return;
  context.push('/CartPage');
}

/// Buy now is the direct-checkout path: this product alone, straight to
/// checkout, bypassing the cart.
void buyProductNow(
  BuildContext context,
  WidgetRef ref,
  ProductModel product,
) {
  if (ref.read(authStateStraem).valueOrNull == null) {
    context.push('/SignInPage');
    return;
  }

  ref.read(cartCheckoutProvider.notifier).clearLocalState();
  ref.read(directCheckoutProvider.notifier).setProduct(product);
  context.push('/CheckOut');
}
