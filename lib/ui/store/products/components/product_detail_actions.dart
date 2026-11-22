// The product detail's three actions — open the store, add to cart, buy now.
//
// Lifted verbatim out of `detail_page.dart` so screen 1d's dock and screen
// 4a's desktop buy column call the *same* functions. Two copies of cart logic
// would drift; one cannot.
//
// FEEDBACK (2026-09-15): every outcome of Add to cart is one localised
// snackbar, and a new one replaces the last rather than queueing behind it.
// Success keeps the shopper on the product with a way to the cart, the way
// discovery's grid does (`product_grid.dart` `handleAddToCart`). What the
// action writes is unchanged: the duplicate check, `addToCartSafe` with
// quantity 1 (its RPC and retry queue), and the two checkout-state clears.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show User;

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

/// Product ids whose Add to cart write is still in flight.
///
/// Both compositions listen to it: the button shows progress and ignores taps
/// while its product is here. It is also the guard itself. Two quick taps
/// used to run two duplicate checks before either insert landed, and each
/// `addToCartSafe` call mints its own idempotency key, so the RPC's
/// `ON CONFLICT ... quantity + EXCLUDED.quantity` put two units in the cart.
final ValueNotifier<Set<String>> productCartWritesInFlight =
    ValueNotifier<Set<String>>(const <String>{});

bool _beginCartWrite(String productId) {
  if (productCartWritesInFlight.value.contains(productId)) return false;
  productCartWritesInFlight.value = <String>{
    ...productCartWritesInFlight.value,
    productId,
  };
  return true;
}

void _endCartWrite(String productId) {
  productCartWritesInFlight.value = <String>{
    ...productCartWritesInFlight.value,
  }..remove(productId);
}

/// When each navigating action last fired, per action and product.
final Map<String, DateTime> _lastNavigationAt = <String, DateTime>{};

/// True when the same navigating action fired for the same product within
/// the last second. A double tap on Buy now pushed two checkout pages, so
/// back from checkout landed on checkout again.
bool _isRepeatTap(String key) {
  final now = DateTime.now();
  final last = _lastNavigationAt[key];
  _lastNavigationAt[key] = now;
  return last != null && now.difference(last) < const Duration(seconds: 1);
}

/// Sign-in, returning to this product afterwards. The router's redirect and
/// the OAuth round trip both honour `from`. Without it a shopper who signed
/// in to buy landed on `/` and had to find the product again.
String _signInReturningTo(ProductModel product) {
  return signInLocation(
    from: productLocation(productId: product.id, storeId: product.storeId),
  );
}

/// The signed-in user. The auth stream has no value until its first event,
/// so the client's current session backs it up rather than a signed-in
/// shopper being sent to sign-in.
User? _currentUser(WidgetRef ref) {
  return ref.read(authStateStraem).valueOrNull ??
      ref.read(supabaseProvider).user;
}

/// One snackbar at a time: a new outcome replaces the one showing.
void _notify(
  ScaffoldMessengerState messenger,
  String message, {
  SnackBarAction? action,
}) {
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        action: action,
      ),
    );
}

/// The reader's-language sentence for a refused add. The RPC's own
/// `error.message` is English, and it was printed as-is to Arabic readers.
/// Codes: `marketplace_add_to_cart` (20260318_marketplace_reliability.sql)
/// and `CartRepository.addToCartSafe`.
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

/// The established cart flow: check for a duplicate, add through
/// `addToCartSafe`, clear the direct-checkout and cart-checkout state the
/// cart page reads, then say so, with a way to the cart.
///
/// Signed out this routes to sign-in, as screen 2b's action pills do, and
/// comes back to this product afterwards.
Future<void> addProductToCart(
  BuildContext context,
  WidgetRef ref,
  ProductModel product,
) async {
  final l10n = AppLocalizations.of(context)!;
  final messenger = ScaffoldMessenger.of(context);
  final router = GoRouter.of(context);
  // Captured now, not after the await: a disposed `WidgetRef` throws, but the
  // container outlives this widget as long as the app's `ProviderScope` does.
  final container = ProviderScope.containerOf(context, listen: false);

  final user = _currentUser(ref);
  if (user == null) {
    if (_isRepeatTap('signin:${product.id}')) return;
    router.push(_signInReturningTo(product));
    return;
  }
  final String userId = user.id;

  if (!_beginCartWrite(product.id)) return;

  // Everything `ref` provides is read before the first await: the page may be
  // gone by the time the write returns, and a disposed `WidgetRef` throws.
  final cartRepo = ref.read(cartRepositoryProvider);
  final directCheckout = ref.read(directCheckoutProvider.notifier);
  final cartCheckout = ref.read(cartCheckoutProvider.notifier);

  // The same label and destination as discovery's grid snackbar: it opens the
  // cart, so it says Cart.
  SnackBarAction toCart() => SnackBarAction(
        label: l10n.cart,
        onPressed: () => router.push('/CartPage'),
      );

  try {
    if (await cartRepo.isProductInCart(
      userId: userId,
      productId: product.id,
    )) {
      _notify(messenger, l10n.productAlreadyInCart, action: toCart());
      return;
    }

    final result = await cartRepo.addToCartSafe(
      userId: userId,
      productId: product.id,
      quantity: 1,
    );

    if (!result.success) {
      final code = result.error?.code;
      if (code == 'unauthorized') {
        // The session the button saw is not the one the server accepts.
        messenger.hideCurrentSnackBar();
        router.push(_signInReturningTo(product));
        return;
      }
      _notify(
        messenger,
        _cartFailureMessage(l10n, code),
        // A cart holding another store's goods is resolved in the cart.
        action: code == 'mixed_store_cart' ? toCart() : null,
      );
      if (code == 'out_of_stock' || code == 'product_missing') {
        // The stock this page is showing is now stale. Invalidating the
        // whole family, not one `ProductDetailParams` member, because this
        // action does not know whether the page it was called from is
        // watching `storeId: product.storeId` or `storeId: null` —
        // `productLocation` drops an empty store id, and the legacy
        // `/DetailPage` route can arrive with none at all. Re-fetching turns
        // the dock's own label into "Out of stock" without sending the
        // shopper back to reload the page.
        container.invalidate(getProductDetailById);
        // The store page's tiles (2b/4b) call this action too, and read the
        // product through `getProductsFamily`: re-fetched for the same reason,
        // so a refused tile turns to "Out of stock" instead of offering Add.
        container.invalidate(getProductsFamily);
      }
      return;
    }

    directCheckout.clear();
    cartCheckout.clearLocalState();

    _notify(messenger, l10n.addedToCart, action: toCart());
  } catch (_) {
    // `isProductInCart` rethrows a failed lookup. It used to escape as an
    // unhandled error, and the shopper saw nothing happen at all.
    _notify(messenger, l10n.searchAddToCartFailed);
  } finally {
    _endCartWrite(product.id);
  }
}

/// Buy now is the direct-checkout path: this product alone, straight to
/// checkout, bypassing the cart. Checkout's back pops, so it returns here.
void buyProductNow(
  BuildContext context,
  WidgetRef ref,
  ProductModel product,
) {
  if (_currentUser(ref) == null) {
    if (_isRepeatTap('signin:${product.id}')) return;
    context.push(_signInReturningTo(product));
    return;
  }

  if (_isRepeatTap('buy:${product.id}')) return;

  ref.read(cartCheckoutProvider.notifier).clearLocalState();
  ref.read(directCheckoutProvider.notifier).setProduct(product);
  context.push('/CheckOut');
}
