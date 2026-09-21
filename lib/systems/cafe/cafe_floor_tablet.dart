// CAFÉ FLOOR — the counter tablet, 1194 × 834 (spec §5A, anchor #floor-tablet).
//
// WHAT CHANGED FROM THE SCREEN THIS REPLACES. The old floor was a flat grid
// sorted by a priority band, with a stats strip above it. The spec rejects
// both: "Zones, not a flat grid", and a top bar that leads with the day, the
// shop, and the three figures a counter actually reads — open tabs, covers in,
// money on the floor — before the state counts.
//
// THE ORDER DOWN THE PAGE, AND WHY:
//   1. top bar      what the room is worth right now
//   2. late banner  the one table that needs a person, with both its actions
//   3. zone bands   the room itself, in the café's own zones
// Urgency is no longer a SORT — it is a colour and a banner — so a table stays
// where the room put it and a barista can find it by memory. That is the one
// thing a ranked list cannot do for a floor.
//
// THE LATE STATE TICKS. `cafeNowProvider` re-derives it every ten seconds
// (spec §4: "must recompute on a ticking clock, not only on data change"), and
// ONE `now` feeds the tile stripe, the badge, the top bar's counts and the
// banner, so they cannot disagree.
//
// WHAT IS NOT DRAWN, BECAUSE THE DATA IS NOT THERE:
//   * covers in — `orders.metadata.covers` has no writer in this app
//   * zone revenue — behind `stores.show_zone_revenue`, off until it is read
//   * the late state at all, while `stores.late_minutes` cannot be read
//   * a reserved table's "name + time held" — there is no reservation entity

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../Widgets/cafe_palette.dart';
import '../../Widgets/design_tokens.dart';
import '../../helpers/localization_helper.dart';
import '../../l10n/app_localizations.dart';
import '../../ui/checkout/checkout_data.dart' show latinInt;
import '../providerstable_providers.dart';
import 'cafe_floor_core.dart';
import 'cafe_floor_parts.dart';
import 'cafe_floor_providers.dart';
import 'cafe_reads.dart';
import 'cafe_table_detail.dart';
import 'cafe_till_providers.dart' show cafeTillModeProvider, cafeTillOpener;

/// The widest a floor tile grows before the band adds a column. 172 is the
/// spec's tile width; past ~240 a tile stops being a dense board.
const double _tileMin = 172;
const double _tileMax = 240;
const double _tileGap = AgoraTokens.s14;

/// The counter tablet's floor.
class CafeFloorTablet extends ConsumerStatefulWidget {
  const CafeFloorTablet({super.key});

  @override
  ConsumerState<CafeFloorTablet> createState() => _CafeFloorTabletState();
}

class _CafeFloorTabletState extends ConsumerState<CafeFloorTablet> {
  final TextEditingController _find = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _find.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final floorAsync = ref.watch(cafeFloorProvider);
    final now = ref.watch(cafeNowProvider).value ?? DateTime.now();

    // The settings of the store the floor is showing. With several stores the
    // first one's rule leads the top bar; each BAND still resolves its own.
    final firstStore = floorAsync.value?.tables
            .map((table) => table.storeId)
            .firstWhere((id) => id.trim().isNotEmpty, orElse: () => '') ??
        '';
    final settings = firstStore.isEmpty
        ? null
        : ref.watch(cafeShopSettingsProvider(firstStore)).value;

    final palette = CafePalette.of(context);

    return Scaffold(
      backgroundColor: palette.page,
      body: SafeArea(
        child: floorAsync.when(
          data: (floor) => _Floor(
            floor: floor,
            settings: settings,
            now: now,
            query: _query,
            find: _find,
            onQuery: (value) => setState(() => _query = value),
          ),
          loading: () => Center(
            child: CircularProgressIndicator(color: palette.accent),
          ),
          error: (error, stack) => _FloorFailed(
            onRetry: () => ref.invalidate(cafeFloorProvider),
          ),
        ),
      ),
    );
  }
}

class _Floor extends ConsumerWidget {
  const _Floor({
    required this.floor,
    required this.settings,
    required this.now,
    required this.query,
    required this.find,
    required this.onQuery,
  });

  final CafeFloor floor;
  final CafeShopSettings? settings;
  final DateTime now;
  final String query;
  final TextEditingController find;
  final ValueChanged<String> onQuery;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = CafePalette.of(context);
    final l10n = AppLocalizations.of(context)!;
    final lateMinutes = settings?.lateMinutes;

    if (floor.tables.isEmpty) return const CafeFloorEmpty();

    final matching = floor.tables
        .where((table) => cafeTableMatches(table, query))
        .toList();
    final bands = cafeZoneBands(matching, settings?.zones ?? const <String>[]);
    final late = floor.lateTables(lateMinutes: lateMinutes, now: now);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            AgoraTokens.s18,
            AgoraTokens.s14,
            AgoraTokens.s18,
            0,
          ),
          child: _TopBar(
            floor: floor,
            settings: settings,
            now: now,
            find: find,
            onQuery: onQuery,
          ),
        ),
        if (late.isNotEmpty)
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(
              AgoraTokens.s18,
              AgoraTokens.s10,
              AgoraTokens.s18,
              0,
            ),
            child: Column(
              children: <Widget>[
                for (final table in late)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(bottom: 6),
                    child: CafeLateBanner(
                      table: table,
                      now: now,
                      onOpenTab: () => showCafeTableDetail(context, table),
                      onMarkServed: cafeMarkServedAction(
                        context,
                        ref,
                        table,
                        roundsAvailable: floor.roundsAvailable,
                      ),
                      markServedReason: floor.roundsAvailable
                          ? null
                          : l10n.cafeRoundsNotOnBody,
                    ),
                  ),
              ],
            ),
          ),
        Expanded(
          child: matching.isEmpty
              ? _NoMatches(query: query)
              : ListView.builder(
                  padding: EdgeInsetsDirectional.fromSTEB(
                    AgoraTokens.s18,
                    AgoraTokens.s16,
                    AgoraTokens.s18,
                    AgoraTokens.s26 + MediaQuery.paddingOf(context).bottom,
                  ),
                  itemCount: bands.length,
                  itemBuilder: (context, index) => _Band(
                    band: bands[index],
                    lateMinutes: lateMinutes,
                    showMoney: settings?.showZoneRevenue ?? false,
                    now: now,
                  ),
                ),
        ),
        if (floor.extraOpenTabs > 0)
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(
              AgoraTokens.s18,
              0,
              AgoraTokens.s18,
              AgoraTokens.s10,
            ),
            child: Text(
              l10n.cafeExtraTabsNote(latinInt(floor.extraOpenTabs)),
              style: ref
                  .localizedStyle(AgoraTokens.label115)
                  .copyWith(color: palette.inkDim),
            ),
          ),
        if (floor.tabsWithoutTable.isNotEmpty)
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(
              AgoraTokens.s18,
              0,
              AgoraTokens.s18,
              AgoraTokens.s10,
            ),
            child: CafeTabsWithoutTableNote(
              count: floor.tabsWithoutTable.length,
            ),
          ),
      ],
    );
  }
}

/// "Open tabs with no table: 2" and the way to them (café pass 1). Such a tab
/// has no tile, so without this line the floor would never admit it exists
/// while the wall keeps showing it. The till lists them under "No table".
/// Shared with the phone floor.
class CafeTabsWithoutTableNote extends ConsumerWidget {
  const CafeTabsWithoutTableNote({super.key, required this.count});

  final int count;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = CafePalette.of(context);
    final l10n = AppLocalizations.of(context)!;
    return Wrap(
      spacing: AgoraTokens.s10,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: <Widget>[
        Text(
          l10n.cafeTabsWithoutTableNote(latinInt(count)),
          style: cafeProse(ref, AgoraTokens.label115)
              .copyWith(color: palette.inkSecondary),
        ),
        CafeButton(
          label: l10n.cafeTabTill,
          icon: Icons.point_of_sale_outlined,
          compact: true,
          onPressed: () =>
              ref.read(cafeTillModeProvider.notifier).state = true,
        ),
      ],
    );
  }
}

/// Day + shop · the three figures · the state counts · Find a tab · New tab.
class _TopBar extends ConsumerWidget {
  const _TopBar({
    required this.floor,
    required this.settings,
    required this.now,
    required this.find,
    required this.onQuery,
  });

  final CafeFloor floor;
  final CafeShopSettings? settings;
  final DateTime now;
  final TextEditingController find;
  final ValueChanged<String> onQuery;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = CafePalette.of(context);
    final l10n = AppLocalizations.of(context)!;
    final lateMinutes = settings?.lateMinutes;
    final counts = floor.counts(lateMinutes: lateMinutes, now: now);
    final covers = floor.coversIn;

    return Container(
      padding: const EdgeInsetsDirectional.all(AgoraTokens.s14),
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(CafeMetrics.radiusCard),
        border: Border.all(
          color: palette.hairline(0.13),
          width: AgoraTokens.hairlineWidth,
        ),
      ),
      child: Wrap(
        spacing: AgoraTokens.s22,
        runSpacing: AgoraTokens.s14,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: <Widget>[
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                cafeFullDate(context, now),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: ref
                    .localizedStyle(AgoraTokens.label115)
                    .copyWith(color: palette.inkDim),
              ),
              const SizedBox(height: 2),
              Text(
                (settings?.name ?? '').trim().isEmpty
                    ? l10n.cafeFloorTitle
                    : settings!.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: ref
                    .localizedStyle(AgoraTokens.title17)
                    .copyWith(color: palette.ink),
              ),
            ],
          ),
          CafeMetric(
            label: l10n.cafeOpenTabs,
            value: latinInt(floor.openTabs),
          ),
          // Covers in: drawn only when a tab actually records covers. Nothing
          // writes `orders.metadata.covers` today, so this figure is absent
          // rather than a zero that reads as "nobody is in".
          if (covers != null)
            CafeMetric(label: l10n.cafeCoversIn, value: latinInt(covers)),
          CafeMetric(label: l10n.cafeOnTheFloor, money: floor.openMoney),
          Wrap(
            spacing: AgoraTokens.s14,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              // Late first when there is one: it is the count that changes
              // what someone does next.
              if ((counts[CafeState.late] ?? 0) > 0)
                CafeStateCount(
                  state: CafeState.late,
                  count: counts[CafeState.late]!,
                ),
              CafeStateCount(
                state: CafeState.available,
                count: counts[CafeState.available] ?? 0,
              ),
              CafeStateCount(
                state: CafeState.occupied,
                count: counts[CafeState.occupied] ?? 0,
              ),
              CafeStateCount(
                state: CafeState.reserved,
                count: counts[CafeState.reserved] ?? 0,
              ),
              if ((counts[CafeState.outOfOrder] ?? 0) > 0)
                CafeStateCount(
                  state: CafeState.outOfOrder,
                  count: counts[CafeState.outOfOrder]!,
                ),
            ],
          ),
          SizedBox(
            width: 220,
            child: TextField(
              controller: find,
              onChanged: onQuery,
              style: ref
                  .localizedStyle(AgoraTokens.body135)
                  .copyWith(color: palette.ink),
              decoration: InputDecoration(
                isDense: true,
                hintText: l10n.cafeFindTab,
                hintStyle: ref
                    .localizedStyle(AgoraTokens.body135)
                    .copyWith(color: palette.inkDim),
                prefixIcon: Icon(
                  Icons.search,
                  size: AgoraTokens.icon19,
                  color: palette.inkDim,
                ),
                contentPadding: const EdgeInsetsDirectional.symmetric(
                  horizontal: AgoraTokens.s10,
                  vertical: AgoraTokens.s10,
                ),
                filled: true,
                fillColor: palette.page,
                enabledBorder: OutlineInputBorder(
                  borderRadius:
                      BorderRadius.circular(CafeMetrics.radiusControl),
                  borderSide: BorderSide(color: palette.hairline(0.16)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius:
                      BorderRadius.circular(CafeMetrics.radiusControl),
                  borderSide: BorderSide(color: palette.accentDeep),
                ),
                border: OutlineInputBorder(
                  borderRadius:
                      BorderRadius.circular(CafeMetrics.radiusControl),
                  borderSide: BorderSide(color: palette.hairline(0.16)),
                ),
              ),
            ),
          ),
          CafeButton(
            label: l10n.cafeNewTab,
            icon: Icons.add,
            tone: CafeButtonTone.primary,
            onPressed: () => showCafeNewTabPicker(context, floor),
          ),
        ],
      ),
    );
  }
}

/// One zone band: the heading, then the tiles.
class _Band extends ConsumerWidget {
  const _Band({
    required this.band,
    required this.lateMinutes,
    required this.showMoney,
    required this.now,
  });

  final CafeZoneBand band;
  final int? lateMinutes;
  final bool showMoney;
  final DateTime now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tables = List<CafeFloorTable>.of(band.tables)
      ..sort((a, b) => cafeCompareTableNumbers(a.tableNumber, b.tableNumber));

    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: AgoraTokens.s22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          CafeZoneHeading(band: band, showMoney: showMoney),
          LayoutBuilder(
            builder: (context, constraints) {
              // Columns from the band's OWN width, so a floor inside a panel
              // is measured by the panel. The tile then fills its share rather
              // than leaving a ragged gap at the end of the row.
              final available = constraints.maxWidth.isFinite
                  ? constraints.maxWidth
                  : _tileMin;
              var columns =
                  ((available + _tileGap) / (_tileMin + _tileGap)).floor();
              if (columns < 1) columns = 1;
              var width = (available - _tileGap * (columns - 1)) / columns;
              if (width > _tileMax) {
                columns = ((available + _tileGap) / (_tileMax + _tileGap)).ceil();
                width = (available - _tileGap * (columns - 1)) / columns;
              }

              return Wrap(
                spacing: _tileGap,
                runSpacing: _tileGap,
                children: <Widget>[
                  for (final table in tables)
                    SizedBox(
                      width: width,
                      child: CafeTableTile(
                        table: table,
                        state: table.state(lateMinutes: lateMinutes, now: now),
                        now: now,
                        onOpen: () => showCafeTableDetail(context, table),
                        onSeat: () => cafeSeatGuests(ref, table),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

// ── Shared states ───────────────────────────────────────────────────────────

/// No tables on this floor yet. Shared with the phone floor.
class CafeFloorEmpty extends ConsumerWidget {
  const CafeFloorEmpty({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = CafePalette.of(context);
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
                color: palette.inkDim.withValues(alpha: 0.6),
              ),
              const SizedBox(height: AgoraTokens.s16),
              Text(
                l10n.posFloorEmptyTitle,
                textAlign: TextAlign.center,
                style: ref
                    .localizedStyle(AgoraTokens.title17)
                    .copyWith(color: palette.ink),
              ),
              const SizedBox(height: 6),
              Text(
                l10n.posFloorEmptyBody,
                textAlign: TextAlign.center,
                style: ref
                    .localizedStyle(AgoraTokens.body135)
                    .copyWith(color: palette.inkMuted),
              ),
              const SizedBox(height: AgoraTokens.s18),
              CafeButton(
                label: l10n.posFloorEmptyAction,
                icon: Icons.add,
                tone: CafeButtonTone.primary,
                onPressed: () => context.push('/CreateTables'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NoMatches extends ConsumerWidget {
  const _NoMatches({required this.query});

  final String query;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = CafePalette.of(context);
    final l10n = AppLocalizations.of(context)!;
    return Center(
      child: Padding(
        padding: const EdgeInsetsDirectional.all(AgoraTokens.s26),
        child: Text(
          l10n.cafeNoMatches(query),
          textAlign: TextAlign.center,
          style: ref
              .localizedStyle(AgoraTokens.body135)
              .copyWith(color: palette.inkMuted),
        ),
      ),
    );
  }
}

class _FloorFailed extends ConsumerWidget {
  const _FloorFailed({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = CafePalette.of(context);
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
                  .copyWith(color: palette.ink),
            ),
            const SizedBox(height: AgoraTokens.s14),
            CafeButton(label: l10n.retry, onPressed: onRetry),
          ],
        ),
      ),
    );
  }
}

// ── Actions shared by both floors ───────────────────────────────────────────

/// "Seat guests" — opens the tab on this table (spec §7): the TILL, in till
/// mode, with this table chosen (café pass 1, 2026-09-21). It used to push the
/// guest QR menu, which wrote the owner's own `cart_items` and ended on the
/// guest status page; see `cafeTillOpener`.
///
/// WHAT THIS CANNOT DO, AND WHY. The spec says seating asks for covers and
/// leaves the table occupied with no round. There is no server path for an
/// empty tab: `pos_submit_order` prices and writes LINES, and a table marked
/// occupied with nothing open is read back as available by the floor's own
/// state rule (a guest's write to `tables` matches 0 rows under RLS, so the
/// column is not evidence). So seating goes straight to order entry, where the
/// first round opens the tab — which is how every café tab in this app has
/// ever been opened. Covers is not asked, because there is nowhere true to put
/// it: `orders.metadata.covers` has no writer.
void cafeSeatGuests(WidgetRef ref, CafeFloorTable table) {
  cafeTillOpener(ref)(table.id);
}

/// "New tab" — the same thing, once a table has been chosen.
void showCafeNewTabPicker(BuildContext context, CafeFloor floor) {
  showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (sheetContext) => CafeSurface(
      child: Builder(
        builder: (context) {
          final palette = CafePalette.of(context);
          final l10n = AppLocalizations.of(context)!;
          final free = floor.tables
              .where((table) =>
                  !table.hasOpenTab &&
                  table.rawStatus.toLowerCase() != 'out_of_order')
              .toList()
            ..sort((a, b) =>
                cafeCompareTableNumbers(a.tableNumber, b.tableNumber));

          return Container(
            decoration: BoxDecoration(
              color: palette.page,
              borderRadius: const BorderRadiusDirectional.only(
                topStart: Radius.circular(CafeMetrics.radiusShellPhone),
                topEnd: Radius.circular(CafeMetrics.radiusShellPhone),
              ).resolve(Directionality.of(context)),
            ),
            padding: EdgeInsetsDirectional.fromSTEB(
              AgoraTokens.s18,
              AgoraTokens.s18,
              AgoraTokens.s18,
              AgoraTokens.s18 + MediaQuery.paddingOf(context).bottom,
            ),
            child: Consumer(
              builder: (context, ref, _) => Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    l10n.cafeNewTabWhichTable,
                    style: ref
                        .localizedStyle(AgoraTokens.title17)
                        .copyWith(color: palette.ink),
                  ),
                  const SizedBox(height: AgoraTokens.s14),
                  if (free.isEmpty)
                    Text(
                      l10n.cafeNoFreeTables,
                      style: ref
                          .localizedStyle(AgoraTokens.body135)
                          .copyWith(color: palette.inkMuted),
                    )
                  else
                    Wrap(
                      spacing: AgoraTokens.s10,
                      runSpacing: AgoraTokens.s10,
                      children: <Widget>[
                        for (final table in free)
                          CafeButton(
                            label: cafeTableName(l10n, table),
                            compact: true,
                            onPressed: () {
                              // Resolved before the sheet pops: afterwards
                              // this element is defunct.
                              final openTill = cafeTillOpener(ref);
                              Navigator.of(sheetContext).pop();
                              openTill(table.id);
                            },
                          ),
                      ],
                    ),
                ],
              ),
            ),
          );
        },
      ),
    ),
  );
}

/// "Mark served", or null when there is nothing to stamp.
///
/// Returns null — which DISABLES the control, with its reason — whenever the
/// round model is not there: `20260920_cafe_rounds.sql` is unapplied, so the
/// tab is one synthetic round with no id and `pos_set_round_state` has nothing
/// to mark. A no-op button would be worse than a disabled one.
VoidCallback? cafeMarkServedAction(
  BuildContext context,
  WidgetRef ref,
  CafeFloorTable table, {
  required bool roundsAvailable,
}) {
  if (!roundsAvailable) return null;
  final tab = table.tab;
  if (tab == null || tab.roundsAreSynthetic) return null;
  final round = tab.roundsInOrder.where((round) => round.isOnTheBar).toList();
  if (round.isEmpty) return null;
  final roundId = round.first.id;
  if (roundId == null || roundId.isEmpty) return null;

  return () async {
    final l10n = AppLocalizations.of(context)!;
    try {
      await ref.read(cafeReadsProvider).markRoundServed(roundId);
      ref.invalidate(cafeFloorProvider);
      ref.invalidate(cafeTableTabProvider(
        (storeId: table.storeId, tableId: table.id),
      ));
      if (context.mounted) cafeSay(context, ref, l10n.cafeMarkedServed);
    } catch (error) {
      if (context.mounted) {
        cafeSay(
          context,
          ref,
          cafeRoundErrorMessage(
            l10n,
            error,
            fallback: l10n.cafeMarkServedFailed,
          ),
          bad: true,
        );
      }
    }
  };
}

/// Both floors refresh the same two feeds.
void cafeRefreshFloor(WidgetRef ref) {
  ref.invalidate(tablesProvider);
  ref.invalidate(cafeFloorProvider);
}
