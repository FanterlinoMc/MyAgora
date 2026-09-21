// CAFÉ TRADE — the owner's day figures. 1194 × 834 (spec §5H, anchor #trade).
//
// WHAT THIS SCREEN IS, IN ONE LINE. Yesterday's and today's money, counted from
// tabs that are CLOSED. §5H's own first sentence is the rule the whole screen
// obeys: "Closed tabs only." An open tab is not trade yet — it is a bill nobody
// has settled — so it appears nowhere here except in the zone section's "open
// now" column, which says so in as many words.
//
// THE FOUR THINGS §5H ASKS FOR:
//   1. The day's figures: takings, tabs closed, average tab.
//   2. The day's shape by hour, TODAY SOLID, and the hours that have not
//      happened drawn as the SAME WEEKDAY LAST WEEK. The caption names the date
//      it used and says it is a comparison, not a forecast.
//   3. The ORDER-TO-TABLE MEDIAN, which §11.2 makes the only defensible source
//      for any timing sentence anywhere in the app — and only while it is a
//      real past figure with its sample attached.
//   4. ZONE REVENUE behind `stores.show_zone_revenue`, owner-only and off by
//      default on a shared counter tablet (§6, §13.2). When the flag is off the
//      section is NOT DRAWN AT ALL — not drawn empty, not drawn disabled.
//
// NOTHING ON THIS SCREEN POINTS FORWARD. No countdown, no estimate, no target,
// no "on track", and — the one that takes discipline — NO DELTA. Having today's
// takings and last week's beside each other makes "+12 % on last Tuesday" a
// two-line function, and §2 bans a movement arrow from every café surface. So
// the arithmetic file has no change-since function at all: both figures are
// printed, and the reader compares them. See `cafe_trade_core.dart`.
//
// WHERE THE FIGURES COME FROM, AND WHAT IS MISSING TODAY.
//   * Takings, tabs and the hourly shape: one server read, or — where the
//     function is not deployed — one `orders` select over the eight days this
//     screen actually draws from. `orders.total_price` is the recorded figure
//     the money path wrote (goods only; a café order has no delivery fee),
//     never anything this screen priced.
//   * There is NO `orders.closed_at`; see the two paths above for what each
//     buckets on. A takings-by-hour-of-payment figure is not in this schema on
//     the fallback path and is therefore not claimed there.
//   * The median needs `cafe_rounds.sent_at` / `served_at`, and
//     `20260920_cafe_rounds.sql` IS NOT APPLIED. So on today's database the
//     median has no data at all, and the screen says so in one line rather
//     than printing a number from somewhere else. That is the path that runs.
//   * `stores.show_zone_revenue` and `tables.zone` come with
//     `20260920_cafe_shop_and_table_settings.sql`, also unapplied: the flag
//     reads false, so the zone section does not draw at all today.
//
// THE SAMPLE FLOOR ON THE MEDIAN IS THIS CLIENT'S, DELIBERATELY. Backend
// declined to encode one in SQL and gave its reason (a product rule hidden in a
// function would blank an owner's figure on a quiet week). The rule this screen
// was briefed with is the display rule: below
// `cafeTradeMedianMinimumRounds` rounds it prints the COUNT and refuses the
// number, because "about six minutes" out of three rounds is a guess wearing a
// figure's clothes. The round count is printed either way. The disagreement is
// named in `reports/pos.md` for the CTO to settle.
//
// TWO PATHS, AND THE ONE THAT RUNS TODAY IS THE FALLBACK.
// Backend's `20260921_cafe_trade_read.sql` (written 2026-09-21, **not
// applied**) gives this screen two read functions:
//   * `cafe_trade_day_figures(p_store_id, p_day, p_window_days)` — the day
//     totals, a sparse hours list for the day and its comparison day, and the
//     order-to-table median with its round count.
//   * `cafe_zone_revenue(p_store_id)` — zone money, with
//     `stores.show_zone_revenue` enforced INSIDE the function: with the switch
//     off it answers `{"shown": false}` and no money leaves the database.
// Both are tried first and both fall back on PGRST202 / PGRST203 / 42883 — the
// same three codes the money path treats as "not deployed yet". A
// `success: false` envelope is NEVER a fallback: `store_only` is a refusal
// with a reason, and computing a client-side figure from whatever rows RLS
// happens to allow is the exact "small, truthful-looking number that is not the
// café's trade" the server check exists to prevent.
//
// THE TWO PATHS DISAGREE ABOUT ONE THING, AND THE SCREEN SAYS SO. The server
// counts a tab on the café-local day it CLOSED (`orders.updated_at`, the only
// close time the schema has). The fallback cannot use that column — it moves on
// any later write to a completed row — so it counts the day the tab was OPENED
// (`created_at`, stamped once). `CafeTradeBucket` carries which, and the
// chart's heading changes with it rather than printing one sentence for two
// different figures.
//
// WHY THE COUNTER CAN OPEN IT AT ALL, when §2's table calls #trade an owner
// surface: §5C puts Trade among the till rail's five fast jobs, and that rail
// is where this screen is reached from. The figure §13.2 actually calls
// owner-only is ZONE REVENUE, and that one stays behind the store's own flag.
//
// COLOUR AND TYPE come from `CafePalette` and the shared café parts, never from
// `AgoraTokens` colours; spacing and the type scale still come from
// `AgoraTokens`. Every inset is directional, so Arabic is this screen mirrored
// (§I), and every numeral goes through `cafeNumerals` / `MoneyText` so digits
// stay Western in Arabic too.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../Widgets/cafe_palette.dart';
import '../../Widgets/design_tokens.dart';
import '../../helpers/localization_helper.dart';
import '../../helpers/search_text.dart' show latinDigits;
import '../../l10n/app_localizations.dart';
import '../../services/supabase/database/db_service.dart';
import '../../ui/checkout/checkout_data.dart' show latinInt, latinPrice;
import '../../ui/checkout/widgets/money_text.dart';
// Both shown, not imported whole: `providers.dart` and
// `providerstable_providers.dart` each declare a `tablesProvider` and importing
// both unprefixed is an ambiguous-import error (pos map, Rules and traps).
import '../providers.dart' show posIsStoreOwnerProvider;
import '../providerstable_providers.dart' show posActiveStoreIdProvider;
import 'cafe_floor_core.dart';
import 'cafe_floor_parts.dart';
import 'cafe_floor_providers.dart';
import 'cafe_reads.dart';
import 'cafe_trade_core.dart';

/// How tall the chart's plotting area is, at the smallest. A minimum, never a
/// fixed height (§10): the hour labels under it carry Arabic line boxes.
const double _plotHeight = 176;

/// The shortest a bar may be drawn. An hour that closed no tab still gets this
/// much, so the axis does not have a silent gap in it.
const double _minBarHeight = 2;

// ── The read ────────────────────────────────────────────────────────────────

/// The café refused to answer: this account does not own the store.
///
/// `cafe_trade_day_figures` is SECURITY INVOKER with an explicit owner check,
/// and its `store_only` refusal exists precisely so a signed-in shopper does
/// not get "a small, truthful-looking number that is not the café's trade"
/// (backend report, 2026-09-21). So a refusal is never followed by the client
/// fallback: the fallback would build exactly that number out of the rows RLS
/// does let them read.
class CafeTradeRefused implements Exception {
  const CafeTradeRefused(this.code);

  final String code;

  @override
  String toString() => 'CafeTradeRefused($code)';
}

/// Everything one look at Trade needs, read once.
@immutable
class CafeTradeRead {
  const CafeTradeRead({
    required this.storeId,
    required this.readAt,
    required this.today,
    required this.comparison,
    required this.median,
    required this.bucket,
    this.asOfHour,
    this.medianFrom,
    this.medianTo,
    this.roundsAvailable = true,
    this.truncated = false,
    this.todayTabs = const <CafeTradeTab>[],
  });

  final String storeId;

  /// When this was read. Every figure is a past figure, so the screen holds
  /// this moment instead of watching a clock: nothing here ticks, and a chart
  /// cannot disagree with the rows it was drawn from.
  final DateTime readAt;

  final CafeTradeDay today;

  /// The same weekday one week back (`cafeTradeComparisonDay`; the server does
  /// the same arithmetic and returns it as `compare_day`).
  final CafeTradeDay comparison;

  final CafeTradeMedian median;

  /// Which moment a tab was counted at — the server counts the CLOSE, the
  /// fallback counts the OPEN. The chart's heading says which.
  final CafeTradeBucket bucket;

  /// The last hour of [today] that has begun (`as_of_hour`). Null when the day
  /// being shown is over, in which case every hour of it has begun.
  final int? asOfHour;

  /// The period the median's rounds were taken from. The server reports its own
  /// window; the fallback can only see today.
  final DateTime? medianFrom;
  final DateTime? medianTo;

  /// False while `cafe_rounds` is not applied: there is no order-to-table time
  /// in the database at all, and the screen says that instead of a figure.
  final bool roundsAvailable;

  /// True when the fallback read came back at its row limit, so older rows in
  /// the window were not seen. The screen then calls the figures partial rather
  /// than under-reporting them silently.
  final bool truncated;

  /// Today's closed tabs, on the FALLBACK path only — the zone section's own
  /// fallback folds them by table. Empty on the server path, which has
  /// `cafe_zone_revenue` for that.
  final List<CafeTradeTab> todayTabs;

  static CafeTradeRead emptyAt(DateTime moment, {String storeId = ''}) =>
      CafeTradeRead(
        storeId: storeId,
        readAt: moment,
        today: CafeTradeDay.emptyOn(moment),
        comparison: CafeTradeDay.emptyOn(cafeTradeComparisonDay(moment)),
        median: CafeTradeMedian.none,
        bucket: CafeTradeBucket.opened,
        roundsAvailable: false,
      );
}

/// Trade's own Supabase reads.
///
/// Separate from [CafeReads] for the reason that file gives for existing: the
/// money path is not where a figures screen should be editing. Everything here
/// is read-only — there is not one write on this screen.
class CafeTradeReads {
  CafeTradeReads(this._rounds);

  final CafeReads _rounds;
  final SupabaseClient _client = Supabase.instance.client;
  final SupabaseDBService _db = SupabaseDBService();

  static const String _ordersTable = 'orders';

  /// Backend's two read functions (`20260921_cafe_trade_read.sql`, not applied
  /// as this is written). Both are SECURITY INVOKER, owner-checked, and answer
  /// the marketplace envelope.
  static const String _dayFiguresFunction = 'cafe_trade_day_figures';
  static const String _zoneRevenueFunction = 'cafe_zone_revenue';

  /// How many days of history to ask the server for. The screen draws two of
  /// them, and the function widens the window itself so the comparison day is
  /// always inside it; 28 is its own default and is what the median's sample is
  /// taken over.
  static const int windowDays = 28;

  /// The row ceiling for one read. PostgREST's own cap is 1000 and pos known
  /// issue 17 records that the cap has never been verified here, so the limit
  /// is asked for explicitly and [CafeTradeRead.truncated] reports hitting it.
  static const int rowLimit = 1000;

  Future<CafeTradeRead> load(String storeId) async {
    final id = storeId.trim();
    final now = DateTime.now();
    if (id.isEmpty) return CafeTradeRead.emptyAt(now);

    final server = await _serverRead(id, now);
    if (server != null) return server;

    // Local midnight of the comparison day is the oldest moment any figure on
    // this screen is drawn from, so it is exactly how far back the read goes.
    final from = cafeTradeComparisonDay(now);
    final rows = await _client
        .from(_ordersTable)
        .select('id, created_at, status, order_type, total_price, metadata')
        .eq('store_id', id)
        .gte('created_at', from.toUtc().toIso8601String())
        .order('created_at', ascending: false)
        .limit(rowLimit);

    final list = _rows(rows);
    return _composeFromOrders(
      storeId: id,
      now: now,
      rows: list,
      truncated: list.length >= rowLimit,
    );
  }

  /// `cafe_trade_day_figures` — backend's `20260921_cafe_trade_read.sql`.
  ///
  /// Null means "that function is not there" (PGRST202 / PGRST203 / 42883),
  /// which is the state of the database today, and [load] then folds the
  /// figures out of `orders` itself. **A `success: false` envelope is NOT a
  /// fallback**: `store_only` is a refusal with a reason, and answering it with
  /// a client-side number built from whatever rows RLS allows is the exact
  /// failure the server check exists to prevent.
  ///
  /// `p_day` is left null so the server picks today in its own zone: this
  /// client must not tell a Cairo café which day it is.
  Future<CafeTradeRead?> _serverRead(String storeId, DateTime now) async {
    dynamic response;
    try {
      response = await _db.rpc(
        functionName: _dayFiguresFunction,
        params: <String, dynamic>{
          'p_store_id': storeId,
          'p_day': null,
          'p_window_days': windowDays,
        },
      );
    } catch (error) {
      if (cafeIsMissingFunction(error)) return null;
      rethrow;
    }

    if (response is! Map) {
      throw StateError('$_dayFiguresFunction returned ${response.runtimeType}');
    }
    final envelope = Map<String, dynamic>.from(response);
    final warnings = envelope['warnings'];
    if (warnings is List && warnings.isNotEmpty) {
      debugPrint('$_dayFiguresFunction warnings: $warnings');
    }
    if (envelope['success'] != true) {
      final error = envelope['error'];
      final code = error is Map ? error['code']?.toString() ?? '' : '';
      throw CafeTradeRefused(code.isEmpty ? 'trade_read_failed' : code);
    }

    final data = envelope['data'];
    if (data is! Map) {
      throw StateError('$_dayFiguresFunction answered no data');
    }
    return _composeFromEnvelope(
      storeId: storeId,
      now: now,
      data: Map<String, dynamic>.from(data),
    );
  }

  /// `cafe_trade_day_figures`'s `data` → the same shape the fallback builds.
  ///
  /// `hours[]` is sparse and covers exactly `day` and `compare_day`, which is
  /// what draws the bars; `day_total` / `compare_total` carry the figures. The
  /// day the server answers for is ITS day (Cairo), so it is parsed from the
  /// payload rather than assumed to be this device's.
  CafeTradeRead _composeFromEnvelope({
    required String storeId,
    required DateTime now,
    required Map<String, dynamic> data,
  }) {
    final day = _dayOrNull(data['day']) ?? cafeTradeLocalMidnight(now);
    final compareDay =
        _dayOrNull(data['compare_day']) ?? cafeTradeComparisonDay(day);

    final hours = <String, Map<int, double>>{};
    final raw = data['hours'];
    if (raw is List) {
      for (final entry in raw) {
        if (entry is! Map) continue;
        final key = entry['day']?.toString() ?? '';
        final hour = _int(entry['hour']);
        if (key.isEmpty || hour == null || hour < 0 || hour > 23) continue;
        final byHour = hours.putIfAbsent(key, () => <int, double>{});
        byHour[hour] = (byHour[hour] ?? 0) + _double(entry['takings']);
      }
    }

    final dayKey = data['day']?.toString() ?? '';
    final compareKey = data['compare_day']?.toString() ?? '';
    final dayTotal = _totals(data['day_total']);
    final compareTotal = _totals(data['compare_total']);
    final orderToTable = data['order_to_table'];
    final median = orderToTable is Map
        ? _medianFromEnvelope(Map<String, dynamic>.from(orderToTable))
        : CafeTradeMedian.none;

    return CafeTradeRead(
      storeId: storeId,
      readAt: now,
      today: CafeTradeDay(
        day: day,
        takings: dayTotal.takings,
        tabCount: dayTotal.tabs,
        takingsByHour: hours[dayKey] ?? const <int, double>{},
      ),
      comparison: CafeTradeDay(
        day: compareDay,
        takings: compareTotal.takings,
        tabCount: compareTotal.tabs,
        takingsByHour: hours[compareKey] ?? const <int, double>{},
      ),
      median: median,
      // The server counts a tab on the day it CLOSED, which is the right rule
      // and is not the rule the fallback can apply.
      bucket: CafeTradeBucket.closed,
      // Present only when the day IS today (the payload omits it otherwise),
      // and it is a count of hours that have happened, never a claim about the
      // rest of the day.
      asOfHour: data['day_is_today'] == true ? _int(data['as_of_hour']) : null,
      medianFrom: orderToTable is Map ? _dayOrNull(orderToTable['from']) : null,
      medianTo: orderToTable is Map ? _dayOrNull(orderToTable['to']) : null,
      // The function reads `cafe_rounds` itself; `rounds: 0` with a null median
      // is "nothing was served in the window", which is a different sentence
      // from "rounds are not recorded at all" and the envelope cannot tell us
      // which. The migration that creates this function cannot be applied
      // before the rounds tables exist (backend's apply order), so if it
      // answered at all, rounds exist.
      roundsAvailable: true,
    );
  }

  ({double takings, int tabs}) _totals(dynamic value) {
    if (value is! Map) return (takings: 0.0, tabs: 0);
    return (
      takings: _double(value['takings']),
      tabs: _int(value['tabs']) ?? 0,
    );
  }

  CafeTradeMedian _medianFromEnvelope(Map<String, dynamic> value) {
    final rounds = _int(value['rounds']) ?? 0;
    final seconds = value['median_seconds'];
    if (rounds <= 0 || seconds == null) {
      return CafeTradeMedian(rounds: rounds < 0 ? 0 : rounds, median: null);
    }
    final total = _double(seconds);
    if (total < 0) return CafeTradeMedian(rounds: rounds, median: null);
    return CafeTradeMedian(
      rounds: rounds,
      median: Duration(seconds: total.round()),
    );
  }

  /// Zone revenue (`cafe_zone_revenue`), which honours
  /// `stores.show_zone_revenue` SERVER-SIDE: with the switch off it answers
  /// `{"shown": false}` and no money leaves the database at all.
  ///
  /// Null means the function is not there, and the caller then reads the flag
  /// and folds the zones itself.
  Future<CafeTradeZones?> zoneRevenue(String storeId) async {
    final id = storeId.trim();
    if (id.isEmpty) return CafeTradeZones.hidden;

    dynamic response;
    try {
      response = await _db.rpc(
        functionName: _zoneRevenueFunction,
        params: <String, dynamic>{'p_store_id': id},
      );
    } catch (error) {
      if (cafeIsMissingFunction(error)) return null;
      rethrow;
    }

    if (response is! Map) {
      throw StateError('$_zoneRevenueFunction returned ${response.runtimeType}');
    }
    final envelope = Map<String, dynamic>.from(response);
    if (envelope['success'] != true) {
      final error = envelope['error'];
      final code = error is Map ? error['code']?.toString() ?? '' : '';
      throw CafeTradeRefused(code.isEmpty ? 'zone_read_failed' : code);
    }

    final data = envelope['data'];
    if (data is! Map) return CafeTradeZones.hidden;
    if (data['shown'] != true) return CafeTradeZones.hidden;

    final rows = <CafeTradeZoneRow>[];
    final zones = data['zones'];
    if (zones is List) {
      for (final entry in zones) {
        if (entry is! Map) continue;
        rows.add(
          CafeTradeZoneRow(
            zone: entry['zone']?.toString() ?? '',
            closedToday: _double(entry['closed_takings']),
            openNow: _double(entry['open_takings']),
          ),
        );
      }
    }
    // The server places every tab, including one whose table is gone, in the
    // unzoned band; there is nothing left over to report.
    return CafeTradeZones(shown: true, rows: rows, unplacedClosed: 0);
  }

  /// `orders` rows → the day figures. The three tests applied to a row are the
  /// service's own, restated: is it a café order, is its tab closed, and is it
  /// void.
  Future<CafeTradeRead> _composeFromOrders({
    required String storeId,
    required DateTime now,
    required List<Map<String, dynamic>> rows,
    required bool truncated,
  }) async {
    final tabs = <CafeTradeTab>[];
    for (final row in rows) {
      if (!_isCafeRow(row)) continue;
      final status = row['status']?.toString() ?? '';
      if (!cafeTradeIsClosedStatus(status)) continue;
      final openedAt = _dateOrNull(row['created_at']);
      if (openedAt == null) continue;
      tabs.add(
        CafeTradeTab(
          orderId: row['id']?.toString() ?? '',
          tableId: _tableId(row) ?? '',
          openedAt: openedAt,
          total: _double(row['total_price']),
        ),
      );
    }

    final todayTabs = cafeTradeTabsOn(tabs, now);
    final today = CafeTradeDay.fromTabs(day: now, tabs: todayTabs);
    final comparison = cafeTradeDayOf(tabs, cafeTradeComparisonDay(now));

    final read = await _rounds.roundsForOrders(
      <String>[
        for (final tab in todayTabs)
          if (tab.orderId.isNotEmpty) tab.orderId,
      ],
    );

    return CafeTradeRead(
      storeId: storeId,
      readAt: now,
      today: today,
      comparison: comparison,
      median: read.available ? _medianFrom(read) : CafeTradeMedian.none,
      // Without the server function there is no `updated_at`-safe close time
      // to bucket on (`updated_at` moves on any later write), so this path
      // counts a tab on the day it was OPENED and the screen says so.
      bucket: CafeTradeBucket.opened,
      asOfHour: now.hour,
      // The rounds this path can see belong to today's closed tabs, so today
      // is the whole sample period.
      medianFrom: cafeTradeLocalMidnight(now),
      medianTo: cafeTradeLocalMidnight(now),
      roundsAvailable: read.available,
      truncated: truncated,
      todayTabs: todayTabs,
    );
  }

  /// The order-to-table wait of every round that was SENT and then SERVED on
  /// one of today's closed tabs. A cancelled round never reached a table, so it
  /// is not a measurement of anything.
  CafeTradeMedian _medianFrom(CafeRoundsRead read) {
    final waits = <Duration>[];
    for (final rounds in read.byOrder.values) {
      for (final round in rounds) {
        final served = round.servedAt;
        if (served == null || round.isCancelled) continue;
        waits.add(served.difference(round.sentAt));
      }
    }
    return cafeTradeOrderToTable(waits);
  }

  /// A café order, by the same three tells `CoffeeShopService._isInStoreRow`
  /// uses, in the same order.
  bool _isCafeRow(Map<String, dynamic> row) {
    final orderType = row['order_type']?.toString().trim().toLowerCase() ?? '';
    if (orderType == 'in_store') return true;
    if (_metadata(row)['source']?.toString() == 'pos_in_store') return true;
    return _tableId(row) != null;
  }

  String? _tableId(Map<String, dynamic> row) {
    final metadata = _metadata(row);
    return metadata['table_id']?.toString() ??
        metadata['tableId']?.toString() ??
        row['table_id']?.toString() ??
        row['tableId']?.toString();
  }

  Map<String, dynamic> _metadata(Map<String, dynamic> row) {
    final value = row['metadata'];
    if (value is Map<String, dynamic>) return value;
    if (value is Map) {
      return value.map((key, item) => MapEntry(key.toString(), item));
    }
    return <String, dynamic>{};
  }

  double _double(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0;
  }

  int? _int(dynamic value) {
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '');
  }

  /// The same row normalisation the menu manager uses.
  List<Map<String, dynamic>> _rows(dynamic value) {
    if (value is! List) return const <Map<String, dynamic>>[];
    return <Map<String, dynamic>>[
      for (final entry in value)
        if (entry is Map) Map<String, dynamic>.from(entry),
    ];
  }

  /// A `YYYY-MM-DD` café-local date from the envelope, as local midnight. Never
  /// `toLocal()`: the server already answered in its own zone, and shifting it
  /// by the device's offset would move a Cairo day onto the day before.
  DateTime? _dayOrNull(dynamic value) {
    final text = value?.toString().trim() ?? '';
    if (text.isEmpty) return null;
    final parsed = DateTime.tryParse(text);
    if (parsed == null) return null;
    return DateTime(parsed.year, parsed.month, parsed.day);
  }

  DateTime? _dateOrNull(dynamic value) {
    if (value == null) return null;
    if (value is DateTime) return value.toLocal();
    return DateTime.tryParse(value.toString())?.toLocal();
  }
}

// ── Providers ───────────────────────────────────────────────────────────────

/// Trade's reads. One instance; it holds no state.
final cafeTradeReadsProvider = Provider<CafeTradeReads>(
  (ref) => CafeTradeReads(ref.watch(cafeReadsProvider)),
);

/// One store's day figures.
///
/// A future, not a stream, and deliberately not on `cafeNowProvider`: every
/// figure here is a PAST figure, so nothing about it changes on a clock tick,
/// and a realtime stream of an eight-day order window would re-run the whole
/// computation on every order event the way café analytics already does (pos
/// known issue 18). The screen carries a Refresh action instead, which is the
/// one thing that re-reads.
final cafeTradeProvider =
    FutureProvider.autoDispose.family<CafeTradeRead, String>(
  (ref, storeId) => ref.watch(cafeTradeReadsProvider).load(storeId),
);

/// One store's zone money, and whether it may be shown at all.
///
/// The gate is the CAFÉ's, in both paths: `cafe_zone_revenue` reads
/// `stores.show_zone_revenue` itself and returns no money when it is off, and
/// where that function is missing this falls back to the same column through
/// `cafeShopSettingsProvider` and only then touches the floor feed. A tablet
/// whose café has the switch off therefore never reads a zone figure and never
/// subscribes to the floor from this screen.
final cafeTradeZonesProvider =
    FutureProvider.autoDispose.family<CafeTradeZones, String>(
  (ref, storeId) async {
    final reads = ref.watch(cafeTradeReadsProvider);
    final server = await reads.zoneRevenue(storeId);
    if (server != null) return server;

    final settings = await ref.watch(cafeShopSettingsProvider(storeId).future);
    if (!settings.showZoneRevenue) return CafeTradeZones.hidden;

    final floor = await ref.watch(cafeFloorProvider.future);
    final read = await ref.watch(cafeTradeProvider(storeId).future);
    return cafeTradeZones(
      bands: cafeZoneBands(floor.tables, settings.zones),
      closedToday: read.todayTabs,
    );
  },
);

// ── The screen ──────────────────────────────────────────────────────────────

/// Opens Trade over the current surface.
///
/// A push, not a fourth mode on `/ManageTables`, for the reason the menu
/// manager gives: the floor, the till and the wall replace each other, while
/// Trade is somewhere you go and come back from. `CafeSurface` is re-applied
/// because a pushed route is built outside the till's `Theme` subtree.
Future<void> showCafeTrade(
  BuildContext context, {
  required String storeId,
}) {
  return Navigator.of(context).push<void>(
    MaterialPageRoute<void>(
      builder: (_) => CafeSurface(child: CafeTrade(storeId: storeId)),
    ),
  );
}

/// Trade (spec §5H).
class CafeTrade extends ConsumerWidget {
  const CafeTrade({super.key, this.storeId = ''});

  /// The café whose figures these are. Empty resolves the signed-in owner's own
  /// store, the way every other POS surface does.
  final String storeId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = CafePalette.of(context);
    final l10n = AppLocalizations.of(context)!;

    final id = storeId.trim().isNotEmpty
        ? storeId.trim()
        : (ref.watch(posActiveStoreIdProvider).valueOrNull ?? '').trim();

    final settings = id.isEmpty
        ? null
        : ref.watch(cafeShopSettingsProvider(id)).value;

    // THE OWNER CHECK, AND WHY IT IS HERE AND NOT ONLY ON THE SERVER.
    // `cafe_trade_day_figures` refuses a non-owner with `store_only`, but that
    // function is not applied, so today EVERY caller takes the client fallback
    // — which reads whatever `orders` RLS hands them and would draw a signed-in
    // shopper's own tabs as the café's trade. That is the exact number the
    // server check exists to prevent, so the client refuses it too. A resolved
    // `false` refuses; loading or an error leaves the decision to the read,
    // which is the same rule the QR menu applies to the table's code.
    final isOwner = id.isEmpty
        ? null
        : ref.watch(posIsStoreOwnerProvider(id)).valueOrNull;

    return Scaffold(
      backgroundColor: palette.page,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            _Header(
              title: l10n.cafeTabTrade,
              shopName: settings?.name ?? '',
              onRefresh: id.isEmpty
                  ? null
                  : () {
                      ref.invalidate(cafeTradeProvider(id));
                      ref.invalidate(cafeTradeZonesProvider(id));
                    },
            ),
            Expanded(
              child: _body(context, ref, storeId: id, isOwner: isOwner),
            ),
          ],
        ),
      ),
    );
  }

  Widget _body(
    BuildContext context,
    WidgetRef ref, {
    required String storeId,
    required bool? isOwner,
  }) {
    final palette = CafePalette.of(context);
    final l10n = AppLocalizations.of(context)!;

    if (storeId.isEmpty) {
      return _TradeMessage(
        title: l10n.posWallNoStore,
        body: l10n.posWallNoStoreBody,
      );
    }
    if (isOwner == false) {
      return _TradeMessage(title: l10n.cafeTradeStoreOnly);
    }

    return ref.watch(cafeTradeProvider(storeId)).when(
          loading: () =>
              Center(child: CircularProgressIndicator(color: palette.accent)),
          // A refusal is not a failure to retry: the café said "not your
          // figures", and Retry would ask the same question with the same
          // answer.
          error: (error, stack) => error is CafeTradeRefused
              ? _TradeMessage(title: l10n.cafeTradeStoreOnly)
              : _TradeMessage(
                  title: l10n.cafeTradeLoadFailed,
                  onRetry: () => ref.invalidate(cafeTradeProvider(storeId)),
                ),
          data: (read) => _TradeBody(read: read),
        );
  }
}

// ── The head ────────────────────────────────────────────────────────────────

class _Header extends ConsumerWidget {
  const _Header({
    required this.title,
    required this.shopName,
    required this.onRefresh,
  });

  final String title;
  final String shopName;
  final VoidCallback? onRefresh;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = CafePalette.of(context);
    final l10n = AppLocalizations.of(context)!;

    return Container(
      color: palette.card,
      padding: const EdgeInsetsDirectional.fromSTEB(
        AgoraTokens.s10,
        AgoraTokens.s10,
        AgoraTokens.s10,
        AgoraTokens.s10,
      ),
      child: Row(
        children: <Widget>[
          CafeHitArea(
            semanticLabel: l10n.back,
            onTap: () => Navigator.of(context).maybePop(),
            // `arrow_back` declares matchTextDirection, so it mirrors itself.
            child: Icon(
              Icons.arrow_back,
              size: AgoraTokens.icon20,
              color: palette.ink,
            ),
          ),
          const SizedBox(width: AgoraTokens.s10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ref
                      .localizedStyle(AgoraTokens.title20)
                      .copyWith(color: palette.ink),
                ),
                Text(
                  shopName.trim().isEmpty
                      ? cafeFullDate(context, DateTime.now())
                      : '${shopName.trim()} · ${cafeFullDate(context, DateTime.now())}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ref
                      .localizedStyle(AgoraTokens.label125)
                      .copyWith(color: palette.inkMuted),
                ),
              ],
            ),
          ),
          if (onRefresh != null)
            CafeHitArea(
              semanticLabel: l10n.refresh,
              onTap: onRefresh,
              child: Icon(
                Icons.refresh,
                size: AgoraTokens.icon20,
                color: palette.ink,
              ),
            ),
        ],
      ),
    );
  }
}

// ── The body ────────────────────────────────────────────────────────────────

class _TradeBody extends ConsumerWidget {
  const _TradeBody({required this.read});

  final CafeTradeRead read;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;

    return ListView(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AgoraTokens.s18,
        AgoraTokens.s14,
        AgoraTokens.s18,
        AgoraTokens.s26,
      ),
      children: <Widget>[
        _DayFigures(read: read),
        const SizedBox(height: AgoraTokens.s14),
        _DayShape(read: read),
        const SizedBox(height: AgoraTokens.s14),
        _OrderToTable(read: read),
        // §6 and §13.2: owner-only, off by default on a shared counter tablet.
        // Off means the section is not here at all — an empty section headed
        // "By zone" would still tell a room full of staff that the figure
        // exists and where it lives. `_ZoneRevenue` draws nothing at all until
        // its own read says the café has the switch on.
        _ZoneRevenue(storeId: read.storeId),
        if (read.truncated) ...<Widget>[
          const SizedBox(height: AgoraTokens.s14),
          _Note(text: l10n.cafeTradePartial),
        ],
      ],
    );
  }
}

/// The card every section of this screen sits in.
class _Card extends StatelessWidget {
  const _Card({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final palette = CafePalette.of(context);
    return Container(
      padding: const EdgeInsetsDirectional.all(AgoraTokens.s16),
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(CafeMetrics.radiusCard),
        border: Border.all(
          color: palette.hairline(0.12),
          width: AgoraTokens.hairlineWidth,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children,
      ),
    );
  }
}

/// A section heading.
class _Heading extends ConsumerWidget {
  const _Heading(this.text);

  final String text;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = CafePalette.of(context);
    return Text(
      text,
      style:
          ref.localizedStyle(AgoraTokens.title15).copyWith(color: palette.ink),
    );
  }
}

/// A line of prose under a figure: the caption that keeps a number honest.
class _Note extends ConsumerWidget {
  const _Note({required this.text});

  final String text;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = CafePalette.of(context);
    return Text(
      text,
      style: ref
          .localizedStyle(AgoraTokens.label115)
          .copyWith(color: palette.inkMuted),
    );
  }
}

// ── Today's figures ─────────────────────────────────────────────────────────

/// Takings, tabs closed, average tab — today, from closed tabs only.
class _DayFigures extends ConsumerWidget {
  const _DayFigures({required this.read});

  final CafeTradeRead read;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final today = read.today;
    final average = today.averageTab;

    return _Card(
      children: <Widget>[
        Wrap(
          spacing: AgoraTokens.s22,
          runSpacing: AgoraTokens.s10,
          children: <Widget>[
            CafeMetric(label: l10n.cafeTradeTakings, money: today.takings),
            CafeMetric(
              label: l10n.cafeTradeTabsClosed,
              value: latinInt(today.tabCount),
            ),
            // An average of no tabs is not zero. With nothing closed the figure
            // is left out rather than printed as 0 EGP.
            if (average != null)
              CafeMetric(label: l10n.cafeTradeAverageTab, money: average),
          ],
        ),
        const SizedBox(height: AgoraTokens.s10),
        _Note(
          text: today.isEmpty
              ? '${l10n.cafeTradeNothingToday} ${l10n.cafeTradeClosedOnly}'
              : l10n.cafeTradeClosedOnly,
        ),
      ],
    );
  }
}

// ── The day's shape ─────────────────────────────────────────────────────────

/// Today's bars solid; the rest of the day as the same weekday last week
/// (spec §5H).
class _DayShape extends ConsumerWidget {
  const _DayShape({required this.read});

  final CafeTradeRead read;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;

    final bars = cafeTradeBars(
      today: read.today,
      comparison: read.comparison,
      asOfHour: read.asOfHour,
    );
    final comparisonDate = cafeFullDate(context, read.comparison.day);

    return _Card(
      children: <Widget>[
        // Which moment the columns count is not a detail: the two paths bucket
        // on different ones, so the heading says which this is.
        _Heading(
          read.bucket == CafeTradeBucket.closed
              ? l10n.cafeTradeByHour
              : l10n.cafeTradeByHourOpened,
        ),
        const SizedBox(height: AgoraTokens.s10),
        _ShapeLegend(read: read, comparisonDate: comparisonDate),
        const SizedBox(height: AgoraTokens.s14),
        if (bars.isEmpty)
          _Note(text: l10n.cafeTradeNothingToday)
        else
          _Bars(bars: bars),
        const SizedBox(height: AgoraTokens.s10),
        // The caption is the whole defence of the outline: it names the day and
        // says what the drawing is. Never a projection, never a target.
        _Note(
          text: read.comparison.isEmpty
              ? l10n.cafeTradeNoComparison(comparisonDate)
              : l10n.cafeTradeShapeCaption(comparisonDate),
        ),
      ],
    );
  }
}

/// Which bar is which, with each day's own total beside it.
///
/// Two totals and no difference between them: the reader compares, the screen
/// does not (§2 bans a movement arrow, and a percentage with a direction is
/// one).
class _ShapeLegend extends ConsumerWidget {
  const _ShapeLegend({required this.read, required this.comparisonDate});

  final CafeTradeRead read;
  final String comparisonDate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;

    return Wrap(
      spacing: AgoraTokens.s22,
      runSpacing: AgoraTokens.s10,
      children: <Widget>[
        _LegendEntry(
          solid: true,
          label: l10n.cafeTradeToday,
          money: read.today.takings,
        ),
        // Nothing closed on the comparison day means there is no shape and no
        // figure for it: the legend entry goes rather than showing 0 EGP.
        if (!read.comparison.isEmpty)
          _LegendEntry(
            solid: false,
            label: comparisonDate,
            money: read.comparison.takings,
          ),
      ],
    );
  }
}

class _LegendEntry extends ConsumerWidget {
  const _LegendEntry({
    required this.solid,
    required this.label,
    required this.money,
  });

  /// Solid is today. The outline is the comparison day. The words say which is
  /// which, so nothing is carried by the drawing alone (§9).
  final bool solid;
  final String label;
  final double money;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = CafePalette.of(context);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          width: 14,
          height: 14,
          decoration: BoxDecoration(
            color: solid ? palette.accent : Colors.transparent,
            borderRadius: BorderRadius.circular(3),
            border: solid
                ? null
                : Border.all(
                    color: palette.inkMuted,
                    width: AgoraTokens.hairlineWidth,
                  ),
          ),
        ),
        const SizedBox(width: 6),
        // Flexible, because this label is a FULL DATE in the reader's language
        // ("Monday, 14 September 2026" in Arabic is longer still) inside a
        // `Wrap` cell — a bare `Text` in a `Row` overflows rather than
        // ellipsising, and that is the one defect the analyzer cannot see.
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            // `cafeProse`, not `localizedStyle`: this label is what tells the
            // reader which bar is which (§9 — never the drawing alone), and
            // `AgoraTokens.arabic` would set it at 9.5 px. `Flexible` +
            // ellipsis already absorb the wider line.
            style: cafeProse(ref, AgoraTokens.label115)
                .copyWith(color: palette.inkSecondary),
          ),
        ),
        const SizedBox(width: 6),
        MoneyText(
          amount: money,
          numeralStyle: AgoraTokens.numeral17,
          currencyStyle: AgoraTokens.label115,
          color: palette.priceInk,
        ),
      ],
    );
  }
}

/// The bars themselves.
///
/// Sized from a [LayoutBuilder] against the width actually available, never
/// from a bar width times a number of hours: the till opens at the 900 px gate
/// and RenderFlex overflow is the defect `flutter analyze` cannot see
/// (CLAUDE.md).
class _Bars extends ConsumerWidget {
  const _Bars({required this.bars});

  final List<CafeTradeBar> bars;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = CafePalette.of(context);
    final l10n = AppLocalizations.of(context)!;
    final tallest = cafeTradeTallestBar(bars);

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : AgoraTokens.webBreakpoint;
        final slot = bars.isEmpty ? width : width / bars.length;
        // The bar keeps a gap of its own on both sides, never grows past a
        // column a reader would call a bar, and — the case that would actually
        // overflow — never exceeds the cell it is centred in, however many
        // hours the café traded.
        var barWidth = slot * 0.6;
        if (barWidth > 40) barWidth = 40;
        if (barWidth < 3) barWidth = slot < 3 ? slot : 3;
        if (barWidth < 0) barWidth = 0;
        // Whether a label fits is a function of the SLOT, not the card width:
        // a café that only traded a handful of hours gets wide slots even in
        // a 360 px card and every label still fits. 34 is roughly what an
        // 11 px hour label ("15:00" / "3 PM") needs; below it labels start
        // clipping against their neighbours, so only every third hour prints.
        final narrow = slot < 34;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            SizedBox(
              height: _plotHeight,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: <Widget>[
                  for (final bar in bars)
                    Expanded(
                      child: _Bar(
                        bar: bar,
                        tallest: tallest,
                        width: barWidth,
                        hourLabel: _hourLabel(context, bar.hour),
                        moneyLabel: _moneyLabel(l10n, bar),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 4),
            Container(
              height: AgoraTokens.hairlineWidth,
              color: palette.hairline(0.14),
            ),
            const SizedBox(height: 4),
            // The hour row is its own `Row` of the same flex, so a label can
            // never push a bar sideways. Below ~480 px, 24 labels at ~12 px
            // each clip against one another, so only every third hour is
            // printed; every slot still keeps its `Expanded` cell so the
            // labels that do print stay lined up under their bar.
            Row(
              children: <Widget>[
                for (final bar in bars)
                  Expanded(
                    child: Text(
                      (!narrow || bar.hour % 3 == 0)
                          ? _hourLabel(context, bar.hour)
                          : '',
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.clip,
                      // The axis label is a PHRASE wherever the reader is on a
                      // 12-hour clock: `formatHour` in `ar` answers "2 م", and
                      // pinning Roboto over it takes Alexandria off the
                      // meridiem letter. The digits are already Western —
                      // `_hourLabel` folds them through `latinDigits`.
                      style: cafeFigured(
                        ref,
                        TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          height: 1.2,
                          color: palette.inkDim,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        );
      },
    );
  }

  /// The hour, in Western digits in both languages, in the reader's own clock
  /// convention.
  String _hourLabel(BuildContext context, int hour) => latinDigits(
        MaterialLocalizations.of(context).formatHour(
          TimeOfDay(hour: hour, minute: 0),
          alwaysUse24HourFormat:
              MediaQuery.alwaysUse24HourFormatOf(context),
        ),
      );

  /// What the bar is worth, for the tooltip and the screen reader. Built from
  /// the money helpers rather than a string of its own.
  String _moneyLabel(AppLocalizations l10n, CafeTradeBar bar) {
    final value = bar.today ?? bar.comparison ?? 0;
    return '${latinPrice(value)} ${l10n.egp}';
  }
}

class _Bar extends StatelessWidget {
  const _Bar({
    required this.bar,
    required this.tallest,
    required this.width,
    required this.hourLabel,
    required this.moneyLabel,
  });

  final CafeTradeBar bar;
  final double tallest;
  final double width;
  final String hourLabel;
  final String moneyLabel;

  @override
  Widget build(BuildContext context) {
    final palette = CafePalette.of(context);
    final solid = bar.today != null;
    final value = bar.today ?? bar.comparison ?? 0;
    final height = tallest <= 0
        ? _minBarHeight
        : (value / tallest * _plotHeight).clamp(_minBarHeight, _plotHeight);

    return Tooltip(
      message: '$hourLabel · $moneyLabel',
      child: Semantics(
        label: '$hourLabel · $moneyLabel',
        child: Align(
          alignment: AlignmentDirectional.bottomCenter,
          child: Container(
            width: width,
            height: height,
            decoration: BoxDecoration(
              color: solid ? palette.accent : Colors.transparent,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(3),
              ),
              border: solid
                  ? null
                  : Border.all(
                      color: palette.inkMuted,
                      width: AgoraTokens.hairlineWidth,
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

// ── Order to table ──────────────────────────────────────────────────────────

/// The order-to-table median (spec §5H), with the sample it came from.
///
/// This is the figure §11.2 allows a timing sentence elsewhere in the app to be
/// built on — and only while it stays what it is here: the middle of waits that
/// already happened, with its round count printed beside it. A thin sample
/// prints the COUNT and no number, because "usually about six minutes" from
/// three rounds is a guess wearing a figure's clothes.
class _OrderToTable extends ConsumerWidget {
  const _OrderToTable({required this.read});

  final CafeTradeRead read;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = CafePalette.of(context);
    final l10n = AppLocalizations.of(context)!;
    final median = read.median;
    final printable = median.printable;
    final period = read.roundsAvailable ? _period(context) : null;

    return _Card(
      children: <Widget>[
        _Heading(l10n.cafeTradeOrderToTable),
        const SizedBox(height: AgoraTokens.s10),
        if (printable != null) ...<Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: <Widget>[
              Text(
                _minutesAndSeconds(printable),
                style: cafeNumerals(
                  TextStyle(
                    fontSize: 34,
                    fontWeight: FontWeight.w900,
                    height: 1.2,
                    color: palette.priceInk,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              // Flexible + ellipsis: the large figure is fixed-width, so at
              // 360 px the label beside it is the one that must give way
              // rather than push the row wider than the card.
              Flexible(
                child: Text(
                  l10n.cafeTradeMinutesAndSeconds,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ref
                      .localizedStyle(AgoraTokens.label115)
                      .copyWith(color: palette.inkDim),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          _Note(text: l10n.cafeTradeMedianFrom(latinInt(median.rounds))),
        ] else
          _Note(text: _noFigureLine(l10n)),
        // Which rounds were in the sample. The server takes its own window;
        // this client can only see today's, and neither may be left to the
        // reader's assumption. Not drawn when rounds are not recorded at all:
        // naming a period for a sample that cannot exist would contradict the
        // line above it.
        if (period != null) ...<Widget>[
          const SizedBox(height: 2),
          _Note(text: l10n.cafeTradeMedianPeriod(period)),
        ],
      ],
    );
  }

  /// Why there is no number, in the reader's language. Three different reasons,
  /// three different sentences — never one vague "not available".
  String _noFigureLine(AppLocalizations l10n) {
    if (!read.roundsAvailable) return l10n.cafeTradeMedianNoRounds;
    if (read.median.rounds == 0) return l10n.cafeTradeMedianNone;
    return l10n.cafeTradeMedianThin(latinInt(read.median.rounds));
  }

  /// "21 September", or "25 August – 21 September". Null when the sample's
  /// period is unknown, in which case no period line is drawn at all.
  String? _period(BuildContext context) {
    final from = read.medianFrom;
    final to = read.medianTo;
    if (from == null || to == null) return null;
    final start = cafeFullDate(context, from);
    if (cafeIsSameLocalDay(from, to)) return start;
    return '$start – ${cafeFullDate(context, to)}';
  }

  /// "6:40" — minutes and seconds, Western digits, seconds always two figures.
  String _minutesAndSeconds(Duration wait) {
    final minutes = wait.inMinutes;
    final seconds = wait.inSeconds - minutes * 60;
    return '${latinInt(minutes)}:${seconds.toString().padLeft(2, '0')}';
  }
}

// ── Zone revenue ────────────────────────────────────────────────────────────

/// Zone revenue, behind `stores.show_zone_revenue` (§6, §13.2).
///
/// TWO FIGURES PER ZONE, NEVER ONE SUM. §6 asks for "closed + open tabs in a
/// zone", and the floor plan's own zone heading shows OPEN tabs only
/// (`CafeZoneBand.openMoney`). One combined number under the same words would
/// disagree with the floor and there would be no way to tell which surface was
/// wrong, so this screen prints both columns and the floor's number is visibly
/// one of them.
class _ZoneRevenue extends ConsumerWidget {
  const _ZoneRevenue({required this.storeId});

  final String storeId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    if (storeId.trim().isEmpty) return const SizedBox.shrink();

    // Nothing at all while the read is in flight or has failed: a placeholder
    // headed "By zone" would still announce the figure on a tablet whose café
    // has the switch off, which is the whole point of the switch.
    final zones = ref.watch(cafeTradeZonesProvider(storeId)).valueOrNull;
    if (zones == null || !zones.shown) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsetsDirectional.only(top: AgoraTokens.s14),
      child: _Card(
        children: <Widget>[
          _Heading(l10n.cafeTradeZoneTitle),
          const SizedBox(height: AgoraTokens.s10),
          if (zones.rows.isEmpty)
            _Note(text: l10n.cafeTradeZoneNothingYet)
          else
            for (final row in zones.rows) _ZoneRow(row: row),
          if (zones.hasUnplaced) ...<Widget>[
            const SizedBox(height: AgoraTokens.s10),
            _Note(text: l10n.cafeTradeZoneUnplaced),
          ],
        ],
      ),
    );
  }
}

class _ZoneRow extends ConsumerWidget {
  const _ZoneRow({required this.row});

  final CafeTradeZoneRow row;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = CafePalette.of(context);
    final l10n = AppLocalizations.of(context)!;

    final name = Text(
      row.isUnzoned ? l10n.cafeZoneUnzoned : row.zone,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style:
          ref.localizedStyle(AgoraTokens.title115).copyWith(color: palette.ink),
    );
    // `Wrap`, not a `Row`: this widget sits under an unbounded `Row` in the
    // wide branch below (a non-flex child there gets infinite main-axis
    // space, so a `Flexible`/`Expanded` child would assert) and under a
    // bounded `Column` in the narrow branch. `Wrap` lays out identically to
    // the old two-figure `Row` when there is room, and drops the second
    // figure to its own line only when there is not.
    final figures = Wrap(
      spacing: AgoraTokens.s18,
      runSpacing: 4,
      children: <Widget>[
        _ZoneFigure(label: l10n.cafeTradeZoneClosed, money: row.closedToday),
        _ZoneFigure(label: l10n.cafeTradeZoneOpen, money: row.openNow),
      ],
    );

    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: AgoraTokens.s10),
      // The two money figures are unbounded width, and below ~480 px they
      // leave the zone name too little room (~50 px) beside them: stack the
      // figures under the name there instead of forcing them onto one line.
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth < 480) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                name,
                const SizedBox(height: 4),
                figures,
              ],
            );
          }
          return Row(
            children: <Widget>[
              Expanded(child: name),
              const SizedBox(width: AgoraTokens.s10),
              figures,
            ],
          );
        },
      ),
    );
  }
}

class _ZoneFigure extends ConsumerWidget {
  const _ZoneFigure({required this.label, required this.money});

  final String label;
  final double money;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = CafePalette.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: ref
              .localizedStyle(AgoraTokens.label115)
              .copyWith(color: palette.inkDim),
        ),
        const SizedBox(height: 2),
        MoneyText(
          amount: money,
          numeralStyle: AgoraTokens.numeral17,
          currencyStyle: AgoraTokens.label115,
          color: palette.priceInk,
        ),
      ],
    );
  }
}

// ── Nothing to show ─────────────────────────────────────────────────────────

/// A title, an optional body and an optional Retry — the suite's one empty and
/// failure frame.
class _TradeMessage extends ConsumerWidget {
  const _TradeMessage({required this.title, this.body, this.onRetry});

  final String title;
  final String? body;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = CafePalette.of(context);
    final l10n = AppLocalizations.of(context)!;
    final body = this.body;

    return Center(
      child: Padding(
        padding: const EdgeInsetsDirectional.all(AgoraTokens.s22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(
              title,
              textAlign: TextAlign.center,
              style: ref
                  .localizedStyle(AgoraTokens.title17)
                  .copyWith(color: palette.ink),
            ),
            if (body != null) ...<Widget>[
              const SizedBox(height: 6),
              Text(
                body,
                textAlign: TextAlign.center,
                style: ref
                    .localizedStyle(AgoraTokens.body135)
                    .copyWith(color: palette.inkMuted),
              ),
            ],
            if (onRetry != null) ...<Widget>[
              const SizedBox(height: AgoraTokens.s14),
              CafeButton(label: l10n.retry, onPressed: onRetry),
            ],
          ],
        ),
      ),
    );
  }
}
