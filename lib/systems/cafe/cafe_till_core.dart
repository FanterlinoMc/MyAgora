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

  /// Provisional line money: menu price × quantity. [menuPrice] includes the
  /// options' price-on-top ONLY while the server charges them (batch 2A:
  /// `cafeOptionPricesChargedProvider`); before `pos_submit_order` v2 is live
  /// the options are recorded on the line and cost nothing, so none is added.
  double get provisionalTotal => menuPrice * quantity;
}

/// The options line under a punched item: `Large · Oat`, in the spec's kind
/// order (size, milk, add-on), then any other key alphabetically.
String cafePunchOptionsText(Map<String, String> options) {
  const order = <String>['size', 'milk', 'addon'];
  final keys = options.keys.toList()
    ..sort((a, b) {
      final ia = order.indexOf(a);
      final ib = order.indexOf(b);
      if (ia != ib) {
        return (ia < 0 ? order.length : ia).compareTo(ib < 0 ? order.length : ib);
      }
      return a.compareTo(b);
    });
  return keys
      .map((key) => options[key]!.trim())
      .where((value) => value.isNotEmpty)
      .join(' · ');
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
/// that happens to a tab is "Take payment" (batch 2A; it was "Close · cash"),
/// which asks for the settlement first — so this never offers `completed`,
/// which would close a tab without anyone taking its money.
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

// ── Taking payment (batch 2A, 2026-09-21) ───────────────────────────────────
//
// The client half of backend's `pos_close_tab` rule
// (`20260922_pos_close_tab.sql`, backend report 2026-09-21):
//
//   net        = due − discount            (0 ≤ discount ≤ due, to the piastre)
//   Σ amount   = net EXACTLY               (0–2 lines, methods distinct, > 0)
//   with cash:  tendered ≥ cash line,  change = tendered − cash line
//   no cash:    tendered is null
//
// Every figure is held in PIASTRES (integers). The server compares
// `Σ amount = net` exactly and refuses an amount with a third decimal, and
// `12.34 - 0.1` in doubles is `12.239999999999998` — a guaranteed
// `payments_mismatch`. Amounts leave as `cents / 100`, which is exact to two
// decimals once JSON-encoded.

/// The three payment methods the server accepts (`cash | card | wallet`).
enum CafePayMethod { cash, card, wallet }

/// The wire word for [method].
String cafePayMethodWire(CafePayMethod method) => method.name;

/// [method] from a wire word, or null for a word the server would refuse.
CafePayMethod? cafePayMethodFrom(String? wire) {
  switch ((wire ?? '').trim().toLowerCase()) {
    case 'cash':
      return CafePayMethod.cash;
    case 'card':
      return CafePayMethod.card;
    case 'wallet':
      return CafePayMethod.wallet;
    default:
      return null;
  }
}

/// A money figure in piastres. Rounds half away from zero, so a double read
/// off the database (`87.5`) lands on its exact piastre.
int cafeCents(double value) => (value * 100).round();

/// Piastres back to pounds, for the wire and for `MoneyText`.
double cafeFromCents(int cents) => cents / 100;

/// A typed amount, in piastres, or null when it is not a money figure.
///
/// Accepts Western and Arabic-Indic digits, `.` / `٫` / `,` as the decimal
/// point, at most two decimals, and nothing negative. Blank is null: the
/// caller decides whether blank means zero.
int? cafeParseCents(String text) {
  final buffer = StringBuffer();
  for (final rune in text.trim().runes) {
    if (rune >= 0x0660 && rune <= 0x0669) {
      buffer.writeCharCode(0x30 + rune - 0x0660); // Arabic-Indic
    } else if (rune >= 0x06F0 && rune <= 0x06F9) {
      buffer.writeCharCode(0x30 + rune - 0x06F0); // Extended Arabic-Indic
    } else if (rune == 0x066B || rune == 0x2C) {
      buffer.write('.'); // Arabic decimal separator, comma
    } else if (rune == 0x20 || rune == 0x066C) {
      continue; // spaces and the Arabic thousands mark
    } else {
      buffer.writeCharCode(rune);
    }
  }
  final folded = buffer.toString();
  if (folded.isEmpty) return null;
  final match = RegExp(r'^(\d+)(?:\.(\d{0,2}))?$').firstMatch(folded);
  if (match == null) return null;
  final whole = int.tryParse(match.group(1)!);
  if (whole == null) return null;
  final fraction = (match.group(2) ?? '').padRight(2, '0');
  return whole * 100 + int.parse(fraction);
}

/// One payment line: a method and its amount in piastres.
class CafePayLine {
  const CafePayLine(this.method, this.cents);

  final CafePayMethod method;
  final int cents;

  Map<String, dynamic> toPayload() => <String, dynamic>{
        'method': cafePayMethodWire(method),
        'amount': cafeFromCents(cents),
      };
}

/// Why a settlement cannot be sent yet. Null in [CafePayPlan.problem] means
/// it can.
enum CafePayProblem {
  /// The discount is above the amount due.
  discountTooBig,

  /// A line of a split is zero or covers the whole bill.
  splitNotPositive,

  /// Both lines of a split name the same method.
  sameMethodTwice,

  /// The cash handed over is less than the cash line.
  cashShort,
}

/// One close attempt, as the sheet has it right now.
class CafePayPlan {
  const CafePayPlan({
    required this.dueCents,
    this.discountCents = 0,
    this.firstMethod = CafePayMethod.cash,
    this.secondMethod,
    this.firstCents,
    this.tenderedCents,
  });

  /// What the tab owes before any discount.
  final int dueCents;
  final int discountCents;
  final CafePayMethod firstMethod;

  /// Non-null when the bill is split across two methods.
  final CafePayMethod? secondMethod;

  /// The first line's amount when split; ignored otherwise (one line always
  /// carries the whole net).
  final int? firstCents;

  /// The cash handed over, or null for "exactly the cash line".
  final int? tenderedCents;

  bool get isSplit => secondMethod != null;

  int get netCents {
    final net = dueCents - discountCents;
    return net < 0 ? 0 : net;
  }

  /// The payment lines this plan would send: none when nothing is owed, one
  /// line for the whole net, or two lines whose second is the remainder — so
  /// Σ amount = net holds by construction.
  List<CafePayLine> get lines {
    final net = netCents;
    if (net <= 0) return const <CafePayLine>[];
    final second = secondMethod;
    if (second == null) return <CafePayLine>[CafePayLine(firstMethod, net)];
    final first = firstCents ?? 0;
    return <CafePayLine>[
      CafePayLine(firstMethod, first),
      CafePayLine(second, net - first),
    ];
  }

  /// The cash line's amount, 0 when no line is cash.
  int get cashCents {
    for (final line in lines) {
      if (line.method == CafePayMethod.cash) return line.cents;
    }
    return 0;
  }

  bool get hasCash => lines.any((line) => line.method == CafePayMethod.cash);

  /// The change to hand back: tendered − cash line, never below 0, and 0 when
  /// nothing was typed (tendered then equals the cash line).
  int get changeCents {
    final tendered = tenderedCents;
    if (!hasCash || tendered == null) return 0;
    final change = tendered - cashCents;
    return change < 0 ? 0 : change;
  }

  CafePayProblem? get problem {
    if (discountCents < 0 || discountCents > dueCents) {
      return CafePayProblem.discountTooBig;
    }
    final second = secondMethod;
    if (second != null && netCents > 0) {
      if (second == firstMethod) return CafePayProblem.sameMethodTwice;
      final first = firstCents ?? 0;
      if (first <= 0 || first >= netCents) {
        return CafePayProblem.splitNotPositive;
      }
    }
    final tendered = tenderedCents;
    if (hasCash && tendered != null && tendered < cashCents) {
      return CafePayProblem.cashShort;
    }
    return null;
  }

  /// `p_payments`.
  List<Map<String, dynamic>> paymentsPayload() =>
      lines.map((line) => line.toPayload()).toList();

  /// `p_discount`.
  double discountPayload() => cafeFromCents(discountCents);

  /// `p_tendered`: the cash handed over, or null (no cash line, or nothing
  /// typed — the server then takes the cash line as tendered). Extra cash
  /// travels here, never in a larger cash line (backend's rule).
  double? tenderedPayload() {
    final tendered = tenderedCents;
    if (!hasCash || tendered == null) return null;
    return cafeFromCents(tendered);
  }
}

/// The quick amounts for "cash handed over": the exact figure, then the next
/// round 10, 50, 100 and 200 pounds above it, distinct and ascending, at most
/// four. Empty when there is no cash to hand over.
List<int> cafeQuickCashCents(int cashCents) {
  if (cashCents <= 0) return const <int>[];
  final out = <int>[cashCents];
  for (final step in const <int>[1000, 5000, 10000, 20000]) {
    final up = ((cashCents + step - 1) ~/ step) * step;
    if (up > cashCents && !out.contains(up)) out.add(up);
    if (out.length == 4) break;
  }
  out.sort();
  return out;
}

/// A tab no-one is allowed to cancel without saying why: the reason is
/// trimmed and 1–200 characters, the same rule `pos_cancel_tab` enforces.
const int cafeCancelReasonMaxLength = 200;

bool cafeCancelReasonOk(String reason) {
  final trimmed = reason.trim();
  return trimmed.isNotEmpty && trimmed.runes.length <= cafeCancelReasonMaxLength;
}
