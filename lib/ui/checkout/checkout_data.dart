// What screen 2e is allowed to say about money — spec page 14.
//
// This is the screen where money changes hands, so every figure it prints
// resolves here and every one of them is either read from the database or
// computed from two coordinates that are genuinely known. There is no fallback
// constant anywhere in this file. Where a number cannot be derived the type
// says so — [CheckoutMoney.deliveryFee] is `double?`, and `null` means "we
// cannot price this yet", which is not the same as free.
//
// THE (0,0) TRAP. `stores.latitude/longitude` and `products.latitude/longitude`
// both DEFAULT 0.0 in the schema, and `cart_repository` coalesces
// store → product → 0.0. Feeding that into the Haversine in `delivery_fee.dart`
// measures Cairo to a point in the Gulf of Guinea and returns a four-figure
// "fee" that looks entirely plausible on screen. Every coordinate this file
// reads is therefore checked for non-zero, not merely for non-null. That is
// the 1e "fabricated Cairo centre" precedent, in the one place where getting
// it wrong prints money.

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show NumberFormat;

import '../../helpers/streams_providers.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/delivery_fee.dart';
import '../../providers/direct_checkout_provider.dart';
import '../../providers/order_cart_provider.dart';
import '../../providers/repository_providers.dart';
import '../../providers/supabase_auth_providers.dart';
import '../../services/supabase/database/repositories/cart_repository.dart'
    show
        cartBlockInsufficientStock,
        cartBlockMixedStores,
        cartBlockProductUnavailable,
        cartBlockStoreClosed,
        cartStoreClosedReason;

// ── Numerals ────────────────────────────────────────────────────────────────

final Map<String, NumberFormat> _intFormats = <String, NumberFormat>{};

NumberFormat _intFormatFor(String languageCode) => _intFormats.putIfAbsent(
    languageCode, () => NumberFormat.decimalPattern(languageCode));

/// A price in Western digits with thousands separators, dropping ".00" on
/// whole numbers.
///
/// Restated from `store_profile_data.latinPrice`, which restated it from
/// `DiscoveryProductCard.formatPrice`, which is the reference this codebase
/// prices against: Egyptian storefronts use Western numerals whatever the UI
/// language, and the spec keeps prices in Roboto 900 in both. It is copied
/// rather than imported for the reason `product_detail_data.dart` gives — the
/// canonical copy lives under a directory whose name contains a space, which
/// is not safely expressible in an import URI. All three must move together.
String latinPrice(double value) {
  if (value == value.roundToDouble()) {
    return _intFormatFor('en').format(value.round());
  }
  return NumberFormat('#,##0.00', 'en').format(value);
}

/// A whole number in Western digits — a step number, a quantity multiplier.
///
/// Same family as [latinPrice] and for the same reason: these sit on or beside
/// the price lines, and a run of Arabic-Indic digits among them would break the
/// column they share.
String latinInt(int value) => _intFormatFor('en').format(value);

/// Straight-line kilometres, one decimal, in the locale's digits.
///
/// Prose, not a price: "٢٫٣ كم" is right in Arabic where "٢٬٣٠٠ ج.م" would not
/// be. Same split `store_profile_data.dart` draws.
String localeDistance(BuildContext context, double km) =>
    NumberFormat('0.0', Localizations.localeOf(context).languageCode)
        .format(km);

/// A count that reads as prose — "2 items" — in the locale's digits.
String localeCount(BuildContext context, int value) =>
    _intFormatFor(Localizations.localeOf(context).languageCode).format(value);

/// One product on the checkout list.
///
/// Built from the maps `cart_repository.getCartItemsSnapshot` and
/// `DirectCheckoutNotifier.setProduct` produce, which use overlapping but not
/// identical key spellings — hence the coalescing in [CheckoutLine.from]. Both
/// shapes are normalised here so the two entry paths render the same row and
/// the screen never branches on where the shopper came from.
class CheckoutLine {
  final String productId;

  /// The `cart_items` row id. Empty on the direct "Buy now" path.
  final String cartDocId;

  final String name;
  final String storeName;
  final String storeId;
  final String photoUrl;
  final double unitPrice;
  final int quantity;

  /// `products.product_type` — 'DELIVERY' or 'IN_STORE'.
  ///
  /// This is the field the 1d agent used in place of the delivery window the
  /// design asked for and the schema does not have. It is the only per-item
  /// fulfilment fact this codebase holds, and the spec's "Store name ·
  /// delivery" / "Store name · in-store pickup" line is exactly it.
  final bool isDelivery;

  /// Why this line cannot be ordered, in the repository's English, or null.
  ///
  /// `cart_repository` computes `isCheckoutBlocked` and `availabilityReason`
  /// (product unavailable or short of stock, store deactivated, cart split
  /// across two stores), and `marketplace_checkout` hard-rejects each of them
  /// server-side. `CartPage` checks it before navigating; arriving at
  /// `/CheckOut` by URL or by 1d's "Buy now" does not pass through that check,
  /// so the screen re-checks rather than offering a button that is going to
  /// fail. Buy now's line is built from a product, not a cart row, and only
  /// ever carries the closed-store block (`checkoutLinesProvider`); stock and
  /// availability there are still the server's to refuse.
  ///
  /// This field is what decides blocked (non-null) versus orderable (null),
  /// and it is English. Never print it: print [cartBlockedLabel], which words
  /// [blockedCode] in the reader's language.
  final String? blockedReason;

  /// `availabilityCode` from `cart_repository` when the line is blocked, or
  /// null (also null on a row from an older build, which then reads as the
  /// generic blocked sentence).
  final String? blockedCode;

  /// The stock the repository measured, carried for "only N left". Only
  /// meaningful beside `insufficient_stock`.
  final int? availableStock;

  const CheckoutLine({
    required this.productId,
    required this.cartDocId,
    required this.name,
    required this.storeName,
    required this.storeId,
    required this.photoUrl,
    required this.unitPrice,
    required this.quantity,
    required this.isDelivery,
    required this.blockedReason,
    this.blockedCode,
    this.availableStock,
  });

  double get lineTotal => unitPrice * quantity;

  bool get isBlocked => blockedReason != null;

  static double _toDouble(Object? value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0.0;
  }

  static int _toInt(Object? value, {required int fallback}) {
    if (value is num) return value.round();
    return int.tryParse(value?.toString() ?? '') ?? fallback;
  }

  factory CheckoutLine.from(Map<String, dynamic> raw) {
    final reason = raw['availabilityReason']?.toString().trim();
    final blocked = raw['isCheckoutBlocked'] == true;
    final code = raw['availabilityCode']?.toString().trim();
    final stock = raw['availableStock'];

    return CheckoutLine(
      blockedCode: blocked && code != null && code.isNotEmpty ? code : null,
      availableStock: stock is num ? stock.toInt() : null,
      productId:
          (raw['productId'] ?? raw['product_id'] ?? raw['id'] ?? '').toString(),
      cartDocId: (raw['cartDocId'] ?? raw['id'] ?? '').toString(),
      name: (raw['productName'] ?? raw['name'] ?? '').toString().trim(),
      storeName:
          (raw['storeName'] ?? raw['store_name'] ?? '').toString().trim(),
      storeId: (raw['storeId'] ?? raw['store_id'] ?? '').toString(),
      photoUrl:
          (raw['productPhotoUrl'] ?? raw['photoUrl'] ?? '').toString().trim(),
      unitPrice: _toDouble(raw['productPrice'] ?? raw['price']),
      // A row with no quantity is one unit, not zero units — a zero here would
      // silently drop the line out of the subtotal it is part of.
      quantity: _toInt(raw['quantity'], fallback: 1),
      isDelivery: (raw['productType'] ?? raw['product_type'] ?? 'DELIVERY')
              .toString()
              .toUpperCase() !=
          'IN_STORE',
      blockedReason: raw['isCheckoutBlocked'] == true
          ? ((reason == null || reason.isEmpty) ? null : reason)
          : null,
    );
  }

  /// The store's coordinates, or null when the row carries the schema default.
  ///
  /// Returned as a pair so a caller cannot use one half by accident: a store
  /// with a latitude and no longitude is not half-locatable, it is unlocatable.
  static List<double>? storeLatLng(Map<String, dynamic> raw) {
    final lat = _toDouble(raw['latitude']);
    final lng = _toDouble(raw['longitude']);
    if (lat == 0 || lng == 0) return null;
    return <double>[lat, lng];
  }
}

/// The lines this checkout is about, in the order the entry paths take
/// precedence.
///
/// 1. `cartCheckoutProvider` — staged by `CartPage` on its way here.
/// 2. `directCheckoutProvider` — 1d's "Buy now", which clears the staged cart
///    first (`detail_page.dart`), so the two can never both be live.
/// 3. `cartItemsProvider` — the cart as the database holds it.
///
/// Step 3 is new. `/CheckOut` is a routable path and 1d pushes it directly;
/// before this, arriving without passing through `CartPage` showed "checkout is
/// empty" to someone whose cart was not empty, because the staging provider is
/// in-memory and nothing else fills it.
final checkoutLinesProvider =
    Provider.autoDispose<AsyncValue<List<CheckoutLine>>>((ref) {
  final staged = ref.watch(cartCheckoutProvider);
  if (staged.isNotEmpty) {
    return AsyncValue<List<CheckoutLine>>.data(
      staged.map(CheckoutLine.from).toList(),
    );
  }

  final direct = ref.watch(directCheckoutProvider);
  if (direct != null) {
    // Buy now's map is built from a `ProductModel`, which cannot say whether
    // the store is taking orders. The store row this checkout already reads
    // for its coordinates carries `is_active`, and the line is blocked with
    // the cart's own code when that row says `false`: the test both checkout
    // RPCs apply (`IF NOT FOUND OR v_store.is_active = FALSE`;
    // 20260912_add_order_delivery_fee.sql:641 for Buy now, `:266` for the
    // cart). Place order is then disabled and the cart's sentence shows
    // before the form is filled and before any RPC.
    //
    // Only a row that says `false` blocks. While the row is loading, when the
    // read fails, or when no row comes back, the line stays orderable and any
    // refusal comes from the server (`store_unavailable`, which
    // `checkoutFailureLabel` words with the same sentence). The cart also
    // blocks a store row it cannot find; Buy now does not, because a row
    // that could not be read is not a row that says closed.
    final storeId = (direct['storeId'] ?? '').toString();
    final store = storeId.isEmpty
        ? null
        : ref.watch(_directStoreRowProvider(storeId)).valueOrNull;
    final storeClosed = store != null && store['is_active'] == false;
    return AsyncValue<List<CheckoutLine>>.data(<CheckoutLine>[
      CheckoutLine.from(
        storeClosed
            ? <String, dynamic>{
                ...direct,
                'isCheckoutBlocked': true,
                'availabilityCode': cartBlockStoreClosed,
                'availabilityReason': cartStoreClosedReason,
              }
            : direct,
      ),
    ]);
  }

  final userId = ref.watch(currentUserIdProvider);
  if (userId == null || userId.isEmpty) {
    return const AsyncValue<List<CheckoutLine>>.data(<CheckoutLine>[]);
  }

  return ref
      .watch(cartItemsProvider(userId))
      .whenData((rows) => rows.map(CheckoutLine.from).toList());
});

/// The Buy now store's raw `latitude` / `longitude` / `is_active` row (null
/// when no row has the id). See `CartRepository.getStoreCheckoutRow` for why
/// raw. Read by the coordinates ([checkoutStoreLatLngProvider],
/// [checkoutStoreLocatingProvider]) and by the closed-store block
/// ([checkoutLinesProvider]).
final _directStoreRowProvider =
    FutureProvider.autoDispose.family<Map<String, dynamic>?, String>(
  (ref, storeId) =>
      ref.watch(cartRepositoryProvider).getStoreCheckoutRow(storeId),
);

/// The store's coordinates, from whichever path supplied the lines.
///
/// [CheckoutLine] deliberately does not carry them: a line is a thing you can
/// see, and a coordinate is not. `marketplace_checkout` rejects carts spanning
/// two stores, so the first line's store is the order's store.
///
/// Every path takes the STORE row first and the product's field only where
/// the store's is NULL, per field, because that is what the checkout RPCs
/// price from (`COALESCE(v_store.latitude, v_product.latitude)`,
/// 20260916_checkout_server_fee_and_address.sql). The cart rows already carry
/// that (`cart_repository.dart` `getCartItemsSnapshot`). Buy now's map is
/// built from a `ProductModel`, which has only the product's coordinates, so
/// the store row is read here: until it arrives the store counts as not yet
/// located ([checkoutStoreLocatingProvider]), and if the read fails the
/// product's coordinates are used, as before this change.
final checkoutStoreLatLngProvider = Provider.autoDispose<List<double>?>((ref) {
  final staged = ref.watch(cartCheckoutProvider);
  if (staged.isNotEmpty) return CheckoutLine.storeLatLng(staged.first);

  final direct = ref.watch(directCheckoutProvider);
  if (direct != null) {
    final storeId = (direct['storeId'] ?? '').toString();
    if (storeId.isEmpty) return CheckoutLine.storeLatLng(direct);
    return ref.watch(_directStoreRowProvider(storeId)).when(
          data: (store) => CheckoutLine.storeLatLng(<String, dynamic>{
            'latitude': store?['latitude'] ?? direct['latitude'],
            'longitude': store?['longitude'] ?? direct['longitude'],
          }),
          loading: () => null,
          error: (_, __) => CheckoutLine.storeLatLng(direct),
        );
  }

  final userId = ref.watch(currentUserIdProvider);
  if (userId == null || userId.isEmpty) return null;

  final rows = ref.watch(cartItemsProvider(userId)).valueOrNull;
  if (rows == null || rows.isEmpty) return null;
  return CheckoutLine.storeLatLng(rows.first);
});

/// True while Buy now's store row is still being read, so the address step
/// does not say "this store has no location" about a store it has not heard
/// back about yet.
final checkoutStoreLocatingProvider = Provider.autoDispose<bool>((ref) {
  if (ref.watch(cartCheckoutProvider).isNotEmpty) return false;
  final direct = ref.watch(directCheckoutProvider);
  if (direct == null) return false;
  final storeId = (direct['storeId'] ?? '').toString();
  if (storeId.isEmpty) return false;
  return ref.watch(_directStoreRowProvider(storeId)).isLoading;
});

/// Every figure on the totals bar.
class CheckoutMoney {
  /// Unit price × quantity, summed, from prices `cart_repository` has already
  /// reconciled against the products table.
  final double subtotal;

  /// Units, not lines — the same arithmetic the You tab's cart tile shows, so
  /// the two cannot disagree.
  final int itemCount;

  /// True when at least one line is a delivery line, which is what makes an
  /// address and a fee apply at all.
  final bool needsDelivery;

  /// The distance fee, or null when it cannot honestly be computed.
  ///
  /// Null covers three real cases, none of which is "free": the store has no
  /// coordinates on file, the shopper has not yet given a locatable address,
  /// or nothing in this order needs delivering.
  final double? deliveryFee;

  /// The straight-line kilometres the fee was derived from, when there is one.
  final double? distanceKm;

  /// The shopper's end of the line, when something needs delivering and both
  /// halves are non-zero; otherwise null, never 0. Sent to the checkout RPCs
  /// as `p_delivery_lat` / `p_delivery_lng`, from which a 20260916 server
  /// prices the delivery itself. Filled whether or not the STORE is located
  /// here: the server reads its own store row.
  final double? customerLat;
  final double? customerLng;

  const CheckoutMoney({
    required this.subtotal,
    required this.itemCount,
    required this.needsDelivery,
    required this.deliveryFee,
    required this.distanceKm,
    this.customerLat,
    this.customerLng,
  });

  /// What the shopper hands over on delivery. While the fee is unknown this is
  /// the subtotal alone and [isComplete] is false, so the screen can say the
  /// figure is not final instead of presenting a short total as though it were.
  double get total => subtotal + (deliveryFee ?? 0);

  bool get isComplete => !needsDelivery || deliveryFee != null;
}

/// Money for the current checkout.
///
/// The fee comes from `deliveryFeeProvider`, which is the fee this app already
/// charges (`calculateDeliveryFee`: 5 EGP per straight-line kilometre, no base
/// fee, rounded to the nearest pound as the server does) — not a rate
/// invented for this screen. It is admitted only when both
/// ends of the line are real; see the header note on the (0,0) trap.
final checkoutMoneyProvider = Provider.autoDispose<CheckoutMoney>((ref) {
  final lines =
      ref.watch(checkoutLinesProvider).valueOrNull ?? const <CheckoutLine>[];

  var subtotal = 0.0;
  var itemCount = 0;
  var needsDelivery = false;
  for (final line in lines) {
    subtotal += line.lineTotal;
    itemCount += line.quantity;
    if (line.isDelivery) needsDelivery = true;
  }

  final delivery = ref.watch(deliveryFeeProvider);
  final storeLocated = delivery.storeLat != 0 && delivery.storeLng != 0;
  final customerLocated =
      delivery.customerLat != 0 && delivery.customerLng != 0;
  final priceable = needsDelivery && storeLocated && customerLocated;

  return CheckoutMoney(
    subtotal: subtotal,
    itemCount: itemCount,
    needsDelivery: needsDelivery,
    deliveryFee: priceable ? delivery.deliveryFee : null,
    distanceKm: priceable ? delivery.distanceKm : null,
    customerLat: needsDelivery && customerLocated ? delivery.customerLat : null,
    customerLng: needsDelivery && customerLocated ? delivery.customerLng : null,
  );
});

/// The first line that is not orderable, or null when every line is.
///
/// Null means orderable, exactly as the String provider it replaces did: it is
/// non-null precisely when some line's [CheckoutLine.blockedReason] is
/// non-null, and `checkout.dart` gates Place order on that. It returns the
/// line rather than a sentence because a provider has no locale; the screen
/// words it with [cartBlockedLabel].
///
/// One line, not a list: in practice these are cart-wide conditions — a
/// closed store, a cart split across two — and repeating the same sentence
/// against every line would read as several faults rather than one.
final checkoutBlockedLineProvider = Provider.autoDispose<CheckoutLine?>((ref) {
  final lines = ref.watch(checkoutLinesProvider).valueOrNull;
  if (lines == null) return null;
  for (final line in lines) {
    if (line.blockedReason != null) return line;
  }
  return null;
});

/// Why [line] cannot be ordered, in the reader's language.
///
/// Worded from the repository's `availabilityCode`, never from its English
/// `availabilityReason`. A code this build does not know, or none at all,
/// gets the generic sentence rather than English.
String cartBlockedLabel(AppLocalizations l10n, CheckoutLine line) {
  switch (line.blockedCode) {
    case cartBlockStoreClosed:
      return l10n.cartBlockedStoreClosed;
    case cartBlockMixedStores:
      return l10n.cartBlockedMixedStores;
    case cartBlockProductUnavailable:
      return l10n.cartBlockedProductUnavailable;
    case cartBlockInsufficientStock:
      final stock = line.availableStock;
      // Zero stock is filed as unavailable by the repository; this guards a
      // row that says otherwise, so "only 0 left" is never printed.
      if (stock == null || stock <= 0) {
        return l10n.cartBlockedProductUnavailable;
      }
      // A count read as prose, in the locale's digits (see [localeCount]),
      // and plural through `_countPhrase`.
      return l10n.cartBlockedOnlyLeft(
        stock,
        _intFormatFor(l10n.deviceLanguage).format(stock),
      );
    default:
      return l10n.cartBlockedGeneric;
  }
}

/// What to tell the shopper when checkout comes back unsuccessful.
///
/// [code] is `MarketplaceOperationError.code`: either the repository's own
/// (`checkout_queued`, `checkout_failed`, `single_checkout_failed`) or one the
/// checkout RPCs return (20260912_add_order_delivery_fee.sql,
/// 20260916_checkout_server_fee_and_address.sql). Only the conditions a
/// shopper can act on get their own sentence. Every other code, known or not,
/// gets the generic failure, never the English `message`, which the caller
/// logs instead. Two 20260916 codes land there on purpose:
/// `delivery_address_too_long` should not be reachable from this screen (both
/// fields enforce the server's 200 / 100 limits), nor
/// `invalid_delivery_location` (the point comes from the device or the
/// geocoder, and the repository drops a non-finite one).
/// `delivery_location_required` (20260918_checkout_rounding_location.sql: a
/// delivery to a located store sent with no shopper point) gets the same
/// sentence `_placeOrder` shows when it blocks that case before calling.
String checkoutFailureLabel(AppLocalizations l10n, String? code) {
  switch (code) {
    case 'checkout_queued':
      return l10n.checkoutQueuedForRetry;
    case 'store_closed':
    case 'store_unavailable':
      return l10n.cartBlockedStoreClosed;
    case 'mixed_store_cart':
      return l10n.cartBlockedMixedStores;
    case 'product_removed_from_cart':
    case 'product_missing':
      return l10n.cartBlockedProductUnavailable;
    case 'out_of_stock':
      return l10n.checkoutFailedOutOfStock;
    case 'price_changed':
      return l10n.checkoutFailedPriceChanged;
    case 'delivery_address_required':
      return l10n.pleaseEnterYourDeliveryAddress;
    case 'delivery_location_required':
      return l10n.checkoutDeliveryLocationRequired;
    case 'unauthorized':
      return l10n.userNotAuthenticated;
    default:
      return l10n.failedToPlaceOrder;
  }
}
