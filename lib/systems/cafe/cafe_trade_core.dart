// CAFÉ TRADE — THE ARITHMETIC, WITH NO FLUTTER IN IT.
//
// WHY THIS FILE EXISTS, given the brief named one file. Everything #trade
// (spec §5H) claims is arithmetic over closed tabs: which local day a tab
// belongs to, which hour bucket it lands in, which day is "the same weekday
// last week", and what the middle value of a set of waits is. `flutter test`
// cannot load a test in this checkout (CLAUDE.md), so the ONLY way to actually
// run those rules before they reach a café is to keep them in a library with
// no Flutter import and `dart run` a driver over it in a temp directory. That
// is the same reason `cafe_floor_core.dart`, `cafe_till_core.dart` and
// `pos/wall_tickets.dart` exist, and this file follows them. It imports
// `cafe_floor_core.dart` — also Flutter-free — so the void-status rule and the
// local-day rule have ONE definition across the suite.
//
// THE FOUR RULES §5H PINS, ENCODED HERE:
//   1. CLOSED TABS ONLY. An open tab is not trade yet, and a cancelled one is
//      never money ([cafeTradeIsClosedStatus] + `cafeIsVoid`).
//   2. TODAY IS SOLID, THE REST OF THE DAY IS LAST WEEK'S SHAPE. [cafeTradeBars]
//      draws today's figure for every hour that has begun and the comparison
//      day's figure only for the hours that have not. Nothing is ever drawn for
//      an hour of today that has not happened — that would be a forecast.
//   3. THE COMPARISON DAY IS THE SAME WEEKDAY ONE WEEK BACK
//      ([cafeTradeComparisonDay]). The spec says "last Tuesday" because the
//      design was drawn on a Tuesday; the rule is the weekday, and the caption
//      names the date it actually used.
//   4. THE MEDIAN IS A PAST FIGURE WITH ITS SAMPLE ATTACHED
//      ([cafeTradeOrderToTable]). Below [cafeTradeMedianMinimumRounds] it
//      refuses to quote a number and reports the count instead.
//
// THIS IS THE FALLBACK'S ARITHMETIC AND THE SHAPE BOTH PATHS SPEAK. Backend's
// `cafe_trade_day_figures` (20260921_cafe_trade_read.sql, unapplied) answers in
// almost exactly these terms — a day total plus a sparse hours list plus a
// median with its round count — so the screen decodes it straight into
// [CafeTradeDay] / [CafeTradeMedian] and every rule below then applies to both
// paths identically. The ONE place they differ is which moment a tab is counted
// at ([CafeTradeBucket]), and the screen says which it is drawing.
//
// WHAT IS NOT HERE, ON PURPOSE: any delta, percentage, direction or projection.
// §2 bans a movement arrow from every café surface and §5H bans anything that
// points forward, so this file has no "change since" function at all — a figure
// nobody can compute is a figure nobody can accidentally draw.

import 'cafe_floor_core.dart';

/// One CLOSED tab, as Trade reads it. Money and a moment, nothing else: the
/// screen never lists what was on a closed tab (that is the slip's job).
class CafeTradeTab {
  const CafeTradeTab({
    required this.orderId,
    required this.tableId,
    required this.openedAt,
    required this.total,
  });

  final String orderId;

  /// `orders.metadata.table_id`, or `''` when the row carries none. Only the
  /// zone rows use it.
  final String tableId;

  /// `orders.created_at`, LOCAL — the moment the tab was opened.
  ///
  /// Not a closing time: `orders` has no `closed_at`, and `updated_at` is "the
  /// last write to this row", which only usually coincides with closing. So
  /// every bucket here is by the hour the tab OPENED, and the screen's heading
  /// says exactly that rather than implying a takings-by-hour-of-payment
  /// figure the schema cannot give.
  final DateTime openedAt;

  /// `orders.total_price` — goods only, the figure the money path wrote.
  final double total;

  int get hour => openedAt.toLocal().hour;
}

/// Statuses that mean the tab is CLOSED: settled at the counter and done.
///
/// **`completed` and nothing else**, which is deliberately NOT what the rest of
/// pos does: `CoffeeShopService._normalizeStatus` folds `delivered` into
/// `completed`, so elsewhere in this team a `delivered` café tab counts as
/// closed. Trade follows the SERVER's rule instead, because the two must agree
/// across the migration — `cafe_trade_day_figures` counts `delivered` as
/// "neither open nor closed … rather than quietly folding it into takings", on
/// the grounds that a café tab never reaches a courier state, and its
/// read-only check 9 lists any row that did (backend report, 2026-09-21). A tab
/// that somehow carries it is money this screen does not claim.
///
/// Every other status — pending, confirmed, preparing, ready — is an OPEN tab
/// and is not trade yet. Cancelled and refunded are void and are excluded by
/// `cafeIsVoid`, not by this set.
const Set<String> cafeTradeClosedStatuses = <String>{'completed'};

/// Closed, and not void. The one test Trade applies to a row's status.
bool cafeTradeIsClosedStatus(String status) {
  final value = status.trim().toLowerCase();
  if (cafeIsVoid(value)) return false;
  return cafeTradeClosedStatuses.contains(value);
}

/// WHICH MOMENT A TAB IS COUNTED AT — and the two answers are not the same
/// day for a tab opened at 23:50 and settled at 00:10.
///
/// The server read (`cafe_trade_day_figures`) buckets on the moment the tab
/// CLOSED, which is when the cash was taken and is the right rule. The client
/// fallback cannot: it would have to bucket on `orders.updated_at`, which is
/// "the last write to this row" and moves whenever anything touches a
/// completed tab, so it buckets on the moment the tab was OPENED instead —
/// unambiguous, and stamped once. The screen therefore has to SAY which of the
/// two it is drawing, which is what this enum is for.
enum CafeTradeBucket { closed, opened }

/// One local day's closed-tab figures.
///
/// An aggregate, not a list: the server read answers in exactly this shape
/// (`day_total` plus a sparse `hours[]`), and the client fallback folds its
/// rows into it with [CafeTradeDay.fromTabs]. One shape means the chart and
/// the figures cannot behave differently depending on which path fed them.
class CafeTradeDay {
  CafeTradeDay({
    required this.day,
    required this.takings,
    required this.tabCount,
    required Map<int, double> takingsByHour,
  }) : takingsByHour = Map<int, double>.unmodifiable(takingsByHour);

  /// Every closed tab of [day], folded into the day's figures.
  factory CafeTradeDay.fromTabs({
    required DateTime day,
    required List<CafeTradeTab> tabs,
  }) {
    final byHour = <int, double>{};
    var takings = 0.0;
    for (final tab in tabs) {
      byHour[tab.hour] = (byHour[tab.hour] ?? 0) + tab.total;
      takings += tab.total;
    }
    return CafeTradeDay(
      day: cafeTradeLocalMidnight(day),
      takings: takings,
      tabCount: tabs.length,
      takingsByHour: byHour,
    );
  }

  static CafeTradeDay emptyOn(DateTime day) => CafeTradeDay(
        day: cafeTradeLocalMidnight(day),
        takings: 0,
        tabCount: 0,
        takingsByHour: const <int, double>{},
      );

  /// Local midnight of the day these figures belong to.
  final DateTime day;

  /// Σ the day's closed tabs.
  final double takings;

  final int tabCount;

  /// Hour of day (0–23) → that hour's takings. Hours with nothing are absent,
  /// which is how the chart tells "no trade that hour" from "not in range".
  final Map<int, double> takingsByHour;

  bool get isEmpty => tabCount == 0 && takings == 0;

  /// Null on a day with no closed tab: an average of nothing is not zero, and
  /// a zero would be read as "tabs closed at no money".
  double? get averageTab => tabCount == 0 ? null : takings / tabCount;

  double takingsInHour(int hour) => takingsByHour[hour] ?? 0;
}

/// Local midnight of [moment]'s day.
DateTime cafeTradeLocalMidnight(DateTime moment) {
  final local = moment.toLocal();
  return DateTime(local.year, local.month, local.day);
}

/// The day Trade compares today with: the SAME WEEKDAY one week back.
///
/// Seven days, not "the last Tuesday before today", so the answer is the same
/// weekday at the same point in its own week — a Saturday café compares with a
/// Saturday. `DateTime` arithmetic on a local date at midnight is the safe way
/// to do this across a DST change: subtracting a `Duration` of 7 days from a
/// local midnight can land at 23:00 the previous day, so the parts are rebuilt.
DateTime cafeTradeComparisonDay(DateTime today) {
  final midnight = cafeTradeLocalMidnight(today);
  return DateTime(midnight.year, midnight.month, midnight.day - 7);
}

/// The closed tabs of one local day, newest first.
List<CafeTradeTab> cafeTradeTabsOn(List<CafeTradeTab> tabs, DateTime day) =>
    <CafeTradeTab>[
      for (final tab in tabs)
        if (cafeIsSameLocalDay(tab.openedAt, day)) tab,
    ]..sort((a, b) => b.openedAt.compareTo(a.openedAt));

/// The figures of one local day, from a list of closed tabs.
CafeTradeDay cafeTradeDayOf(List<CafeTradeTab> tabs, DateTime day) =>
    CafeTradeDay.fromTabs(day: day, tabs: cafeTradeTabsOn(tabs, day));

/// One column of the day's chart.
class CafeTradeBar {
  const CafeTradeBar({required this.hour, this.today, this.comparison});

  /// 0–23, local.
  final int hour;

  /// Today's takings in this hour. Null means the hour has not happened yet —
  /// never 0, which would claim an hour that took nothing.
  final double? today;

  /// The comparison day's takings in this hour, drawn only for the hours of
  /// today that have not happened. Null everywhere else.
  final double? comparison;

  bool get isEmpty => (today ?? 0) == 0 && (comparison ?? 0) == 0;
}

/// The chart (spec §5H): "Today's bars are solid; the rest of the day is drawn
/// as last Tuesday's shape."
///
/// An hour that has BEGUN carries today's own figure, including a zero — an
/// hour in which the café closed no tab is a fact. An hour still to come
/// carries the comparison day's figure and nothing of today's, because there is
/// nothing of today's to carry; that is what makes the outline a comparison
/// rather than a projection.
///
/// The window is the hours either day actually traded in, so a café that opens
/// at 08:00 gets a chart that starts at 08:00 rather than at midnight. Both
/// days empty gives an empty list and the screen draws no chart at all.
///
/// [asOfHour] is the last hour that has begun — the server's `as_of_hour`,
/// which it sends only when the day IS today, or the client's own clock hour
/// on the fallback path. **Null means the day is over**, so every hour of it
/// has begun and the whole day is drawn solid.
List<CafeTradeBar> cafeTradeBars({
  required CafeTradeDay today,
  required CafeTradeDay comparison,
  required int? asOfHour,
}) {
  final todayHours = today.takingsByHour;
  final comparisonHours = comparison.takingsByHour;
  final hours = <int>{...todayHours.keys, ...comparisonHours.keys};
  if (hours.isEmpty) return const <CafeTradeBar>[];

  final first = hours.reduce((a, b) => a < b ? a : b);
  final last = hours.reduce((a, b) => a > b ? a : b);

  // The hour the clock is in has begun, so today owns it.
  final currentHour = asOfHour ?? 23;

  final bars = <CafeTradeBar>[];
  for (var hour = first; hour <= last; hour++) {
    final begun = hour <= currentHour;
    final todayValue = todayHours[hour] ?? 0;
    // A figure recorded in an hour the clock says is still to come (a clock
    // that has slipped) is still a recorded figure: draw it, and do not put a
    // comparison outline on top of it.
    final drawToday = begun || todayValue > 0;
    bars.add(
      CafeTradeBar(
        hour: hour,
        today: drawToday ? todayValue : null,
        comparison: drawToday ? null : comparisonHours[hour] ?? 0,
      ),
    );
  }
  return bars;
}

/// The tallest bar in the chart, for scaling. Zero when there is nothing.
double cafeTradeTallestBar(List<CafeTradeBar> bars) {
  var tallest = 0.0;
  for (final bar in bars) {
    final today = bar.today ?? 0;
    final comparison = bar.comparison ?? 0;
    if (today > tallest) tallest = today;
    if (comparison > tallest) tallest = comparison;
  }
  return tallest;
}

/// Below this many served rounds, Trade prints the COUNT and refuses to print
/// a median.
///
/// A chosen floor, not a derived one: with fewer than ten waits, one slow round
/// moves the middle value by a whole step, so the number would be quoted with a
/// confidence the sample does not have — and §11.2 allows the median to be the
/// source of a timing sentence elsewhere in the app only because it is a real
/// past figure. Ten is the team's choice and is named here so it can be ruled
/// on in one place.
const int cafeTradeMedianMinimumRounds = 10;

/// The order-to-table median, with the sample it came from.
class CafeTradeMedian {
  const CafeTradeMedian({required this.rounds, required this.median});

  /// How many served rounds the figure was drawn from. Always shown, whether
  /// or not [median] is printable.
  final int rounds;

  /// The middle wait, or null when there was nothing to take a middle of.
  final Duration? median;

  static const CafeTradeMedian none =
      CafeTradeMedian(rounds: 0, median: null);

  /// True when there is a median but too few rounds behind it to print.
  bool get sampleIsThin =>
      median != null && rounds < cafeTradeMedianMinimumRounds;

  /// The figure the screen may print, or null when it may not.
  Duration? get printable => sampleIsThin ? null : median;
}

/// The median of [waits] — the time each round took from being sent to the bar
/// to being marked served (spec §5H: "the order-to-table median").
///
/// Even counts take the mean of the two middle values, in whole seconds, which
/// is what a median of an even sample is. Negative waits (a clock that ran
/// backwards between two writes) are dropped rather than clamped to zero: a
/// round that reads as served before it was sent is not a measurement.
CafeTradeMedian cafeTradeOrderToTable(Iterable<Duration> waits) {
  final sorted = <Duration>[
    for (final wait in waits)
      if (!wait.isNegative) wait,
  ]..sort();
  if (sorted.isEmpty) return CafeTradeMedian.none;

  final middle = sorted.length ~/ 2;
  final median = sorted.length.isOdd
      ? sorted[middle]
      : Duration(
          seconds:
              (sorted[middle - 1].inSeconds + sorted[middle].inSeconds) ~/ 2,
        );
  return CafeTradeMedian(rounds: sorted.length, median: median);
}

/// One zone's money (spec §6: "Zone revenue · closed + open tabs in a zone").
///
/// The two halves are kept APART and are drawn as two figures, never summed
/// into one number called "zone revenue": the floor plan's own zone heading
/// shows OPEN tabs only (`CafeZoneBand.openMoney`), and one number under the
/// same words that disagrees with the floor's is how two surfaces stop being
/// one vocabulary.
class CafeTradeZoneRow {
  const CafeTradeZoneRow({
    required this.zone,
    required this.closedToday,
    required this.openNow,
    this.tableCount,
  });

  /// The zone's own name, or `''` for the unzoned band.
  final String zone;

  final double closedToday;
  final double openNow;

  /// How many tables the band holds. Null from the server read, which groups
  /// money and does not count tables.
  final int? tableCount;

  bool get isUnzoned => zone.trim().isEmpty;
}

/// The zone rows, plus what could not be placed in one.
class CafeTradeZones {
  const CafeTradeZones({
    required this.shown,
    required this.rows,
    required this.unplacedClosed,
  });

  /// `stores.show_zone_revenue`. **False means the section is not drawn at
  /// all** (§6, §13.2: owner-only, off by default on a shared counter tablet).
  /// The server read enforces this itself — with the switch off it answers
  /// `{"shown": false}` with no `zones` key, so the money never leaves the
  /// database — and the client fallback reads the same column.
  final bool shown;

  static const CafeTradeZones hidden = CafeTradeZones(
    shown: false,
    rows: <CafeTradeZoneRow>[],
    unplacedClosed: 0,
  );

  final List<CafeTradeZoneRow> rows;

  /// Money on closed tabs whose table is not on the floor any more (a deleted
  /// table, or a tab whose row carries no table id). Reported as its own line
  /// rather than folded into the unzoned band, which would claim those tabs
  /// were on tables that exist.
  final double unplacedClosed;

  bool get hasUnplaced => unplacedClosed > 0;
}

/// Today's closed tabs and the floor's open ones, banded by zone.
///
/// [bands] is `cafeZoneBands(...)` — the floor's own banding, in the café's own
/// zone order — so Trade and the floor plan never disagree about which zone a
/// table is in.
CafeTradeZones cafeTradeZones({
  required List<CafeZoneBand> bands,
  required List<CafeTradeTab> closedToday,
}) {
  final closedByTable = <String, double>{};
  for (final tab in closedToday) {
    final id = tab.tableId.trim();
    if (id.isEmpty) continue;
    closedByTable[id] = (closedByTable[id] ?? 0) + tab.total;
  }

  var placed = 0.0;
  final rows = <CafeTradeZoneRow>[];
  for (final band in bands) {
    var closed = 0.0;
    for (final table in band.tables) {
      final money = closedByTable[table.id];
      if (money == null) continue;
      closed += money;
    }
    placed += closed;
    rows.add(
      CafeTradeZoneRow(
        zone: band.zone,
        closedToday: closed,
        openNow: band.openMoney,
        tableCount: band.tableCount,
      ),
    );
  }

  final total = closedToday.fold<double>(0, (sum, tab) => sum + tab.total);
  final unplaced = total - placed;
  return CafeTradeZones(
    shown: true,
    rows: rows,
    // Floating-point noise is not an unplaced tab.
    unplacedClosed: unplaced > 0.005 ? unplaced : 0,
  );
}
