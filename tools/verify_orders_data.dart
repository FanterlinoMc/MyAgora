// Standalone check of screen 2f's parsing. `flutter test` cannot load a test
// in this checkout (AGENT_BRIEF §7 — the repository path contains an
// apostrophe), so the pure-Dart half of the screen is exercised by running
// this file: `dart run tools/verify_orders_data.dart`.
//
// Delete-safe: nothing in lib/ imports it. It sits outside lib/ so it cannot
// move the `flutter analyze lib/` count, and prints its results, which is the
// whole point of a runner.
//
// ignore_for_file: avoid_print

import 'package:myagoraz/ui/pages/User/orders_data.dart';

int _failures = 0;

void expect(String what, Object? actual, Object? expected) {
  final ok = actual.toString() == expected.toString();
  if (!ok) _failures++;
  print('${ok ? 'ok  ' : 'FAIL'}  $what: $actual (expected $expected)');
}

Map<String, dynamic> row({
  String status = 'pending',
  String orderNumber = 'ORD-1757412345678',
  String orderType = 'delivery',
  String storeId = '11111111-2222-3333-4444-555555555555',
  Object? items,
  Object? totalQuantity,
}) =>
    <String, dynamic>{
      'id': 'abc',
      'order_number': orderNumber,
      'status': status,
      'order_type': orderType,
      'store_id': storeId,
      'store_name': 'Store name',
      'total_price': 1175,
      'delivery_address': '12 Street name, Maadi',
      'created_at': '2026-09-01T10:30:00Z',
      'payment_method': 'cash',
      'total_quantity': totalQuantity,
      'items_detail': items ??
          <Map<String, dynamic>>[
            {
              'product_name': 'Ribbed knit tee',
              'quantity': 2,
              'subtotal': 1140
            },
          ],
    };

void main() {
  // ── The track is status-driven, and only status-driven ────────────────────
  for (final status in <String>['pending', 'confirmed', 'preparing']) {
    final progress = ShopperOrder.fromRow(row(status: status)).progress!;
    expect('$status stages', progress.stages.length, 3);
    expect('$status reached', progress.reachedIndex, 0);
  }
  expect(
    'out_for_delivery reached',
    ShopperOrder.fromRow(row(status: 'out_for_delivery'))
        .progress!
        .reachedIndex,
    1,
  );
  expect(
    'delivered reached',
    ShopperOrder.fromRow(row(status: 'delivered')).progress!.reachedIndex,
    2,
  );
  expect(
    'unknown status still counts as placed',
    ShopperOrder.fromRow(row(status: 'wobbling')).progress!.reachedIndex,
    0,
  );

  // A pickup order gets two stages, not a middle dot it can never light.
  final pickup = ShopperOrder.fromRow(row(orderType: 'pickup')).progress!;
  expect('pickup stages', pickup.stages.length, 2);
  expect('pickup last stage', pickup.stages.last, OrderStage.pickedUp);
  expect(
    'pickup delivered reached',
    ShopperOrder.fromRow(row(status: 'delivered', orderType: 'pickup'))
        .progress!
        .reachedIndex,
    1,
  );

  // Cancelled gets no track at all.
  for (final status in <String>['cancelled', 'canceled', 'refunded']) {
    expect('$status has no track',
        ShopperOrder.fromRow(row(status: status)).progress, null);
    expect('$status cannot be reviewed',
        ShopperOrder.fromRow(row(status: status)).canReview, false);
  }
  expect('delivered can be reviewed',
      ShopperOrder.fromRow(row(status: 'delivered')).canReview, true);
  expect(
    'delivered with no store cannot be reviewed',
    ShopperOrder.fromRow(row(status: 'delivered', storeId: '')).canReview,
    false,
  );

  // ── Active / Completed partition, and the You tile's predicate ────────────
  final partition = OrdersPartition.of(<Map<String, dynamic>>[
    row(status: 'pending'),
    row(status: 'out_for_delivery'),
    row(status: 'delivered'),
    row(status: 'cancelled'),
    row(status: ''),
  ]);
  expect('active count', partition.active.length, 3);
  expect('completed count (cancelled included)', partition.completed.length, 2);
  expect('settled: delivered',
      orderIsSettled(<String, dynamic>{'status': 'Delivered'}), true);
  expect('settled: empty status', orderIsSettled(<String, dynamic>{}), false);

  // ── The reference the card prints ─────────────────────────────────────────
  expect(
      'epoch reference', ShopperOrder.fromRow(row()).shortReference, '345678');
  expect(
    'uuid reference',
    ShopperOrder.fromRow(
      row(orderNumber: '9f8e7d6c-1111-2222-3333-444455556666'),
    ).shortReference,
    '556666',
  );
  expect(
      'short reference kept whole',
      ShopperOrder.fromRow(row(orderNumber: 'A-10428')).shortReference,
      'A-10428');
  expect('empty reference omitted',
      ShopperOrder.fromRow(row(orderNumber: '')).shortReference, null);

  // ── Items and money ───────────────────────────────────────────────────────
  expect('item count falls back to lines',
      ShopperOrder.fromRow(row()).itemCount, 1);
  expect('item count prefers total_quantity',
      ShopperOrder.fromRow(row(totalQuantity: 2)).itemCount, 2);
  expect(
      'subtotal from unit_price when absent',
      ShopperOrder.fromRow(row(items: <Map<String, dynamic>>[
        {'name': 'Tee', 'quantity': 2, 'unit_price': 320},
      ])).items.first.subtotal,
      640.0);
  expect('price numerals group, western', orderPriceNumerals(1175), '1,175');
  expect('price numerals drop empty decimals', orderPriceNumerals(1175.5),
      '1,175.5');
  expect('store dropped when id is not a uuid',
      ShopperOrder.fromRow(row(storeId: 'not-a-uuid')).hasStore, false);
  expect('placed label present',
      orderPlacedLabel(DateTime.utc(2026, 9, 1, 10, 30)) != null, true);
  expect('placed label absent', orderPlacedLabel(null), null);

  print(_failures == 0 ? '\nALL PASS' : '\n$_failures FAILURE(S)');
}
