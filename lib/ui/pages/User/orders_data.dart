// What an order card is allowed to say — spec 2f.
//
// Every field here is read off a row of `orders` as `_enrichOrders` hands it
// over. Nothing is derived from a clock, a courier, or a guess:
//
//   • The three-stage track is computed from `status` alone. There is no
//     per-status timestamp history in this schema — `orders` carries
//     `created_at`, `updated_at` and `confirmed_at`, and `updated_at` moves on
//     any write — so a stage is either reached or it is not, and only "Placed"
//     ever shows a time.
//   • A pickup order gets two stages, not three. `out_for_delivery` is a
//     delivery status; drawing a "Shipped" dot on a pickup order would give it
//     a middle step it can never reach.
//   • A cancelled order gets no track at all. A row of grey dots would imply
//     it is still somewhere in the pipeline.
//
// The parsing lives here rather than in the widgets so it can be exercised as
// plain Dart — this checkout cannot run `flutter test` (see AGENT_BRIEF §7).

import 'package:intl/intl.dart';

/// A stage on the order track. The label is resolved at the call site, from
/// `AppLocalizations`; this enum is the vocabulary, not the copy.
enum OrderStage { placed, shipped, delivered, pickedUp }

/// The track for one order: which stages it has, and how far it got.
class OrderProgress {
  final List<OrderStage> stages;

  /// Index of the last stage this order has reached. Always ≥ 0 — an order
  /// that exists was placed, and `created_at` is the proof.
  final int reachedIndex;

  const OrderProgress({required this.stages, required this.reachedIndex});
}

/// One line of an order, as the details sheet lists it.
class ShopperOrderItem {
  final String name;
  final int quantity;
  final double subtotal;

  const ShopperOrderItem({
    required this.name,
    required this.quantity,
    required this.subtotal,
  });
}

/// One row of `orders`, reduced to what screen 2f renders.
class ShopperOrder {
  final String id;

  /// `order_number` as stored. Three shapes exist in the wild: `ORD-` plus an
  /// epoch (the checkout RPCs), a bare UUID (`createOrder`), and `''` (the
  /// column default on legacy rows). [shortReference] is what the card shows;
  /// this is what the details sheet shows, verbatim, because it is the string
  /// a shopper would have to read back to the store.
  final String reference;

  final String status;
  final bool settled;
  final String productName;

  /// `''` when the row's `store_id` is not a real id. Both store-dependent
  /// actions — chat and review — disappear in that case rather than failing
  /// when tapped.
  final String storeId;
  final String storeName;
  final String storePhotoUrl;
  final String imageUrl;
  final double totalPrice;

  /// Things, not lines: an order of one product at quantity 3 is "3 items",
  /// the same arithmetic the cart and the You tile use.
  final int itemCount;

  /// `''` when the column is empty, which is normal for a pickup order. The
  /// card drops the line rather than printing a blank one.
  final String address;

  final bool isPickup;
  final String paymentMethod;
  final DateTime? placedAt;
  final List<ShopperOrderItem> items;

  const ShopperOrder({
    required this.id,
    required this.reference,
    required this.status,
    required this.settled,
    required this.productName,
    required this.storeId,
    required this.storeName,
    required this.storePhotoUrl,
    required this.imageUrl,
    required this.totalPrice,
    required this.itemCount,
    required this.address,
    required this.isPickup,
    required this.paymentMethod,
    required this.placedAt,
    required this.items,
  });

  factory ShopperOrder.fromRow(Map<String, dynamic> row) {
    final rawItems = row['items_detail'] ?? row['items'];
    final items = <ShopperOrderItem>[];
    if (rawItems is List) {
      for (final raw in rawItems) {
        if (raw is! Map) continue;
        final item = Map<String, dynamic>.from(raw);
        final quantity = _intOf(item['quantity'], fallback: 1);
        items.add(ShopperOrderItem(
          name: _stringOf(item['product_name']).isNotEmpty
              ? _stringOf(item['product_name'])
              : _stringOf(item['name']),
          quantity: quantity,
          subtotal: _doubleOf(item['subtotal'],
              fallback: _doubleOf(item['unit_price']) * quantity),
        ));
      }
    }

    final totalQuantity = _intOf(row['total_quantity'], fallback: 0);
    final storeId = _stringOf(row['store_id']);

    return ShopperOrder(
      id: _stringOf(row['id']),
      reference: _stringOf(row['order_number']),
      status: orderStatusOf(row),
      settled: orderIsSettled(row),
      productName: _stringOf(row['product_name']).isNotEmpty
          ? _stringOf(row['product_name'])
          : (items.isNotEmpty ? items.first.name : ''),
      storeId: _isUuid(storeId) ? storeId : '',
      storeName: _stringOf(row['store_name']),
      storePhotoUrl: _stringOf(row['store_photo_url']),
      imageUrl: _stringOf(row['photo_url']).isNotEmpty
          ? _stringOf(row['photo_url'])
          : _stringOf(row['photoUrl']),
      totalPrice:
          _doubleOf(row['total_price'], fallback: _doubleOf(row['price'])),
      itemCount: totalQuantity > 0 ? totalQuantity : items.length,
      address: _stringOf(row['delivery_address']),
      // Both writers (`ui/checkout/checkout.dart` and `helpers/change_notifiiers.dart`)
      // store an in-store order as 'in_store'; nothing writes 'pickup'. Matching
      // only 'pickup' drew the three-stage delivery track on every pickup order.
      // 'pickup' is kept so any older row still reads correctly.
      isPickup: const <String>{'in_store', 'pickup'}
          .contains(_stringOf(row['order_type']).toLowerCase()),
      paymentMethod: _stringOf(row['payment_method']).toLowerCase(),
      placedAt: DateTime.tryParse(_stringOf(row['created_at'])),
      items: items,
    );
  }

  /// The handle the card prints beside `#`.
  ///
  /// A 36-character UUID and a 17-character `ORD-` epoch both defeat the
  /// spec's `#A-10428`, so anything longer than a readable reference is cut to
  /// its last six characters — a real, stable substring of the true value,
  /// not a new number invented for the screen. `null` when the row has no
  /// reference at all, and the card then prints no `#` line.
  String? get shortReference {
    final raw = reference.trim();
    if (raw.isEmpty) return null;
    if (raw.length <= 10) return raw.toUpperCase();
    return raw.substring(raw.length - 6).toUpperCase();
  }

  /// True when this order can carry the two store-dependent actions.
  bool get hasStore => storeId.isNotEmpty;

  /// True when the order ended without the goods arriving — cancelled,
  /// refunded or returned. These are the rows that get no track.
  bool get isCancelled => _closedWithoutDelivery.contains(status);

  /// True when the shopper can review the store off the back of this order —
  /// the moment the spec says the ranking actually gets fed. A cancelled order
  /// does not qualify: nothing was received to review.
  bool get canReview => hasStore && _deliveredStatuses.contains(status);

  /// The track, or `null` when there is nothing honest to draw.
  OrderProgress? get progress {
    if (_closedWithoutDelivery.contains(status)) return null;

    if (isPickup) {
      return OrderProgress(
        stages: const <OrderStage>[OrderStage.placed, OrderStage.pickedUp],
        reachedIndex: _deliveredStatuses.contains(status) ? 1 : 0,
      );
    }

    final reached = _deliveredStatuses.contains(status)
        ? 2
        : (status == 'out_for_delivery' || status == 'shipped' ? 1 : 0);
    return OrderProgress(
      stages: const <OrderStage>[
        OrderStage.placed,
        OrderStage.shipped,
        OrderStage.delivered,
      ],
      reachedIndex: reached,
    );
  }
}

/// The two ends of the order list. `completed` is "not active", so a cancelled
/// order lands there rather than vanishing from the screen.
enum OrdersTab { active, completed }

/// Splits one snapshot into both tabs, so the two counts cannot disagree with
/// each other — or with the You tile, which asks [orderIsSettled] the same
/// question.
class OrdersPartition {
  final List<ShopperOrder> active;
  final List<ShopperOrder> completed;

  const OrdersPartition({required this.active, required this.completed});

  factory OrdersPartition.of(Iterable<Map<String, dynamic>> rows) {
    final active = <ShopperOrder>[];
    final completed = <ShopperOrder>[];
    for (final row in rows) {
      final order = ShopperOrder.fromRow(row);
      (order.settled ? completed : active).add(order);
    }
    return OrdersPartition(active: active, completed: completed);
  }

  List<ShopperOrder> forTab(OrdersTab tab) =>
      tab == OrdersTab.active ? active : completed;

  bool get isEmpty => active.isEmpty && completed.isEmpty;
}

// ── Formatting ──────────────────────────────────────────────────────────────

/// Western digits with grouping, no trailing zeros: `1,175`. Prices stay Latin
/// in both languages, per the spec's 1f page.
final NumberFormat _priceFormat = NumberFormat('#,##0.##', 'en');

String orderPriceNumerals(double value) => _priceFormat.format(value);

/// Counts that read as prose follow the active locale's digits, the way the
/// You tab's tile subtitles do.
final Map<String, NumberFormat> _intFormats = <String, NumberFormat>{};

String orderLocaleInt(String languageCode, int value) => _intFormats
    .putIfAbsent(languageCode, () => NumberFormat.decimalPattern(languageCode))
    .format(value);

/// The placed timestamp, in the format the reviews list already prints dates
/// in. `null` when the row carries no `created_at` to print.
String? orderPlacedLabel(DateTime? placedAt) => placedAt == null
    ? null
    : DateFormat.yMMMd().add_jm().format(placedAt.toLocal());

// ── Vocabulary ──────────────────────────────────────────────────────────────

/// Order statuses that mean the order is over, one way or the other.
///
/// Taken from the vocabulary `order_repository.dart` actually writes and
/// filters on rather than invented here. Anything outside this set — including
/// the `''` a row carries when it has no status at all — is still in flight,
/// which is the honest default: an order whose state we cannot read has not
/// been shown to have finished.
///
/// This lives in the pure-Dart half of screen 2f, and the You tab's active
/// count (`you_data.dart`) asks it too. If the tile said "2 active" and this
/// page's tab said "3", one of them would be lying; there is one predicate so
/// they cannot disagree.
const Set<String> settledOrderStatuses = <String>{
  'delivered',
  'completed',
  'cancelled',
  'canceled',
  'refunded',
  'returned',
};

/// The status of an order row, lowercased — `''` when the row carries none.
String orderStatusOf(Map<String, dynamic> data) =>
    (data['status'] ?? data['orderStatus'] ?? '')
        .toString()
        .trim()
        .toLowerCase();

/// True when this order has finished, one way or the other.
bool orderIsSettled(Map<String, dynamic> data) =>
    settledOrderStatuses.contains(orderStatusOf(data));

/// Statuses that mean the goods reached the shopper.
const Set<String> _deliveredStatuses = <String>{'delivered', 'completed'};

/// Settled statuses that did *not* end in a delivery, and so have no track.
const Set<String> _closedWithoutDelivery = <String>{
  'cancelled',
  'canceled',
  'refunded',
  'returned',
};

final RegExp _uuidPattern = RegExp(
  r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
);

bool _isUuid(String value) => _uuidPattern.hasMatch(value);

String _stringOf(dynamic value) => value?.toString().trim() ?? '';

int _intOf(dynamic value, {required int fallback}) {
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? fallback;
}

double _doubleOf(dynamic value, {double fallback = 0}) {
  if (value is num) return value.toDouble();
  return double.tryParse(value?.toString() ?? '') ?? fallback;
}
