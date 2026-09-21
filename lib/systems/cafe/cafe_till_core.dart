// CAFÉ TILL — THE RULES, WITH NO FLUTTER IN THEM.
//
// The same construction as `cafe_floor_core.dart`, and for the same reason:
// `flutter test` cannot load a test in this checkout (CLAUDE.md), so the only
// way to actually RUN a rule is to copy a plain-Dart file to a temp directory
// and `dart run` a driver over it. Nothing here imports `package:flutter`.
//
// WHAT LIVES HERE. Two rules the till gets wrong in an invisible way if they
// are written inline in a widget:
//
//   1. THE PUNCH MERGE KEY. `pos_submit_order` merges a line into the tab by
//      product + sorted `k=v` customisations + unit price to 2 dp (the same
//      key as `_orderMergeKey` in `servicescoffee_shop_service.dart`). The
//      till's own strip must merge by the SAME rule, or the counter sees two
//      lines of one drink and the tab comes back with one — or, worse, the
//      counter sees one line where the server will write two. Unit price is
//      not part of the till's key because every punch of one product on one
//      round carries the same menu price; the server still keys on its own
//      frozen price, which is a superset of this.
//
//   2. THE TAB ORDER. Spec §5C: the open-tab column is "sorted by wait".
//      Late tabs lead, then the longest wait, and the wait is measured from
//      the oldest round still on the bar — falling back to when the tab was
//      opened, which is all a tab with no rounds has.
//
// WHAT IS NOT HERE. The money. A punch carries the MENU price so the counter
// can see roughly what it is ringing up, and [cafePunchRoundTotal] is labelled
// provisional everywhere it is drawn: the client sends no prices, the server
// prices every line from `products`, and what comes back is what the tab owes
// (spec §6.1, "price frozen at send").

import 'cafe_floor_core.dart';

/// One punched line on the round being assembled at the till.
///
/// [menuPrice] is `products.price` as the menu currently reads it. It is for
/// the counter's eyes only: [toPayload] carries no price at all, because
/// `pos_submit_order` prices every line itself and the client is never allowed
/// to name a figure that will be charged.
class CafePunch {
  const CafePunch({
    required this.productId,
    required this.name,
    required this.menuPrice,
    this.quantity = 1,
    this.options = const <String, String>{},
    this.imageUrl,
  });

  final String productId;
  final String name;

  /// The menu price at the moment of the punch. Provisional, never sent.
  final double menuPrice;

  final int quantity;

  /// `{size: Large, milk: Oat}` — the same shape `CartItem.customizations`
  /// carries, which is what `posSubmitItemsPayload` forwards.
  final Map<String, String> options;

  final String? imageUrl;

  CafePunch copyWith({int? quantity}) => CafePunch(
        productId: productId,
        name: name,
        menuPrice: menuPrice,
        quantity: quantity ?? this.quantity,
        options: options,
        imageUrl: imageUrl,
      );

  /// Provisional line money: menu price × quantity. Options carry no price in
  /// this build — `product_options` arrives with Phase 0's item migration —
  /// so there is nothing to add on top yet.
  double get provisionalTotal => menuPrice * quantity;
}

/// The key two punches must share to become one line.
///
/// Product id, then every customisation as `k=v`, sorted by key, joined with
/// `;` — byte for byte the shape `_orderMergeKey` and `pos_submit_order` build
/// their own keys from, minus the unit price (see the file header).
String cafePunchKey(String productId, Map<String, String> options) {
  final parts = options.entries
      .map((entry) => '${entry.key.trim()}=${entry.value.trim()}')
      .toList()
    ..sort();
  return '${productId.trim()}|${parts.join(';')}';
}

String cafePunchKeyOf(CafePunch punch) =>
    cafePunchKey(punch.productId, punch.options);

/// Add [punch] to [round], merging into an existing line when the key matches.
///
/// Returns a NEW list: the round is held in a Riverpod notifier, and mutating
/// the list in place would leave `==` true and the strip unrebuilt.
List<CafePunch> cafeMergePunch(List<CafePunch> round, CafePunch punch) {
  final key = cafePunchKeyOf(punch);
  final out = List<CafePunch>.of(round);
  for (var i = 0; i < out.length; i++) {
    if (cafePunchKeyOf(out[i]) != key) continue;
    out[i] = out[i].copyWith(quantity: out[i].quantity + punch.quantity);
    return out;
  }
  out.add(punch);
  return out;
}

/// Set one line's quantity. A quantity of 0 or less removes the line, which is
/// what the stepper's minus does at 1 — a till line of zero is not a thing.
List<CafePunch> cafeSetPunchQuantity(
  List<CafePunch> round,
  String key,
  int quantity,
) {
  final out = <CafePunch>[];
  for (final line in round) {
    if (cafePunchKeyOf(line) != key) {
      out.add(line);
      continue;
    }
    if (quantity > 0) out.add(line.copyWith(quantity: quantity));
  }
  return out;
}

/// Provisional money on the strip. Never a recorded figure (see the header).
double cafePunchRoundTotal(List<CafePunch> round) =>
    round.fold<double>(0, (sum, line) => sum + line.provisionalTotal);

/// How many units are on the round.
int cafePunchUnitCount(List<CafePunch> round) =>
    round.fold<int>(0, (sum, line) => sum + line.quantity);

/// When this tab started waiting: the oldest round still on the bar, or —
/// for a tab with no round of its own — when the tab was opened.
///
/// A COUNT of something that happened, which is the only kind of time any café
/// surface may show (spec §2).
DateTime cafeTabWaitingSince(CafeTab tab) =>
    tab.oldestUnservedSentAt ?? tab.openedAt;

/// The till's open-tab column, "sorted by wait" (spec §5C).
///
/// Late first — a table someone is waiting at needs a person before a table
/// that is merely older — then longest wait first, then by table number so
/// two tabs opened in the same second do not swap places between ticks.
List<CafeFloorTable> cafeTillTabsByWait(
  List<CafeFloorTable> tables, {
  required int? lateMinutes,
  required DateTime now,
}) {
  final open = tables.where((table) => table.hasOpenTab).toList();
  open.sort((a, b) {
    final aLate = a.isLate(lateMinutes: lateMinutes, now: now);
    final bLate = b.isLate(lateMinutes: lateMinutes, now: now);
    if (aLate != bLate) return aLate ? -1 : 1;
    final aSince = cafeTabWaitingSince(a.tab!);
    final bSince = cafeTabWaitingSince(b.tab!);
    final byWait = aSince.compareTo(bSince);
    if (byWait != 0) return byWait;
    return cafeCompareTableNumbers(a.tableNumber, b.tableNumber);
  });
  return open;
}

/// The rounds a slip's footer calls "already served", oldest first. Cancelled
/// rounds are not served and are not listed.
List<CafeRound> cafeServedRounds(CafeTab tab) =>
    tab.roundsInOrder.where((round) => round.isServed).toList();

/// The round a slip prints when the caller did not name one: the newest round
/// on the tab. Null for a tab with no rounds at all.
CafeRound? cafeSlipRound(CafeTab tab, {String? roundId}) {
  final rounds = tab.roundsInOrder;
  if (rounds.isEmpty) return null;
  final wanted = roundId?.trim() ?? '';
  if (wanted.isNotEmpty) {
    for (final round in rounds) {
      if (round.id == wanted) return round;
    }
  }
  return rounds.last;
}

// ── The tab's status step (café pass 1, 2026-09-21) ─────────────────────────

/// The one status a staff tap moves an open tab to next, or null when there is
/// no next step to offer.
///
///   pending | confirmed  →  preparing
///   preparing            →  ready
///   ready                →  null
///   anything else        →  null   (closed, cancelled, or a word this
///                                   client does not know)
///
/// WHY IT STOPS AT READY. v1 has no "served" status: `pos_set_order_status`
/// accepts pending / preparing / ready / completed / cancelled, and "served"
/// is a ROUND fact (`cafe_rounds.served_at`, "Mark served"), which the café
/// cannot record until the rounds migration is applied. Recording it on the
/// order as well would give one state two homes. After ready, the next thing
/// that happens to a tab is "Close · cash", which already exists and asks
/// first — so this never offers `completed`, which would settle a tab without
/// the cash confirmation.
///
/// It never answers `confirmed` either: that is the marketplace ladder's step
/// (commerce's `storeOrderNextStatus`), not the café's.
String? cafeTabNextStatus(String status) {
  switch (status.trim().toLowerCase()) {
    case 'pending':
    case 'confirmed':
      return 'preparing';
    case 'preparing':
      return 'ready';
    default:
      return null;
  }
}

/// True when a NEW round sent onto a tab in [status] must put the tab back on
/// the bar. `pos_submit_order` leaves an existing order's status untouched, so
/// a round added to a tab already marked preparing or ready would otherwise go
/// straight to the wall's "Ready" column (or read as in hand) without anyone
/// having made it.
bool cafeRoundReopensTab(String status) {
  final value = status.trim().toLowerCase();
  return value == 'preparing' || value == 'ready';
}
