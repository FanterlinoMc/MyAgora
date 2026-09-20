// DIRECTION CONTRACT — the wall display (café suite, spec §5D `#wall`)
//
// WHAT THIS SCREEN IS. A bar/pass board, 1280 × 720, read at FIVE METRES. It is
//   the only surface in the suite with a viewing distance (§9), and every
//   measurement below comes from that one fact: table numbers 46–56 px, item
//   lines 17 px minimum, nothing at all below 15 px, and no information carried
//   by colour alone.
//
// TWO COLUMNS, NOT A GRID OF TABLES (§5D). Until 2026-09-20 this was a
//   `GridView` of one card per TABLE, which answered "which table is busy?" —
//   a floor-plan question the floor plan already answers. The bar's question is
//   "what do I make next, and what is waiting to be run out?", so the board is
//   now two columns of TICKETS:
//     · LEFT  "On the bar"        — newest last, so the longest wait is on top.
//     · RIGHT "Ready — run it out" — on the green set (#1E2A14 · #7FA05E ·
//                                    #C5E0A4).
//   The late ticket sits on the darkest alarm ground (#3A140E) inside a 2 px
//   #C0392B border AND says "Waiting 14 minutes" in words, because §9 forbids
//   colour as the only carrier of a state.
//
// A TICKET IS A ROUND, NOT A TAB (§6, §7). `cafe_rounds` is what the wall wants
//   to read and `20260920_cafe_rounds.sql` is NOT applied, so `CafeReads`
//   answers "unavailable" and the board falls back to ONE ticket per open tab —
//   exactly what this screen showed before. A fallback ticket prints NO round
//   number and NO QR chip: neither is recorded, and neither may be guessed. The
//   rule lives in `wall_tickets.dart`, which has no Flutter in it and is
//   `dart run`-checkable (pos report 2026-09-20).
//
// NOTHING LEAVES THIS BOARD BY ITSELF (§7, §12.7). "The wall clears a ticket
//   only on a human tap on the floor plan or the till." No timer, no age, no
//   expiry removes a ticket. A served round (`pos_set_round_state`, the floor's
//   "Mark served"), a cancelled round, and a tab closed at the till are the only
//   three ways a ticket goes away, and all three are someone's finger on
//   another screen.
//
//   ⚠ BEHAVIOUR REMOVED 2026-09-20, deliberately. The old board carried
//   READY / PREPARING / CLEAR buttons per card and a long-press status sheet,
//   which cleared a ticket by a tap ON THE WALL. That fails §12.7 as written,
//   and §5D's own build note — "needs no input device; assume no keyboard, no
//   pointer, and a display that is never touched" — says the same thing twice.
//   Both are gone. The status path they used is untouched and still live on the
//   floor plan and the till (`CoffeeShopService.updateOrderStatus` →
//   `pos_set_order_status`, with its PGRST202/PGRST203/42883 fallback), and
//   [posOrderStatusErrorMessage] below is unchanged because
//   `cafe/cafe_table_detail.dart` maps its refusals through it.
//
// OWN-WORLD — WHY THIS ONE IS FIXED DARK. Every other café surface is the warm
//   palette (`CafePalette.warm`). This one is `CafePalette.wall`, the inverted
//   set the spec writes for it (§3.1 "Wall set"), in BOTH app themes: the board
//   is mounted, not held, so "follows the theme" here means "whatever the last
//   person left it on"; a kitchen pass is dim and a full-screen white page at
//   02:00 is a lamp. The whole subtree is wrapped in [CafeSurface] so that
//   descendants built from `colorScheme` — dialogs, snackbars — land
//   light-on-dark in a light-theme app.
//
// THE STORE, PRESERVED. The board and its feed both read
//   `posActiveStoreIdProvider`: `currentStoreProvider` when a deep link or a
//   table QR set it, else the signed-in owner's own store. Gating on
//   `currentStoreProvider` alone showed "no store open" on the owner's path,
//   which nothing writes. That fallback is load-bearing and is unchanged.
//
// HONESTY — what this board shows and what it cannot.
//   · TABLE NUMBERS are a lookup (`tablesProvider`), never string surgery on
//     the uuid (pos map, known issue 23). A table with a ticket but no row
//     shows "Table without a number", never the uuid.
//   · LATENESS is the café's own rule, `stores.late_minutes`, 3–25, read
//     through `cafeShopSettingsProvider`. With the settings migration
//     unapplied the rule is UNKNOWN, and an unknown rule draws NO late state
//     at all — never a hard-coded 10 (`cafe_reads.dart` header). The old
//     board's 10/15/20-minute colour ladder was exactly that constant and is
//     gone with it.
//   · NO MONEY. The bar does not take payment (§2: cash at the counter), so no
//     price appears here at all.
//   · NO QUEUE POSITION AND NO ETA. Nothing this app stores could source
//     either, and §2 allows only elapsed counts of events that happened —
//     "sent 13:41", "waiting 14 minutes".
//
// THE FEED. `allActiveOrdersProvider` (store-scoped, owner fallback, already
//   drops completed/cancelled) joined with one `cafe_rounds` read per emission.
//   `tablePrioritiesProvider` is NO LONGER watched here: it runs a store-wide
//   order fetch and enrich once per table (known issue 19) and the only thing
//   this screen wanted from it was the table number, which `tablesProvider`
//   already carries.
//
// TWO CLOCKS, ON PURPOSE. The header clock ticks every second inside its own
//   widget, so a mounted board's seconds do not rebuild every ticket. The LATE
//   state recomputes on `cafeNowProvider`, the suite's shared 10 s tick, so the
//   wall, the floor and the table detail cannot disagree about who is late.
//
// SIZE. 1280 × 720 is the design canvas; nothing here is a fixed height (§10
//   names "wall ticket rows" in the list to relax). Each column is a list of
//   `ConstrainedBox(minHeight:)` tickets that grow with a long item name, a
//   raised text size or Arabic's taller line box. The column branch is on the
//   `LayoutBuilder`'s own constraints, never `MediaQuery`: a board rendered
//   inside a panel is measured by the panel. Below 900 the two columns stack.
//
// RTL. A list mirrors with the text direction like any other. Every inset is
//   `EdgeInsetsDirectional` and every alignment `AlignmentDirectional`; the big
//   table number sits on the reader's starting edge in both languages. Numerals
//   stay Western (`cafeNumerals`), including the clock.
//
// TYPE FLOOR, ENCODED. [_wallProse] applies the locale treatment first
//   (`AgoraTokens.arabic` drops 2 px) and THEN clamps the result up to
//   `CafeMetrics.wallMinTextSize`. That is why the Latin sizes below look one
//   step large: 19 is 17 in Arabic, which is the §5D item-line floor.
//
// BACKEND. Supabase throughout, whatever older comments in this folder say.

import 'dart:async';
// `FontFeature` (the clock's tabular figures — without them the digits change
// width as they change value and the line jitters on a screen nobody is
// touching) comes from `flutter/material.dart`, which re-exports `dart:ui`.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../Widgets/cafe_palette.dart';
import '../../Widgets/design_tokens.dart';
import '../../helpers/localization_helper.dart';
import '../../l10n/app_localizations.dart';
import '../../ui/checkout/checkout_data.dart' show latinInt;
import '../cafe/cafe_floor_core.dart';
import '../cafe/cafe_floor_parts.dart' show CafeSurface, cafeClockTime;
import '../cafe/cafe_floor_providers.dart'
    show cafeNowProvider, cafeReadsProvider, cafeShopSettingsProvider;
import '../models.dart';
import '../providerstable_providers.dart';
import '../servicescoffee_shop_service.dart'
    show PosOrderStatusBatchFailed, PosOrderStatusRejected;
import '../table_models.dart';
import 'wall_tickets.dart';

/// The words for a café status change that did not happen, shared by the floor
/// plan and the table detail (`cafe/cafe_table_detail.dart`).
///
/// A `pos_set_order_status` refusal is mapped by its code (the server's own
/// message is English only). A batch failure is read through its first error.
/// Anything else (a transport error, or a code a barista cannot reach:
/// `invalid_status`, `order_missing`, `not_cafe_order`, the internal failure)
/// gets [fallback], the calling screen's own "could not update".
///
/// It lives here rather than beside its callers because this file has held it
/// since the Wave B status switch and two screens import it by this path.
String posOrderStatusErrorMessage(
  AppLocalizations l10n,
  Object error, {
  required String fallback,
}) {
  final cause =
      error is PosOrderStatusBatchFailed ? error.firstError : error;
  if (cause is PosOrderStatusRejected) {
    switch (cause.code) {
      case 'order_finalized':
        return l10n.posStatusErrorClosed;
      case 'store_only':
      case 'unauthorized':
        return l10n.posStatusErrorStoreOnly;
    }
  }
  return fallback;
}

// ── Measurements ────────────────────────────────────────────────────────────
// Screen-specific, so private consts with their reasoning. The two the spec
// pins for every wall — the 15 px floor and the 46 px table number — are in
// `CafeMetrics`, because they are the suite's rule and not this file's taste.

/// The table number on a ticket. §5D allows 46–56; 50 sits in the middle and
/// leaves room for a two-character number ("12", "A4") at 1280 wide.
const double _wallTableNumberSize = 50;

/// An item line. 19 Latin → 17 Arabic, which is §5D's "item lines 17 px
/// minimum" in both builds.
const double _wallItemSize = 19;

/// Metadata: the round, the sent time, a modifier. 17 Latin → 15 Arabic, the
/// absolute floor.
const double _wallMetaSize = 17;

/// A column heading.
const double _wallHeadingSize = 26;

/// The header clock. Monospaced figures, because that is the whole point of
/// putting a clock on a wall.
const double _wallClockSize = 22;

/// The gap between the two columns, and the board's own inset.
const double _wallGutter = AgoraTokens.s18;

/// A ticket's minimum height — a MINIMUM, never a fixed height (§10).
const double _wallTicketMinHeight = 92;

/// The late ticket's border (§5D: 2 px, #C0392B).
const double _wallLateBorderWidth = 2;

/// The inverted set, fixed in both app themes. Read as a constant rather than
/// through `CafePalette.of(context)` because this screen has exactly one
/// palette and never inherits another; [CafeSurface] still puts it on the
/// [Theme] so descendants resolve against it.
const CafePalette _palette = CafePalette.wall;

/// Prose at [size], in the reader's script, never below the wall's floor.
///
/// `localizedStyle` runs FIRST (Arabic is 2 px smaller and 1.45 leading), then
/// the result is clamped up to `CafeMetrics.wallMinTextSize`. Doing it in that
/// order keeps Arabic's line box while making the 15 px floor unconditional.
TextStyle _wallProse(
  WidgetRef ref,
  double size, {
  required Color color,
  FontWeight weight = FontWeight.w600,
}) {
  final styled = ref.localizedStyle(
    TextStyle(fontSize: size, fontWeight: weight, height: 1.3),
  );
  final resolved = styled.fontSize ?? size;
  return styled.copyWith(
    color: color,
    fontSize: resolved < CafeMetrics.wallMinTextSize
        ? CafeMetrics.wallMinTextSize
        : resolved,
  );
}

/// A numeral at [size]: Western digits in both languages (§I), and never below
/// the wall's floor.
TextStyle _wallNumerals(
  double size, {
  required Color color,
  FontWeight weight = FontWeight.w900,
}) =>
    cafeNumerals(
      TextStyle(
        fontSize: size < CafeMetrics.wallMinTextSize
            ? CafeMetrics.wallMinTextSize
            : size,
        fontWeight: weight,
        height: 1,
        color: color,
      ),
    );

// ── The feed ────────────────────────────────────────────────────────────────

/// The board: every open ticket in the active store, split into two columns.
///
/// `allActiveOrdersProvider` resolves the store the same way it always has
/// (`posActiveStoreIdProvider`: the scanned store, else the owner's own) and
/// already drops completed, cancelled and delivering orders. Each emission is
/// joined with ONE `cafe_rounds` read; when that table is not applied the read
/// answers "unavailable" and every tab becomes a single ticket.
///
/// A future rather than a stream: it re-runs whenever the order stream emits,
/// and the screen keeps the previous board on screen while it does, so a wall
/// never blinks to a spinner on someone else's order.
final posWallTicketsProvider =
    FutureProvider.autoDispose<PosWallBoard>((ref) async {
  final orders = await ref.watch(allActiveOrdersProvider.future);
  if (orders.isEmpty) return PosWallBoard.empty;

  final reads = ref.watch(cafeReadsProvider);
  final roundsRead = await reads.roundsForOrders(
    <String>[for (final order in orders) order.id],
  );

  final tickets = <PosWallTicket>[];
  for (final order in orders) {
    tickets.addAll(
      posWallTicketsForTab(
        orderId: order.id,
        tableId: order.tableId,
        status: order.status,
        openedAt: order.createdAt,
        rounds: roundsRead.byOrder[order.id] ?? const <CafeRound>[],
        roundsAvailable: roundsRead.available,
        tabLines: _tabLines(order),
        note: order.notes,
      ),
    );
  }
  return posWallBoard(tickets);
});

/// The tab's own lines, for the fallback ticket. The same shape
/// `cafe_floor_providers.dart` builds, so the wall and the floor read one tab
/// the same way: `orders.items` is the bill on both write paths.
List<CafeRoundLine> _tabLines(Order order) => <CafeRoundLine>[
      for (final item in order.items)
        CafeRoundLine(
          productId: item.menuItemId.isEmpty ? null : item.menuItemId,
          name: item.name,
          quantity: item.quantity,
          unitPrice: item.basePrice,
          options: <CafeLineOption>[
            for (final entry
                in (item.customizations ?? const <String, String>{}).entries)
              CafeLineOption(kind: entry.key, name: entry.value),
          ],
        ),
    ];

// ── The screen ──────────────────────────────────────────────────────────────

/// The bar / pass display (spec §5D `#wall`).
class WallDisplayMode extends ConsumerWidget {
  const WallDisplayMode({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final storeIdAsync = ref.watch(posActiveStoreIdProvider);

    void leaveWallMode() =>
        ref.read(wallDisplayModeProvider.notifier).state = false;

    // PRESERVED: the back button leaves wall mode instead of popping the route.
    return CafeSurface(
      palette: _palette,
      child: WillPopScope(
        onWillPop: () async {
          leaveWallMode();
          return false;
        },
        child: Scaffold(
          backgroundColor: _palette.page,
          appBar: _appBar(context, ref, l10n, onLeave: leaveWallMode),
          // Resolving the store is a round trip for an owner, so it waits
          // rather than flashing "no store open" first.
          body: storeIdAsync.when(
            data: (storeId) => storeId == null
                ? _NoStoreOpen(onLeave: leaveWallMode)
                : _WallBody(storeId: storeId),
            loading: () => const _Waiting(),
            error: (_, __) => _Message(text: l10n.posFloorOrdersFailed),
          ),
        ),
      ),
    );
  }

  PreferredSizeWidget _appBar(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n, {
    required VoidCallback onLeave,
  }) {
    return AppBar(
      backgroundColor: _palette.page,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      titleSpacing: _wallGutter,
      title: Row(
        children: <Widget>[
          Flexible(
            child: Text(
              l10n.posWallTitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: _wallProse(
                ref,
                _wallHeadingSize,
                color: _palette.ink,
                weight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: AgoraTokens.s16),
          const _WallClock(),
        ],
      ),
      actions: <Widget>[
        // PRESERVED: refresh invalidates the feeds this board reads.
        IconButton(
          icon: Icon(Icons.refresh, color: _palette.ink),
          iconSize: AgoraTokens.icon24,
          tooltip: l10n.refresh,
          onPressed: () {
            ref.invalidate(allActiveOrdersProvider);
            ref.invalidate(posWallTicketsProvider);
            ref.invalidate(tablesProvider);
          },
        ),
        // PRESERVED: close leaves wall mode. These two are board CHROME, not a
        // ticket action: §12.7 governs what clears a TICKET, and neither of
        // these touches one.
        IconButton(
          icon: Icon(Icons.close, color: _palette.ink),
          iconSize: AgoraTokens.icon24,
          tooltip: l10n.posWallBack,
          onPressed: onLeave,
        ),
        const SizedBox(width: AgoraTokens.s10),
      ],
    );
  }
}

/// The header clock, with its own one-second timer.
///
/// Its own widget so a second's tick repaints six characters instead of every
/// ticket on the board.
class _WallClock extends StatefulWidget {
  const _WallClock();

  @override
  State<_WallClock> createState() => _WallClockState();
}

class _WallClockState extends State<_WallClock> {
  late Timer _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Western digits in both languages, and forced to 'en' so an Arabic reader
    // does not get Arabic-Indic figures on a wall clock.
    final now = DateFormat('HH:mm:ss', 'en').format(DateTime.now());
    return Text(
      now,
      style: _wallNumerals(_wallClockSize, color: _palette.amber).copyWith(
        fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
      ),
    );
  }
}

/// Everything below the header, once a store is known.
class _WallBody extends ConsumerWidget {
  const _WallBody({required this.storeId});

  final String storeId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;

    final boardAsync = ref.watch(posWallTicketsProvider);
    final settingsAsync = ref.watch(cafeShopSettingsProvider(storeId));
    final nowAsync = ref.watch(cafeNowProvider);
    final tablesAsync = ref.watch(tablesProvider);

    // The previous board stays up while the next one is fetched: a wall that
    // blinks to a spinner every time somebody else orders is unreadable.
    final board = boardAsync.valueOrNull;
    if (board == null) {
      return boardAsync.hasError
          ? _Message(text: l10n.posFloorOrdersFailed)
          : const _Waiting();
    }
    if (board.isEmpty) return const _AllCaughtUp();

    // ONE `now` for the whole board, so no two tickets disagree about a wait.
    final now = nowAsync.valueOrNull ?? DateTime.now();

    // Null whenever `stores.late_minutes` cannot be read. A null rule draws no
    // late state at all — never a default of 10 (`cafe_reads.dart`).
    final lateMinutes = settingsAsync.valueOrNull?.lateMinutes;

    // The numbers a wall is allowed to print. Absent while the tables load,
    // which is the honest answer.
    final numbers = <String, String>{
      for (final table
          in tablesAsync.valueOrNull ?? const <CoffeeShopTable>[])
        if (table.id.trim().isNotEmpty && table.tableNumber.trim().isNotEmpty)
          table.id: table.tableNumber.trim(),
    };

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= AgoraTokens.webBreakpoint;

        final onTheBar = _WallColumn(
          title: l10n.posWallOnTheBar,
          titleInk: _palette.ink,
          tickets: board.onTheBar,
          numbers: numbers,
          now: now,
          lateMinutes: lateMinutes,
          ready: false,
        );
        final ready = _WallColumn(
          title: l10n.posWallReadyRunItOut,
          titleInk: _palette.accent,
          tickets: board.ready,
          numbers: numbers,
          now: now,
          lateMinutes: lateMinutes,
          ready: true,
        );

        return Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            _wallGutter,
            0,
            _wallGutter,
            _wallGutter,
          ),
          child: wide
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Expanded(child: onTheBar),
                    const SizedBox(width: _wallGutter),
                    Expanded(child: ready),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Expanded(child: onTheBar),
                    const SizedBox(height: _wallGutter),
                    Expanded(child: ready),
                  ],
                ),
        );
      },
    );
  }
}

/// One column: its heading, its count, and its tickets in reading order.
class _WallColumn extends ConsumerWidget {
  const _WallColumn({
    required this.title,
    required this.titleInk,
    required this.tickets,
    required this.numbers,
    required this.now,
    required this.lateMinutes,
    required this.ready,
  });

  final String title;
  final Color titleInk;
  final List<PosWallTicket> tickets;
  final Map<String, String> numbers;
  final DateTime now;
  final int? lateMinutes;

  /// The right-hand column, on the green set.
  final bool ready;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Padding(
          padding: const EdgeInsetsDirectional.only(
            top: AgoraTokens.s10,
            bottom: AgoraTokens.s10,
          ),
          child: Row(
            children: <Widget>[
              Flexible(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _wallProse(
                    ref,
                    _wallHeadingSize,
                    color: titleInk,
                    weight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: AgoraTokens.s10),
              // A count, not a colour. Zero is drawn too: an empty column that
              // says 0 is a fact, an empty column that says nothing is a load.
              Text(
                latinInt(tickets.length),
                style: _wallNumerals(_wallHeadingSize, color: titleInk),
              ),
            ],
          ),
        ),
        Container(
          height: AgoraTokens.hairlineWidth,
          color: _palette.hairline(0.22),
        ),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsetsDirectional.only(top: AgoraTokens.s14),
            itemCount: tickets.length,
            separatorBuilder: (_, __) =>
                const SizedBox(height: AgoraTokens.s10),
            itemBuilder: (context, index) {
              final ticket = tickets[index];
              return _WallTicketCard(
                ticket: ticket,
                tableNumber: numbers[ticket.tableId],
                now: now,
                // The late flag is computed for EVERY unserved ticket,
                // including one that has been marked ready: suppressing a
                // twenty-minute wait because somebody tapped "ready" is the
                // one thing a wall exists to prevent. Only the left column
                // takes the alarm GROUND (§5D draws Ready in green); the words
                // are printed in both.
                isLate: cafeIsLate(
                  sentAt: ticket.sentAt,
                  lateMinutes: lateMinutes,
                  now: now,
                ),
                ready: ready,
              );
            },
          ),
        ),
      ],
    );
  }
}

/// How one ticket is painted. The three grounds §5D names, and nothing else.
class _TicketSkin {
  const _TicketSkin({
    required this.ground,
    required this.border,
    required this.borderWidth,
    required this.ink,
    required this.inkSecondary,
  });

  final Color ground;
  final Color border;
  final double borderWidth;
  final Color ink;
  final Color inkSecondary;

  /// On the bar, nothing wrong: the page's own ground with a hairline, because
  /// the wall set gives card and page the same value (#1A1108) and §3.2 says
  /// cards are delineated by hairlines, never shadows.
  static _TicketSkin plain() => _TicketSkin(
        ground: _palette.card,
        border: _palette.hairline(0.22),
        borderWidth: AgoraTokens.hairlineWidth,
        ink: _palette.ink,
        inkSecondary: _palette.ink.withValues(alpha: 0.72),
      );

  /// Ready — run it out: #1E2A14 ground, #7FA05E and #C5E0A4 (§3.1 "Wall set").
  static _TicketSkin readyRun() => _TicketSkin(
        ground: _palette.available,
        border: _palette.accent.withValues(alpha: 0.55),
        borderWidth: AgoraTokens.hairlineWidth,
        ink: _palette.ink,
        inkSecondary: _palette.availableInk,
      );

  /// Waiting too long: the darkest alarm ground (#3A140E) inside a 2 px
  /// #C0392B border (§5D). Not named `late`, which Dart reads as a modifier.
  static _TicketSkin waitingTooLong() => _TicketSkin(
        ground: _palette.alarm,
        border: _palette.alarmInkSecondary,
        borderWidth: _wallLateBorderWidth,
        ink: _palette.onAlarm,
        inkSecondary: _palette.onAlarm.withValues(alpha: 0.78),
      );
}

/// One ticket: a table number you can read at five metres, what was sent, and
/// how long ago.
class _WallTicketCard extends ConsumerWidget {
  const _WallTicketCard({
    required this.ticket,
    required this.tableNumber,
    required this.now,
    required this.isLate,
    required this.ready,
  });

  final PosWallTicket ticket;

  /// The number printed on the table, or null when the board cannot source it.
  final String? tableNumber;

  final DateTime now;
  final bool isLate;
  final bool ready;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;

    // The alarm ground belongs to the left column; a ready ticket keeps the
    // green set and still says its wait in words below.
    final skin = isLate && !ready
        ? _TicketSkin.waitingTooLong()
        : ready
            ? _TicketSkin.readyRun()
            : _TicketSkin.plain();

    final waited = cafeWaitedMinutes(ticket.sentAt, now);
    final roundNumber = ticket.printableRoundNumber;
    final note = ticket.note;

    final meta = <Widget>[
      // A round number ONLY when one is recorded. With `cafe_rounds`
      // unapplied every ticket is the whole tab and there is no round to name.
      if (roundNumber != null)
        Text(
          l10n.cafeRoundNumber(latinInt(roundNumber)),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: _wallProse(ref, _wallMetaSize, color: skin.inkSecondary),
        ),
      Text(
        l10n.cafeRoundSentAt(cafeClockTime(context, ticket.sentAt)),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: _wallProse(ref, _wallMetaSize, color: skin.inkSecondary),
      ),
      if (ticket.isFromQr) const _QrChip(),
    ];

    return Semantics(
      container: true,
      label: <String>[
        tableNumber == null
            ? l10n.posFloorUnnumbered
            : l10n.posFloorTableNumber(tableNumber!),
        if (isLate) l10n.cafeWaitingMinutes(waited, latinInt(waited)),
        if (ready) l10n.posStatusReady,
      ].join(' · '),
      child: Container(
        constraints: const BoxConstraints(minHeight: _wallTicketMinHeight),
        padding: const EdgeInsetsDirectional.all(AgoraTokens.s14),
        decoration: BoxDecoration(
          color: skin.ground,
          borderRadius: BorderRadius.circular(CafeMetrics.radiusCard),
          border: Border.all(color: skin.border, width: skin.borderWidth),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            // The table number, on the reader's starting edge in both scripts.
            ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 72, maxWidth: 168),
              child: tableNumber == null
                  // "Table without a number" is a sentence, not a numeral: it
                  // is drawn at prose size rather than blown up to 50 px.
                  ? Text(
                      l10n.posFloorUnnumbered,
                      maxLines: 2,
                      style: _wallProse(
                        ref,
                        _wallMetaSize,
                        color: skin.inkSecondary,
                      ),
                    )
                  : Text(
                      tableNumber!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _wallNumerals(
                        _wallTableNumberSize,
                        color: skin.ink,
                      ).copyWith(letterSpacing: -1),
                    ),
            ),
            const SizedBox(width: AgoraTokens.s14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  // Wrap, not Row: a round, a time and a chip in Arabic at a
                  // raised text size need a second line rather than a clip.
                  Wrap(
                    spacing: AgoraTokens.s10,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: meta,
                  ),
                  const SizedBox(height: 6),
                  _TicketLines(lines: ticket.lines, skin: skin),
                  if (note != null) ...<Widget>[
                    const SizedBox(height: 6),
                    _TicketNote(note: note, skin: skin),
                  ],
                  // NO INFORMATION BY COLOUR ALONE (§9): the late ticket says
                  // its wait in words, and says it on the green side too.
                  if (isLate) ...<Widget>[
                    const SizedBox(height: 6),
                    Text(
                      l10n.cafeWaitingMinutes(waited, latinInt(waited)),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _wallProse(
                        ref,
                        _wallItemSize,
                        color: ready ? _palette.amber : skin.ink,
                        weight: FontWeight.w800,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The lines on a ticket, quantity first.
class _TicketLines extends ConsumerWidget {
  const _TicketLines({required this.lines, required this.skin});

  final List<CafeRoundLine> lines;
  final _TicketSkin skin;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;

    if (lines.isEmpty) {
      return Text(
        l10n.posWallNoItems,
        style: _wallProse(ref, _wallMetaSize, color: skin.inkSecondary),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        for (final line in lines) _TicketLine(line: line, skin: skin),
      ],
    );
  }
}

class _TicketLine extends ConsumerWidget {
  const _TicketLine({required this.line, required this.skin});

  final CafeRoundLine line;
  final _TicketSkin skin;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final modifiers = <String>[
      for (final option in line.options)
        if (option.name.trim().isNotEmpty) option.name.trim(),
    ].join(' · ');

    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: 3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                '${latinInt(line.quantity)}×',
                style: _wallNumerals(_wallItemSize, color: skin.ink),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  line.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: _wallProse(
                    ref,
                    _wallItemSize,
                    color: skin.ink,
                    weight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          if (modifiers.isNotEmpty)
            Padding(
              padding: const EdgeInsetsDirectional.only(start: 34, top: 1),
              child: Text(
                modifiers,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: _wallProse(
                  ref,
                  _wallMetaSize,
                  color: skin.inkSecondary,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// The kitchen note — "the line that gets missed" (§5E), so it is ruled off
/// here the way the slip boxes it.
class _TicketNote extends ConsumerWidget {
  const _TicketNote({required this.note, required this.skin});

  final String note;
  final _TicketSkin skin;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;

    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(AgoraTokens.s10, 5, 8, 5),
      decoration: BoxDecoration(
        border: BorderDirectional(
          start: BorderSide(color: _palette.amber, width: 3),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            l10n.cafeSlipKitchenNote,
            style: _wallProse(
              ref,
              _wallMetaSize,
              color: _palette.amber,
              weight: FontWeight.w800,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              note,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: _wallProse(ref, _wallItemSize, color: skin.ink),
            ),
          ),
        ],
      ),
    );
  }
}

/// The amber "QR" chip a QR-sourced ticket carries (§5D).
///
/// The two letters are printed literally, in Roboto, because "QR" is written
/// QR in the Arabic strings too (`cafeOrderedByQr` is "طُلب عبر رمز QR"). The
/// SENTENCE is what a screen reader gets, through [Semantics].
class _QrChip extends StatelessWidget {
  const _QrChip();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Semantics(
      label: l10n.cafeOrderedByQr,
      child: Container(
        padding: const EdgeInsetsDirectional.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(
          color: _palette.amber.withValues(alpha: 0.18),
          borderRadius: BorderRadius.circular(CafeMetrics.radiusBadge),
          border: Border.all(
            color: _palette.amber.withValues(alpha: 0.7),
            width: AgoraTokens.hairlineWidth,
          ),
        ),
        child: Text(
          'QR',
          style: _wallNumerals(16, color: _palette.amber),
        ),
      ),
    );
  }
}

// ── Board-wide states ───────────────────────────────────────────────────────

/// Nothing waiting. Not an error and not an empty state — the state a bar
/// wants to be in. The icon and the words are §8's, verbatim.
class _AllCaughtUp extends ConsumerWidget {
  const _AllCaughtUp();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;

    return Center(
      child: Padding(
        padding: const EdgeInsetsDirectional.all(AgoraTokens.s26),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              Icons.check_circle_outline,
              size: AgoraTokens.logoTile76,
              color: _palette.accent,
            ),
            const SizedBox(height: AgoraTokens.s18),
            Text(
              l10n.posWallCaughtUp,
              textAlign: TextAlign.center,
              style: _wallProse(
                ref,
                34,
                color: _palette.ink,
                weight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              l10n.posNoActiveOrders,
              textAlign: TextAlign.center,
              style: _wallProse(
                ref,
                _wallItemSize,
                color: _palette.ink.withValues(alpha: 0.72),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// No store is open on this device.
///
/// Reached only when `posActiveStoreIdProvider` finds no store: nothing was
/// scanned and the signed-in account owns none. It says where a store comes
/// from instead of offering a button that only closes the board.
class _NoStoreOpen extends ConsumerWidget {
  const _NoStoreOpen({required this.onLeave});

  final VoidCallback onLeave;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;

    return Center(
      child: ConstrainedBox(
        constraints:
            const BoxConstraints(maxWidth: AgoraTokens.onboardingFormColumnMax),
        child: Padding(
          padding: const EdgeInsetsDirectional.all(AgoraTokens.s26),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(
                Icons.storefront_outlined,
                size: AgoraTokens.logoTile58,
                color: _palette.ink.withValues(alpha: 0.5),
              ),
              const SizedBox(height: AgoraTokens.s16),
              Text(
                l10n.posWallNoStore,
                textAlign: TextAlign.center,
                style: _wallProse(
                  ref,
                  _wallHeadingSize,
                  color: _palette.ink,
                  weight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                l10n.posWallNoStoreBody,
                textAlign: TextAlign.center,
                style: _wallProse(
                  ref,
                  _wallItemSize,
                  color: _palette.ink.withValues(alpha: 0.72),
                ),
              ),
              const SizedBox(height: AgoraTokens.s18),
              // PRESERVED: the only thing this button ever did was leave wall
              // mode. It says so.
              OutlinedButton(
                onPressed: onLeave,
                style: OutlinedButton.styleFrom(
                  foregroundColor: _palette.accent,
                  side: BorderSide(color: _palette.accent),
                  minimumSize: const Size(0, AgoraTokens.primaryButtonMin),
                  padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: AgoraTokens.s22,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(CafeMetrics.radiusCta),
                  ),
                ),
                child: Text(
                  l10n.posWallBack,
                  style: _wallProse(ref, _wallItemSize, color: _palette.accent),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Waiting extends StatelessWidget {
  const _Waiting();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: CircularProgressIndicator(color: _palette.accent),
    );
  }
}

class _Message extends ConsumerWidget {
  const _Message({required this.text});

  final String text;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Center(
      child: Padding(
        padding: const EdgeInsetsDirectional.all(AgoraTokens.s26),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: _wallProse(ref, _wallItemSize, color: _palette.ink),
        ),
      ),
    );
  }
}
