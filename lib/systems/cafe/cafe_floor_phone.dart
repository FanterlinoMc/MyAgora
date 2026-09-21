// CAFÉ FLOOR — the owner's phone, 424 × 764 (spec §5A, anchor #floor-phone).
//
// "Same floor, zone chips instead of bands, 62 px tab bar: Floor · Till ·
// Slips · Trade." Same parts as the tablet, same state resolution, same
// ticking clock — only the posture changes, which is the rule §I sets for the
// Arabic build and which holds here for the same reason: two floors that drift
// are two things to keep true.
//
// THE TAB BAR (café pass 1, 2026-09-21): Floor · Till · Menu · Trade, all
// four live. Until this pass Till, Slips and Trade were drawn disabled as
// "Not built yet." although the till, the menu manager and Trade existed —
// they were reachable only from the ≥ 900 px till rail, so a phone could not
// reach them at all. Till flips the shell's till mode (the till has a phone
// composition now); Menu and Trade push the same surfaces the rail pushes.
// SLIPS WAS REPLACED BY MENU, a deviation from §5A's list: there is no slips
// LIST surface, and a slip is always one tab's — it prints from the table
// detail (whole tab, or one round) and after every send. A tab that leads to
// nothing is what this pass removes.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../Widgets/cafe_palette.dart';
import '../../Widgets/design_tokens.dart';
import '../../helpers/localization_helper.dart';
import '../../l10n/app_localizations.dart';
import '../../ui/checkout/checkout_data.dart' show latinInt;
import 'cafe_floor_core.dart';
import 'cafe_floor_parts.dart';
import 'cafe_floor_providers.dart';
import 'cafe_floor_tablet.dart'
    show
        CafeFloorEmpty,
        CafeTabsWithoutTableNote,
        cafeMarkServedAction,
        cafeSeatGuests,
        showCafeNewTabPicker;
import 'cafe_menu_manager.dart' show showCafeMenuManager;
import 'cafe_reads.dart';
import 'cafe_table_detail.dart';
import 'cafe_till_providers.dart' show cafeTillModeProvider;
import 'cafe_trade.dart' show showCafeTrade;

/// The owner's phone floor.
class CafeFloorPhone extends ConsumerStatefulWidget {
  const CafeFloorPhone({super.key});

  @override
  ConsumerState<CafeFloorPhone> createState() => _CafeFloorPhoneState();
}

class _CafeFloorPhoneState extends ConsumerState<CafeFloorPhone> {
  /// The selected zone chip, or null for "all".
  String? _zone;

  @override
  Widget build(BuildContext context) {
    final palette = CafePalette.of(context);
    final floorAsync = ref.watch(cafeFloorProvider);
    final now = ref.watch(cafeNowProvider).value ?? DateTime.now();

    final firstStore = floorAsync.value?.tables
            .map((table) => table.storeId)
            .firstWhere((id) => id.trim().isNotEmpty, orElse: () => '') ??
        '';
    final settings = firstStore.isEmpty
        ? null
        : ref.watch(cafeShopSettingsProvider(firstStore)).value;

    return Scaffold(
      backgroundColor: palette.page,
      body: SafeArea(
        bottom: false,
        child: floorAsync.when(
          data: (floor) => floor.tables.isEmpty
              ? const CafeFloorEmpty()
              : _PhoneFloor(
                  floor: floor,
                  settings: settings,
                  now: now,
                  zone: _zone,
                  onZone: (zone) => setState(() => _zone = zone),
                ),
          loading: () => Center(
            child: CircularProgressIndicator(color: palette.accent),
          ),
          error: (error, stack) => Center(
            child: Padding(
              padding: const EdgeInsetsDirectional.all(AgoraTokens.s26),
              child: CafeButton(
                label: AppLocalizations.of(context)!.retry,
                onPressed: () => ref.invalidate(cafeFloorProvider),
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: CafePhoneTabBar(
        current: CafePhoneTab.floor,
        storeId: firstStore,
      ),
    );
  }
}

class _PhoneFloor extends ConsumerWidget {
  const _PhoneFloor({
    required this.floor,
    required this.settings,
    required this.now,
    required this.zone,
    required this.onZone,
  });

  final CafeFloor floor;
  final CafeShopSettings? settings;
  final DateTime now;
  final String? zone;
  final ValueChanged<String?> onZone;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = CafePalette.of(context);
    final l10n = AppLocalizations.of(context)!;
    final lateMinutes = settings?.lateMinutes;
    final counts = floor.counts(lateMinutes: lateMinutes, now: now);
    final bands = cafeZoneBands(floor.tables, settings?.zones ?? const <String>[]);
    final late = floor.lateTables(lateMinutes: lateMinutes, now: now);

    final visible = zone == null
        ? floor.tables
        : floor.tables
            .where((table) => table.zone.trim().toLowerCase() == zone)
            .toList();
    final sorted = List<CafeFloorTable>.of(visible)
      ..sort((a, b) => cafeCompareTableNumbers(a.tableNumber, b.tableNumber));

    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: AgoraTokens.mobileFrame.width),
        child: ListView(
          padding: EdgeInsetsDirectional.fromSTEB(
            AgoraTokens.mobilePageInset,
            AgoraTokens.s14,
            AgoraTokens.mobilePageInset,
            AgoraTokens.s26,
          ),
          children: <Widget>[
            // Day + shop, then the figures — the same top bar, stacked.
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
                  .localizedStyle(AgoraTokens.title20)
                  .copyWith(color: palette.ink),
            ),
            const SizedBox(height: AgoraTokens.s14),
            Wrap(
              spacing: AgoraTokens.s22,
              runSpacing: AgoraTokens.s10,
              children: <Widget>[
                CafeMetric(
                  label: l10n.cafeOpenTabs,
                  value: latinInt(floor.openTabs),
                ),
                if (floor.coversIn != null)
                  CafeMetric(
                    label: l10n.cafeCoversIn,
                    value: latinInt(floor.coversIn!),
                  ),
                CafeMetric(label: l10n.cafeOnTheFloor, money: floor.openMoney),
              ],
            ),
            const SizedBox(height: AgoraTokens.s10),
            Wrap(
              spacing: AgoraTokens.s14,
              runSpacing: 6,
              children: <Widget>[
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

            // The late banner, as a card inside the scroll (spec §5A).
            for (final table in late) ...<Widget>[
              const SizedBox(height: AgoraTokens.s14),
              CafeLateBanner(
                table: table,
                now: now,
                asCard: true,
                onOpenTab: () => showCafeTableDetail(context, table),
                onMarkServed: cafeMarkServedAction(
                  context,
                  ref,
                  table,
                  roundsAvailable: floor.roundsAvailable,
                ),
                markServedReason:
                    floor.roundsAvailable ? null : l10n.cafeRoundsNotOnBody,
              ),
            ],

            const SizedBox(height: AgoraTokens.s16),
            // Zone chips, not bands.
            if (bands.length > 1)
              SizedBox(
                height: CafeMetrics.minTapTarget + AgoraTokens.s10,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: <Widget>[
                    CafeZoneChip(
                      label: l10n.posMenuCategoryAll,
                      selected: zone == null,
                      count: floor.tables.length,
                      onTap: () => onZone(null),
                    ),
                    for (final band in bands) ...<Widget>[
                      const SizedBox(width: 6),
                      CafeZoneChip(
                        label: band.isUnzoned ? l10n.cafeZoneUnzoned : band.zone,
                        selected: zone == band.zone.trim().toLowerCase(),
                        count: band.tableCount,
                        onTap: () => onZone(band.zone.trim().toLowerCase()),
                      ),
                    ],
                  ],
                ),
              ),
            const SizedBox(height: AgoraTokens.s10),

            // Two up. `GridView` inside a `ListView` needs shrinkWrap and no
            // scrolling of its own; the tile's own minimum still governs its
            // height, so a raised text size grows the row rather than clipping.
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: EdgeInsets.zero,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: AgoraTokens.s10,
                mainAxisSpacing: AgoraTokens.s10,
                // §10: 112 is a MINIMUM. A grid needs one extent for the row,
                // so the extent grows with the reader's text setting (capped,
                // so a very large one cannot leave a single tile on screen)
                // instead of clipping the tile's own minimum.
                mainAxisExtent: CafeMetrics.minFloorTilePhone *
                    MediaQuery.textScalerOf(context)
                        .scale(100)
                        .clamp(100.0, 160.0) /
                    100.0,
              ),
              itemCount: sorted.length,
              itemBuilder: (context, index) {
                final table = sorted[index];
                return CafeTableTile(
                  table: table,
                  state: table.state(lateMinutes: lateMinutes, now: now),
                  now: now,
                  compact: true,
                  onOpen: () => showCafeTableDetail(context, table),
                  onSeat: () => cafeSeatGuests(ref, table),
                );
              },
            ),

            const SizedBox(height: AgoraTokens.s16),
            CafeButton(
              label: l10n.cafeNewTab,
              icon: Icons.add,
              tone: CafeButtonTone.primary,
              expand: true,
              onPressed: () => showCafeNewTabPicker(context, floor),
            ),
            if (floor.extraOpenTabs > 0) ...<Widget>[
              const SizedBox(height: AgoraTokens.s10),
              Text(
                l10n.cafeExtraTabsNote(latinInt(floor.extraOpenTabs)),
                style: ref
                    .localizedStyle(AgoraTokens.label115)
                    .copyWith(color: palette.inkDim),
              ),
            ],
            if (floor.tabsWithoutTable.isNotEmpty) ...<Widget>[
              const SizedBox(height: AgoraTokens.s10),
              CafeTabsWithoutTableNote(count: floor.tabsWithoutTable.length),
            ],
          ],
        ),
      ),
    );
  }
}

/// Which tab of the phone bar is the current surface.
enum CafePhoneTab { floor, till }

/// Floor · Till · Menu · Trade (spec §5A, with Slips replaced by Menu — see
/// the file header). A 62 px MINIMUM, never a fixed 62.
///
/// Floor and Till are the shell's two postures (`cafeTillModeProvider`), so
/// they switch in place. Menu and Trade are pushed, exactly as the till rail
/// pushes them, because they are somewhere you go and come back from.
class CafePhoneTabBar extends ConsumerWidget {
  const CafePhoneTabBar({
    super.key,
    required this.current,
    required this.storeId,
  });

  final CafePhoneTab current;

  /// The café the counter is working in. Empty is fine: the menu manager and
  /// Trade both resolve the signed-in owner's own store themselves.
  final String storeId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = CafePalette.of(context);
    final l10n = AppLocalizations.of(context)!;

    return Container(
      constraints: const BoxConstraints(minHeight: CafeMetrics.minPhoneTabBar),
      padding: EdgeInsetsDirectional.only(
        bottom: MediaQuery.paddingOf(context).bottom,
      ),
      decoration: BoxDecoration(
        color: palette.card,
        border: BorderDirectional(
          top: BorderSide(
            color: palette.hairline(0.10),
            width: AgoraTokens.hairlineWidth,
          ),
        ),
      ),
      child: Row(
        children: <Widget>[
          _Tab(
            icon: Icons.table_restaurant_outlined,
            label: l10n.cafeFloorTitle,
            selected: current == CafePhoneTab.floor,
            onTap: () =>
                ref.read(cafeTillModeProvider.notifier).state = false,
          ),
          _Tab(
            icon: Icons.point_of_sale_outlined,
            label: l10n.cafeTabTill,
            selected: current == CafePhoneTab.till,
            onTap: () => ref.read(cafeTillModeProvider.notifier).state = true,
          ),
          _Tab(
            icon: Icons.restaurant_menu_outlined,
            label: l10n.cafeTillNavMenu,
            onTap: () => showCafeMenuManager(context, storeId: storeId),
          ),
          _Tab(
            icon: Icons.insights_outlined,
            label: l10n.cafeTabTrade,
            onTap: () => showCafeTrade(context, storeId: storeId),
          ),
        ],
      ),
    );
  }
}

class _Tab extends ConsumerWidget {
  const _Tab({
    required this.icon,
    required this.label,
    required this.onTap,
    this.selected = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool selected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = CafePalette.of(context);
    final ink = selected ? palette.accentDeep : palette.inkSecondary;

    return Expanded(
      child: Semantics(
        selected: selected,
        button: true,
        child: InkWell(
          // The selected tab is already on screen; tapping it again does
          // nothing rather than rebuilding the surface under the reader.
          onTap: selected ? null : onTap,
          child: ConstrainedBox(
            constraints:
                const BoxConstraints(minHeight: CafeMetrics.minTapTarget),
            child: Padding(
              padding: const EdgeInsetsDirectional.symmetric(
                vertical: AgoraTokens.s10,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Icon(icon, size: AgoraTokens.icon19, color: ink),
                  const SizedBox(height: 2),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ref
                        .localizedStyle(AgoraTokens.label115)
                        .copyWith(color: ink),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
