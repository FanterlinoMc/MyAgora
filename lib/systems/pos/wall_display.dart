// DIRECTION CONTRACT — the kitchen board (POS wall display)
//
// THERE IS NO SPEC SCREEN FOR THIS. The specification is 29 pages and exactly
//   26 screens (1a–1f, 2a–2i, 3a–3c, 4a–4h), all marketplace. None of them is
//   a point-of-sale screen. So this EXTENDS the design system rather than
//   transcribing a frame, and the rule it follows is the one the merchant
//   forms set: same tokens, same roles, same reasoning written down.
//
// THESIS: One board, read from across a room, that answers "what is late?"
//   before it answers anything else. The card's border carries the age of the
//   oldest order on that table; the items carry their own state; and the three
//   actions a cook actually takes sit at the bottom of the card they apply to.
//
// OWN-WORLD — WHY THIS ONE IS FIXED DARK. Every other screen the café side
//   owns (the floor grid, 2h, 3c) is themed app chrome and follows the
//   reader's light/dark choice. This one does not: it is SIGNAGE, and it is
//   painted on [AgoraTokens.pageDark] / [AgoraTokens.surfaceDark] with the
//   [AgoraTokens.ink] roles in BOTH themes, the same commitment screen 1a's
//   storefront band and the onboarding canvas make. Three reasons, all of them
//   about the room rather than the reader:
//     · It is mounted, not held. Nobody carrying a tray stops to switch a
//       wall-mounted tablet's theme, so "follows the theme" here means
//       "whatever the last person left it on".
//     · A kitchen pass is dim and a service counter is not. A full-screen
//       white page at 02:00 is a lamp; a dark board with high-contrast type is
//       readable at both ends of the day.
//     · The status colours that carry meaning at ten paces —
//       [AgoraTokens.movementUp] for ready, [AgoraTokens.accent] for in
//       progress, [AgoraTokens.inkDanger] for late — are all documented as
//       measured against a dark surface. On a light page they are pastel.
//   The whole subtree is wrapped in one dark [Theme] (see [_signageTheme]) so
//   that descendants built from `colorScheme` — `TimerBadge`, which is another
//   file, the confirm dialog, the status sheet, every snackbar — land
//   light-on-dark instead of dark-on-dark in a light-theme app.
//
// STAFF-FACING, NOT CUSTOMER-FACING. This board carries READY / PREPARING /
//   CLEAR buttons and a long-press that writes an order's status, so it is a
//   kitchen display a cook operates, not a pickup board a customer reads. It
//   deliberately draws NO queue position and NO estimated wait: neither is
//   derivable from anything this app stores. `orders` has a status ladder and
//   a `created_at`, and nothing anywhere records a prep time, a throughput or
//   a position in a queue. The elapsed timer is the one honest time signal
//   here and it is labelled as elapsed, never as "ready in". A genuine
//   customer-facing pickup board is a different screen and nobody has
//   specified it.
//
// HONESTY — what this board shows and what it cannot.
//   · TABLE NUMBERS. The previous version printed `Text('TABLE $tableId')`,
//     where `tableId` is the raw UUID key of the orders map — a 36-character
//     hex string on a wall. The number is sourceable: `tablePrioritiesProvider`
//     is already watched in the same build and carries every table's
//     `tableNumber`. It is resolved through [_tableNumbers]; a table with
//     orders but no matching row shows "Table without a number", never the
//     UUID and never an invented "?".
//   · THE STORE. The board and its feed both read `posActiveStoreIdProvider`
//     (`providerstable_providers.dart`): `currentStoreProvider` when a deep
//     link or a table QR's menu has set it, else the signed-in owner's own
//     store, the same `owner_id = auth.uid()` resolution the floor grid uses.
//     Until 2026-09-14 this screen gated on `currentStoreProvider` alone, and
//     nothing on the owner's path (/ManageTables → the wall-display toggle)
//     writes it, so an owner got "no store open" while the feed had a store.
//     The empty state is now reached only when neither source has a store. It
//     says what is missing instead of offering a button labelled "Open Table
//     Management" that only closed the board.
//   · MONEY goes through `MoneyText`, the one money widget this app has —
//     Western digits, weight 900, the currency word localised. The old code
//     printed `'$' + toStringAsFixed(2)`: dollars, in an Egyptian café.
//
// BACKEND. Supabase, throughout. `CoffeeShopService` and `TableService` both
//   talk to `supabase_flutter`; the `firestore_structure_v2.dart` sitting in
//   `lib/systems/` has zero referrers anywhere in `lib/`.
//
// BEHAVIOUR PRESERVED VERBATIM. The one-second clock timer; the back-button
//   interception that leaves wall mode rather than popping the route; the
//   refresh and close actions; the orders-by-table grouping; the fall-through
//   to occupied tables when there are no active orders; `_clearAllOrders`'
//   confirm-then-complete; the long-press item sheet and its four options.
//   CHANGED 2026-09-17 (Wave B, `pos_set_order_status`): the service now
//   throws when the server refuses a status change. `_updateAllOrdersStatus`
//   tries each order on its own, always invalidates the two feeds, and says
//   how many moved and why the rest did not; `_updateOrderStatus` shows the
//   refusal's words (`posOrderStatusErrorMessage`) instead of a flat failure.
//
// RTL. This is not a floor plan — `CoffeeShopTable` has a free-text `location`
//   from `metadata` and no coordinates, and the board groups by table with no
//   spatial model at all. So the reading order is LIST order, and a list
//   mirrors with the text direction like any other. Every inset is
//   `EdgeInsetsDirectional`, every alignment `AlignmentDirectional`. The
//   status stripe down a row's leading edge moves to the right in Arabic,
//   which is where a right-to-left reader's eye starts. Nothing here encodes a
//   seat map, so nothing is mirrored that shouldn't be.
//
// WIDTHS THIS WAS BUILT AGAINST. The branch is on the `LayoutBuilder`'s own
//   constraints, never `MediaQuery` — a board rendered inside a panel is
//   measured by the panel. A POS runs on a counter tablet in landscape, so
//   1280×800 and 1024×768 are the primary cases here, not the afterthought.
//   Page inset [AgoraTokens.mobilePageInset] (18), gap [AgoraTokens.s16].
//   1440: 1404 available → ceil(1404/440) = 4 columns → 339 each.
//   1280: 1244 → 3 columns → 404 each.   ← counter tablet, landscape
//   1024:  988 → 3 columns → 318.7 each. ← counter tablet, landscape
//    900:  864 → 2 columns → 424 each.
//    899: the single-column composition, one card per row at 863.
//    424: 388.   320: 284.
//   The card footer is the row that decides this. Three actions in a [Wrap],
//   not a `Row`, and no fixed height on it: at the narrowest wide column
//   (318.7 → 294.7 inside the 12 padding) "READY · PREPARING · CLEAR" needs
//   ~298 in English and wraps to two rows; at a 1.3 text scale it wraps to two
//   there and three at 320. The old code put them in `Row(spaceEvenly)` inside
//   a hard `SizedBox(height: 40)`, which cannot wrap and cannot grow — that
//   was a guaranteed overflow on every counter tablet, in both languages.
//   Card height is a fixed `mainAxisExtent` with the item list `Expanded`
//   inside a scroll view, so a card that grows its footer shortens its list
//   rather than overflowing.

import 'dart:async';
// `FontFeature` (used for the clock's tabular figures — without them the digits
// change width as they change value and the whole line jitters on a mounted
// screen nobody is touching) comes from `flutter/material.dart`, which
// re-exports it via `dart:ui`. It does not need its own import.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../Widgets/design_tokens.dart';
import '../../helpers/localization_helper.dart';
import '../../l10n/app_localizations.dart';
import '../../ui/checkout/checkout_data.dart' show latinInt;
import '../../ui/checkout/widgets/money_text.dart';
import '../models.dart';
import '../providers.dart';
import '../providerstable_providers.dart';
import '../servicescoffee_shop_service.dart'
    show PosOrderStatusBatchFailed, PosOrderStatusRejected;
import 'timer_badge.dart';

/// The words for a café status change that did not happen, shared by this
/// board and the floor grid (`table_management_grid.dart`).
///
/// A `pos_set_order_status` refusal is mapped by its code (the server's own
/// message is English only). A batch failure is read through its first error.
/// Anything else (a transport error, or a code a barista cannot reach from
/// these buttons: `invalid_status`, `order_missing`, `not_cafe_order`, the
/// internal failure) gets [fallback], the screen's own "could not update".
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
// Screen-specific, so private consts with their reasoning rather than entries
// in `AgoraTokens` — nothing here is a measurement a second screen would want.
// Every other number on this board comes from the token file.

/// The widest a table card may grow before the grid adds a column.
///
/// A card carries a table's whole open ticket — its heading, an elapsed timer,
/// a status summary and a line per item — so it wants width. Past ~440 the
/// item rows become a short label stranded against a distant price, which is
/// the opposite of readable at ten paces.
const double _cardMaxExtent = 440;

/// Card height above the breakpoint, and below it.
///
/// Fixed rather than an aspect ratio so the height does not swing with the
/// column count: at 1440 an aspect-ratio card would be 283 tall and at 900 it
/// would be 353, for no reason a cook could name. The narrow board's card is
/// taller because its footer wraps to more rows.
const double _cardExtentWide = 340;
const double _cardExtentNarrow = 380;

/// The stripe down a row's leading edge that carries that item's state.
const double _itemStripeWidth = 4;

/// The clock in the app bar. Monospaced so the digits do not dance each
/// second, which is the whole point of putting a clock on a wall.
const double _clockSize = 17;

/// Kitchen Display System (KDS) / Wall Display Mode.
///
/// Optimised for a screen read across a room. See the DIRECTION CONTRACT above
/// for why this one surface is fixed dark in both themes.
class WallDisplayMode extends ConsumerStatefulWidget {
  const WallDisplayMode({super.key});

  @override
  ConsumerState<WallDisplayMode> createState() => _WallDisplayModeState();
}

class _WallDisplayModeState extends ConsumerState<WallDisplayMode> {
  late Timer _clockTimer;

  @override
  void initState() {
    super.initState();
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _clockTimer.cancel();
    super.dispose();
  }

  /// The dark surface this board is painted on, in both themes.
  ///
  /// Built from the ambient theme rather than `ThemeData.dark()` so the app's
  /// own typography — Alexandria under an Arabic locale — survives; only the
  /// colour roles are replaced. This exists so that descendants which read
  /// `colorScheme` or `textTheme` and are not this file's to edit — `TimerBadge`
  /// above all, plus the confirm dialog, the status sheet and every snackbar
  /// routed from here — resolve against dark instead of rendering dark-on-dark
  /// for a reader whose app is in light mode.
  ThemeData _signageTheme(ThemeData ambient) {
    const scheme = ColorScheme(
      brightness: Brightness.dark,
      primary: AgoraTokens.accent,
      onPrimary: AgoraTokens.onAccent,
      secondary: AgoraTokens.accent,
      onSecondary: AgoraTokens.onAccent,
      error: AgoraTokens.inkDanger,
      onError: AgoraTokens.navy,
      surface: AgoraTokens.surfaceDark,
      onSurface: AgoraTokens.ink,
      onSurfaceVariant: AgoraTokens.inkMuted,
      outline: AgoraTokens.inkFaint,
      surfaceContainerHighest: AgoraTokens.surfaceDark,
    );

    return ambient.copyWith(
      brightness: Brightness.dark,
      colorScheme: scheme,
      scaffoldBackgroundColor: AgoraTokens.pageDark,
      canvasColor: AgoraTokens.pageDark,
      dividerColor: AgoraTokens.hairline,
      iconTheme: const IconThemeData(color: AgoraTokens.ink),
      textTheme: ambient.textTheme.apply(
        bodyColor: AgoraTokens.ink,
        displayColor: AgoraTokens.ink,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    // The store the feed itself resolved: the scanned store, else the owner's
    // own. Gating on `currentStoreProvider` alone showed "no store open" on the
    // owner's path (`/ManageTables` never writes it) while the feed had one.
    final storeIdAsync = ref.watch(posActiveStoreIdProvider);
    final allOrdersAsync = ref.watch(allActiveOrdersProvider);
    final prioritiesAsync = ref.watch(tablePrioritiesProvider);

    // Clock digits are Western in both languages, like every other numeral the
    // spec pins (`AgoraTokens.numerals`), and forced to the 'en' locale so an
    // Arabic reader does not get Arabic-Indic digits on a wall clock.
    final timeStr = DateFormat('HH:mm:ss', 'en').format(DateTime.now());

    // PRESERVED: the back button leaves wall mode instead of popping the route.
    return Theme(
      data: _signageTheme(Theme.of(context)),
      child: WillPopScope(
        onWillPop: () async {
          ref.read(wallDisplayModeProvider.notifier).state = false;
          return false;
        },
        child: Scaffold(
          backgroundColor: AgoraTokens.pageDark,
          appBar: _buildAppBar(l10n, timeStr, allOrdersAsync),
          // Resolving is a round trip for an owner, so it waits rather than
          // flashing "no store open" first.
          body: storeIdAsync.when(
            data: (storeId) => storeId == null
                ? _NoStoreOpen(
                    onLeave: () => ref
                        .read(wallDisplayModeProvider.notifier)
                        .state = false,
                  )
                : allOrdersAsync.when(
                    data: (orders) => _buildBoard(orders, prioritiesAsync),
                    loading: () => const _Waiting(),
                    error: (_, __) =>
                        _Message(text: l10n.posFloorOrdersFailed),
                  ),
            loading: () => const _Waiting(),
            error: (_, __) => _Message(text: l10n.posFloorOrdersFailed),
          ),
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(
    AppLocalizations l10n,
    String timeStr,
    AsyncValue<List<Order>> allOrdersAsync,
  ) {
    return AppBar(
      backgroundColor: AgoraTokens.surfaceDark,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      titleSpacing: AgoraTokens.mobilePageInset,
      title: Row(
        children: <Widget>[
          Flexible(
            child: Text(
              l10n.posWallTitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: ref
                  .localizedStyle(AgoraTokens.title20)
                  .copyWith(color: AgoraTokens.ink),
            ),
          ),
          const SizedBox(width: AgoraTokens.s16),
          Text(
            timeStr,
            style: AgoraTokens.numerals(
              const TextStyle(
                fontSize: _clockSize,
                fontWeight: FontWeight.w900,
                height: 1,
                fontFeatures: <FontFeature>[FontFeature.tabularFigures()],
              ),
            ).copyWith(color: AgoraTokens.inkMuted),
          ),
          const SizedBox(width: AgoraTokens.s14),
          Flexible(child: _OpenCount(ordersAsync: allOrdersAsync)),
        ],
      ),
      actions: <Widget>[
        // PRESERVED: refresh invalidates both feeds this board reads.
        IconButton(
          icon: const Icon(Icons.refresh, color: AgoraTokens.ink),
          tooltip: l10n.refresh,
          onPressed: () {
            ref.invalidate(allActiveOrdersProvider);
            ref.invalidate(tablePrioritiesProvider);
          },
        ),
        // PRESERVED: close leaves wall mode.
        IconButton(
          icon: const Icon(Icons.close, color: AgoraTokens.ink),
          tooltip: l10n.posWallBack,
          onPressed: () =>
              ref.read(wallDisplayModeProvider.notifier).state = false,
        ),
        const SizedBox(width: AgoraTokens.s10),
      ],
    );
  }

  /// PRESERVED: the two-step fall-through. Active orders first; with none,
  /// the occupied tables; with neither, "all caught up".
  Widget _buildBoard(
    List<Order> orders,
    AsyncValue<List<TablePriority>> prioritiesAsync,
  ) {
    final l10n = AppLocalizations.of(context)!;

    if (orders.isEmpty) {
      return prioritiesAsync.when(
        data: (priorities) {
          final occupied =
              priorities.where((p) => p.table.status == 'occupied').toList();
          if (occupied.isEmpty) return const _AllCaughtUp();
          return _Board(
            itemCount: occupied.length,
            itemBuilder: (_, i) => _QuietTableCard(priority: occupied[i]),
          );
        },
        loading: () => const _Waiting(),
        error: (_, __) => _Message(text: l10n.posFloorLoadFailed),
      );
    }

    // PRESERVED: grouping by table id, insertion-ordered.
    final tableMap = <String, List<Order>>{};
    for (final o in orders) {
      tableMap.putIfAbsent(o.tableId, () => []).add(o);
    }

    // The numbers a wall is allowed to print. A table with orders but no row
    // here gets no number at all — never its UUID.
    final numbers = _tableNumbers(prioritiesAsync);

    return _Board(
      itemCount: tableMap.length,
      itemBuilder: (_, i) {
        final tableId = tableMap.keys.elementAt(i);
        return _TicketCard(
          tableNumber: numbers[tableId],
          orders: tableMap[tableId]!,
          onMarkAll: (status) =>
              _updateAllOrdersStatus(context, tableMap[tableId]!, status),
          onClearAll: () => _clearAllOrders(context, tableMap[tableId]!),
          onItemActions: (orderId, status) =>
              _showItemActions(context, orderId, status),
        );
      },
    );
  }

  /// table id → the number printed on that table, from the priorities feed.
  ///
  /// Empty while priorities are loading or errored, which is the honest
  /// answer: a board that does not yet know a table's number says so by
  /// omitting it.
  Map<String, String> _tableNumbers(
    AsyncValue<List<TablePriority>> prioritiesAsync,
  ) {
    final rows = prioritiesAsync.valueOrNull;
    if (rows == null) return const <String, String>{};
    return <String, String>{
      for (final p in rows)
        if (p.table.id.isNotEmpty && p.table.tableNumber.isNotEmpty)
          p.table.id: p.table.tableNumber,
    };
  }

  // ───────────────────────── ORDER MANAGEMENT ─────────────────────────
  // Every write path below is verbatim: the same service, the same arguments,
  // the same invalidations, in the same order. Only the messages are localised
  // and the snackbars repainted for the dark board.

  Future<void> _updateAllOrdersStatus(
    BuildContext context,
    List<Order> orders,
    String status,
  ) async {
    final l10n = AppLocalizations.of(context)!;
    final service = ref.read(coffeeShopServiceProvider);

    // Each order on its own: one refused order (say, closed at the till a
    // moment ago) does not stop the others, and the barista is told how many
    // moved. The service throws on a refusal, so a refused order never counts
    // and never frees its table.
    var done = 0;
    Object? firstError;
    for (final order in orders) {
      try {
        await service.updateOrderStatus(order.id, status);
        done++;
      } catch (e) {
        firstError ??= e;
      }
    }

    // Outside any try: the orders that did move must leave the board even
    // when others were refused. (`ref` is unusable once the board is gone.)
    if (!mounted) return;
    ref.invalidate(allActiveOrdersProvider);
    ref.invalidate(tablePrioritiesProvider);

    if (firstError == null) {
      _say(
        l10n.posWallMarked(
          latinInt(orders.length),
          _statusWord(l10n, status),
        ),
      );
      return;
    }
    final reason = posOrderStatusErrorMessage(
      l10n,
      firstError,
      fallback: l10n.posWallUpdateFailed,
    );
    if (done == 0) {
      _say(reason, bad: true);
    } else {
      _say(
        l10n.posWallMarkedPartial(
          latinInt(done),
          latinInt(orders.length),
          _statusWord(l10n, status),
          reason,
        ),
        bad: true,
      );
    }
  }

  Future<void> _clearAllOrders(
    BuildContext context,
    List<Order> orders,
  ) async {
    final l10n = AppLocalizations.of(context)!;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AgoraTokens.surfaceDark,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AgoraTokens.r18),
        ),
        title: Text(
          l10n.posWallClearTitle,
          style: ref
              .localizedStyle(AgoraTokens.title17)
              .copyWith(color: AgoraTokens.ink),
        ),
        content: Text(
          l10n.posWallClearBody(latinInt(orders.length)),
          style: ref
              .localizedStyle(AgoraTokens.body135)
              .copyWith(color: AgoraTokens.inkMuted),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            style: TextButton.styleFrom(foregroundColor: AgoraTokens.inkMuted),
            child: Text(l10n.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: AgoraTokens.inkDanger),
            child: Text(l10n.posClear),
          ),
        ],
      ),
    );

    // PRESERVED: confirm, then the same completion path as any other status.
    if (confirmed == true) {
      await _updateAllOrdersStatus(context, orders, 'completed');
    }
  }

  /// PRESERVED: long-press an item row to move its whole order's status.
  void _showItemActions(BuildContext context, String orderId, String status) {
    final l10n = AppLocalizations.of(context)!;

    showModalBottomSheet<void>(
      isScrollControlled: true,
      context: context,
      backgroundColor: AgoraTokens.surfaceDark,
      shape: const RoundedRectangleBorder(
        borderRadius:
            BorderRadius.vertical(top: Radius.circular(AgoraTokens.sheetTopRadius)),
      ),
      builder: (ctx) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            AgoraTokens.s16,
            AgoraTokens.s14,
            AgoraTokens.s16,
            AgoraTokens.s16,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Align(
                alignment: AlignmentDirectional.center,
                child: Container(
                  width: AgoraTokens.sheetHandleWidth,
                  height: AgoraTokens.bar4,
                  decoration: BoxDecoration(
                    color: AgoraTokens.inkFaint,
                    borderRadius: BorderRadius.circular(AgoraTokens.r3),
                  ),
                ),
              ),
              const SizedBox(height: AgoraTokens.s16),
              Text(
                l10n.posWallOrderStatus,
                style: ref
                    .localizedStyle(AgoraTokens.title17)
                    .copyWith(color: AgoraTokens.ink),
              ),
              const SizedBox(height: AgoraTokens.s14),
              for (final value in const <String>[
                'pending',
                'preparing',
                'ready',
                'completed',
              ]) ...<Widget>[
                _StatusOption(
                  label: _statusWord(l10n, value),
                  tone: _statusTone(value),
                  selected: status == value,
                  // PRESERVED: the selected state is not re-tappable.
                  onTap: status == value
                      ? null
                      : () async {
                          Navigator.pop(ctx);
                          await _updateOrderStatus(orderId, value);
                        },
                ),
                const SizedBox(height: AgoraTokens.s10),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _updateOrderStatus(String orderId, String status) async {
    final l10n = AppLocalizations.of(context)!;
    try {
      final service = ref.read(coffeeShopServiceProvider);
      await service.updateOrderStatus(orderId, status);

      ref.invalidate(allActiveOrdersProvider);
      ref.invalidate(tablePrioritiesProvider);

      if (mounted) {
        _say(l10n.posFloorStatusUpdated(_statusWord(l10n, status)),
            short: true);
      }
    } catch (e) {
      // A refusal skips the invalidations and the "marked" message above.
      if (mounted) {
        _say(
          posOrderStatusErrorMessage(
            l10n,
            e,
            fallback: l10n.posFloorStatusFailed,
          ),
          bad: true,
        );
      }
    }
  }

  /// One snackbar shape for the board, painted for the dark surface.
  ///
  /// The old code passed `Colors.green` / `Colors.red` per call site; a
  /// message that succeeded and a message that failed are the accent and the
  /// danger role, which are the same two colours the rest of the board uses.
  void _say(String message, {bool bad = false, bool short = false}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: bad ? AgoraTokens.inkDanger : AgoraTokens.accent,
          duration: Duration(seconds: short ? 1 : 2),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AgoraTokens.r12),
          ),
          content: Text(
            message,
            style: ref
                .localizedStyle(AgoraTokens.label13)
                .copyWith(color: AgoraTokens.onAccent),
          ),
        ),
      );
  }
}

// ── Status vocabulary ───────────────────────────────────────────────────────

/// What an order's state is called, in the reader's language.
///
/// The raw column values ('pending', 'preparing', …) were printed uppercased
/// and untranslated. `toUpperCase()` is a no-op on Arabic anyway, so the caps
/// treatment is dropped rather than faked — these are words now, not shouting.
String _statusWord(AppLocalizations l10n, String status) {
  switch (status.toLowerCase()) {
    case 'pending':
      return l10n.pending;
    case 'preparing':
      return l10n.posStatusPreparing;
    case 'ready':
      return l10n.posStatusReady;
    case 'completed':
      return l10n.posStatusCompleted;
    case 'cancelled':
      return l10n.cancelled;
    default:
      return status;
  }
}

/// The colour an order's state wears on this board.
///
/// All four are tokens documented as measured against a dark signage surface,
/// which is the only reason this board can use colour as its primary signal at
/// all: `movementUp` is 4.6:1 on `surfaceDark`, `accent` 6.4:1, `inkMuted`
/// 5.4:1. A themed screen cannot borrow these — see the floor grid, which uses
/// `colorScheme` roles for the same states.
Color _statusTone(String status) {
  switch (status.toLowerCase()) {
    case 'ready':
      return AgoraTokens.movementUp;
    case 'preparing':
      return AgoraTokens.accent;
    case 'completed':
      return AgoraTokens.inkFaint;
    case 'cancelled':
      return AgoraTokens.inkDanger;
    case 'pending':
    default:
      return AgoraTokens.inkMuted;
  }
}

/// How late the oldest order on a table is, as a colour.
///
/// PRESERVED thresholds: 20 / 15 / 10 minutes. What changed is only that the
/// colours are the dark-surface tokens rather than `Colors.red` / `orange` /
/// `amber` / `grey` — at 10 and 15 minutes the old amber and orange were two
/// shades of the same warning and were not distinguishable at ten paces, so
/// the two middle steps now differ in weight as well as hue.
Color _ageTone(int minutes) {
  if (minutes >= 20) return AgoraTokens.inkDanger;
  if (minutes >= 15) return AgoraTokens.tierGold;
  if (minutes >= 10) return AgoraTokens.accent;
  return AgoraTokens.inkFaint;
}

// ── Board chrome ────────────────────────────────────────────────────────────

/// The grid every card sits in.
///
/// The column count comes from the `LayoutBuilder`'s own constraints, never
/// `MediaQuery`: a board rendered inside a panel should be measured by the
/// panel. See the widths block in the header.
class _Board extends StatelessWidget {
  final int itemCount;
  final Widget Function(BuildContext, int) itemBuilder;

  const _Board({required this.itemCount, required this.itemBuilder});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= AgoraTokens.webBreakpoint;
        return GridView.builder(
          padding: const EdgeInsetsDirectional.all(AgoraTokens.mobilePageInset),
          gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
            // Below the breakpoint this collapses to one card per row, which
            // is what a phone-width board wants; a `maxCrossAxisExtent` wider
            // than the viewport always yields a single column.
            maxCrossAxisExtent: wide ? _cardMaxExtent : double.infinity,
            mainAxisExtent: wide ? _cardExtentWide : _cardExtentNarrow,
            crossAxisSpacing: AgoraTokens.s16,
            mainAxisSpacing: AgoraTokens.s16,
          ),
          itemCount: itemCount,
          itemBuilder: itemBuilder,
        );
      },
    );
  }
}

/// A table's open ticket.
class _TicketCard extends ConsumerWidget {
  /// The number printed on the table, or null when the board cannot source it.
  final String? tableNumber;
  final List<Order> orders;
  final void Function(String status) onMarkAll;
  final VoidCallback onClearAll;
  final void Function(String orderId, String status) onItemActions;

  const _TicketCard({
    required this.tableNumber,
    required this.orders,
    required this.onMarkAll,
    required this.onClearAll,
    required this.onItemActions,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;

    // PRESERVED: the card's age is the oldest order on the table.
    final oldest =
        orders.reduce((a, b) => a.createdAt.isBefore(b.createdAt) ? a : b);
    final minutes = DateTime.now().difference(oldest.createdAt).inMinutes;
    final tone = _ageTone(minutes);

    // PRESERVED: totals and the status breakdown.
    final totalItems = orders.fold<int>(0, (sum, o) => sum + o.items.length);
    final statusCounts = <String, int>{};
    for (final order in orders) {
      statusCounts[order.status] = (statusCounts[order.status] ?? 0) + 1;
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        color: AgoraTokens.surfaceDark,
        border: Border.all(color: tone, width: 2),
        borderRadius: BorderRadius.circular(AgoraTokens.r14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          // Heading: which table, how big the ticket, how old.
          Container(
            padding: const EdgeInsetsDirectional.fromSTEB(
              AgoraTokens.s14,
              AgoraTokens.s10,
              AgoraTokens.s10,
              AgoraTokens.s10,
            ),
            decoration: BoxDecoration(
              color: tone.withOpacity(0.16),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(AgoraTokens.r13),
              ),
            ),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        tableNumber == null
                            ? l10n.posFloorUnnumbered
                            : l10n.posFloorTableNumber(tableNumber!),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: ref
                            .localizedStyle(AgoraTokens.title20)
                            .copyWith(color: AgoraTokens.ink),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        l10n.posWallTableSummary(
                          latinInt(orders.length),
                          latinInt(totalItems),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: ref
                            .localizedStyle(AgoraTokens.label115)
                            .copyWith(color: AgoraTokens.inkMuted),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AgoraTokens.s10),
                // PRESERVED: the live elapsed timer, from the oldest order.
                TimerBadge(start: oldest.createdAt),
              ],
            ),
          ),

          // The ticket itself.
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsetsDirectional.all(AgoraTokens.s10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  if (statusCounts.isNotEmpty) ...<Widget>[
                    _StatusSummary(counts: statusCounts),
                    const SizedBox(height: AgoraTokens.s10),
                  ],
                  _ItemList(orders: orders, onItemActions: onItemActions),
                ],
              ),
            ),
          ),

          // The three things a cook does to a whole table.
          Container(
            padding: const EdgeInsetsDirectional.all(AgoraTokens.s10),
            decoration: const BoxDecoration(
              border: BorderDirectional(
                top: BorderSide(
                  color: AgoraTokens.hairlineStrong,
                  width: AgoraTokens.hairlineWidth,
                ),
              ),
            ),
            // A `Wrap`, not a `Row`: three labelled actions do not fit one
            // line in a 294-wide column, and certainly not at a raised text
            // scale. See the widths block in the header.
            child: Wrap(
              spacing: AgoraTokens.s10,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: <Widget>[
                _CardAction(
                  label: l10n.posStatusReady,
                  icon: Icons.check_circle_outline,
                  tone: AgoraTokens.movementUp,
                  onPressed: () => onMarkAll('ready'),
                ),
                _CardAction(
                  label: l10n.posStatusPreparing,
                  icon: Icons.local_fire_department_outlined,
                  tone: AgoraTokens.accent,
                  onPressed: () => onMarkAll('preparing'),
                ),
                _CardAction(
                  label: l10n.posClear,
                  icon: Icons.done_all,
                  tone: AgoraTokens.inkDanger,
                  onPressed: onClearAll,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// One action on a ticket. Outlined rather than filled so three of them side
/// by side read as a set of choices and not as three competing alarms.
class _CardAction extends ConsumerWidget {
  final String label;
  final IconData icon;
  final Color tone;
  final VoidCallback onPressed;

  const _CardAction({
    required this.label,
    required this.icon,
    required this.tone,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: AgoraTokens.icon17),
      label: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: ref.localizedStyle(AgoraTokens.label125),
      ),
      style: OutlinedButton.styleFrom(
        foregroundColor: tone,
        backgroundColor: tone.withOpacity(0.12),
        side: BorderSide(color: tone.withOpacity(0.6), width: 1.5),
        // No fixed height: the label decides, so a raised text scale grows the
        // button instead of clipping it.
        minimumSize: const Size(0, AgoraTokens.secondaryButtonMin),
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: AgoraTokens.s10,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AgoraTokens.r10),
        ),
      ),
    );
  }
}

/// How many orders on this table sit in each state.
class _StatusSummary extends StatelessWidget {
  final Map<String, int> counts;

  const _StatusSummary({required this.counts});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    // PRESERVED: the same three states, in the same order, shown only when
    // the count is above zero.
    final badges = <Widget>[
      for (final status in const <String>['pending', 'preparing', 'ready'])
        if ((counts[status] ?? 0) > 0)
          _StatusBadge(
            label: _statusWord(l10n, status),
            count: counts[status]!,
            tone: _statusTone(status),
          ),
    ];

    if (badges.isEmpty) return const SizedBox.shrink();

    // Wraps rather than overflowing when three badges and an Arabic label
    // outgrow a narrow column.
    return Wrap(spacing: 6, runSpacing: 6, children: badges);
  }
}

class _StatusBadge extends ConsumerWidget {
  final String label;
  final int count;
  final Color tone;

  const _StatusBadge({
    required this.label,
    required this.count,
    required this.tone,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: AgoraTokens.s10,
        vertical: 4,
      ),
      decoration: BoxDecoration(
        color: tone.withOpacity(0.16),
        border: Border.all(color: tone.withOpacity(0.5)),
        borderRadius: BorderRadius.circular(AgoraTokens.r6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            latinInt(count),
            style: AgoraTokens.numerals(AgoraTokens.label13)
                .copyWith(color: tone),
          ),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style:
                  ref.localizedStyle(AgoraTokens.label115).copyWith(color: tone),
            ),
          ),
        ],
      ),
    );
  }
}

/// Every item on every order at this table, flattened.
class _ItemList extends StatelessWidget {
  final List<Order> orders;
  final void Function(String orderId, String status) onItemActions;

  const _ItemList({required this.orders, required this.onItemActions});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    // PRESERVED: the flatten, in order, keyed on order + cart item.
    final rows = <({CartItem item, String status, String orderId})>[];
    for (final order in orders) {
      for (final item in order.items) {
        rows.add((item: item, status: order.status, orderId: order.id));
      }
    }

    if (rows.isEmpty) {
      return Text(
        l10n.posWallNoItems,
        style: AgoraTokens.body125.copyWith(color: AgoraTokens.inkMuted),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        for (final row in rows)
          Padding(
            padding: const EdgeInsetsDirectional.only(bottom: 6),
            child: _ItemRow(
              item: row.item,
              status: row.status,
              // PRESERVED: long-press opens the status sheet for that order.
              onLongPress: () => onItemActions(row.orderId, row.status),
            ),
          ),
      ],
    );
  }
}

class _ItemRow extends ConsumerWidget {
  final CartItem item;
  final String status;
  final VoidCallback onLongPress;

  const _ItemRow({
    required this.item,
    required this.status,
    required this.onLongPress,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tone = _statusTone(status);
    final customisations = item.customizations;

    return GestureDetector(
      onLongPress: onLongPress,
      child: Container(
        decoration: BoxDecoration(
          color: AgoraTokens.pageDark,
          borderRadius: BorderRadius.circular(AgoraTokens.r8),
        ),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              // The state stripe. Directional, so it sits on the reader's
              // starting edge in both languages.
              Container(
                width: _itemStripeWidth,
                decoration: BoxDecoration(
                  color: tone,
                  // Directional: the stripe sits on the reader's starting
                  // edge, which `DecoratedBox` resolves from the ambient
                  // `Directionality` at paint time.
                  borderRadius: const BorderRadiusDirectional.horizontal(
                    start: Radius.circular(AgoraTokens.r8),
                  ),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(8, 7, 8, 7),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          // The quantity multiplier stays Western and Roboto,
                          // like every other numeral on this board.
                          Text(
                            '${latinInt(item.quantity)}×',
                            style: AgoraTokens.numerals(AgoraTokens.label13)
                                .copyWith(color: tone),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              item.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: ref
                                  .localizedStyle(AgoraTokens.label125)
                                  .copyWith(color: AgoraTokens.ink),
                            ),
                          ),
                          const SizedBox(width: 6),
                          MoneyText(
                            amount: item.total,
                            numeralStyle: AgoraTokens.numeral17,
                            currencyStyle: AgoraTokens.label11,
                            // MoneyText defaults to `colorScheme.onSurface`;
                            // pinned to ink so the figure survives a reader
                            // whose app is in light mode.
                            color: AgoraTokens.ink,
                          ),
                        ],
                      ),
                      if (customisations != null &&
                          customisations.isNotEmpty) ...<Widget>[
                        const SizedBox(height: 2),
                        Text(
                          customisations.values.join(' · '),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: ref
                              .localizedStyle(AgoraTokens.body125)
                              .copyWith(color: AgoraTokens.inkMuted),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// An occupied table with nothing on its ticket.
///
/// PRESERVED: this is the fall-through when there are no active orders at all
/// but tables are still marked occupied.
class _QuietTableCard extends ConsumerWidget {
  final TablePriority priority;

  const _QuietTableCard({required this.priority});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final table = priority.table;
    final capacity = table.capacity;

    return Container(
      padding: const EdgeInsetsDirectional.all(AgoraTokens.s16),
      decoration: BoxDecoration(
        color: AgoraTokens.surfaceDark,
        border: Border.all(color: AgoraTokens.hairlineStrong),
        borderRadius: BorderRadius.circular(AgoraTokens.r14),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: <Widget>[
          Icon(
            table.status == 'available'
                ? Icons.check_circle_outline
                : Icons.info_outline,
            size: AgoraTokens.icon24 * 1.5,
            color: table.status == 'available'
                ? AgoraTokens.movementUp
                : AgoraTokens.inkFaint,
          ),
          const SizedBox(height: AgoraTokens.s10),
          Text(
            table.tableNumber.isEmpty
                ? l10n.posFloorUnnumbered
                : l10n.posFloorTableNumber(table.tableNumber),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: ref
                .localizedStyle(AgoraTokens.title20)
                .copyWith(color: AgoraTokens.ink),
          ),
          const SizedBox(height: 4),
          Text(
            l10n.posNoActiveOrders,
            textAlign: TextAlign.center,
            style: ref
                .localizedStyle(AgoraTokens.body125)
                .copyWith(color: AgoraTokens.inkMuted),
          ),
          // PRESERVED: capacity only when the table actually records one.
          if (capacity != null) ...<Widget>[
            const SizedBox(height: 4),
            Text(
              l10n.posFloorSeatsCount(latinInt(capacity)),
              textAlign: TextAlign.center,
              style: ref
                  .localizedStyle(AgoraTokens.label115)
                  .copyWith(color: AgoraTokens.inkFaint),
            ),
          ],
        ],
      ),
    );
  }
}

/// How many orders are open, in the app bar.
class _OpenCount extends ConsumerWidget {
  final AsyncValue<List<Order>> ordersAsync;

  const _OpenCount({required this.ordersAsync});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;

    return ordersAsync.when(
      data: (orders) {
        final count = orders.length;
        // PRESERVED thresholds: above five is loud, above three is a warning.
        final tone = count > 5
            ? AgoraTokens.inkDanger
            : count > 3
                ? AgoraTokens.tierGold
                : AgoraTokens.movementUp;
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: 9,
              height: 9,
              decoration: BoxDecoration(color: tone, shape: BoxShape.circle),
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                l10n.posWallOpenCount(latinInt(count)),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: ref
                    .localizedStyle(AgoraTokens.label125)
                    .copyWith(color: AgoraTokens.ink),
              ),
            ),
          ],
        );
      },
      loading: () => const SizedBox(
        width: AgoraTokens.icon17,
        height: AgoraTokens.icon17,
        child: CircularProgressIndicator(
          strokeWidth: 2,
          color: AgoraTokens.inkMuted,
        ),
      ),
      error: (_, __) => Text(
        l10n.error,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AgoraTokens.label125.copyWith(color: AgoraTokens.inkDanger),
      ),
    );
  }
}

/// One choice in the long-press status sheet.
class _StatusOption extends ConsumerWidget {
  final String label;
  final Color tone;
  final bool selected;
  final VoidCallback? onTap;

  const _StatusOption({
    required this.label,
    required this.tone,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Material(
      color: selected ? tone.withOpacity(0.22) : Colors.transparent,
      borderRadius: BorderRadius.circular(AgoraTokens.r12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AgoraTokens.r12),
        child: Container(
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: AgoraTokens.s16,
            vertical: AgoraTokens.s14,
          ),
          decoration: BoxDecoration(
            border: Border.all(color: tone, width: selected ? 2 : 1),
            borderRadius: BorderRadius.circular(AgoraTokens.r12),
          ),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ref
                      .localizedStyle(
                        selected ? AgoraTokens.title15 : AgoraTokens.label13,
                      )
                      .copyWith(color: tone),
                ),
              ),
              if (selected)
                Icon(Icons.check_circle, size: AgoraTokens.icon19, color: tone),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Board-wide states ───────────────────────────────────────────────────────

/// No store is open on this device.
///
/// The honest version of what used to be "No store selected" above a button
/// labelled "Open Table Management" that only closed the board. It now says
/// where a store comes from. See the DIRECTION CONTRACT: this shows only when
/// `posActiveStoreIdProvider` finds no store, meaning nothing was scanned and
/// the signed-in account owns none.
class _NoStoreOpen extends ConsumerWidget {
  final VoidCallback onLeave;

  const _NoStoreOpen({required this.onLeave});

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
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              const Icon(
                Icons.storefront_outlined,
                size: AgoraTokens.logoTile58,
                color: AgoraTokens.inkFaint,
              ),
              const SizedBox(height: AgoraTokens.s16),
              Text(
                l10n.posWallNoStore,
                textAlign: TextAlign.center,
                style: ref
                    .localizedStyle(AgoraTokens.title17)
                    .copyWith(color: AgoraTokens.ink),
              ),
              const SizedBox(height: 6),
              Text(
                l10n.posWallNoStoreBody,
                textAlign: TextAlign.center,
                style: ref
                    .localizedStyle(AgoraTokens.body135)
                    .copyWith(color: AgoraTokens.inkMuted),
              ),
              const SizedBox(height: AgoraTokens.s18),
              // PRESERVED: the only thing this button ever did was leave wall
              // mode. It now says so.
              OutlinedButton(
                onPressed: onLeave,
                style: OutlinedButton.styleFrom(
                  foregroundColor: AgoraTokens.accent,
                  side: const BorderSide(color: AgoraTokens.accent),
                  minimumSize: const Size(0, AgoraTokens.primaryButtonMin),
                  padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: AgoraTokens.s22,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AgoraTokens.r12),
                  ),
                ),
                child: Text(
                  l10n.posWallBack,
                  style: ref.localizedStyle(AgoraTokens.label13),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Nothing waiting. Not an error and not an empty state — the state a kitchen
/// wants to be in.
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
            const Icon(
              Icons.check_circle_outline,
              size: AgoraTokens.logoTile76,
              color: AgoraTokens.movementUp,
            ),
            const SizedBox(height: AgoraTokens.s18),
            Text(
              l10n.posWallCaughtUp,
              textAlign: TextAlign.center,
              style: ref
                  .localizedStyle(AgoraTokens.displayMobile27)
                  .copyWith(color: AgoraTokens.ink),
            ),
            const SizedBox(height: 6),
            Text(
              l10n.posNoActiveOrders,
              textAlign: TextAlign.center,
              style: ref
                  .localizedStyle(AgoraTokens.body145)
                  .copyWith(color: AgoraTokens.inkMuted),
            ),
          ],
        ),
      ),
    );
  }
}

class _Waiting extends StatelessWidget {
  const _Waiting();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: CircularProgressIndicator(color: AgoraTokens.accent),
    );
  }
}

class _Message extends ConsumerWidget {
  final String text;

  const _Message({required this.text});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Center(
      child: Padding(
        padding: const EdgeInsetsDirectional.all(AgoraTokens.s26),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: ref
              .localizedStyle(AgoraTokens.body145)
              .copyWith(color: AgoraTokens.inkMuted),
        ),
      ),
    );
  }
}
