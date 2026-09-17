// DIRECTION CONTRACT — the café floor (POS table grid)
//
// THERE IS NO SPEC SCREEN FOR THIS. The specification is 29 pages and exactly
//   26 screens (1a–1f, 2a–2i, 3a–3c, 4a–4h), all marketplace. None of them is
//   a point-of-sale screen. So this EXTENDS the design system rather than
//   transcribing a frame, and it follows the rule the merchant forms set this
//   week: the same tokens, the same roles, and the reasoning written down.
//
// THESIS: "Who needs me next." A barista does not read a floor alphabetically;
//   they read it by urgency, which is exactly what `tablePrioritiesProvider`
//   already sorts by. So the loudest thing on the page is how long the oldest
//   table has been waiting, the second loudest is how many orders are open on
//   it, and the table's own number — the thing a list would lead with — is
//   just the label on the tile you press.
//
// OWN-WORLD: NONE. This is a MERCHANT TOOL, not signage, and it is themed app
//   chrome throughout: `colorScheme` roles, `AgoraTokens.hairlineOn(context)`,
//   `AgoraTokens.accentOn(context)`. It works in light and in dark, because a
//   counter tablet lives under café lighting that changes through the day and
//   the owner picks the theme. That is the deliberate opposite of the wall
//   display next door (`pos/wall_display.dart`), which is fixed dark in both
//   themes and says why in its own header. The two screens are one widget —
//   `ManageTablesV2` returns `WallDisplayMode()` when the mode provider is on
//   — and they are painted from two different palettes on purpose.
//   It follows screen 2h/3c (`ui/store/dash_bord.dart`,
//   `ui/store/web/dashboard_desktop_*.dart`) and the shared merchant parts in
//   `Widgets/Froms/merchant_form_parts.dart`, so the owner's four tools read
//   as one product.
//
// HONESTY — what this screen shows and what it cannot.
//   · Every figure comes from `tablePrioritiesProvider` / `tableStatsProvider`,
//     which derive from real `tables` and `orders` rows. Nothing is invented:
//     a table with no recorded `capacity` shows no seat count rather than a
//     zero, a table with no `location` shows no place, and the waiting time is
//     the real age of the oldest open order on that table.
//   · The priority bands (30 min or 3+ orders = urgent, 15 min or 2 = high,
//     5 min = medium) are `_calculatePriority` in
//     `providerstable_providers.dart`, unchanged. The banner says "30 minutes
//     or more" because that is literally the threshold, not a round number
//     chosen to sound urgent.
//   · MONEY goes through `MoneyText`, the one money widget this app has —
//     Western digits at weight 900, currency word localised. The old code
//     printed `'$' + toStringAsFixed(2)` in eight places: dollars, in an
//     Egyptian café, formatted a ninth different way from the rest of the app.
//
// BACKEND — Supabase, throughout. `TableService` and `CoffeeShopService` both
//   talk to `supabase_flutter`. The `firestore_structure_v2.dart` sitting
//   beside them in `lib/systems/` has ZERO referrers anywhere in `lib/` and is
//   dead weight, not a live backend. Two things found while reading the data
//   layer, reported rather than changed because they are not presentation:
//   · `providers.dart` declares `tablesProvider` as a `.family<…, String>`
//     that ignores its `storeId` argument entirely (`service.getTablesStream()`),
//     shadowing the real one in `providerstable_providers.dart`. That is why
//     this file has to import `providers.dart` with `hide tablesProvider` — a
//     live trap for whoever touches these imports next.
//   · `allActiveOrdersProvider` (the wall display's only feed) reads
//     `currentStoreProvider`, which nothing on the owner's path ever writes.
//     See the wall display's header; this grid is unaffected, because
//     `TableService.getTablesStream()` resolves the store from
//     `owner_id = auth.uid()` and asks no provider for it.
//
// BEHAVIOUR PRESERVED VERBATIM. Every table state transition, every order
//   status write, every provider invalidation and every navigation call is the
//   one that was here before, with the same arguments in the same order:
//   the wall-display toggle; `/CreateTables` push and `context.go` with the
//   table as `extra`; `TableService.deleteTable` / `updateTable(status:
//   'available')`; `CoffeeShopService.updateOrderStatus` / `clearTable` /
//   `splitOrder` / `assignWaiter` / `getActiveOrdersForTable` /
//   `getTableStream(...).first`; the "last order completed ⇒ free the table"
//   rule and its `tablesProvider` invalidation; the clear-table confirm and
//   its jump to the History tab. This is a till: a lost write is a lost sale,
//   so not one data path was rewritten. What changed is presentation only —
//   plus roughly 360 lines of DEAD code removed (see below).
//   CHANGED 2026-09-17 (Wave B): `updateOrderStatus` and `clearTable` now
//   throw when the server (`pos_set_order_status`) refuses a change, and
//   `clearTable` no longer frees the table unless every order closed. The two
//   catches show the refusal's words, and a partial clear refreshes the feeds.
//
// DEAD CODE REMOVED (proved by grep: declaration present, call sites zero):
//   · `_TableOrdersDialogState._buildPriorityAlertBanner` and
//     `._buildPriorityTableCard` — verbatim duplicates of `ManageTablesV2`'s
//     own, ~244 lines, sitting on the dialog's state class where nothing could
//     reach them. The duplicated card even had its `onTap` and both
//     `onPressed` handlers commented out, so it was a copy of a broken copy.
//   · `ManageTablesV2._showAssignDialog` (~26 lines) — superseded by the
//     inline dialog in the order card, never called.
//   · `_TableOrdersDialogState._buildOrderItemImage` (~61 lines) — never called.
//   · `_TableDetailsBottomSheet._buildInfoRow` (~27 lines) — never called.
//   Also dropped: this screen's use of `table_card.dart`. `TableStatsCard` and
//   `TableInfoCard` are painted from raw `Colors.green/orange/blue/red` and
//   `TableInfoCard` is shared with `table_page_v2.dart`, which another agent
//   owns, so the floor now draws its own stats band and its own table facts
//   rather than restyling a file it does not own. `TableCard` (the class) and
//   `TableStatsCard` are now instantiated NOWHERE in `lib/` — reported, not
//   deleted, because that file is not this screen's to delete.
//
// RTL — AND WHY THE "FLOOR PLAN" QUESTION HAS A BORING ANSWER. This is not a
//   floor plan and cannot become one: `CoffeeShopTable` carries a free-text
//   `location` lifted out of `metadata` and NO coordinates of any kind, so
//   there is no spatial model to mirror or to preserve. The order tables
//   appear in is `tablePrioritiesProvider`'s sort — urgency first, then table
//   number — which is a RANKING, not a seating arrangement. A ranking is a
//   list, and a list mirrors with the text direction like every other list in
//   this app: in Arabic the tiles fill right-to-left and the first tile is the
//   most urgent, still. Nothing a barista relies on is encoded in left-to-right
//   position, so mirroring costs them nothing. Every inset here is
//   `EdgeInsetsDirectional`, every alignment `AlignmentDirectional`, and the
//   only mirrored glyph is the disclosure chevron. Were a real seat map ever
//   built, it would need coordinates the schema does not have, and its
//   mirroring would be a genuine question; it is not one today, and drawing a
//   fake one would break the house rule.
//
// WIDTHS THIS WAS BUILT AGAINST. The branch is on the `LayoutBuilder`'s own
//   constraints, never `MediaQuery` — the same construction `dash_bord.dart`
//   uses, so a floor rendered inside a panel is measured by the panel. A POS
//   runs on a counter tablet in LANDSCAPE, which is the primary case here and
//   not an afterthought, unlike every other screen in this project.
//   Above [AgoraTokens.webBreakpoint] the tiles grid at
//   [AgoraTokens.webContentInset] (32) a side, gap [AgoraTokens.webGridGap]
//   (18), the column capped at [AgoraTokens.webSpineMax] (1376) and centred.
//   `SliverGridDelegateWithMaxCrossAxisExtent` takes
//   ceil(available / (320 + 18)) columns, so, available being the capped width
//   less both 32s:
//     1440: min(1440, 1376) − 64 = 1312 → 4 columns → 314.5 each.
//     1280: 1216 → 4 columns → 290.5 each.   ← counter tablet, landscape
//     1024:  960 → 3 columns → 308 each.     ← counter tablet, landscape
//      900:  836 → 3 columns → 266.7 each.   ← the narrowest tile of the four
//   Tile height is [_tileExtent] (186) MULTIPLIED BY the reader's text scale,
//   clamped to 1.6 — a fixed tile is the classic POS overflow, and the tile's
//   contents are all single-line. Budget inside 186 at scale 1.0: pad 14 +
//   header 29 + 8 + activity 29 + meta 19 + 10 + action 40 + pad 14 = 163,
//   leaving 23 of slack in the flexible gap. Arabic at scale 1.3 (the
//   `AgoraTokens.arabic` −2px/1.45-leading treatment applied): 14 + 30 + 8 +
//   28 + 18 + 10 + 44 + 14 = 166 against an extent that has itself grown to
//   242. The narrowest tile, 266.7 at 900, gives 238.7 inside its 14 padding:
//   "Table 12" at title17 is ~74, leaving 165 for the status pill, which needs
//   ~90 in English and ~76 in Arabic.
//   Below the breakpoint the mobile list is clamped to
//   [AgoraTokens.mobileFrame] (424) and centred, exactly as 2h and 2g clamp
//   theirs, at the 18 page inset:
//      899 → 424 column.   424 → 388 content.   320 → 284 content.
//   The orders dialog was a hard `SizedBox(width: double.maxFinite, height:
//   500)`. On 1024×768 landscape that leaves 736 of dialog box, of which the
//   title and actions take ~110 — 500 fits bare and does NOT fit at a raised
//   text scale. It is now sized from the `LayoutBuilder`'s own box: width
//   min(available, [AgoraTokens.webFormColumnMax] 700), height min(available,
//   620).

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../Widgets/adaptive_appbar.dart';
import '../Widgets/design_tokens.dart';
import '../helpers/localization_helper.dart';
import '../l10n/app_localizations.dart';
import '../ui/checkout/checkout_data.dart' show latinInt, localeCount;
import '../ui/checkout/widgets/money_text.dart';
import 'models.dart';
import 'pos/notification_panel.dart';
import 'pos/timer_badge.dart';
import 'pos/wall_display.dart';
import 'providers.dart' hide tablesProvider;
import 'providerstable_providers.dart';
import 'servicescoffee_shop_service.dart' show PosOrderStatusBatchFailed;
import 'table_models.dart';

// ── Measurements ────────────────────────────────────────────────────────────
// Screen-specific, so private consts carrying their own reasoning rather than
// entries in `AgoraTokens` — a floor tile is not a measurement a second screen
// would want, and `design_tokens.dart` is shared with three other agents this
// session. Every other number in this file comes from the token file.

/// The widest a floor tile may grow before the grid adds a column.
///
/// A tile carries a table number, a status, an elapsed timer and one action —
/// four short things. Past ~320 they stop being a dense board a barista scans
/// and become a row of cards with a lot of air, which is the layout this
/// screen replaced.
const double _tileMaxExtent = 320;

/// Tile height at text scale 1.0. Multiplied by the reader's scale (clamped at
/// [_tileExtentMaxScale]) rather than fixed, because every line inside it is
/// single-line and a fixed box is where POS grids overflow. See the widths
/// block in the header for the budget.
const double _tileExtent = 186;

/// Growth ceiling for [_tileExtent]. Past 1.6 a tile is taller than it is wide
/// and fewer than two rows fit a counter tablet, so the tile stops growing and
/// its own single-line ellipses take over.
const double _tileExtentMaxScale = 1.6;

/// The orders dialog's ceiling. Below this it takes whatever the box gives it.
const double _ordersDialogMaxHeight = 620;

/// Screen: the café floor. Returns the wall display instead when that mode is
/// on — the two are one screen in two modes, which is why they are one widget.
class ManageTablesV2 extends ConsumerWidget {
  const ManageTablesV2({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final wallDisplay = ref.watch(wallDisplayModeProvider);

    // PRESERVED: the mode switch, before anything else is read.
    if (wallDisplay) {
      return const WallDisplayMode();
    }

    final prioritiesAsync = ref.watch(tablePrioritiesProvider);
    final statsAsync = ref.watch(tableStatsProvider);

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      appBar: AdaptiveAppBar(
        title: Text(
          l10n.manageTables,
          style: ref
              .localizedStyle(AgoraTokens.title20)
              .copyWith(color: theme.colorScheme.onSurface),
        ),
        actions: <Widget>[
          // PRESERVED: the wall-display toggle, watched in its own Consumer so
          // flipping it does not rebuild the whole floor.
          Consumer(
            builder: (context, ref2, _) {
              final wall = ref2.watch(wallDisplayModeProvider);
              return IconButton(
                icon: Icon(wall ? Icons.tv : Icons.tv_off),
                tooltip: wall ? l10n.posFloorWallOff : l10n.posFloorWallOn,
                onPressed: () =>
                    ref2.read(wallDisplayModeProvider.notifier).state = !wall,
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.add),
            tooltip: l10n.posFloorAddTable,
            onPressed: () => context.push('/CreateTables'),
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: l10n.refresh,
            onPressed: () {
              // PRESERVED: both feeds, in this order.
              ref.invalidate(tablePrioritiesProvider);
              ref.invalidate(tableStatsProvider);
            },
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= AgoraTokens.webBreakpoint;
            final inset = wide
                ? AgoraTokens.webContentInset
                : AgoraTokens.mobilePageInset;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                // PRESERVED: the real-time POS alert strip, first on the page.
                const NotificationPanel(),

                _Centred(
                  wide: wide,
                  child: Padding(
                    padding: EdgeInsetsDirectional.fromSTEB(
                      inset,
                      AgoraTokens.s14,
                      inset,
                      0,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        // PRESERVED: stats above the board, nothing shown on
                        // error, a progress line while loading.
                        statsAsync.when(
                          data: (stats) => _FloorStats(stats: stats),
                          loading: () => const LinearProgressIndicator(
                            minHeight: AgoraTokens.bar4,
                          ),
                          error: (_, __) => const SizedBox.shrink(),
                        ),
                        // PRESERVED: the banner appears only when at least one
                        // table is in the urgent band.
                        prioritiesAsync.when(
                          data: (priorities) {
                            final urgent = priorities
                                .where((p) => p.priority == PriorityLevel.urgent)
                                .toList();
                            if (urgent.isEmpty) return const SizedBox.shrink();
                            return Padding(
                              padding: const EdgeInsetsDirectional.only(
                                top: AgoraTokens.s14,
                              ),
                              child: _UrgentBanner(urgent: urgent),
                            );
                          },
                          loading: () => const SizedBox.shrink(),
                          error: (_, __) => const SizedBox.shrink(),
                        ),
                      ],
                    ),
                  ),
                ),

                Expanded(
                  child: prioritiesAsync.when(
                    data: (priorities) => priorities.isEmpty
                        ? const _FloorEmpty()
                        : _Centred(
                            wide: wide,
                            child: wide
                                ? _TileBoard(priorities: priorities)
                                : _TableList(priorities: priorities),
                          ),
                    loading: () => const Center(
                      child: CircularProgressIndicator(),
                    ),
                    // PRESERVED: retry invalidates the priorities feed only.
                    error: (error, stack) => _FloorError(
                      onRetry: () => ref.invalidate(tablePrioritiesProvider),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// The spine. Above the breakpoint the board is centred and capped at
/// [AgoraTokens.webSpineMax]; below it the mobile composition is clamped to
/// [AgoraTokens.mobileFrame], exactly as screens 2h and 2g clamp theirs.
///
/// `SizedBox` still honours the incoming constraints, so the mobile clamp is
/// min(424, viewport) — a clamp on a wide phone, a no-op at 320.
class _Centred extends StatelessWidget {
  final bool wide;
  final Widget child;

  const _Centred({required this.wide, required this.child});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth:
              wide ? AgoraTokens.webSpineMax : AgoraTokens.mobileFrame.width,
        ),
        child: child,
      ),
    );
  }
}

// ── The board ───────────────────────────────────────────────────────────────

/// The counter-tablet composition: a dense grid of tiles, urgency first.
class _TileBoard extends StatelessWidget {
  final List<TablePriority> priorities;

  const _TileBoard({required this.priorities});

  @override
  Widget build(BuildContext context) {
    // Not a width branch — the tile's own contents grow with the reader's text
    // setting, and a fixed `mainAxisExtent` would clip them. Clamped so a very
    // large setting cannot leave fewer than two rows on a counter tablet.
    final scale = MediaQuery.textScalerOf(context)
        .scale(100)
        .clamp(100.0, 100.0 * _tileExtentMaxScale) /
        100.0;

    return GridView.builder(
      padding: EdgeInsetsDirectional.fromSTEB(
        AgoraTokens.webContentInset,
        AgoraTokens.s18,
        AgoraTokens.webContentInset,
        AgoraTokens.s26 + MediaQuery.paddingOf(context).bottom,
      ),
      gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: _tileMaxExtent,
        mainAxisExtent: _tileExtent * scale,
        crossAxisSpacing: AgoraTokens.webGridGap,
        mainAxisSpacing: AgoraTokens.webGridGap,
      ),
      itemCount: priorities.length,
      itemBuilder: (context, index) => _TableTile(priority: priorities[index]),
    );
  }
}

/// The phone composition: one roomier card per row.
class _TableList extends StatelessWidget {
  final List<TablePriority> priorities;

  const _TableList({required this.priorities});

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: EdgeInsetsDirectional.fromSTEB(
        AgoraTokens.mobilePageInset,
        AgoraTokens.s16,
        AgoraTokens.mobilePageInset,
        AgoraTokens.s26 + MediaQuery.paddingOf(context).bottom,
      ),
      itemCount: priorities.length,
      separatorBuilder: (_, __) => const SizedBox(height: AgoraTokens.s10),
      itemBuilder: (context, index) => _TableRow(priority: priorities[index]),
    );
  }
}

// ── Tiles and rows ──────────────────────────────────────────────────────────

/// One table, on a counter tablet.
class _TableTile extends ConsumerWidget {
  final TablePriority priority;

  const _TableTile({required this.priority});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final table = priority.table;
    final meta = _tableMeta(context, l10n, table);

    return Material(
      color: theme.colorScheme.surface,
      borderRadius: BorderRadius.circular(AgoraTokens.r14),
      child: InkWell(
        // PRESERVED: tapping a table opens its orders.
        onTap: () => _showTableOrders(context, ref, table),
        borderRadius: BorderRadius.circular(AgoraTokens.r14),
        child: Container(
          padding: const EdgeInsetsDirectional.all(AgoraTokens.s14),
          decoration: BoxDecoration(
            border: Border.all(
              color: AgoraTokens.hairlineOn(context),
              width: AgoraTokens.hairlineWidth,
            ),
            borderRadius: BorderRadius.circular(AgoraTokens.r14),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      _tableName(l10n, table),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ref
                          .localizedStyle(AgoraTokens.title17)
                          .copyWith(color: theme.colorScheme.onSurface),
                    ),
                  ),
                  const SizedBox(width: 6),
                  _StatusPill(status: table.status),
                ],
              ),
              const SizedBox(height: AgoraTokens.s10),
              _ActivityLine(priority: priority),
              const Spacer(),
              if (meta.isNotEmpty)
                Text(
                  meta,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ref
                      .localizedStyle(AgoraTokens.label115)
                      .copyWith(color: theme.colorScheme.onSurfaceVariant),
                ),
              const SizedBox(height: AgoraTokens.s10),
              _TileAction(priority: priority),
            ],
          ),
        ),
      ),
    );
  }
}

/// One table, on a phone.
class _TableRow extends ConsumerWidget {
  final TablePriority priority;

  const _TableRow({required this.priority});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final table = priority.table;
    final meta = _tableMeta(context, l10n, table);

    return Material(
      color: theme.colorScheme.surface,
      borderRadius: BorderRadius.circular(AgoraTokens.r14),
      child: InkWell(
        // PRESERVED: tapping a table opens its orders.
        onTap: () => _showTableOrders(context, ref, table),
        borderRadius: BorderRadius.circular(AgoraTokens.r14),
        child: Container(
          padding: const EdgeInsetsDirectional.all(AgoraTokens.s14),
          decoration: BoxDecoration(
            border: Border.all(
              color: AgoraTokens.hairlineOn(context),
              width: AgoraTokens.hairlineWidth,
            ),
            borderRadius: BorderRadius.circular(AgoraTokens.r14),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      _tableName(l10n, table),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ref
                          .localizedStyle(AgoraTokens.title17)
                          .copyWith(color: theme.colorScheme.onSurface),
                    ),
                  ),
                  const SizedBox(width: 6),
                  _StatusPill(status: table.status),
                ],
              ),
              const SizedBox(height: AgoraTokens.s10),
              _ActivityLine(priority: priority),
              if (meta.isNotEmpty) ...<Widget>[
                const SizedBox(height: 6),
                Text(
                  meta,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: ref
                      .localizedStyle(AgoraTokens.label115)
                      .copyWith(color: theme.colorScheme.onSurfaceVariant),
                ),
              ],
              const SizedBox(height: AgoraTokens.s10),
              Row(
                children: <Widget>[
                  Expanded(child: _TileAction(priority: priority)),
                  const SizedBox(width: AgoraTokens.s10),
                  // PRESERVED: the Details sheet.
                  _QuietAction(
                    label: l10n.details,
                    onPressed: () => _showTableDetails(context, ref, table),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// How long this table has been waiting, and how much is open on it.
///
/// The elapsed timer is the honest signal and it leads; the priority word
/// beside it is the band that timer falls in, not a second measurement.
class _ActivityLine extends ConsumerWidget {
  final TablePriority priority;

  const _ActivityLine({required this.priority});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final count = priority.activeOrdersCount;

    return Row(
      children: <Widget>[
        // PRESERVED: the live timer appears only when there is an order to
        // time. No orders means no clock, not a clock at zero.
        if (priority.oldestOrderTime != null) ...<Widget>[
          TimerBadge(start: priority.oldestOrderTime!),
          const SizedBox(width: 6),
        ],
        Flexible(
          child: Text(
            count > 0
                ? l10n.posFloorActiveCount(localeCount(context, count))
                : _priorityWord(l10n, priority),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: ref.localizedStyle(AgoraTokens.label125).copyWith(
                  color: count > 0
                      ? AgoraTokens.accentOn(context)
                      : theme.colorScheme.onSurfaceVariant,
                ),
          ),
        ),
      ],
    );
  }
}

/// The one thing a barista presses on a tile.
///
/// PRESERVED: an occupied table opens its orders; any other table opens its
/// details. Both were reachable before — this only makes the primary one the
/// full-width button rather than a text link beside it.
class _TileAction extends ConsumerWidget {
  final TablePriority priority;

  const _TileAction({required this.priority});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final table = priority.table;
    // The second clause is belt-and-braces: `_resolveEffectiveTableStatus`
    // already forces 'occupied' whenever a table has active orders, so it is
    // unreachable today. It is kept because this widget is handed a
    // `TablePriority` and does not own that rule, and a table with orders must
    // never render an action that hides them.
    final busy = table.status == 'occupied' || priority.activeOrdersCount > 0;

    if (!busy) {
      return _QuietAction(
        label: l10n.details,
        expand: true,
        onPressed: () => _showTableDetails(context, ref, table),
      );
    }

    // Full width: the primary action on a tile is the whole bottom of it, so a
    // barista does not have to aim. Inside the phone row it is already an
    // `Expanded` child, where infinity resolves to the flex share.
    return SizedBox(
      width: double.infinity,
      height: AgoraTokens.secondaryButtonMin,
      child: FilledButton(
        onPressed: () => _showTableOrders(context, ref, table),
        style: FilledButton.styleFrom(
          backgroundColor: AgoraTokens.accent,
          // Content on a filled accent surface is navy, never white — see
          // `AgoraTokens.onAccent`: white on #4FB8F0 measures 2.22:1.
          foregroundColor: AgoraTokens.onAccent,
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: AgoraTokens.s14,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AgoraTokens.r12),
          ),
        ),
        child: Text(
          l10n.posViewOrders,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: ref.localizedStyle(AgoraTokens.label13),
        ),
      ),
    );
  }
}

/// A secondary action: outlined, themed, never a bare `TextButton` whose
/// colour comes from wherever the theme left it.
class _QuietAction extends ConsumerWidget {
  final String label;
  final VoidCallback onPressed;
  final bool expand;

  const _QuietAction({
    required this.label,
    required this.onPressed,
    this.expand = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    final button = SizedBox(
      height: AgoraTokens.secondaryButtonMin,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: theme.colorScheme.onSurface,
          side: BorderSide(
            color: AgoraTokens.hairlineOn(context),
            width: AgoraTokens.hairlineWidth,
          ),
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: AgoraTokens.s14,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AgoraTokens.r12),
          ),
        ),
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: ref.localizedStyle(AgoraTokens.label13),
        ),
      ),
    );

    return expand ? SizedBox(width: double.infinity, child: button) : button;
  }
}

/// A table's state, as a pill.
///
/// Filled accent for occupied — the one state that needs someone — and
/// outlined for every other, which is the vocabulary screen 2f's order pill
/// already uses on a themed page. No raw `Colors.*`: the same five states drawn
/// in raw green/orange/blue/red were unreadable in dark and indistinguishable
/// from each other at a glance.
class _StatusPill extends ConsumerWidget {
  final String status;

  const _StatusPill({required this.status});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final normalised = status.toLowerCase();

    final Color foreground;
    final Color? fill;
    switch (normalised) {
      case 'occupied':
        foreground = AgoraTokens.onAccent;
        fill = AgoraTokens.accent;
        break;
      case 'out_of_order':
        foreground = theme.colorScheme.error;
        fill = null;
        break;
      case 'reserved':
        foreground = AgoraTokens.accentOn(context);
        fill = null;
        break;
      case 'available':
      default:
        foreground = theme.colorScheme.onSurfaceVariant;
        fill = null;
    }

    return Container(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: AgoraTokens.statusPillPadH,
        vertical: AgoraTokens.statusPillPadV,
      ),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(AgoraTokens.pill),
        border: fill == null
            ? Border.all(color: foreground, width: AgoraTokens.hairlineWidth)
            : null,
      ),
      child: Text(
        _tableStatusWord(l10n, normalised),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: ref
            .localizedStyle(AgoraTokens.label115)
            .copyWith(color: foreground),
      ),
    );
  }
}

// ── Stats, banner, empty and error ──────────────────────────────────────────

/// How the floor stands: how many tables in each state.
///
/// Replaces `TableStatsCard`. Every figure is a real count out of
/// `tableStatsProvider`; a state with no tables in it is still shown, because
/// "no tables are free" is exactly the fact an owner needs at a glance and an
/// absent tile would read as missing data instead.
class _FloorStats extends ConsumerWidget {
  final Map<String, int> stats;

  const _FloorStats({required this.stats});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;

    final tiles = <Widget>[
      _StatTile(label: l10n.available, value: stats['available'] ?? 0),
      _StatTile(label: l10n.occupied, value: stats['occupied'] ?? 0),
      _StatTile(label: l10n.reserved, value: stats['reserved'] ?? 0),
      // Only when it is true. A café with nothing broken should not be shown a
      // permanent "out of order: 0".
      if ((stats['out_of_order'] ?? 0) > 0)
        _StatTile(
          label: l10n.outOfOrder,
          value: stats['out_of_order']!,
          alarming: true,
        ),
    ];

    return Container(
      padding: const EdgeInsetsDirectional.all(AgoraTokens.statTilePad),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withOpacity(0.5),
        borderRadius: BorderRadius.circular(AgoraTokens.r13),
      ),
      // A `Row` of four tiles at 284 gives 65 each, which an Arabic label at a
      // raised text scale does not fit; a `Wrap` lets them go two-up instead of
      // overflowing.
      child: Wrap(
        spacing: AgoraTokens.s16,
        runSpacing: AgoraTokens.s10,
        children: tiles,
      ),
    );
  }
}

class _StatTile extends ConsumerWidget {
  final String label;
  final int value;
  final bool alarming;

  const _StatTile({
    required this.label,
    required this.value,
    this.alarming = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final tone = alarming
        ? theme.colorScheme.error
        : theme.colorScheme.onSurfaceVariant;

    return Row(
      mainAxisSize: MainAxisSize.min,
      // `end`, not `baseline`. The optical result is the same for a numeral
      // beside a label, and baseline alignment inside a `Wrap` run makes the
      // run measure every child's baseline — machinery this does not need and
      // that asserts if a child ever fails to report one.
      crossAxisAlignment: CrossAxisAlignment.end,
      children: <Widget>[
        Text(
          // Western digits, like every other numeral the spec pins.
          latinInt(value),
          style: AgoraTokens.numerals(AgoraTokens.numeral19).copyWith(
            color: alarming
                ? theme.colorScheme.error
                : theme.colorScheme.onSurface,
          ),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: ref.localizedStyle(AgoraTokens.label115).copyWith(color: tone),
        ),
      ],
    );
  }
}

/// Tables in the urgent band — 30 minutes or more, or three orders deep.
///
/// PRESERVED: it lists exactly the tables `_calculatePriority` put in the
/// urgent band, and it lists them by number. What changed is that the old
/// dismiss button did nothing at all — its handler was an empty body under a
/// comment reading "Could add logic to dismiss the alert temporarily" — so it
/// is gone rather than left as a control that lies. The banner clears itself
/// when the tables do.
class _UrgentBanner extends ConsumerWidget {
  final List<TablePriority> urgent;

  const _UrgentBanner({required this.urgent});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;

    final names = urgent
        .map((p) => _tableName(l10n, p.table))
        .where((name) => name.isNotEmpty)
        .join(' · ');

    return Container(
      padding: const EdgeInsetsDirectional.all(AgoraTokens.s14),
      decoration: BoxDecoration(
        color: theme.colorScheme.errorContainer,
        borderRadius: BorderRadius.circular(AgoraTokens.r13),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(
            Icons.error_outline,
            size: AgoraTokens.icon19,
            color: theme.colorScheme.onErrorContainer,
          ),
          const SizedBox(width: AgoraTokens.s10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  l10n.posFloorUrgentTitle,
                  style: ref
                      .localizedStyle(AgoraTokens.title15)
                      .copyWith(color: theme.colorScheme.onErrorContainer),
                ),
                if (names.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 2),
                  Text(
                    names,
                    style: ref.localizedStyle(AgoraTokens.body125).copyWith(
                          color: theme.colorScheme.onErrorContainer
                              .withOpacity(0.85),
                        ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// No tables on this floor yet.
class _FloorEmpty extends ConsumerWidget {
  const _FloorEmpty();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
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
                Icons.table_restaurant_outlined,
                size: AgoraTokens.logoTile58,
                color: theme.colorScheme.onSurfaceVariant.withOpacity(0.5),
              ),
              const SizedBox(height: AgoraTokens.s16),
              Text(
                l10n.posFloorEmptyTitle,
                textAlign: TextAlign.center,
                style: ref
                    .localizedStyle(AgoraTokens.title17)
                    .copyWith(color: theme.colorScheme.onSurface),
              ),
              const SizedBox(height: 6),
              Text(
                l10n.posFloorEmptyBody,
                textAlign: TextAlign.center,
                style: ref
                    .localizedStyle(AgoraTokens.body135)
                    .copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
              const SizedBox(height: AgoraTokens.s18),
              SizedBox(
                height: AgoraTokens.primaryButtonMin,
                child: FilledButton.icon(
                  // PRESERVED: the same route the app bar's + goes to.
                  onPressed: () => context.push('/CreateTables'),
                  icon: const Icon(Icons.add, size: AgoraTokens.icon19),
                  label: Text(
                    l10n.posFloorEmptyAction,
                    style: ref.localizedStyle(AgoraTokens.label13),
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: AgoraTokens.accent,
                    foregroundColor: AgoraTokens.onAccent,
                    padding: const EdgeInsetsDirectional.symmetric(
                      horizontal: AgoraTokens.s22,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AgoraTokens.r12),
                    ),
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

/// The floor feed failed.
class _FloorError extends ConsumerWidget {
  final VoidCallback onRetry;

  const _FloorError({required this.onRetry});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;

    return Center(
      child: Padding(
        padding: const EdgeInsetsDirectional.all(AgoraTokens.s26),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(
              l10n.posFloorLoadFailed,
              textAlign: TextAlign.center,
              style: ref
                  .localizedStyle(AgoraTokens.title17)
                  .copyWith(color: theme.colorScheme.onSurface),
            ),
            const SizedBox(height: AgoraTokens.s14),
            _QuietAction(label: l10n.retry, onPressed: onRetry),
          ],
        ),
      ),
    );
  }
}

// ── Shared vocabulary ───────────────────────────────────────────────────────

/// "Table 12", or the honest fallback when a row has no number at all.
String _tableName(AppLocalizations l10n, CoffeeShopTable table) =>
    table.tableNumber.trim().isEmpty
        ? l10n.posFloorUnnumbered
        : l10n.posFloorTableNumber(table.tableNumber);

/// What a table's state is called, in the reader's language.
///
/// The raw column values were printed with `.toUpperCase()`, which is a no-op
/// on Arabic — so the caps treatment is dropped rather than faked, the same
/// call `WidgetRef.eyebrow` makes everywhere else.
String _tableStatusWord(AppLocalizations l10n, String status) {
  switch (status.toLowerCase()) {
    case 'occupied':
      return l10n.occupied;
    case 'reserved':
      return l10n.reserved;
    case 'out_of_order':
      return l10n.outOfOrder;
    case 'available':
      return l10n.available;
    default:
      return status;
  }
}

/// The band a waiting table falls in.
///
/// PRESERVED: the same four levels, from `_calculatePriority`. The old code
/// printed "{n}m waiting" for three of them and a word for the fourth, so the
/// word only ever appeared when the waiting time was somehow null; both are
/// kept and the minutes still win when they exist.
String _priorityWord(AppLocalizations l10n, TablePriority priority) {
  final waiting = priority.waitingTime;
  if (waiting != null && priority.priority != PriorityLevel.low) {
    return l10n.posFloorWaiting(latinInt(waiting.inMinutes));
  }
  switch (priority.priority) {
    case PriorityLevel.urgent:
      return l10n.posFloorPriorityUrgent;
    case PriorityLevel.high:
      return l10n.posFloorPriorityHigh;
    case PriorityLevel.medium:
      return l10n.posFloorPriorityMedium;
    case PriorityLevel.low:
      return priority.table.status == 'available'
          ? l10n.available
          : l10n.posStatusReady;
  }
}

/// Seats and place, joined — and only the halves that actually exist.
///
/// The house rule, applied: a table with no recorded capacity gets no seat
/// count rather than "0 seats", and one with no location gets no place.
String _tableMeta(
  BuildContext context,
  AppLocalizations l10n,
  CoffeeShopTable table,
) {
  final capacity = table.capacity;
  final location = table.location?.trim();
  return <String>[
    if (capacity != null && capacity > 0)
      l10n.posFloorSeatsCount(localeCount(context, capacity)),
    if (location != null && location.isNotEmpty) location,
  ].join(' · ');
}

/// What an order's state is called, in the reader's language.
String _orderStatusWord(AppLocalizations l10n, String status) {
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

/// The role an order's state wears on a THEMED page.
///
/// Deliberately not the wall display's palette: that board is fixed dark and
/// uses `movementUp` / `accent` / `inkDanger`, which are measured against a
/// dark surface and go pastel on a light one. Here the loud state is a filled
/// accent pill and everything else is quiet, which is what screen 2f does.
({Color foreground, Color? fill}) _orderStatusRole(
  BuildContext context,
  String status,
) {
  final theme = Theme.of(context);
  switch (status.toLowerCase()) {
    case 'ready':
      return (foreground: AgoraTokens.onAccent, fill: AgoraTokens.accent);
    case 'preparing':
      return (foreground: AgoraTokens.accentOn(context), fill: null);
    case 'cancelled':
      return (foreground: theme.colorScheme.error, fill: null);
    case 'completed':
    case 'pending':
    default:
      return (foreground: theme.colorScheme.onSurfaceVariant, fill: null);
  }
}

/// How long ago, in words the app already ships.
///
/// `justNow`, `minutesAgo`, `hoursAgo` and `daysAgo` were already in the
/// localisation file with `{…}` placeholders; this is the same `replaceAll`
/// convention `chat_sections.dart` uses, not a second one.
String _timeAgo(BuildContext context, AppLocalizations l10n, DateTime date) {
  final difference = DateTime.now().difference(date);

  if (difference.inDays == 0) {
    if (difference.inHours == 0) {
      if (difference.inMinutes == 0) return l10n.justNow;
      return l10n.minutesAgo
          .replaceAll('{minutes}', localeCount(context, difference.inMinutes));
    }
    return l10n.hoursAgo
        .replaceAll('{hours}', localeCount(context, difference.inHours));
  }
  if (difference.inDays == 1) return l10n.notificationsYesterday;
  if (difference.inDays < 7) {
    return l10n.daysAgo
        .replaceAll('{days}', localeCount(context, difference.inDays));
  }
  // Past a week a date is more useful than a count of days — and it comes from
  // `MaterialLocalizations`, which the Material delegates have already loaded
  // for both locales.
  //
  // (An earlier version of this comment claimed `DateFormat.yMMMd('ar')` would
  // throw because `initializeDateFormatting` is never called. That is wrong:
  // `GlobalMaterialLocalizations.delegate` — which `main.dart` installs — calls
  // `initializeDateFormattingCustom` for each locale it loads
  // (`flutter_localizations/lib/src/utils/date_localizations.dart:22`), so
  // `DateFormat` is safe for `en` and `ar` here. `MaterialLocalizations` is
  // still the better source: it needs no second locale lookup and cannot drift
  // from the locale the widget tree is actually rendering in.)
  return MaterialLocalizations.of(context).formatMediumDate(date);
}

/// The first eight characters of an order's id — what a barista reads aloud.
String _shortOrderId(String id) => id.length <= 8 ? id : id.substring(0, 8);

// ── Sheets and dialogs ──────────────────────────────────────────────────────

/// PRESERVED: the table details sheet and everything it can do.
void _showTableDetails(
  BuildContext context,
  WidgetRef ref,
  CoffeeShopTable table,
) {
  showModalBottomSheet<void>(
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    context: context,
    builder: (sheetContext) => _TableDetailsSheet(
      table: table,
      onEdit: () {
        Navigator.of(sheetContext).pop();
        context.go('/CreateTables', extra: table);
      },
      // The sheet closes FIRST, exactly as Edit does. The original opened the
      // delete dialog over the open sheet and popped only the dialog on
      // success, leaving a details sheet describing a table that no longer
      // existed — a till showing a table that is not there. The service call
      // and its arguments are untouched; only the order of the two pops is.
      onDelete: () {
        Navigator.of(sheetContext).pop();
        _showDeleteDialog(context, ref, table);
      },
      onViewOrders: () {
        Navigator.of(sheetContext).pop();
        _showTableOrders(context, ref, table);
      },
    ),
  );
}

/// PRESERVED: the orders dialog, opened from a tile, a row, or the sheet.
void _showTableOrders(
  BuildContext context,
  WidgetRef ref,
  CoffeeShopTable table,
) {
  showDialog<void>(
    context: context,
    builder: (context) => _TableOrdersDialog(
      storeId: table.storeId,
      tableId: table.id,
      tableNumber: table.tableNumber,
    ),
  );
}

/// PRESERVED: delete a table. Same service call, same success and failure
/// handling, same pop on success.
void _showDeleteDialog(
  BuildContext context,
  WidgetRef ref,
  CoffeeShopTable table,
) {
  final l10n = AppLocalizations.of(context)!;

  showDialog<void>(
    context: context,
    builder: (dialogContext) => AnimatedPadding(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOut,
      padding: MediaQuery.of(dialogContext).viewInsets,
      child: AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AgoraTokens.r18),
        ),
        title: Text(
          l10n.posFloorDeleteTitle,
          style: ref.localizedStyle(AgoraTokens.title17),
        ),
        content: Text(
          l10n.posFloorDeleteBody(table.tableNumber),
          style: ref.localizedStyle(AgoraTokens.body135),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            // PRESERVED VERBATIM: the same service call, and the same pop —
            // the ORIGINAL shadowed `context` with the dialog builder's, so
            // what closes on success is this dialog. `dialogContext` here is
            // that same element, named rather than shadowed.
            onPressed: () async {
              final service = ref.read(tableServiceProvider);
              final success = await service.deleteTable(table.id);

              if (dialogContext.mounted) {
                if (success) {
                  _say(dialogContext, ref,
                      l10n.posFloorDeleted(table.tableNumber));
                  Navigator.of(dialogContext).pop();
                } else {
                  _say(dialogContext, ref, l10n.posFloorDeleteFailed,
                      bad: true);
                }
              }
            },
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dialogContext).colorScheme.error,
              foregroundColor: Theme.of(dialogContext).colorScheme.onError,
            ),
            child: Text(l10n.delete),
          ),
        ],
      ),
    ),
  );
}

/// One snackbar shape for the whole floor.
///
/// Replaces eight call sites that each passed `Colors.green` or `Colors.red`.
/// Success is the accent with navy content — `AgoraTokens.onAccent`, never
/// white — and failure is the theme's own error role, so both work in light
/// and in dark.
void _say(
  BuildContext context,
  WidgetRef ref,
  String message, {
  bool bad = false,
}) {
  final theme = Theme.of(context);
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: bad ? theme.colorScheme.error : AgoraTokens.accent,
        duration: const Duration(seconds: 2),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AgoraTokens.r12),
        ),
        content: Text(
          message,
          style: ref.localizedStyle(AgoraTokens.label13).copyWith(
                color: bad ? theme.colorScheme.onError : AgoraTokens.onAccent,
              ),
        ),
      ),
    );
}

/// What a table is, and the four things you can do to it.
class _TableDetailsSheet extends ConsumerWidget {
  final CoffeeShopTable table;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onViewOrders;

  const _TableDetailsSheet({
    required this.table,
    required this.onEdit,
    required this.onDelete,
    required this.onViewOrders,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;

    return SafeArea(
      top: false,
      child: Container(
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(AgoraTokens.sheetTopRadius),
          ),
        ),
        padding: const EdgeInsetsDirectional.fromSTEB(
          AgoraTokens.s18,
          AgoraTokens.s10,
          AgoraTokens.s18,
          AgoraTokens.s18,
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
                  color: AgoraTokens.hairlineOn(context),
                  borderRadius: BorderRadius.circular(AgoraTokens.r3),
                ),
              ),
            ),
            const SizedBox(height: AgoraTokens.s16),
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    _tableName(l10n, table),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ref
                        .localizedStyle(AgoraTokens.displayMobile22)
                        .copyWith(color: theme.colorScheme.onSurface),
                  ),
                ),
                _StatusPill(status: table.status),
              ],
            ),
            const SizedBox(height: AgoraTokens.s16),
            _TableFacts(table: table),
            const SizedBox(height: AgoraTokens.s18),
            // The four actions, in a Wrap so three of them in Arabic at a
            // raised text scale cannot overflow a 388-wide phone.
            Wrap(
              spacing: AgoraTokens.s10,
              runSpacing: AgoraTokens.s10,
              children: <Widget>[
                _QuietAction(label: l10n.posViewOrders, onPressed: onViewOrders),
                _QuietAction(label: l10n.edit, onPressed: onEdit),
                SizedBox(
                  height: AgoraTokens.secondaryButtonMin,
                  child: OutlinedButton(
                    onPressed: onDelete,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: theme.colorScheme.error,
                      side: BorderSide(color: theme.colorScheme.error),
                      padding: const EdgeInsetsDirectional.symmetric(
                        horizontal: AgoraTokens.s14,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AgoraTokens.r12),
                      ),
                    ),
                    child: Text(
                      l10n.delete,
                      style: ref.localizedStyle(AgoraTokens.label13),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// What the schema actually records about a table.
///
/// Replaces this screen's use of `TableInfoCard`, which is painted from raw
/// `Colors.*` and is shared with `table_page_v2.dart` (another agent's file).
/// Only fields with a value are drawn — no "Capacity: 0", no empty place.
class _TableFacts extends ConsumerWidget {
  final CoffeeShopTable table;

  const _TableFacts({required this.table});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final capacity = table.capacity;
    final location = table.location?.trim();
    final notes = table.notes?.trim();

    final rows = <Widget>[
      if (capacity != null && capacity > 0)
        _FactRow(
          icon: Icons.event_seat_outlined,
          label: l10n.capacity,
          value: localeCount(context, capacity),
        ),
      if (location != null && location.isNotEmpty)
        _FactRow(
          icon: Icons.place_outlined,
          label: l10n.tableLabel,
          value: location,
        ),
      if (notes != null && notes.isNotEmpty)
        _FactRow(
          icon: Icons.sticky_note_2_outlined,
          label: l10n.notes,
          value: notes,
        ),
    ];

    if (rows.isEmpty) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsetsDirectional.all(AgoraTokens.s14),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withOpacity(0.5),
        borderRadius: BorderRadius.circular(AgoraTokens.r13),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          for (var i = 0; i < rows.length; i++) ...<Widget>[
            if (i > 0) const SizedBox(height: AgoraTokens.s10),
            rows[i],
          ],
        ],
      ),
    );
  }
}

class _FactRow extends ConsumerWidget {
  final IconData icon;
  final String label;
  final String value;

  const _FactRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Icon(
          icon,
          size: AgoraTokens.icon17,
          color: theme.colorScheme.onSurfaceVariant,
        ),
        const SizedBox(width: AgoraTokens.s10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                label,
                style: ref
                    .localizedStyle(AgoraTokens.label115)
                    .copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
              Text(
                value,
                style: ref
                    .localizedStyle(AgoraTokens.body135)
                    .copyWith(color: theme.colorScheme.onSurface),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ── The orders dialog ───────────────────────────────────────────────────────

/// Everything open on one table, and everything it has finished.
///
/// PRESERVED entire: the two tabs and their providers, the clear-table action,
/// the per-order status writes, the split, the waiter assignment, the jump to
/// History after a clear. The box is no longer a hard 500×maxFinite — see the
/// widths block in the file header.
class _TableOrdersDialog extends ConsumerStatefulWidget {
  final String storeId;
  final String tableId;
  final String tableNumber;

  const _TableOrdersDialog({
    required this.storeId,
    required this.tableId,
    required this.tableNumber,
  });

  @override
  ConsumerState<_TableOrdersDialog> createState() => _TableOrdersDialogState();
}

class _TableOrdersDialogState extends ConsumerState<_TableOrdersDialog>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;

    // PRESERVED: the same two record-keyed providers.
    final activeOrdersAsync = ref.watch(
      tableOrdersProvider((storeId: widget.storeId, tableId: widget.tableId)),
    );
    final historyOrdersAsync = ref.watch(
      orderHistoryProvider((storeId: widget.storeId, tableId: widget.tableId)),
    );

    final hasActive = activeOrdersAsync.value?.isNotEmpty ?? false;

    return Dialog(
      insetPadding: const EdgeInsets.all(AgoraTokens.s16),
      backgroundColor: theme.colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AgoraTokens.r18),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          // Measured from the box this dialog was actually given, not from the
          // window — the old fixed 500 did not fit a 768-tall counter tablet
          // at a raised text scale.
          final double width = constraints.maxWidth.isFinite &&
                  constraints.maxWidth < AgoraTokens.webFormColumnMax
              ? constraints.maxWidth
              : AgoraTokens.webFormColumnMax;
          final double height = constraints.maxHeight.isFinite &&
                  constraints.maxHeight < _ordersDialogMaxHeight
              ? constraints.maxHeight
              : _ordersDialogMaxHeight;

          return SizedBox(
            width: width,
            height: height,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(
                    AgoraTokens.s18,
                    AgoraTokens.s16,
                    AgoraTokens.s10,
                    AgoraTokens.s10,
                  ),
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          widget.tableNumber.trim().isEmpty
                              ? l10n.posFloorUnnumbered
                              : l10n.posFloorTableNumber(widget.tableNumber),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: ref
                              .localizedStyle(AgoraTokens.title20)
                              .copyWith(color: theme.colorScheme.onSurface),
                        ),
                      ),
                      // PRESERVED: Clear Table appears only while the table
                      // actually has active orders.
                      if (hasActive)
                        TextButton(
                          onPressed: () => _clearTable(
                            context,
                            ref,
                            widget.storeId,
                            widget.tableId,
                          ),
                          style: TextButton.styleFrom(
                            foregroundColor: theme.colorScheme.error,
                          ),
                          child: Text(
                            l10n.posFloorClearTable,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: ref.localizedStyle(AgoraTokens.label125),
                          ),
                        ),
                      IconButton(
                        icon: const Icon(Icons.close),
                        tooltip: l10n.close,
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                    ],
                  ),
                ),
                TabBar(
                  controller: _tabController,
                  labelColor: AgoraTokens.accentOn(context),
                  unselectedLabelColor: theme.colorScheme.onSurfaceVariant,
                  indicatorColor: AgoraTokens.accentOn(context),
                  indicatorWeight: AgoraTokens.tabUnderline,
                  labelStyle: ref.localizedStyle(AgoraTokens.title135),
                  unselectedLabelStyle:
                      ref.localizedStyle(AgoraTokens.title135),
                  tabs: <Widget>[
                    Tab(text: l10n.active),
                    Tab(text: l10n.posHistory),
                  ],
                ),
                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: <Widget>[
                      activeOrdersAsync.when(
                        data: (orders) => orders.isEmpty
                            ? _DialogEmpty(
                                icon: Icons.receipt_long_outlined,
                                title: l10n.posNoActiveOrders,
                                body: l10n.posFloorNoActiveBody,
                              )
                            : ListView.separated(
                                padding: const EdgeInsetsDirectional.all(
                                  AgoraTokens.s16,
                                ),
                                itemCount: orders.length,
                                separatorBuilder: (_, __) =>
                                    const SizedBox(height: AgoraTokens.s10),
                                itemBuilder: (context, index) => _OrderCard(
                                  order: orders[index],
                                  onOpen: () =>
                                      _showOrderDetails(context, orders[index]),
                                  onStatus: (status) => _updateOrderStatus(
                                    context,
                                    ref,
                                    ref.read(coffeeShopServiceProvider),
                                    orders[index].id,
                                    status,
                                    orders[index].storeId,
                                    orders[index].tableId,
                                  ),
                                  onSplit: () => _splitOrder(
                                    context,
                                    orders[index].id,
                                  ),
                                ),
                              ),
                        // PRESERVED: the loading state of the active tab has
                        // always rendered the empty state rather than a
                        // spinner, so the dialog does not flash.
                        loading: () => _DialogEmpty(
                          icon: Icons.receipt_long_outlined,
                          title: l10n.posNoActiveOrders,
                          body: l10n.posFloorNoActiveBody,
                        ),
                        error: (error, stack) => _DialogEmpty(
                          icon: Icons.error_outline,
                          title: l10n.posFloorOrdersFailed,
                          body: '',
                          alarming: true,
                        ),
                      ),
                      historyOrdersAsync.when(
                        data: (orders) {
                          if (orders.isEmpty) {
                            return _DialogEmpty(
                              icon: Icons.history,
                              title: l10n.posFloorNoHistory,
                              body: l10n.posFloorNoHistoryBody,
                            );
                          }
                          // PRESERVED: grouped by day, newest day first.
                          final grouped = _groupOrdersByDate(orders);
                          return ListView.builder(
                            padding: const EdgeInsetsDirectional.all(
                              AgoraTokens.s16,
                            ),
                            itemCount: grouped.length,
                            itemBuilder: (context, index) => _HistoryDayGroup(
                              group: grouped[index],
                              onOpen: _showOrderDetails,
                            ),
                          );
                        },
                        loading: () => const Center(
                          child: Padding(
                            padding: EdgeInsets.all(AgoraTokens.s26),
                            child: CircularProgressIndicator(),
                          ),
                        ),
                        error: (error, stack) => _DialogEmpty(
                          icon: Icons.error_outline,
                          title: l10n.posFloorHistoryFailed,
                          body: '',
                          alarming: true,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  /// PRESERVED: grouping key and sort.
  List<MapEntry<String, List<Order>>> _groupOrdersByDate(List<Order> orders) {
    final grouped = <String, List<Order>>{};
    for (final order in orders) {
      final dateKey = DateFormat('yyyy-MM-dd').format(order.createdAt);
      grouped.putIfAbsent(dateKey, () => []).add(order);
    }
    final sortedEntries = grouped.entries.toList()
      ..sort((a, b) => b.key.compareTo(a.key));
    return sortedEntries;
  }

  void _showOrderDetails(BuildContext context, Order order) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _OrderDetailsSheet(order: order),
    );
  }

  /// PRESERVED: split an order, then report the new id.
  Future<void> _splitOrder(BuildContext context, String orderId) async {
    final l10n = AppLocalizations.of(context)!;
    final newId = await ref.read(coffeeShopServiceProvider).splitOrder(orderId);
    if (newId != null && context.mounted) {
      _say(context, ref, l10n.posFloorSplitCreated(_shortOrderId(newId)));
    }
  }

  /// The whole status write, including the rule that the last completed order
  /// frees the table, and the pop that closes this dialog once nothing is left
  /// on it. Since 2026-09-17 the service throws when `pos_set_order_status`
  /// refuses the change, so a refusal skips the invalidations, the "marked"
  /// message, the table release and the pop, and shows why instead
  /// (`posOrderStatusErrorMessage`, `pos/wall_display.dart`).
  Future<void> _updateOrderStatus(
    BuildContext context,
    WidgetRef ref,
    dynamic service,
    String orderId,
    String status,
    String storeId,
    String tableId,
  ) async {
    final l10n = AppLocalizations.of(context)!;
    try {
      await service.updateOrderStatus(orderId, status);

      // Invalidate providers to refresh UI in real-time.
      ref.invalidate(tableOrdersProvider((storeId: storeId, tableId: tableId)));
      ref.invalidate(
          orderHistoryProvider((storeId: storeId, tableId: tableId)));
      ref.invalidate(orderDetailsProvider(orderId));

      if (context.mounted) {
        _say(
          context,
          ref,
          status == 'completed'
              ? l10n.posFloorOrderCompleted
              : l10n.posFloorStatusUpdated(_orderStatusWord(l10n, status)),
        );

        if (status == 'completed') {
          // If this was the last one, the table is free again.
          final remainingActiveOrders =
              await service.getActiveOrdersForTable(storeId, tableId);
          if (remainingActiveOrders.isEmpty) {
            final tableService = ref.read(tableServiceProvider);
            await tableService.updateTable(
              tableId: tableId,
              status: 'available',
            );
            ref.invalidate(tablesProvider);
          }

          if (context.mounted) Navigator.of(context).pop();
        }
      }
    } catch (e) {
      if (context.mounted) {
        _say(
          context,
          ref,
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

  /// Confirm, clear, invalidate three feeds, then jump to the History tab so
  /// the barista sees where the orders went. When any order was refused or
  /// failed, `clearTable` throws [PosOrderStatusBatchFailed] without freeing
  /// the table: the feeds are still refreshed (some orders may have closed)
  /// and the message says how many closed and why the rest did not.
  void _clearTable(
    BuildContext context,
    WidgetRef ref,
    String storeId,
    String tableId,
  ) async {
    final l10n = AppLocalizations.of(context)!;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AnimatedPadding(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
        padding: MediaQuery.of(dialogContext).viewInsets,
        child: AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AgoraTokens.r18),
          ),
          title: Text(
            l10n.posFloorClearTable,
            style: ref.localizedStyle(AgoraTokens.title17),
          ),
          content: Text(
            l10n.posFloorClearBody,
            style: ref.localizedStyle(AgoraTokens.body135),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              style: FilledButton.styleFrom(
                backgroundColor: AgoraTokens.accent,
                foregroundColor: AgoraTokens.onAccent,
              ),
              child: Text(l10n.posFloorClearTable),
            ),
          ],
        ),
      ),
    );

    if (confirmed == true) {
      try {
        final service = ref.read(coffeeShopServiceProvider);
        final success = await service.clearTable(
          storeId: storeId,
          tableId: tableId,
        );

        if (context.mounted) {
          if (success) {
            ref.invalidate(tablesProvider);
            ref.invalidate(
                tableOrdersProvider((storeId: storeId, tableId: tableId)));
            ref.invalidate(
                orderHistoryProvider((storeId: storeId, tableId: tableId)));

            _say(context, ref, l10n.posFloorCleared);
            // Switch to history tab to show cleared orders.
            _tabController.animateTo(1);
          } else {
            _say(context, ref, l10n.posFloorClearFailed, bad: true);
          }
        }
      } catch (e) {
        if (context.mounted) {
          if (e is PosOrderStatusBatchFailed && e.succeeded > 0) {
            ref.invalidate(tablesProvider);
            ref.invalidate(
                tableOrdersProvider((storeId: storeId, tableId: tableId)));
            ref.invalidate(
                orderHistoryProvider((storeId: storeId, tableId: tableId)));
          }
          final reason = posOrderStatusErrorMessage(
            l10n,
            e,
            fallback: l10n.posFloorClearFailed,
          );
          _say(
            context,
            ref,
            e is PosOrderStatusBatchFailed && e.succeeded > 0
                ? l10n.posFloorClearPartial(
                    latinInt(e.succeeded),
                    latinInt(e.total),
                    reason,
                  )
                : reason,
            bad: true,
          );
        }
      }
    }
  }
}

/// One open order on a table.
class _OrderCard extends ConsumerWidget {
  final Order order;
  final VoidCallback onOpen;
  final void Function(String status) onStatus;
  final VoidCallback onSplit;

  const _OrderCard({
    required this.order,
    required this.onOpen,
    required this.onStatus,
    required this.onSplit,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final settled = order.status == 'completed' || order.status == 'cancelled';
    final notes = order.notes?.trim();

    return Material(
      color: theme.colorScheme.surface,
      borderRadius: BorderRadius.circular(AgoraTokens.r14),
      child: InkWell(
        onTap: onOpen,
        borderRadius: BorderRadius.circular(AgoraTokens.r14),
        child: Container(
          padding: const EdgeInsetsDirectional.all(AgoraTokens.s14),
          decoration: BoxDecoration(
            border: Border.all(
              color: AgoraTokens.hairlineOn(context),
              width: AgoraTokens.hairlineWidth,
            ),
            borderRadius: BorderRadius.circular(AgoraTokens.r14),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Text(
                          l10n.posFloorOrderNumber(_shortOrderId(order.id)),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: ref
                              .localizedStyle(AgoraTokens.title15)
                              .copyWith(color: theme.colorScheme.onSurface),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          <String>[
                            _timeAgo(context, l10n, order.createdAt),
                            // `ordersItemsCount` already ships with separate
                            // singular and plural entries in both maps, so the
                            // count is reused rather than a second "{n} items"
                            // key being added beside it.
                            l10n.ordersItemsCount(
                              order.items.length,
                              localeCount(context, order.items.length),
                            ),
                          ].join(' · '),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: ref
                              .localizedStyle(AgoraTokens.label115)
                              .copyWith(
                                  color: theme.colorScheme.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  _OrderStatusPill(status: order.status),
                ],
              ),

              // Who it is for, and who is carrying it.
              _OrderPeople(order: order),

              const SizedBox(height: AgoraTokens.s10),
              _OrderItems(items: order.items),

              if (notes != null && notes.isNotEmpty) ...<Widget>[
                const SizedBox(height: AgoraTokens.s10),
                Container(
                  padding: const EdgeInsetsDirectional.all(AgoraTokens.s10),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerHighest
                        .withOpacity(0.5),
                    borderRadius: BorderRadius.circular(AgoraTokens.r10),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Icon(
                        Icons.sticky_note_2_outlined,
                        size: AgoraTokens.icon15,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          notes,
                          style: ref
                              .localizedStyle(AgoraTokens.body125)
                              .copyWith(
                                  color: theme.colorScheme.onSurfaceVariant),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: AgoraTokens.s10),
              // The total, on its own line so the figure is never squeezed by
              // a long label beside it.
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Text(
                    l10n.totalAmount,
                    style: ref
                        .localizedStyle(AgoraTokens.label13)
                        .copyWith(color: theme.colorScheme.onSurfaceVariant),
                  ),
                  MoneyText(
                    amount: order.total,
                    numeralStyle: AgoraTokens.numeral19,
                    color: theme.colorScheme.onSurface,
                  ),
                ],
              ),

              // PRESERVED: the quick status buttons appear only while an order
              // is still live.
              if (!settled) ...<Widget>[
                const SizedBox(height: AgoraTokens.s10),
                Wrap(
                  spacing: AgoraTokens.s10,
                  runSpacing: 8,
                  children: <Widget>[
                    if (order.status.toLowerCase() != 'preparing')
                      _QuietAction(
                        label: l10n.posStatusPreparing,
                        onPressed: () => onStatus('preparing'),
                      ),
                    if (order.status.toLowerCase() != 'ready')
                      _QuietAction(
                        label: l10n.posStatusReady,
                        onPressed: () => onStatus('ready'),
                      ),
                    _QuietAction(
                      label: l10n.posMarkComplete,
                      onPressed: () => onStatus('completed'),
                    ),
                    // "Split" is hidden until splitting exists:
                    // `CoffeeShopService.splitOrder` is a stub that returns
                    // null, so the button did nothing. `onSplit` and
                    // `_splitOrder` stay wired for when it does.
                    // The original's fifth button, "Orders", loaded THIS
                    // table's model and pushed a second copy of THIS dialog on
                    // top of itself. It was a defect rather than a feature —
                    // two identical dialogs stacked, the second closing to
                    // reveal the first — and is removed on the same grounds as
                    // the Dismiss button that dismissed nothing.
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// The customer's name, and the waiter's — or the control that sets one.
class _OrderPeople extends ConsumerWidget {
  final Order order;

  const _OrderPeople({required this.order});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final customer = order.customerName?.trim();
    final waiter = order.waiterName?.trim();

    // PRESERVED: the waiter control. It used to be nested inside the "has a
    // customer name" branch, so an order placed without a name could never be
    // assigned to anyone; it is unconditional now. Nothing is drawn for a
    // field that is empty — no "Customer: —", no blank chip.
    final hasCustomer = customer != null && customer.isNotEmpty;
    final hasWaiter = waiter != null && waiter.isNotEmpty;

    // A `Wrap`, so a long customer name beside a long waiter name goes to two
    // rows on a 388-wide phone instead of overflowing.
    return Padding(
      padding: const EdgeInsetsDirectional.only(top: 6),
      child: Wrap(
        spacing: AgoraTokens.s14,
        runSpacing: 4,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: <Widget>[
          if (hasCustomer)
            _PersonChip(icon: Icons.person_outline, label: customer),
          if (hasWaiter)
            _PersonChip(icon: Icons.room_service_outlined, label: waiter)
          else
            SizedBox(
              height: AgoraTokens.minTarget,
              child: TextButton.icon(
                onPressed: () => _assignWaiter(context, ref),
                icon: const Icon(Icons.add, size: AgoraTokens.icon15),
                label: Text(
                  l10n.posFloorAssignWaiter,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ref.localizedStyle(AgoraTokens.label115),
                ),
                style: TextButton.styleFrom(
                  foregroundColor: AgoraTokens.accentOn(context),
                  padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: AgoraTokens.s10,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// PRESERVED: the same prompt, the same trim, the same service call.
  Future<void> _assignWaiter(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context)!;
    final controller = TextEditingController();

    final name = await showDialog<String?>(
      context: context,
      builder: (dialogContext) => AnimatedPadding(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
        padding: MediaQuery.of(dialogContext).viewInsets,
        child: AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AgoraTokens.r18),
          ),
          title: Text(
            l10n.posFloorAssignWaiter,
            style: ref.localizedStyle(AgoraTokens.title17),
          ),
          content: TextField(
            controller: controller,
            autofocus: true,
            textInputAction: TextInputAction.done,
            decoration: InputDecoration(
              labelText: l10n.posFloorWaiterName,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AgoraTokens.r12),
              ),
            ),
            onSubmitted: (value) =>
                Navigator.of(dialogContext).pop(value.trim()),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              onPressed: () =>
                  Navigator.of(dialogContext).pop(controller.text.trim()),
              style: FilledButton.styleFrom(
                backgroundColor: AgoraTokens.accent,
                foregroundColor: AgoraTokens.onAccent,
              ),
              child: Text(l10n.posFloorAssign),
            ),
          ],
        ),
      ),
    );

    if (name != null && name.trim().isNotEmpty) {
      await ref
          .read(coffeeShopServiceProvider)
          .assignWaiter(order.id, name.trim());
    }
  }
}

/// A name with a glyph in front of it.
class _PersonChip extends ConsumerWidget {
  final IconData icon;
  final String label;

  const _PersonChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Icon(
          icon,
          size: AgoraTokens.icon15,
          color: theme.colorScheme.onSurfaceVariant,
        ),
        const SizedBox(width: 4),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: ref
              .localizedStyle(AgoraTokens.label115)
              .copyWith(color: theme.colorScheme.onSurface),
        ),
      ],
    );
  }
}

/// An order's state, as a pill, on a themed page.
class _OrderStatusPill extends ConsumerWidget {
  final String status;

  const _OrderStatusPill({required this.status});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final role = _orderStatusRole(context, status);

    return Container(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: AgoraTokens.statusPillPadH,
        vertical: AgoraTokens.statusPillPadV,
      ),
      decoration: BoxDecoration(
        color: role.fill,
        borderRadius: BorderRadius.circular(AgoraTokens.pill),
        border: role.fill == null
            ? Border.all(
                color: role.foreground,
                width: AgoraTokens.hairlineWidth,
              )
            : null,
      ),
      child: Text(
        _orderStatusWord(l10n, status),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: ref
            .localizedStyle(AgoraTokens.label115)
            .copyWith(color: role.foreground),
      ),
    );
  }
}

/// What is on an order.
class _OrderItems extends ConsumerWidget {
  final List<CartItem> items;

  const _OrderItems({required this.items});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (items.isEmpty) return const SizedBox.shrink();
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsetsDirectional.all(AgoraTokens.s10),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withOpacity(0.5),
        borderRadius: BorderRadius.circular(AgoraTokens.r10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          for (var i = 0; i < items.length; i++) ...<Widget>[
            if (i > 0) const SizedBox(height: 8),
            _OrderItemRow(item: items[i]),
          ],
        ],
      ),
    );
  }
}

class _OrderItemRow extends ConsumerWidget {
  final CartItem item;

  const _OrderItemRow({required this.item});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final customisations = item.customizations;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        // The multiplier stays Western and Roboto, like every numeral the spec
        // pins. It leads the row because quantity is what a barista checks.
        Text(
          '${latinInt(item.quantity)}×',
          style: AgoraTokens.numerals(AgoraTokens.label13)
              .copyWith(color: AgoraTokens.accentOn(context)),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                item.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: ref
                    .localizedStyle(AgoraTokens.label125)
                    .copyWith(color: theme.colorScheme.onSurface),
              ),
              if (customisations != null && customisations.isNotEmpty)
                Text(
                  customisations.entries
                      .map((e) => '${e.key}: ${e.value}')
                      .join(' · '),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: ref
                      .localizedStyle(AgoraTokens.body125)
                      .copyWith(color: theme.colorScheme.onSurfaceVariant),
                ),
            ],
          ),
        ),
        const SizedBox(width: 6),
        MoneyText(
          amount: item.total,
          numeralStyle: AgoraTokens.numeral17,
          currencyStyle: AgoraTokens.label11,
          color: theme.colorScheme.onSurface,
        ),
      ],
    );
  }
}

/// One day of finished orders.
class _HistoryDayGroup extends ConsumerWidget {
  final MapEntry<String, List<Order>> group;
  final void Function(BuildContext, Order) onOpen;

  const _HistoryDayGroup({required this.group, required this.onOpen});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;

    // PRESERVED: today / yesterday / a date, in that order.
    final date = DateTime.parse(group.key);
    final now = DateTime.now();
    final yesterday = now.subtract(const Duration(days: 1));
    final isToday =
        date.year == now.year && date.month == now.month && date.day == now.day;
    final isYesterday = date.year == yesterday.year &&
        date.month == yesterday.month &&
        date.day == yesterday.day;

    // `MaterialLocalizations`, not `DateFormat` with a locale — see `_timeAgo`.
    final label = isToday
        ? l10n.notificationsToday
        : isYesterday
            ? l10n.notificationsYesterday
            : MaterialLocalizations.of(context).formatMediumDate(date);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Padding(
          padding: const EdgeInsetsDirectional.symmetric(vertical: 8),
          child: Row(
            children: <Widget>[
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ref
                      .localizedStyle(AgoraTokens.title135)
                      .copyWith(color: theme.colorScheme.onSurface),
                ),
              ),
              const SizedBox(width: 6),
              Text(
                latinInt(group.value.length),
                style: AgoraTokens.numerals(AgoraTokens.label115)
                    .copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
            ],
          ),
        ),
        for (final order in group.value)
          Padding(
            padding: const EdgeInsetsDirectional.only(bottom: 8),
            child: _HistoryOrderRow(
              order: order,
              onOpen: () => onOpen(context, order),
            ),
          ),
        const SizedBox(height: 8),
      ],
    );
  }
}

class _HistoryOrderRow extends ConsumerWidget {
  final Order order;
  final VoidCallback onOpen;

  const _HistoryOrderRow({required this.order, required this.onOpen});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final customer = order.customerName?.trim();

    return Material(
      color: theme.colorScheme.surface,
      borderRadius: BorderRadius.circular(AgoraTokens.r12),
      child: InkWell(
        onTap: onOpen,
        borderRadius: BorderRadius.circular(AgoraTokens.r12),
        child: Container(
          padding: const EdgeInsetsDirectional.all(AgoraTokens.listRowPadMin),
          decoration: BoxDecoration(
            border: Border.all(
              color: AgoraTokens.hairlineOn(context),
              width: AgoraTokens.hairlineWidth,
            ),
            borderRadius: BorderRadius.circular(AgoraTokens.r12),
          ),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      l10n.posFloorOrderNumber(_shortOrderId(order.id)),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ref
                          .localizedStyle(AgoraTokens.label13)
                          .copyWith(color: theme.colorScheme.onSurface),
                    ),
                    Text(
                      <String>[
                        // Clock value from `MaterialLocalizations` for the
                        // reason `_timeAgo` gives.
                        MaterialLocalizations.of(context).formatTimeOfDay(
                          TimeOfDay.fromDateTime(order.createdAt),
                        ),
                        if (customer != null && customer.isNotEmpty) customer,
                      ].join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ref
                          .localizedStyle(AgoraTokens.label115)
                          .copyWith(color: theme.colorScheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AgoraTokens.s10),
              MoneyText(
                amount: order.total,
                numeralStyle: AgoraTokens.numeral17,
                currencyStyle: AgoraTokens.label11,
                color: theme.colorScheme.onSurface,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// An empty or failed tab inside the orders dialog.
class _DialogEmpty extends ConsumerWidget {
  final IconData icon;
  final String title;
  final String body;
  final bool alarming;

  const _DialogEmpty({
    required this.icon,
    required this.title,
    required this.body,
    this.alarming = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final tone = alarming
        ? theme.colorScheme.error
        : theme.colorScheme.onSurfaceVariant;

    return Center(
      child: Padding(
        padding: const EdgeInsetsDirectional.all(AgoraTokens.s26),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(icon, size: AgoraTokens.logoTile48, color: tone),
            const SizedBox(height: AgoraTokens.s14),
            Text(
              title,
              textAlign: TextAlign.center,
              style: ref
                  .localizedStyle(AgoraTokens.title15)
                  .copyWith(color: theme.colorScheme.onSurface),
            ),
            if (body.isNotEmpty) ...<Widget>[
              const SizedBox(height: 4),
              Text(
                body,
                textAlign: TextAlign.center,
                style: ref
                    .localizedStyle(AgoraTokens.body125)
                    .copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ── The order details sheet ─────────────────────────────────────────────────

/// One order, in full.
///
/// PRESERVED: it watches `orderDetailsProvider` and prefers the live row over
/// the one it was opened with, and it keeps the same 0.9 / 0.5 / 0.95 detents.
class _OrderDetailsSheet extends ConsumerWidget {
  final Order order;

  const _OrderDetailsSheet({required this.order});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;

    final orderAsync = ref.watch(orderDetailsProvider(order.id));
    final currentOrder = orderAsync.valueOrNull ?? order;
    final customer = currentOrder.customerName?.trim();
    final notes = currentOrder.notes?.trim();

    return DraggableScrollableSheet(
      initialChildSize: 0.9,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (context, scrollController) {
        return Container(
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(AgoraTokens.sheetTopRadius),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Padding(
                padding: const EdgeInsetsDirectional.only(
                  top: AgoraTokens.s10,
                ),
                child: Align(
                  alignment: AlignmentDirectional.center,
                  child: Container(
                    width: AgoraTokens.sheetHandleWidth,
                    height: AgoraTokens.bar4,
                    decoration: BoxDecoration(
                      color: AgoraTokens.hairlineOn(context),
                      borderRadius: BorderRadius.circular(AgoraTokens.r3),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(
                  AgoraTokens.s18,
                  AgoraTokens.s16,
                  AgoraTokens.s18,
                  AgoraTokens.s14,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Text(
                            l10n.posFloorOrderDetails,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: ref
                                .localizedStyle(AgoraTokens.displayMobile22)
                                .copyWith(color: theme.colorScheme.onSurface),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            l10n.posFloorOrderNumber(
                              _shortOrderId(currentOrder.id),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: ref
                                .localizedStyle(AgoraTokens.label115)
                                .copyWith(
                                    color:
                                        theme.colorScheme.onSurfaceVariant),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    _OrderStatusPill(status: currentOrder.status),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  controller: scrollController,
                  padding: const EdgeInsetsDirectional.fromSTEB(
                    AgoraTokens.s18,
                    0,
                    AgoraTokens.s18,
                    AgoraTokens.s18,
                  ),
                  children: <Widget>[
                    if (customer != null && customer.isNotEmpty) ...<Widget>[
                      _FactRow(
                        icon: Icons.person_outline,
                        label: l10n.customer,
                        value: customer,
                      ),
                      const SizedBox(height: AgoraTokens.s14),
                    ],
                    _FactRow(
                      icon: Icons.schedule,
                      label: l10n.posFloorPlaced,
                      value: _timeAgo(context, l10n, currentOrder.createdAt),
                    ),
                    const SizedBox(height: AgoraTokens.s16),
                    Text(
                      l10n.items,
                      style: ref
                          .localizedStyle(AgoraTokens.title15)
                          .copyWith(color: theme.colorScheme.onSurface),
                    ),
                    const SizedBox(height: AgoraTokens.s10),
                    _OrderItems(items: currentOrder.items),
                    if (notes != null && notes.isNotEmpty) ...<Widget>[
                      const SizedBox(height: AgoraTokens.s16),
                      _FactRow(
                        icon: Icons.sticky_note_2_outlined,
                        label: l10n.notes,
                        value: notes,
                      ),
                    ],
                  ],
                ),
              ),
              // The total, pinned. The one figure the sheet exists to confirm.
              Container(
                padding: const EdgeInsetsDirectional.fromSTEB(
                  AgoraTokens.s18,
                  AgoraTokens.s14,
                  AgoraTokens.s18,
                  AgoraTokens.s18,
                ),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHighest
                      .withOpacity(0.5),
                  border: BorderDirectional(
                    top: BorderSide(
                      color: AgoraTokens.hairlineOn(context),
                      width: AgoraTokens.hairlineWidth,
                    ),
                  ),
                ),
                child: SafeArea(
                  top: false,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      Flexible(
                        child: Text(
                          l10n.totalAmount,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: ref
                              .localizedStyle(AgoraTokens.title15)
                              .copyWith(color: theme.colorScheme.onSurface),
                        ),
                      ),
                      const SizedBox(width: AgoraTokens.s10),
                      MoneyText(
                        amount: currentOrder.total,
                        numeralStyle: AgoraTokens.numeral22,
                        color: theme.colorScheme.onSurface,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
