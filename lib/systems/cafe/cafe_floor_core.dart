// CAFÉ FLOOR — THE RULES, WITH NO FLUTTER IN THEM.
//
// WHY THIS FILE HAS NO IMPORTS. Three of the café spec's acceptance criteria
// are arithmetic, not pixels (docs/design/CAFE_SUITE_SPEC.txt §12.1–3):
//   1. five table states, one vocabulary, one precedence order
//   2. the late state comes from the café's own `lateMinutes` and is a COUNT
//   3. a tab is per table, and its total is Σ (unitPrice + Σ priceOnTop) × qty
// `flutter test` cannot load a test in this checkout (CLAUDE.md), so the only
// way to actually run these rules is to copy a plain-Dart file to a temp
// directory and `dart run` a driver over it. That is why nothing here imports
// `package:flutter` — not even `foundation` for `@immutable`.
//
// WHAT LIVES HERE. The state machine, the late rule, the round/line shapes the
// screens read, and the zone banding. What does NOT live here: any Supabase
// call (`cafe_reads.dart`), any provider (`cafe_floor_providers.dart`) and any
// widget (`cafe_floor_*.dart`, `cafe_table_detail.dart`).
//
// THE ONE DUPLICATION, NAMED. `CafeTableState` in `lib/Widgets/cafe_palette.dart`
// is the palette's enum and is lead-owned; it imports Flutter, so this file
// cannot use it. [CafeState] is the same five members in the same order, and
// `cafe_floor_parts.dart` maps one to the other in a single switch. If the
// palette's enum ever changes, that switch is the one place to fix.

/// The five states a table can be in, in PRECEDENCE order (spec §6.1:
/// `out_of_order > late > occupied > reserved > available`).
///
/// Late is not a stored status. It is derived on a ticking clock from the
/// café's own `lateMinutes` and the round's `sentAt`, and it OUTRANKS occupied
/// because a table someone is waiting at needs a person, not a label.
enum CafeState { outOfOrder, late, occupied, reserved, available }

/// Where a round came from (spec §6: `source: 'till' | 'qr'`).
///
/// `cafe_rounds.source` is `'qr'` exactly when the sender proved the table's
/// QR token, and `'till'` otherwise. Anything this does not recognise is read
/// as [till], because "the counter punched it" is the safe assumption: a round
/// wrongly marked QR would claim a guest ordered it.
enum CafeRoundSource { till, qr }

CafeRoundSource cafeRoundSourceFrom(String? raw) =>
    (raw ?? '').trim().toLowerCase() == 'qr'
        ? CafeRoundSource.qr
        : CafeRoundSource.till;

/// One customisation on a line, with its price frozen at send (spec §6.1:
/// `Option { kind: 'size'|'milk'|'addon', name, priceOnTop }`).
class CafeLineOption {
  const CafeLineOption({
    required this.kind,
    required this.name,
    this.priceOnTop = 0,
  });

  final String kind;
  final String name;
  final double priceOnTop;
}

/// One line of one round. `unitPrice` is the product's price AT SEND and is
/// never re-read from the menu (spec §6.1, "price frozen at send").
class CafeRoundLine {
  const CafeRoundLine({
    required this.name,
    required this.quantity,
    required this.unitPrice,
    this.productId,
    this.options = const <CafeLineOption>[],
  });

  final String? productId;
  final String name;
  final int quantity;
  final double unitPrice;
  final List<CafeLineOption> options;

  /// Σ of this line's options' price-on-top.
  double get optionsTotal =>
      options.fold<double>(0, (sum, option) => sum + option.priceOnTop);

  /// Spec §6.1: `(unitPrice + Σ options.priceOnTop) × qty`. The database holds
  /// the same expression as a GENERATED column on `cafe_round_lines.subtotal`,
  /// so the two cannot drift; this is the client's copy for a synthetic round,
  /// which has no database row at all.
  double get subtotal => (unitPrice + optionsTotal) * quantity;
}

/// One round: the thing that was sent to the bar (spec §6.1).
///
/// [synthetic] marks a round this client INVENTED because `cafe_rounds` is not
/// applied or holds nothing for the tab. A synthetic round is the whole tab as
/// one round, stamped with the tab's own opening time, which is exactly what
/// the app shows today. It carries no id, so nothing that needs a real round —
/// "Mark served", "Cancel a round" — may be offered against it.
class CafeRound {
  const CafeRound({
    required this.number,
    required this.sentAt,
    required this.lines,
    this.id,
    this.source = CafeRoundSource.till,
    this.servedAt,
    this.cancelledAt,
    this.note,
    this.recordedTotal,
    this.synthetic = false,
  });

  /// A tab shown as one round, the way the app shows it today. Used whenever
  /// `cafe_rounds` is missing (PGRST205 / 42P01) or empty for the tab.
  factory CafeRound.wholeTab({
    required DateTime openedAt,
    required List<CafeRoundLine> lines,
    double? recordedTotal,
    String? note,
  }) =>
      CafeRound(
        number: 1,
        sentAt: openedAt,
        lines: lines,
        note: note,
        recordedTotal: recordedTotal,
        synthetic: true,
      );

  final String? id;
  final int number;
  final DateTime sentAt;
  final CafeRoundSource source;
  final DateTime? servedAt;
  final DateTime? cancelledAt;
  final String? note;
  final List<CafeRoundLine> lines;

  /// `cafe_rounds.total_price`, when the server wrote one. Preferred over the
  /// line sum for display, because it is the frozen figure.
  final double? recordedTotal;

  final bool synthetic;

  bool get isCancelled => cancelledAt != null;
  bool get isServed => servedAt != null;

  /// Still on the bar: sent, not served, not cancelled. The late clock only
  /// runs on these (spec §7: "Mark served … clears the late state").
  bool get isOnTheBar => !isServed && !isCancelled;

  /// Spec §6.1's formula over this round's lines.
  double get linesTotal =>
      lines.fold<double>(0, (sum, line) => sum + line.subtotal);

  double get total => recordedTotal ?? linesTotal;
}

/// One tab: per TABLE, never per guest (spec §2).
class CafeTab {
  const CafeTab({
    required this.orderId,
    required this.tableId,
    required this.openedAt,
    required this.status,
    required this.rounds,
    required this.recordedTotal,
    this.guestName,
    this.serverName,
    this.covers,
    this.roundsAreSynthetic = true,
  });

  final String orderId;
  final String tableId;
  final DateTime openedAt;

  /// `orders.status`, already normalised by `CoffeeShopService`.
  final String status;

  final String? guestName;
  final String? serverName;

  /// Spec §5B's "3 guests of 6". `orders.metadata.covers` has NO writer in
  /// this app, so this is null on every tab today and the header omits the
  /// phrase rather than printing a number nobody recorded.
  final int? covers;

  /// `orders.total_price` — the money truth, and what the till has always
  /// shown. Kept separate from [roundsTotal] so a disagreement is visible
  /// rather than averaged away.
  final double recordedTotal;

  final List<CafeRound> rounds;

  /// True while the rounds above are this client's invention (see
  /// [CafeRound.synthetic]): the tab is drawn as one round and everything that
  /// needs a real round is disabled.
  final bool roundsAreSynthetic;

  /// Spec §6.1: `tab total = Σ lines (unitPrice + Σ options.priceOnTop) × qty`
  /// over rounds that were not cancelled.
  double get roundsTotal => rounds
      .where((round) => !round.isCancelled)
      .fold<double>(0, (sum, round) => sum + round.total);

  /// What "Total due" shows. `orders.total_price` is the figure the money path
  /// writes and analytics reads, so it wins; the round sum is a cross-check.
  double get totalDue => recordedTotal;

  /// The oldest round still on the bar, which is where the late clock starts
  /// (spec §4: "a count of minutes elapsed since the round was sent to the
  /// bar"). Null when nothing is waiting.
  DateTime? get oldestUnservedSentAt {
    DateTime? oldest;
    for (final round in rounds) {
      if (!round.isOnTheBar) continue;
      if (oldest == null || round.sentAt.isBefore(oldest)) oldest = round.sentAt;
    }
    return oldest;
  }

  /// The rounds a slip or a panel lists: cancelled ones stay readable (the
  /// slip was printed) but are marked, so ordering is by number, oldest first.
  List<CafeRound> get roundsInOrder {
    final ordered = List<CafeRound>.of(rounds);
    ordered.sort((a, b) {
      final byNumber = a.number.compareTo(b.number);
      return byNumber != 0 ? byNumber : a.sentAt.compareTo(b.sentAt);
    });
    return ordered;
  }
}

/// THE LATE RULE (spec §4).
///
///   lateFor(round) = now − round.sentAt >= lateMinutes × 60_000
///
/// [lateMinutes] is `stores.late_minutes`, 3..25, set per café. It is NULL
/// whenever that column cannot be read — `20260920_cafe_shop_and_table_settings.sql`
/// is unapplied — and then this returns false for everything, because the
/// migration's own header forbids substituting a constant: "Late is a floor
/// rule, not a constant … With the column missing, show no late state at all."
bool cafeIsLate({
  required DateTime? sentAt,
  required int? lateMinutes,
  required DateTime now,
}) {
  if (sentAt == null || lateMinutes == null) return false;
  if (lateMinutes <= 0) return false;
  return !now.difference(sentAt).isNegative &&
      now.difference(sentAt).inSeconds >= lateMinutes * 60;
}

/// How many whole minutes something has been waiting. A COUNT of elapsed time,
/// never an estimate (spec §2, §11.2). Negative clock skew reads as 0.
int cafeWaitedMinutes(DateTime sentAt, DateTime now) {
  final minutes = now.difference(sentAt).inMinutes;
  return minutes < 0 ? 0 : minutes;
}

/// The five states, resolved in ONE place so the tile stripe, the state badge,
/// the top bar's counts and the late banner cannot disagree (spec §4, §6.1).
///
/// [rawStatus] is `tables.status`. Note what it does NOT decide: a table whose
/// column says `occupied` with no open tab reads as available, exactly as
/// `_resolveEffectiveTableStatus` has always treated it — a guest's write to
/// `tables` silently matches 0 rows under RLS, so the column is not evidence.
CafeState resolveCafeState({
  required String rawStatus,
  required bool hasOpenTab,
  required bool isLate,
}) {
  final status = rawStatus.trim().toLowerCase();
  if (status == 'out_of_order') return CafeState.outOfOrder;
  if (isLate) return CafeState.late;
  if (hasOpenTab) return CafeState.occupied;
  if (status == 'reserved') return CafeState.reserved;
  return CafeState.available;
}

/// One table as the floor reads it: the row, its tab if it has one, and the
/// state those two plus the clock resolve to.
class CafeFloorTable {
  const CafeFloorTable({
    required this.id,
    required this.storeId,
    required this.tableNumber,
    required this.rawStatus,
    required this.zone,
    this.seats,
    this.outOfOrderReason,
    this.qrLink,
    this.tab,
  });

  final String id;
  final String storeId;
  final String tableNumber;
  final String rawStatus;

  /// `tables.zone`, free text, `''` when the column is unreadable or unset.
  /// An empty zone bands under "Unzoned" rather than being hidden.
  final String zone;

  final int? seats;
  final String? outOfOrderReason;
  final String? qrLink;

  /// The one open tab on this table, or null. "One open tab per table" becomes
  /// a database invariant with `20260920_cafe_shop_and_table_settings.sql`;
  /// until then the newest open tab is shown and the rest are reported.
  final CafeTab? tab;

  bool get hasOpenTab => tab != null;

  DateTime? get oldestUnservedSentAt => tab?.oldestUnservedSentAt;

  bool isLate({required int? lateMinutes, required DateTime now}) => cafeIsLate(
        sentAt: oldestUnservedSentAt,
        lateMinutes: lateMinutes,
        now: now,
      );

  CafeState state({required int? lateMinutes, required DateTime now}) =>
      resolveCafeState(
        rawStatus: rawStatus,
        hasOpenTab: hasOpenTab,
        isLate: isLate(lateMinutes: lateMinutes, now: now),
      );
}

/// A labelled band of the floor (spec §5A: "Zones, not a flat grid").
class CafeZoneBand {
  const CafeZoneBand({required this.zone, required this.tables});

  /// The zone's own name, or `''` for the unzoned band.
  final String zone;
  final List<CafeFloorTable> tables;

  bool get isUnzoned => zone.trim().isEmpty;

  /// The band's right-hand count: "n of m seated" (spec §5A). Seated means a
  /// tab is open on the table — the one fact this client can source.
  int get seatedCount => tables.where((table) => table.hasOpenTab).length;

  int get tableCount => tables.length;

  /// Zone revenue, behind `showZoneRevenue` (spec §6): open tabs in the zone.
  /// Closed tabs are NOT added, because this client reads only today's closed
  /// tabs per table and summing them here would double-count a moved tab.
  double get openMoney => tables.fold<double>(
        0,
        (sum, table) => sum + (table.tab?.totalDue ?? 0),
      );
}

/// Group the floor into bands, in the café's own zone order.
///
/// [zoneOrder] is `stores.table_zones`, the café's own ordered list. A table
/// whose zone is not in that list still gets its own band, after the known
/// ones — the migration's header is explicit that the client reconciles and
/// the database does not. The unzoned band is always last, and when NOTHING
/// has a zone the result is a single unzoned band, which is the flat grid the
/// app draws today.
List<CafeZoneBand> cafeZoneBands(
  List<CafeFloorTable> tables,
  List<String> zoneOrder,
) {
  // Keyed on the FOLDED zone name, because two rows may spell one room two
  // ways ("Window" and "window") and a café has one Window.
  final byZone = <String, List<CafeFloorTable>>{};
  final displayName = <String, String>{};
  for (final table in tables) {
    final name = table.zone.trim();
    final key = name.toLowerCase();
    byZone.putIfAbsent(key, () => <CafeFloorTable>[]).add(table);
    displayName.putIfAbsent(key, () => name);
  }

  final bands = <CafeZoneBand>[];
  final used = <String>{};

  for (final zone in zoneOrder) {
    final name = zone.trim();
    final key = name.toLowerCase();
    if (key.isEmpty || used.contains(key)) continue;
    used.add(key);
    final members = byZone[key] ?? const <CafeFloorTable>[];
    if (members.isEmpty) continue;
    // The café's own spelling wins over whatever a table row says.
    bands.add(CafeZoneBand(zone: name, tables: members));
  }

  final leftovers = byZone.keys
      .where((key) => key.isNotEmpty && !used.contains(key))
      .toList()
    ..sort();
  for (final key in leftovers) {
    bands.add(CafeZoneBand(zone: displayName[key] ?? key, tables: byZone[key]!));
  }

  final unzoned = byZone[''] ?? const <CafeFloorTable>[];
  if (unzoned.isNotEmpty) {
    bands.add(CafeZoneBand(zone: '', tables: unzoned));
  }

  return bands;
}

/// Sort inside a band: by table number, numerically where both are numbers,
/// so "Table 2" comes before "Table 10" instead of after it.
int cafeCompareTableNumbers(String a, String b) {
  final left = int.tryParse(a.trim());
  final right = int.tryParse(b.trim());
  if (left != null && right != null) return left.compareTo(right);
  if (left != null) return -1;
  if (right != null) return 1;
  return a.trim().toLowerCase().compareTo(b.trim().toLowerCase());
}

/// Does this free-text query match the table? Backs "Find a tab" (spec §5A).
/// Matches the table number, the zone and the tab's guest and server names.
bool cafeTableMatches(CafeFloorTable table, String query) {
  final needle = query.trim().toLowerCase();
  if (needle.isEmpty) return true;
  final haystack = <String>[
    table.tableNumber,
    table.zone,
    table.tab?.guestName ?? '',
    table.tab?.serverName ?? '',
  ].join(' ').toLowerCase();
  return haystack.contains(needle);
}

/// Is [moment] on the same LOCAL day as [reference]? "Earlier today" (spec
/// §5B) and every café figure bucket by the local day, as café analytics
/// already do.
bool cafeIsSameLocalDay(DateTime moment, DateTime reference) {
  final a = moment.toLocal();
  final b = reference.toLocal();
  return a.year == b.year && a.month == b.month && a.day == b.day;
}

/// Statuses that mean a tab was voided, never money. Excluded from "Earlier
/// today" and from every total, the same rule café analytics follow.
const Set<String> cafeVoidStatuses = <String>{'cancelled', 'canceled', 'refunded'};

bool cafeIsVoid(String status) =>
    cafeVoidStatuses.contains(status.trim().toLowerCase());
