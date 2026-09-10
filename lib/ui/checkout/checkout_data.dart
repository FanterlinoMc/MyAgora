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
import '../../providers/delivery_fee.dart';
import '../../providers/direct_checkout_provider.dart';
import '../../providers/order_cart_provider.dart';
import '../../providers/supabase_auth_providers.dart';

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

  /// Why this line cannot be ordered, in the repository's own words, or null.
  ///
  /// `cart_repository` already computes `isCheckoutBlocked` and
  /// `availabilityReason` (sold out, store deactivated, cart split across two
  /// stores) and `marketplace_checkout` hard-rejects all three server-side.
  /// `CartPage` checks it before navigating; arriving at `/CheckOut` by URL or
  /// by 1d's "Buy now" does not pass through that check, so the screen
  /// re-checks rather than offering a button that is going to fail.
  final String? blockedReason;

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

    return CheckoutLine(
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
    return AsyncValue<List<CheckoutLine>>.data(
      <CheckoutLine>[CheckoutLine.from(direct)],
    );
  }

  final userId = ref.watch(currentUserIdProvider);
  if (userId == null || userId.isEmpty) {
    return const AsyncValue<List<CheckoutLine>>.data(<CheckoutLine>[]);
  }

  return ref
      .watch(cartItemsProvider(userId))
      .whenData((rows) => rows.map(CheckoutLine.from).toList());
});

/// The store's coordinates, from whichever path supplied the lines.
///
/// [CheckoutLine] deliberately does not carry them: a line is a thing you can
/// see, and a coordinate is not. `marketplace_checkout` rejects carts spanning
/// two stores, so the first line's store is the order's store.
final checkoutStoreLatLngProvider = Provider.autoDispose<List<double>?>((ref) {
  final staged = ref.watch(cartCheckoutProvider);
  if (staged.isNotEmpty) return CheckoutLine.storeLatLng(staged.first);

  final direct = ref.watch(directCheckoutProvider);
  if (direct != null) return CheckoutLine.storeLatLng(direct);

  final userId = ref.watch(currentUserIdProvider);
  if (userId == null || userId.isEmpty) return null;

  final rows = ref.watch(cartItemsProvider(userId)).valueOrNull;
  if (rows == null || rows.isEmpty) return null;
  return CheckoutLine.storeLatLng(rows.first);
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

  const CheckoutMoney({
    required this.subtotal,
    required this.itemCount,
    required this.needsDelivery,
    required this.deliveryFee,
    required this.distanceKm,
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
/// fee) — not a rate invented for this screen. It is admitted only when both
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
  );
});

/// The first reason a line gives for not being orderable, or null.
///
/// One reason, not a list: in practice these are cart-wide conditions — a
/// closed store, a cart split across two — and repeating the same sentence
/// against every line would read as several faults rather than one.
final checkoutBlockedReasonProvider = Provider.autoDispose<String?>((ref) {
  final lines = ref.watch(checkoutLinesProvider).valueOrNull;
  if (lines == null) return null;
  for (final line in lines) {
    if (line.blockedReason != null) return line.blockedReason;
  }
  return null;
});
