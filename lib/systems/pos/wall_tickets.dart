// WALL TICKETS — what the wall display shows, with no Flutter in it.
//
// WHY THIS FILE HAS NO FLUTTER IMPORT. Three of the wall's acceptance criteria
// are arithmetic rather than pixels (docs/design/CAFE_SUITE_SPEC.txt §5D, §7,
// §12.7):
//   1. a ticket is a ROUND, not a tab — and where `cafe_rounds` is not applied
//      the tab is shown as ONE ticket, with no invented round number
//   2. the left column is "On the bar", NEWEST LAST; the right column is
//      "Ready — run it out"
//   3. a served or cancelled round is off the board, and nothing else takes a
//      ticket off it — no timer, no expiry, no age
// `flutter test` cannot load a test in this checkout (CLAUDE.md), so the only
// way to run these rules is to copy this file and `cafe_floor_core.dart` to a
// temp directory and `dart run` a driver over them. That is why nothing here
// imports `package:flutter` — not even `foundation` for `@immutable`.
//
// WHAT THIS FILE DOES NOT DECIDE. The late state: that is `cafeIsLate` in
// `cafe_floor_core.dart`, driven by the café's own `stores.late_minutes` and a
// ticking clock, and it is applied by the screen so that one `now` paints every
// ticket. And the colours, which are `CafePalette.wall`.

import '../cafe/cafe_floor_core.dart';

/// Which column a ticket is in (spec §5D).
enum PosWallColumn {
  /// "On the bar": sent, not served, not cancelled, and the order has not been
  /// marked ready. Newest last.
  onTheBar,

  /// "Ready — run it out": the order is marked `ready`.
  ready,
}

/// `orders.status` is the ONLY ready signal this database has.
///
/// `cafe_rounds` records `sent_at`, `served_at` and `cancelled_at` and has no
/// ready state at all (`20260920_cafe_rounds.sql`, read through
/// `cafe_reads.dart`), so a round cannot say "made, waiting for a runner". The
/// promotion therefore comes from the ORDER: when the till or the floor marks
/// the tab ready, every round still on that tab moves to the right column
/// together. Both of those are a human tap on the floor plan or the till, which
/// is the only thing §12.7 allows to move a ticket.
bool posWallIsReadyStatus(String status) =>
    status.trim().toLowerCase() == 'ready';

/// One ticket on the wall: one round of one tab, or a whole tab where rounds
/// are not recorded.
class PosWallTicket {
  const PosWallTicket({
    required this.orderId,
    required this.tableId,
    required this.column,
    required this.sentAt,
    required this.lines,
    required this.source,
    required this.synthetic,
    this.roundId,
    this.roundNumber,
    this.note,
  });

  final String orderId;

  /// `tables.id`, a uuid. The NUMBER on the table is a lookup the screen does;
  /// never derive it from this (pos map, known issue 23).
  final String tableId;

  final PosWallColumn column;

  /// When this round was sent to the bar. For a synthetic ticket it is the
  /// tab's own opening time, which is what the app records today.
  final DateTime sentAt;

  final List<CafeRoundLine> lines;

  /// `cafe_rounds.source`. Always [CafeRoundSource.till] on a synthetic ticket,
  /// which is why the QR chip is gated on [synthetic] as well.
  final CafeRoundSource source;

  /// True when this client INVENTED the round because `cafe_rounds` is not
  /// applied (or holds nothing for the tab). A synthetic ticket has no round
  /// number to print and no source to trust.
  final bool synthetic;

  /// `cafe_rounds.id`, for anything that needs a real round. Null when
  /// [synthetic].
  final String? roundId;

  /// `cafe_rounds.round_number`. **Null whenever [synthetic] is true**: the
  /// brief is explicit that a round number is never invented, and
  /// `CafeRound.wholeTab` stamps `number: 1` for its own bookkeeping.
  final int? roundNumber;

  /// The kitchen note — the line that gets missed (spec §5E).
  final String? note;

  bool get isReady => column == PosWallColumn.ready;

  /// Shown only when the source is recorded (spec §5D: "QR-sourced tickets
  /// carry an amber QR chip").
  bool get isFromQr => !synthetic && source == CafeRoundSource.qr;

  /// A round number worth printing: recorded, not invented.
  int? get printableRoundNumber => synthetic ? null : roundNumber;
}

/// The two columns, each already in reading order.
class PosWallBoard {
  const PosWallBoard({required this.onTheBar, required this.ready});

  final List<PosWallTicket> onTheBar;
  final List<PosWallTicket> ready;

  static const PosWallBoard empty = PosWallBoard(
    onTheBar: <PosWallTicket>[],
    ready: <PosWallTicket>[],
  );

  bool get isEmpty => onTheBar.isEmpty && ready.isEmpty;

  int get ticketCount => onTheBar.length + ready.length;
}

/// One tab's tickets (spec §5D, §7).
///
/// With rounds recorded, one ticket per round that is still the bar's problem:
/// a CANCELLED round never reached a stage and a SERVED round has been run out,
/// and both leave the board — each by a human tap elsewhere, never by a clock.
///
/// Without them ([roundsAvailable] false, or no rows for the tab), the tab is
/// one ticket stamped with its own opening time, carrying every line on it.
/// That ticket prints no round number and no QR chip, because neither is
/// recorded and neither may be guessed.
List<PosWallTicket> posWallTicketsForTab({
  required String orderId,
  required String tableId,
  required String status,
  required DateTime openedAt,
  required List<CafeRound> rounds,
  required bool roundsAvailable,
  required List<CafeRoundLine> tabLines,
  String? note,
}) {
  final column =
      posWallIsReadyStatus(status) ? PosWallColumn.ready : PosWallColumn.onTheBar;

  final recorded = <CafeRound>[
    for (final round in rounds)
      if (!round.synthetic) round,
  ];

  if (!roundsAvailable || recorded.isEmpty) {
    return <PosWallTicket>[
      PosWallTicket(
        orderId: orderId,
        tableId: tableId,
        column: column,
        sentAt: openedAt,
        lines: tabLines,
        source: CafeRoundSource.till,
        synthetic: true,
        note: _clean(note),
      ),
    ];
  }

  return <PosWallTicket>[
    for (final round in recorded)
      if (round.isOnTheBar)
        PosWallTicket(
          orderId: orderId,
          tableId: tableId,
          column: column,
          sentAt: round.sentAt,
          lines: round.lines,
          source: round.source,
          synthetic: false,
          roundId: round.id,
          roundNumber: round.number,
          // The ROUND's own note only. The tab-level note ([note]) is the
          // fallback ticket's, and falling back to it here would print one
          // note on every round of the tab — the same sentence three times on
          // a five-metre board.
          note: _clean(round.note),
        ),
  ];
}

/// Split and order the board (spec §5D: left "On the bar", NEWEST LAST).
///
/// Newest last means oldest first: the ticket that has waited longest sits at
/// the top of the column, where a reader at five metres starts. The right
/// column takes the same order, so a ticket does not jump when it is promoted.
/// Ties break on the table and then the round, so the order is stable across a
/// rebuild rather than following whatever order Supabase answered in.
PosWallBoard posWallBoard(List<PosWallTicket> tickets) {
  final onTheBar = <PosWallTicket>[];
  final ready = <PosWallTicket>[];
  for (final ticket in tickets) {
    (ticket.isReady ? ready : onTheBar).add(ticket);
  }
  onTheBar.sort(_byOldestFirst);
  ready.sort(_byOldestFirst);
  return PosWallBoard(onTheBar: onTheBar, ready: ready);
}

int _byOldestFirst(PosWallTicket a, PosWallTicket b) {
  final byTime = a.sentAt.compareTo(b.sentAt);
  if (byTime != 0) return byTime;
  final byTable = a.tableId.compareTo(b.tableId);
  if (byTable != 0) return byTable;
  return (a.roundNumber ?? 0).compareTo(b.roundNumber ?? 0);
}

String? _clean(String? value) {
  final text = value?.trim() ?? '';
  return text.isEmpty ? null : text;
}
