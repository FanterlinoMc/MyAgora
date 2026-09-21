// CAFÉ FLOOR — the feeds the floor plan and the table detail read.
//
// WHY NEW PROVIDERS RATHER THAN `tablePrioritiesProvider`. That provider is
// the WALL DISPLAY's feed as well as the old grid's (`pos/wall_display.dart`
// watches it), and the wall is Phase 2 of this suite, not this task. It also
// runs a store-wide order fetch and enrich ONCE PER TABLE (pos map, known
// issue 19). The café floor needs different facts — the open tab, its rounds,
// the café's late rule — so it gets its own feed, beside the old one, and the
// old one is left exactly as it is.
//
// THE THREE FEEDS AND WHY THEY ARE SEPARATE:
//   * [cafeFloorProvider]   data: tables, their tabs, their rounds. Changes
//                           only when Supabase says something changed.
//   * [cafeNowProvider]     a ticking clock. Spec §4 requires the late state
//                           to "recompute on a ticking clock, not only on data
//                           change", and this is that clock. Kept OUT of the
//                           data feed so a tick costs a rebuild, not a query.
//   * [cafeShopSettingsProvider] the café's own rule: `lateMinutes`, zones,
//                           `showZoneRevenue`. Keyed by STORE, because an
//                           owner with two cafés has two rules.
//
// MULTI-STORE. `tablesProvider` returns the tables of every store the signed-in
// account owns. So the tab feed subscribes once per DISTINCT store id in that
// list, not once for a single "active store" — resolving one store would have
// left the second café's tiles blank.

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models.dart';
import '../providers.dart' hide tablesProvider;
import '../providerstable_providers.dart';
import '../servicescoffee_shop_service.dart';
import '../table_models.dart';
import 'cafe_floor_core.dart';
import 'cafe_reads.dart';

/// How often the floor re-derives the late state.
///
/// Not one second: the floor draws every table at once and the thing being
/// shown is a count of whole MINUTES, so a second-by-second rebuild of twenty
/// tiles buys nothing a barista can see. Ten seconds bounds the error at ten
/// seconds, which is inside the minute the number is quoted in.
const Duration cafeFloorTick = Duration(seconds: 10);

/// The café suite's reads (settings, rounds, "Mark served").
final cafeReadsProvider = Provider<CafeReads>((ref) => CafeReads());

/// THE TICKING CLOCK (spec §4).
///
/// Every surface that can show a late state watches this and passes the value
/// down, so the tile stripe, the state badge, the top bar's counts and the
/// late banner are all derived from ONE `now` and cannot disagree with each
/// other. `autoDispose` stops the timer when the last café screen leaves.
final cafeNowProvider = StreamProvider.autoDispose<DateTime>((ref) async* {
  yield DateTime.now();
  yield* Stream<DateTime>.periodic(cafeFloorTick, (_) => DateTime.now());
});

/// The café's own settings for one store, with every fallback in [CafeReads].
final cafeShopSettingsProvider =
    FutureProvider.autoDispose.family<CafeShopSettings, String>(
  (ref, storeId) => ref.watch(cafeReadsProvider).shopSettings(storeId),
);

/// The whole floor: tables, the open tab on each, and its rounds.
class CafeFloor {
  const CafeFloor({
    required this.tables,
    required this.roundsAvailable,
    this.extraOpenTabs = 0,
    this.tabsWithoutTable = const <Order>[],
  });

  final List<CafeFloorTable> tables;

  /// False while `cafe_rounds` is not applied: every tab is drawn as one
  /// round and everything that needs a real round is disabled.
  final bool roundsAvailable;

  /// How many open tabs were found BEYOND the one shown per table. "One open
  /// tab per table" only becomes an invariant with the settings migration, so
  /// this is reported rather than assumed to be zero.
  final int extraOpenTabs;

  /// Open café tabs that name NO table (`orders.metadata.table_id` blank),
  /// newest first (café pass 1, 2026-09-21).
  ///
  /// The floor is drawn per table, so these used to be dropped here — while
  /// the wall, which reads every open order, kept showing them with no table
  /// anyone could tap. Live data has two (La cafe, 2026-09-12 and 2026-09-15,
  /// status `confirmed`). The till lists them under "No table" with the same
  /// status step, a Close and a Cancel, so staff can end them.
  final List<Order> tabsWithoutTable;

  static const CafeFloor empty = CafeFloor(
    tables: <CafeFloorTable>[],
    roundsAvailable: false,
  );

  /// Money on the floor right now: the sum of the open tabs (spec §5A).
  double get openMoney => tables.fold<double>(
        0,
        (sum, table) => sum + (table.tab?.totalDue ?? 0),
      );

  int get openTabs => tables.where((table) => table.hasOpenTab).length;

  /// Covers in (spec §5A). `orders.metadata.covers` has no writer in this app,
  /// so this is null today and the top bar omits the figure rather than
  /// printing a zero nobody counted.
  int? get coversIn {
    var total = 0;
    var recorded = false;
    for (final table in tables) {
      final covers = table.tab?.covers;
      if (covers == null) continue;
      recorded = true;
      total += covers;
    }
    return recorded ? total : null;
  }

  /// The five state counts, derived from the ONE state resolution.
  Map<CafeState, int> counts({required int? lateMinutes, required DateTime now}) {
    final counts = <CafeState, int>{
      for (final state in CafeState.values) state: 0,
    };
    for (final table in tables) {
      final state = table.state(lateMinutes: lateMinutes, now: now);
      counts[state] = (counts[state] ?? 0) + 1;
    }
    return counts;
  }

  /// Every table in the late state, oldest wait first — the late banner's list.
  List<CafeFloorTable> lateTables({
    required int? lateMinutes,
    required DateTime now,
  }) {
    final late = tables
        .where((table) =>
            table.state(lateMinutes: lateMinutes, now: now) == CafeState.late)
        .toList();
    late.sort((a, b) {
      final left = a.oldestUnservedSentAt;
      final right = b.oldestUnservedSentAt;
      if (left == null || right == null) return 0;
      return left.compareTo(right);
    });
    return late;
  }
}

/// The floor feed.
///
/// One subscription per distinct store, merged; then one `cafe_rounds` read
/// per emission for the open tabs. When the rounds tables are not applied the
/// read answers "unavailable" and each tab becomes one synthetic round stamped
/// with the tab's own opening time — the shape the app shows today.
final cafeFloorProvider = StreamProvider.autoDispose<CafeFloor>((ref) async* {
  final service = ref.watch(coffeeShopServiceProvider);
  final reads = ref.watch(cafeReadsProvider);
  final tables = await ref.watch(tablesProvider.future);

  if (tables.isEmpty) {
    yield CafeFloor.empty;
    return;
  }

  final storeIds = <String>{
    for (final table in tables)
      if (table.storeId.trim().isNotEmpty) table.storeId.trim(),
  }.toList();

  if (storeIds.isEmpty) {
    yield CafeFloor(
      tables: [for (final table in tables) _floorTable(table, null)],
      roundsAvailable: false,
    );
    return;
  }

  await for (final orders in _mergedActiveOrders(service, storeIds)) {
    yield await _composeFloor(reads, tables, orders);
  }
});

/// Active in-store orders across every store the owner has, as one stream.
///
/// `getActiveOrdersStream` is per store. With one store — the normal case —
/// this is that stream unchanged. With several, each is subscribed once and
/// the latest value of each is concatenated, so a change in one café does not
/// blank the other.
Stream<List<Order>> _mergedActiveOrders(
  CoffeeShopService service,
  List<String> storeIds,
) {
  if (storeIds.length == 1) return service.getActiveOrdersStream(storeIds.first);

  final latest = <String, List<Order>>{};
  final subscriptions = <StreamSubscription<List<Order>>>[];
  late final StreamController<List<Order>> controller;

  void emit() {
    if (controller.isClosed) return;
    controller.add(<Order>[for (final orders in latest.values) ...orders]);
  }

  controller = StreamController<List<Order>>(
    onListen: () {
      for (final storeId in storeIds) {
        subscriptions.add(
          service.getActiveOrdersStream(storeId).listen(
            (orders) {
              latest[storeId] = orders;
              emit();
            },
            onError: (Object error, StackTrace stack) {
              if (!controller.isClosed) controller.addError(error, stack);
            },
          ),
        );
      }
    },
    onCancel: () async {
      for (final subscription in subscriptions) {
        await subscription.cancel();
      }
      subscriptions.clear();
    },
  );

  return controller.stream;
}

/// Tables + orders + rounds → the floor.
Future<CafeFloor> _composeFloor(
  CafeReads reads,
  List<CoffeeShopTable> tables,
  List<Order> orders,
) async {
  // Newest open order per table wins, and any others are counted. "One open
  // tab per table" is not an invariant until the settings migration lands.
  final byTable = <String, List<Order>>{};
  final withoutTable = <Order>[];
  for (final order in orders) {
    if (cafeIsVoid(order.status)) continue;
    final tableId = order.tableId.trim();
    if (tableId.isEmpty) {
      withoutTable.add(order);
      continue;
    }
    byTable.putIfAbsent(tableId, () => <Order>[]).add(order);
  }

  var extras = 0;
  final chosen = <String, Order>{};
  for (final entry in byTable.entries) {
    final sorted = List<Order>.of(entry.value)
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    chosen[entry.key] = sorted.first;
    extras += sorted.length - 1;
  }

  final roundsRead = await reads.roundsForOrders(
    chosen.values.map((order) => order.id).toList(),
  );

  final floorTables = <CafeFloorTable>[
    for (final table in tables)
      _floorTable(
        table,
        chosen[table.id] == null
            ? null
            : _tabFor(chosen[table.id]!, roundsRead),
      ),
  ]..sort((a, b) => cafeCompareTableNumbers(a.tableNumber, b.tableNumber));

  return CafeFloor(
    tables: floorTables,
    roundsAvailable: roundsRead.available,
    extraOpenTabs: extras,
    tabsWithoutTable: withoutTable
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt)),
  );
}

CafeFloorTable _floorTable(CoffeeShopTable table, CafeTab? tab) =>
    CafeFloorTable(
      id: table.id,
      storeId: table.storeId,
      tableNumber: table.tableNumber,
      rawStatus: table.status,
      zone: table.zone,
      seats: table.capacity,
      outOfOrderReason: table.outOfOrderReason,
      qrLink: table.qrCodeUrl,
      tab: tab,
    );

CafeTab _tabFor(Order order, CafeRoundsRead rounds) {
  final recorded = rounds.byOrder[order.id] ?? const <CafeRound>[];
  final synthetic = !rounds.available || recorded.isEmpty;
  return CafeTab(
    orderId: order.id,
    tableId: order.tableId,
    openedAt: order.createdAt,
    status: order.status,
    guestName: _clean(order.customerName),
    serverName: _clean(order.waiterName),
    // `orders.metadata.covers` has no writer; see [CafeFloor.coversIn].
    covers: null,
    recordedTotal: order.total,
    roundsAreSynthetic: synthetic,
    rounds: synthetic
        ? <CafeRound>[
            CafeRound.wholeTab(
              openedAt: order.createdAt,
              recordedTotal: order.total,
              note: _clean(order.notes),
              lines: <CafeRoundLine>[
                for (final item in order.items)
                  CafeRoundLine(
                    productId: item.menuItemId.isEmpty ? null : item.menuItemId,
                    name: item.name,
                    quantity: item.quantity,
                    unitPrice: item.basePrice,
                    options: <CafeLineOption>[
                      for (final entry
                          in (item.customizations ?? const <String, String>{})
                              .entries)
                        CafeLineOption(kind: entry.key, name: entry.value),
                    ],
                  ),
              ],
            ),
          ]
        : recorded,
  );
}

String? _clean(String? value) {
  final text = value?.trim() ?? '';
  return text.isEmpty ? null : text;
}

/// One table's open tab, with its rounds AND their lines — the table detail's
/// feed. Separate from [cafeFloorProvider] because only the panel pays for the
/// line read.
final cafeTableTabProvider = StreamProvider.autoDispose
    .family<CafeTableTab, ({String storeId, String tableId})>((ref, key) async* {
  final service = ref.watch(coffeeShopServiceProvider);
  final reads = ref.watch(cafeReadsProvider);

  await for (final orders
      in service.getTableOrdersStream(key.storeId, key.tableId)) {
    final open = orders.where((order) => !cafeIsVoid(order.status)).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    if (open.isEmpty) {
      yield const CafeTableTab(tab: null, roundsAvailable: false, extraTabs: 0);
      continue;
    }
    final roundsRead = await reads.roundsForOrders(
      <String>[open.first.id],
      withLines: true,
    );
    yield CafeTableTab(
      tab: _tabFor(open.first, roundsRead),
      roundsAvailable: roundsRead.available,
      extraTabs: open.length - 1,
    );
  }
});

/// The open tab on one table, or null.
class CafeTableTab {
  const CafeTableTab({
    required this.tab,
    required this.roundsAvailable,
    required this.extraTabs,
  });

  final CafeTab? tab;
  final bool roundsAvailable;

  /// Open tabs on this table beyond the one shown (see [CafeFloor.extraOpenTabs]).
  final int extraTabs;
}

/// Today's CLOSED tabs on one table — the "Earlier today" strip (spec §5B).
///
/// Cancelled tabs are excluded and the day is the LOCAL day, the same two
/// rules café analytics follow.
final cafeEarlierTodayProvider = StreamProvider.autoDispose
    .family<List<Order>, ({String storeId, String tableId})>((ref, key) {
  final service = ref.watch(coffeeShopServiceProvider);
  return service
      .getOrderHistoryStream(key.storeId, tableId: key.tableId)
      .map((orders) {
    final now = DateTime.now();
    return orders
        .where((order) => !cafeIsVoid(order.status))
        .where((order) => cafeIsSameLocalDay(order.createdAt, now))
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  });
});
