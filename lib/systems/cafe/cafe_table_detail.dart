// CAFÉ TABLE DETAIL — the 460-wide side panel (spec §5B, anchor #table-detail).
//
// WHAT IT REPLACES. `_TableOrdersDialog`: a centred Active/History dialog with
// a status ladder per order and a "Split" button whose service method returned
// null — a control that did nothing at all (pos map, known issue 14). Nothing
// in this file is a no-op: an action the server cannot do yet is DISABLED and
// says why.
//
// THE SHAPE, TOP TO BOTTOM (spec §5B):
//   dark header   zone eyebrow · 900 52/1 table number · state badge ·
//                 "seats · opened 13:28" · people pills
//   body          "Earlier today" · the open tab GROUPED BY ROUND with a
//                 timestamp per round · Total due
//   actions       the status step (Start preparing / Mark ready) ·
//                 Another round / Close · cash · Move tab / Split / Slip ·
//                 the table's QR card
//
// CAFÉ PASS 1 (2026-09-21). "Seat guests" and "Another round" open the TILL
// with this table chosen (`cafeTillOpener`), never the guest menu, and the
// panel carries the tab's one next status step (`CafeTabStatusStep`).
//
// GROUPED BY ROUND, WHEN THERE ARE ROUNDS. `cafe_rounds` is not applied, so
// today every tab arrives as ONE synthetic round with no id. The panel then
// draws the tab's lines under a caption that says exactly that, and hides the
// per-round header, the round timestamp, the QR mark and "Mark served" rather
// than inventing a round number and a send time it does not have.
//
// WHAT THE PANEL DELIBERATELY DOES NOT DO:
//   * Move tab, Split, Slip — no server path (§7 needs a round move, a split
//     cash event and a printer). Disabled with a reason.
//   * ask for covers — `orders.metadata.covers` has no writer.
//   * take a table out of order — needs `tables.out_of_order_reason`, and the
//     spec requires the reason and the QR switch-off in one action.
//
// PRESERVED BEHAVIOUR. "Close · cash" is `CoffeeShopService.clearTable`, the
// same call the old "Clear table" made, with the same partial-failure message
// (`PosOrderStatusBatchFailed`) and the same rule that the table is freed only
// when every order closed. The server pill still writes `assignWaiter`.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../Widgets/cafe_palette.dart';
import '../../Widgets/design_tokens.dart';
import '../../helpers/localization_helper.dart';
import '../../l10n/app_localizations.dart';
import '../../ui/checkout/checkout_data.dart' show latinInt, localeCount;
import '../../ui/checkout/widgets/money_text.dart';
import '../models.dart' show Order;
import '../pos/wall_display.dart' show posOrderStatusErrorMessage;
import '../providers.dart' hide tablesProvider;
import '../providerstable_providers.dart';
import '../servicescoffee_shop_service.dart'
    show PosOrderStatusBatchFailed, PosOrderStatusRejected;
import '../table_models.dart';
import 'cafe_floor_core.dart';
import 'cafe_floor_parts.dart';
import 'cafe_floor_providers.dart';
import 'cafe_slip.dart';
import 'cafe_till_core.dart' show cafeTabNextStatus;
import 'cafe_till_providers.dart' show cafeTillOpener;

/// Open the table detail as a side panel on the trailing edge.
///
/// A panel, not a centred dialog: the spec pins it at 460 wide and full
/// height, and a barista reads it beside the floor they just tapped. On a
/// narrow phone it takes the whole width, because 460 does not fit 424.
void showCafeTableDetail(BuildContext context, CafeFloorTable table) {
  showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: const Color(0x66000000),
    transitionDuration: const Duration(milliseconds: 180),
    pageBuilder: (dialogContext, animation, secondary) {
      final width = MediaQuery.sizeOf(dialogContext).width;
      return CafeSurface(
        child: Align(
          alignment: AlignmentDirectional.centerEnd,
          child: SizedBox(
            width: width < CafeMetrics.tableDetailWidth
                ? width
                : CafeMetrics.tableDetailWidth,
            height: double.infinity,
            child: Material(
              color: CafePalette.warm.page,
              child: CafeTableDetailPanel(
                storeId: table.storeId,
                tableId: table.id,
                fallbackTableNumber: table.tableNumber,
              ),
            ),
          ),
        ),
      );
    },
    transitionBuilder: (context, animation, secondary, child) {
      // Slides in from the trailing edge, which mirrors in Arabic.
      final rtl = Directionality.of(context) == TextDirection.rtl;
      return SlideTransition(
        position: Tween<Offset>(
          begin: Offset(rtl ? -1 : 1, 0),
          end: Offset.zero,
        ).animate(
          CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
        ),
        child: child,
      );
    },
  );
}

/// The panel itself.
class CafeTableDetailPanel extends ConsumerWidget {
  const CafeTableDetailPanel({
    super.key,
    required this.storeId,
    required this.tableId,
    required this.fallbackTableNumber,
  });

  final String storeId;
  final String tableId;
  final String fallbackTableNumber;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = CafePalette.of(context);
    final l10n = AppLocalizations.of(context)!;
    final now = ref.watch(cafeNowProvider).value ?? DateTime.now();
    final settings = ref.watch(cafeShopSettingsProvider(storeId)).value;
    final tabAsync =
        ref.watch(cafeTableTabProvider((storeId: storeId, tableId: tableId)));
    final row = ref.watch(tablesProvider).value?.where((t) => t.id == tableId);
    final table = (row == null || row.isEmpty) ? null : row.first;

    final tab = tabAsync.value?.tab;
    final roundsAvailable = tabAsync.value?.roundsAvailable ?? false;

    final floorTable = CafeFloorTable(
      id: tableId,
      storeId: storeId,
      tableNumber: table?.tableNumber ?? fallbackTableNumber,
      rawStatus: table?.status ?? 'available',
      zone: table?.zone ?? '',
      seats: table?.capacity,
      outOfOrderReason: table?.outOfOrderReason,
      qrLink: table?.qrCodeUrl,
      tab: tab,
    );
    final state = floorTable.state(
      lateMinutes: settings?.lateMinutes,
      now: now,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _Header(
          table: floorTable,
          state: state,
          now: now,
          row: table,
          onClose: () => Navigator.of(context).pop(),
        ),
        Expanded(
          child: ListView(
            padding: EdgeInsetsDirectional.fromSTEB(
              AgoraTokens.s18,
              AgoraTokens.s16,
              AgoraTokens.s18,
              AgoraTokens.s26 + MediaQuery.paddingOf(context).bottom,
            ),
            children: <Widget>[
              _EarlierToday(storeId: storeId, tableId: tableId),
              const SizedBox(height: AgoraTokens.s16),
              tabAsync.when(
                data: (_) => _OpenTab(
                  tab: tab,
                  table: floorTable,
                  roundsAvailable: roundsAvailable,
                ),
                loading: () => Padding(
                  padding: const EdgeInsetsDirectional.all(AgoraTokens.s26),
                  child: Center(
                    child: CircularProgressIndicator(color: palette.accent),
                  ),
                ),
                error: (error, stack) => Text(
                  l10n.posFloorOrdersFailed,
                  style: ref
                      .localizedStyle(AgoraTokens.body135)
                      .copyWith(color: palette.alarm),
                ),
              ),
              if ((tabAsync.value?.extraTabs ?? 0) > 0) ...<Widget>[
                const SizedBox(height: AgoraTokens.s10),
                Text(
                  l10n.cafeExtraTabsNote(
                    latinInt(tabAsync.value!.extraTabs),
                  ),
                  style: ref
                      .localizedStyle(AgoraTokens.label115)
                      .copyWith(color: palette.inkDim),
                ),
              ],
              const SizedBox(height: AgoraTokens.s18),
              _Actions(
                table: floorTable,
                tab: tab,
                roundsAvailable: roundsAvailable,
              ),
              const SizedBox(height: AgoraTokens.s16),
              _QrCard(row: table),
            ],
          ),
        ),
      ],
    );
  }
}

// ── Header ──────────────────────────────────────────────────────────────────

class _Header extends ConsumerWidget {
  const _Header({
    required this.table,
    required this.state,
    required this.now,
    required this.row,
    required this.onClose,
  });

  final CafeFloorTable table;
  final CafeState state;
  final DateTime now;
  final CoffeeShopTable? row;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = CafePalette.of(context);
    final l10n = AppLocalizations.of(context)!;
    final tab = table.tab;
    final sentAt = table.oldestUnservedSentAt;
    final waited = sentAt == null ? null : cafeWaitedMinutes(sentAt, now);
    final seats = table.seats;

    final facts = <String>[
      if (seats != null && seats > 0)
        l10n.posFloorSeatsCount(localeCount(context, seats)),
      if (tab != null)
        l10n.cafeOpenedAt(cafeClockTime(context, tab.openedAt)),
      // Preparing / Ready, when staff have set one (café pass 1).
      if (tab != null && cafeTabStatusWord(l10n, tab.status) != null)
        cafeTabStatusWord(l10n, tab.status)!,
    ].join(' · ');

    return Container(
      color: palette.dark,
      padding: EdgeInsetsDirectional.fromSTEB(
        AgoraTokens.s18,
        MediaQuery.paddingOf(context).top + AgoraTokens.s14,
        AgoraTokens.s10,
        AgoraTokens.s16,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: Text(
                  table.zone.trim().isEmpty
                      ? l10n.cafeZoneUnzoned
                      : table.zone.trim(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ref
                      .localizedStyle(AgoraTokens.label115)
                      .copyWith(color: palette.card.withValues(alpha: 0.65)),
                ),
              ),
              if (row != null)
                _HeaderMenu(row: row!, onClosePanel: onClose),
              IconButton(
                icon: Icon(Icons.close, color: palette.card),
                tooltip: l10n.close,
                onPressed: onClose,
              ),
            ],
          ),
          const SizedBox(height: 2),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              Flexible(
                child: Text(
                  table.tableNumber.trim().isEmpty
                      ? l10n.posFloorUnnumbered
                      : table.tableNumber,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  // The unnumbered branch is a sentence, and 52/1 with a −1
                  // track is the worst case for Alexandria (§9). [cafeFigured]
                  // keeps the digits Western without taking the Arabic face
                  // off the words.
                  style: cafeFigured(
                    ref,
                    TextStyle(
                      fontSize: 52,
                      fontWeight: FontWeight.w900,
                      height: 1,
                      letterSpacing: -1,
                      color: palette.card,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AgoraTokens.s14),
              // The badge is drawn on the DARK header, so the palette's own
              // inverted set is used for it rather than the warm one.
              Theme(
                data: cafeTheme(Theme.of(context), palette: CafePalette.wall),
                child: CafeStateBadge(state: state, waitedMinutes: waited),
              ),
            ],
          ),
          if (facts.isNotEmpty) ...<Widget>[
            const SizedBox(height: 6),
            Text(
              facts,
              maxLines: 2,
              style: ref
                  .localizedStyle(AgoraTokens.label125)
                  .copyWith(color: palette.card.withValues(alpha: 0.75)),
            ),
          ],
          const SizedBox(height: AgoraTokens.s10),
          _PeoplePills(table: table),
        ],
      ),
    );
  }
}

/// Edit and delete the table — the two things the old details sheet could do
/// that the spec's panel has no slot for, kept here rather than dropped.
class _HeaderMenu extends ConsumerWidget {
  const _HeaderMenu({required this.row, required this.onClosePanel});

  final CoffeeShopTable row;
  final VoidCallback onClosePanel;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = CafePalette.of(context);
    final l10n = AppLocalizations.of(context)!;

    return PopupMenuButton<String>(
      icon: Icon(Icons.more_vert, color: palette.card),
      tooltip: l10n.details,
      onSelected: (value) {
        if (value == 'edit') {
          // The router is resolved BEFORE the panel pops: afterwards this
          // element is defunct and `context.go` would throw.
          final router = GoRouter.of(context);
          onClosePanel();
          router.go('/CreateTables', extra: row);
          return;
        }
        // Delete confirms OVER the panel, and the panel closes only once the
        // table is actually gone — never leaving a panel describing a table
        // that no longer exists.
        _confirmDelete(context, ref, row, onDeleted: onClosePanel);
      },
      itemBuilder: (context) => <PopupMenuEntry<String>>[
        PopupMenuItem<String>(value: 'edit', child: Text(l10n.edit)),
        PopupMenuItem<String>(value: 'delete', child: Text(l10n.delete)),
      ],
    );
  }
}

/// PRESERVED: the same delete call, the same success and failure handling.
void _confirmDelete(
  BuildContext context,
  WidgetRef ref,
  CoffeeShopTable table, {
  required VoidCallback onDeleted,
}) {
  final l10n = AppLocalizations.of(context)!;
  showDialog<void>(
    context: context,
    builder: (dialogContext) => CafeSurface(
      child: Builder(
        builder: (context) => AlertDialog(
          backgroundColor: CafePalette.of(context).card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(CafeMetrics.radiusCard),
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
            CafeButton(
              label: l10n.delete,
              tone: CafeButtonTone.alarm,
              compact: true,
              onPressed: () async {
                final service = ref.read(tableServiceProvider);
                final ok = await service.deleteTable(table.id);
                if (!dialogContext.mounted) return;
                final messenger = ScaffoldMessenger.of(dialogContext);
                Navigator.of(dialogContext).pop();
                ref.invalidate(tablesProvider);
                ref.invalidate(cafeFloorProvider);
                // The panel goes with the table it described.
                if (ok) onDeleted();
                messenger
                  ..hideCurrentSnackBar()
                  ..showSnackBar(
                    SnackBar(
                      behavior: SnackBarBehavior.floating,
                      content: Text(
                        ok
                            ? l10n.posFloorDeleted(table.tableNumber)
                            : l10n.posFloorDeleteFailed,
                      ),
                    ),
                  );
              },
            ),
          ],
        ),
      ),
    ),
  );
}

/// The two people pills: the guest the tab is named for, and the server on it.
class _PeoplePills extends ConsumerWidget {
  const _PeoplePills({required this.table});

  final CafeFloorTable table;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = CafePalette.of(context);
    final l10n = AppLocalizations.of(context)!;
    final tab = table.tab;

    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: <Widget>[
        if (tab?.guestName != null)
          _Pill(
            icon: Icons.person_outline,
            label: tab!.guestName!,
            ink: palette.card,
          ),
        _Pill(
          icon: Icons.badge_outlined,
          label: tab?.serverName ?? l10n.cafeAddServer,
          ink: palette.card,
          onTap: tab == null
              ? null
              : () => _assignServer(context, ref, tab.orderId, tab.serverName),
        ),
      ],
    );
  }
}

class _Pill extends ConsumerWidget {
  const _Pill({
    required this.icon,
    required this.label,
    required this.ink,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final Color ink;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pill = Container(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: AgoraTokens.s10,
        vertical: 5,
      ),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AgoraTokens.pill),
        border: Border.all(
          color: ink.withValues(alpha: 0.35),
          width: AgoraTokens.hairlineWidth,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 14, color: ink.withValues(alpha: 0.8)),
          const SizedBox(width: 5),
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
    );
    if (onTap == null) return pill;
    return CafeHitArea(onTap: onTap, semanticLabel: label, child: pill);
  }
}

/// PRESERVED: `assignWaiter` — the same write the old order card made.
Future<void> _assignServer(
  BuildContext context,
  WidgetRef ref,
  String orderId,
  String? current,
) async {
  final l10n = AppLocalizations.of(context)!;
  final controller = TextEditingController(text: current ?? '');

  final name = await showDialog<String>(
    context: context,
    builder: (dialogContext) => CafeSurface(
      child: Builder(
        builder: (context) => AlertDialog(
          backgroundColor: CafePalette.of(context).card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(CafeMetrics.radiusCard),
          ),
          title: Text(
            l10n.posFloorAssignWaiter,
            style: ref.localizedStyle(AgoraTokens.title17),
          ),
          content: TextField(
            controller: controller,
            autofocus: true,
            decoration: InputDecoration(labelText: l10n.posFloorWaiterName),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(l10n.cancel),
            ),
            CafeButton(
              label: l10n.posFloorAssign,
              tone: CafeButtonTone.primary,
              compact: true,
              onPressed: () =>
                  Navigator.of(dialogContext).pop(controller.text.trim()),
            ),
          ],
        ),
      ),
    ),
  );

  controller.dispose();
  if (name == null || name.isEmpty) return;
  await ref.read(coffeeShopServiceProvider).assignWaiter(orderId, name);
  ref.invalidate(cafeFloorProvider);
}

// ── Earlier today ───────────────────────────────────────────────────────────

/// Closed tabs on this table, today, and what they took (spec §5B).
///
/// Cancelled tabs are excluded and the day is the LOCAL day — the same two
/// rules café analytics follow, so the strip and the day's figures agree.
class _EarlierToday extends ConsumerWidget {
  const _EarlierToday({required this.storeId, required this.tableId});

  final String storeId;
  final String tableId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = CafePalette.of(context);
    final l10n = AppLocalizations.of(context)!;
    final closed = ref
            .watch(cafeEarlierTodayProvider(
              (storeId: storeId, tableId: tableId),
            ))
            .value ??
        const <Order>[];

    return Container(
      padding: const EdgeInsetsDirectional.all(AgoraTokens.s14),
      decoration: BoxDecoration(
        color: palette.fill.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(CafeMetrics.radiusControl),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  l10n.cafeEarlierToday,
                  style: ref
                      .localizedStyle(AgoraTokens.label125)
                      .copyWith(color: palette.inkSecondary),
                ),
              ),
              if (closed.isNotEmpty)
                MoneyText(
                  amount: closed.fold<double>(0, (sum, o) => sum + o.total),
                  numeralStyle: AgoraTokens.numeral19,
                  currencyStyle: AgoraTokens.label115,
                  color: palette.priceInk,
                ),
            ],
          ),
          const SizedBox(height: 6),
          if (closed.isEmpty)
            Text(
              l10n.cafeNoTabsClosedToday,
              style: ref
                  .localizedStyle(AgoraTokens.label115)
                  .copyWith(color: palette.inkMuted),
            )
          else
            Wrap(
              spacing: AgoraTokens.s10,
              runSpacing: 4,
              children: <Widget>[
                for (final order in closed)
                  Text(
                    '${cafeClockTime(context, order.createdAt)} · '
                    '${latinInt(order.items.length)}',
                    style: ref
                        .localizedStyle(AgoraTokens.label115)
                        .copyWith(color: palette.inkMuted),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

// ── The open tab ────────────────────────────────────────────────────────────

class _OpenTab extends ConsumerWidget {
  const _OpenTab({
    required this.tab,
    required this.table,
    required this.roundsAvailable,
  });

  final CafeTab? tab;
  final CafeFloorTable table;
  final bool roundsAvailable;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = CafePalette.of(context);
    final l10n = AppLocalizations.of(context)!;
    final tab = this.tab;

    if (tab == null) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsetsDirectional.all(AgoraTokens.s22),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(CafeMetrics.radiusCard),
          border: Border.all(
            color: palette.hairline(0.24),
            width: AgoraTokens.hairlineWidth,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(
              l10n.cafeNoTabOpen,
              style: ref
                  .localizedStyle(AgoraTokens.title15)
                  .copyWith(color: palette.ink),
            ),
            const SizedBox(height: 4),
            Text(
              l10n.cafeNoTabOpenBody,
              textAlign: TextAlign.center,
              style: ref
                  .localizedStyle(AgoraTokens.label125)
                  .copyWith(color: palette.inkMuted),
            ),
            const SizedBox(height: AgoraTokens.s14),
            CafeButton(
              label: l10n.cafeSeatGuests,
              tone: CafeButtonTone.primary,
              // The till, with this table chosen — never the guest menu
              // (café pass 1). Resolved before the panel pops.
              onPressed: () {
                final openTill = cafeTillOpener(ref);
                Navigator.of(context).pop();
                openTill(table.id);
              },
            ),
          ],
        ),
      );
    }

    final rounds = tab.roundsInOrder;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (tab.roundsAreSynthetic) ...<Widget>[
          // The honest caption: one round, because the round model is not
          // there. No invented round number, no invented send time.
          Text(
            l10n.cafeRoundsNotOnBody,
            style: ref
                .localizedStyle(AgoraTokens.label115)
                .copyWith(color: palette.inkDim),
          ),
          const SizedBox(height: AgoraTokens.s10),
          for (final round in rounds) _Lines(round: round),
        ] else
          for (final round in rounds) ...<Widget>[
            _RoundBlock(
              round: round,
              table: table,
              roundsAvailable: roundsAvailable,
            ),
            const SizedBox(height: AgoraTokens.s10),
          ],
        const SizedBox(height: AgoraTokens.s10),
        Container(
          padding: const EdgeInsetsDirectional.symmetric(
            vertical: AgoraTokens.s10,
          ),
          decoration: BoxDecoration(
            border: BorderDirectional(
              top: BorderSide(
                color: palette.hairline(0.14),
                width: AgoraTokens.hairlineWidth,
              ),
            ),
          ),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  l10n.cafeTotalDue,
                  style: ref
                      .localizedStyle(AgoraTokens.title15)
                      .copyWith(color: palette.ink),
                ),
              ),
              MoneyText(
                amount: tab.totalDue,
                numeralStyle: AgoraTokens.numeral22,
                currencyStyle: AgoraTokens.label125,
                color: palette.priceInk,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// One round: its header, its lines, and — when it is still on the bar — the
/// one action a round has (spec §7, "Mark served").
class _RoundBlock extends ConsumerWidget {
  const _RoundBlock({
    required this.round,
    required this.table,
    required this.roundsAvailable,
  });

  final CafeRound round;
  final CafeFloorTable table;
  final bool roundsAvailable;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = CafePalette.of(context);
    final l10n = AppLocalizations.of(context)!;
    final fromQr = round.source == CafeRoundSource.qr;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(CafeMetrics.radiusControl),
        border: Border.all(
          color: palette.hairline(0.13),
          width: AgoraTokens.hairlineWidth,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Container(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: AgoraTokens.s14,
              vertical: AgoraTokens.s10,
            ),
            decoration: BoxDecoration(
              // A QR round carries a tinted header, so where the order came
              // from is visible before anyone reads a word (spec §5B).
              color: fromQr ? palette.accent.withValues(alpha: 0.12) : null,
              borderRadius: BorderRadiusDirectional.only(
                topStart: const Radius.circular(CafeMetrics.radiusControl),
                topEnd: const Radius.circular(CafeMetrics.radiusControl),
              ).resolve(Directionality.of(context)),
            ),
            child: Row(
              children: <Widget>[
                if (fromQr) ...<Widget>[
                  Icon(
                    Icons.qr_code_2,
                    size: AgoraTokens.icon19,
                    color: palette.accentDeep,
                  ),
                  const SizedBox(width: 6),
                ],
                // A synthetic round is the whole tab, so its number is the
                // placeholder 1, not a recorded fact. Printing it would invent
                // a round the café never sent (spec §6.1).
                if (!round.synthetic) ...<Widget>[
                  Text(
                    l10n.cafeRoundNumber(latinInt(round.number)),
                    style: ref
                        .localizedStyle(AgoraTokens.title135)
                        .copyWith(color: palette.ink),
                  ),
                  const SizedBox(width: AgoraTokens.s10),
                ],
                Expanded(
                  child: Text(
                    round.isCancelled
                        ? l10n.cancelled
                        : round.isServed
                            ? l10n.cafeServed
                            : l10n.cafeRoundSentAt(
                                cafeClockTime(context, round.sentAt),
                              ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ref
                        .localizedStyle(AgoraTokens.label115)
                        .copyWith(
                          color: round.isCancelled
                              ? palette.alarm
                              : palette.inkMuted,
                        ),
                  ),
                ),
                if (!round.isCancelled)
                  MoneyText(
                    amount: round.total,
                    numeralStyle: AgoraTokens.numeral19,
                    currencyStyle: AgoraTokens.label115,
                    color: palette.priceInk,
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(
              AgoraTokens.s14,
              6,
              AgoraTokens.s14,
              AgoraTokens.s10,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                _Lines(round: round),
                if ((round.note ?? '').trim().isNotEmpty) ...<Widget>[
                  const SizedBox(height: 6),
                  Text(
                    round.note!.trim(),
                    style: ref
                        .localizedStyle(AgoraTokens.label115)
                        .copyWith(color: palette.inkMuted),
                  ),
                ],
                const SizedBox(height: AgoraTokens.s10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: <Widget>[
                    if (round.isOnTheBar)
                      CafeButton(
                        label: l10n.cafeMarkServed,
                        compact: true,
                        onPressed: cafeMarkServedRound(
                          context,
                          ref,
                          table,
                          round,
                          roundsAvailable: roundsAvailable,
                        ),
                        disabledReason: l10n.cafeRoundsNotOnBody,
                      ),
                    // Reprint THIS round, at the prices it was sent with.
                    CafeButton(
                      label: l10n.cafeSlip,
                      compact: true,
                      onPressed: () => showCafeSlip(
                        context,
                        storeId: table.storeId,
                        tableId: table.id,
                        roundId: round.id,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// "Mark served" for ONE round, or null when there is nothing to stamp.
VoidCallback? cafeMarkServedRound(
  BuildContext context,
  WidgetRef ref,
  CafeFloorTable table,
  CafeRound round, {
  required bool roundsAvailable,
}) {
  final roundId = round.id;
  if (!roundsAvailable || round.synthetic || roundId == null || roundId.isEmpty) {
    return null;
  }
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
          cafeRoundErrorMessage(l10n, error,
              fallback: l10n.cafeMarkServedFailed),
          bad: true,
        );
      }
    }
  };
}

/// The lines of one round, with their options under them.
class _Lines extends ConsumerWidget {
  const _Lines({required this.round});

  final CafeRound round;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = CafePalette.of(context);
    final l10n = AppLocalizations.of(context)!;

    if (round.lines.isEmpty) {
      return Text(
        l10n.posOrderNoLines,
        style: ref
            .localizedStyle(AgoraTokens.label115)
            .copyWith(color: palette.inkMuted),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        for (final line in round.lines)
          Padding(
            padding: const EdgeInsetsDirectional.only(bottom: 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                SizedBox(
                  width: 28,
                  child: Text(
                    '${latinInt(line.quantity)}×',
                    style: cafeNumerals(
                      TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                        height: 1.3,
                        color: palette.inkMuted,
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        line.name.trim().isEmpty
                            ? l10n.posOrderItemsColumn
                            : line.name,
                        style: ref
                            .localizedStyle(AgoraTokens.body135)
                            .copyWith(color: palette.ink),
                      ),
                      if (line.options.isNotEmpty)
                        Text(
                          line.options
                              .map((option) => option.name.trim())
                              .where((name) => name.isNotEmpty)
                              .join(' · '),
                          style: ref
                              .localizedStyle(AgoraTokens.label115)
                              .copyWith(color: palette.inkMuted),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                MoneyText(
                  amount: line.subtotal,
                  numeralStyle: AgoraTokens.numeral17,
                  currencyStyle: AgoraTokens.label115,
                  color: palette.inkSecondary,
                ),
              ],
            ),
          ),
      ],
    );
  }
}

// ── Actions ─────────────────────────────────────────────────────────────────

class _Actions extends ConsumerWidget {
  const _Actions({
    required this.table,
    required this.tab,
    required this.roundsAvailable,
  });

  final CafeFloorTable table;
  final CafeTab? tab;
  final bool roundsAvailable;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final tab = this.tab;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        // The tab's one next step (café pass 1): placed → Preparing → Ready.
        // Draws nothing once the tab is ready — "Close · cash" is next.
        if (tab != null && cafeTabNextStatus(tab.status) != null) ...<Widget>[
          CafeTabStatusStep(
            orderId: tab.orderId,
            status: tab.status,
            storeId: table.storeId,
            tableId: table.id,
            expand: true,
          ),
          const SizedBox(height: AgoraTokens.s10),
        ],
        Row(
          children: <Widget>[
            Expanded(
              child: CafeButton(
                label: l10n.cafeAnotherRound,
                tone: CafeButtonTone.accent,
                expand: true,
                // The till, on this table. `createOrder` attaches the round
                // to the table's open tab (the till reads it off the floor),
                // so no order id travels here any more.
                onPressed: () {
                  final openTill = cafeTillOpener(ref);
                  Navigator.of(context).pop();
                  openTill(table.id);
                },
              ),
            ),
            const SizedBox(width: AgoraTokens.s10),
            Expanded(
              child: CafeButton(
                label: l10n.cafeCloseCash,
                tone: CafeButtonTone.primary,
                expand: true,
                onPressed: tab == null
                    ? null
                    : () => _closeCash(context, ref, table),
                disabledReason: l10n.cafeNoTabOpen,
              ),
            ),
          ],
        ),
        const SizedBox(height: AgoraTokens.s10),
        // Three actions with no server path. Disabled WITH A REASON, never
        // wired to a method that returns null — which is what "Split" was.
        Row(
          children: <Widget>[
            Expanded(
              child: CafeButton(
                label: l10n.cafeMoveTab,
                compact: true,
                expand: true,
                disabledReason: l10n.cafeNotBuiltYet,
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: CafeButton(
                label: l10n.cafeSplitTab,
                compact: true,
                expand: true,
                disabledReason: l10n.cafeNotBuiltYet,
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: CafeButton(
                label: l10n.cafeSlip,
                compact: true,
                expand: true,
                // The bar slip (spec §5E). It re-reads the tab and prints the
                // RECORDED round, so a reprint cannot pick up a menu price
                // that changed since the round was sent.
                onPressed: tab == null
                    ? null
                    : () => showCafeSlip(
                          context,
                          storeId: table.storeId,
                          tableId: table.id,
                        ),
                disabledReason: l10n.cafeNoTabOpen,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

// ── The tab's status step (café pass 1, 2026-09-21) ─────────────────────────
//
// Nothing wrote `preparing` or `ready` after the wall stopped writing (it is a
// display since 2026-09-20), so the wall's Ready column and the guest's status
// ladder never moved. This is the one control that moves them: on the table
// detail and on each of the till's open-tab cards. It writes through the same
// `CoffeeShopService.updateOrderStatus` every café status change uses —
// `pos_set_order_status`, owner only, refusals never fall back — and the
// floor tile, the wall's columns and the guest ladder all read `orders.status`
// off their own streams, so one tap moves all three.

/// The words for a status change that did not happen. The two refusals a
/// barista can meet are mapped (`posOrderStatusErrorMessage`); any other
/// `success: false` envelope shows the server's own message after the
/// generic line, because an unexplained "could not update" leaves the counter
/// guessing. That message is English only — the codes are what is localised.
String cafeTabStatusErrorMessage(AppLocalizations l10n, Object error) {
  final mapped = posOrderStatusErrorMessage(l10n, error, fallback: '');
  if (mapped.isNotEmpty) return mapped;
  final cause = error is PosOrderStatusBatchFailed ? error.firstError : error;
  if (cause is PosOrderStatusRejected) {
    final said = cause.message.trim();
    if (said.isNotEmpty) return '${l10n.posFloorStatusFailed} ($said)';
  }
  return l10n.posFloorStatusFailed;
}

/// Moves one tab to [status] and refreshes what shows it. True on success.
///
/// [tableId] may be blank: a tab with no table (the till's "No table" group).
/// `updateOrderStatus` already skips its table side effects then.
Future<bool> cafeSetTabStatus(
  BuildContext context,
  WidgetRef ref, {
  required String orderId,
  required String storeId,
  required String tableId,
  required String status,
  required String doneMessage,
}) async {
  final l10n = AppLocalizations.of(context)!;
  // Read before the await: the caller may be gone by the time it returns.
  final service = ref.read(coffeeShopServiceProvider);
  try {
    await service.updateOrderStatus(orderId, status);
    ref.invalidate(cafeFloorProvider);
    if (tableId.trim().isNotEmpty) {
      ref.invalidate(
        cafeTableTabProvider((storeId: storeId, tableId: tableId)),
      );
      ref.invalidate(tablesProvider);
    }
    if (context.mounted) cafeSay(context, ref, doneMessage);
    return true;
  } catch (error) {
    if (context.mounted) {
      cafeSay(context, ref, cafeTabStatusErrorMessage(l10n, error), bad: true);
    }
    return false;
  }
}

/// The single next-step button for one open tab: "Start preparing" on a placed
/// or received tab, "Mark ready" on a preparing one, and nothing once it is
/// ready (see `cafeTabNextStatus` for why it stops there).
class CafeTabStatusStep extends ConsumerStatefulWidget {
  const CafeTabStatusStep({
    super.key,
    required this.orderId,
    required this.status,
    required this.storeId,
    required this.tableId,
    this.expand = false,
  });

  final String orderId;
  final String status;
  final String storeId;

  /// Blank for a tab with no table.
  final String tableId;
  final bool expand;

  @override
  ConsumerState<CafeTabStatusStep> createState() => _CafeTabStatusStepState();
}

class _CafeTabStatusStepState extends ConsumerState<CafeTabStatusStep> {
  /// A second tap while the first is unanswered would race two RPCs.
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final next = cafeTabNextStatus(widget.status);
    if (next == null) return const SizedBox.shrink();

    final label =
        next == 'preparing' ? l10n.cafeStepPreparing : l10n.cafeStepReady;

    return CafeButton(
      label: label,
      icon: next == 'preparing'
          ? Icons.coffee_maker_outlined
          : Icons.room_service_outlined,
      tone: CafeButtonTone.primary,
      compact: !widget.expand,
      expand: widget.expand,
      onPressed: _busy ? null : () => _step(next),
    );
  }

  Future<void> _step(String next) async {
    final l10n = AppLocalizations.of(context)!;
    setState(() => _busy = true);
    await cafeSetTabStatus(
      context,
      ref,
      orderId: widget.orderId,
      storeId: widget.storeId,
      tableId: widget.tableId,
      status: next,
      doneMessage: l10n.posFloorStatusUpdated(
        cafeTabStatusWord(l10n, next) ?? next,
      ),
    );
    if (mounted) setState(() => _busy = false);
  }
}

/// Close or cancel a tab that names no table (the till's "No table" group).
///
/// `clearTable` is keyed by table, so these go through `updateOrderStatus`
/// directly. Both ask first. Cancel exists here — and nowhere else in the
/// suite — because a tab with no table is usually a stale one nobody paid,
/// and closing it would book its money into today's takings.
Future<void> cafeEndTabWithoutTable(
  BuildContext context,
  WidgetRef ref, {
  required String orderId,
  required String storeId,
  required bool cancel,
}) async {
  final l10n = AppLocalizations.of(context)!;
  final title = cancel ? l10n.cafeCancelTab : l10n.cafeCloseCash;
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => CafeSurface(
      child: Builder(
        builder: (context) => AlertDialog(
          backgroundColor: CafePalette.of(context).card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(CafeMetrics.radiusCard),
          ),
          title: Text(title, style: ref.localizedStyle(AgoraTokens.title17)),
          content: Text(
            cancel ? l10n.cafeCancelTabBody : l10n.cafeCloseCashBody,
            style: ref.localizedStyle(AgoraTokens.body135),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(l10n.cancel),
            ),
            CafeButton(
              label: title,
              tone: cancel ? CafeButtonTone.alarm : CafeButtonTone.primary,
              compact: true,
              onPressed: () => Navigator.of(dialogContext).pop(true),
            ),
          ],
        ),
      ),
    ),
  );
  if (confirmed != true || !context.mounted) return;
  await cafeSetTabStatus(
    context,
    ref,
    orderId: orderId,
    storeId: storeId,
    tableId: '',
    status: cancel ? 'cancelled' : 'completed',
    doneMessage: cancel ? l10n.cafeTabCancelled : l10n.cafeTabClosed,
  );
}

/// PRESERVED: "Close · cash" is `clearTable` — every open order on the table
/// completed, and the table freed only when all of them closed. The partial
/// failure still names how many closed and why the rest did not.
Future<void> _closeCash(
  BuildContext context,
  WidgetRef ref,
  CafeFloorTable table,
) async {
  final l10n = AppLocalizations.of(context)!;

  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => CafeSurface(
      child: Builder(
        builder: (context) => AlertDialog(
          backgroundColor: CafePalette.of(context).card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(CafeMetrics.radiusCard),
          ),
          title: Text(
            l10n.cafeCloseCash,
            style: ref.localizedStyle(AgoraTokens.title17),
          ),
          content: Text(
            l10n.cafeCloseCashBody,
            style: ref.localizedStyle(AgoraTokens.body135),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(l10n.cancel),
            ),
            CafeButton(
              label: l10n.cafeCloseCash,
              tone: CafeButtonTone.primary,
              compact: true,
              onPressed: () => Navigator.of(dialogContext).pop(true),
            ),
          ],
        ),
      ),
    ),
  );

  if (confirmed != true) return;

  final service = ref.read(coffeeShopServiceProvider);
  try {
    final ok = await service.clearTable(
      storeId: table.storeId,
      tableId: table.id,
    );
    ref.invalidate(tablesProvider);
    ref.invalidate(cafeFloorProvider);
    ref.invalidate(cafeTableTabProvider(
      (storeId: table.storeId, tableId: table.id),
    ));
    ref.invalidate(cafeEarlierTodayProvider(
      (storeId: table.storeId, tableId: table.id),
    ));
    if (!context.mounted) return;
    cafeSay(
      context,
      ref,
      ok ? l10n.posFloorCleared : l10n.posFloorClearFailed,
      bad: !ok,
    );
    if (ok) Navigator.of(context).pop();
  } catch (error) {
    if (error is PosOrderStatusBatchFailed && error.succeeded > 0) {
      ref.invalidate(tablesProvider);
      ref.invalidate(cafeFloorProvider);
      ref.invalidate(cafeTableTabProvider(
        (storeId: table.storeId, tableId: table.id),
      ));
    }
    if (!context.mounted) return;
    final reason = posOrderStatusErrorMessage(
      l10n,
      error,
      fallback: l10n.posFloorClearFailed,
    );
    cafeSay(
      context,
      ref,
      error is PosOrderStatusBatchFailed && error.succeeded > 0
          ? l10n.posFloorClearPartial(
              latinInt(error.succeeded),
              latinInt(error.total),
              reason,
            )
          : reason,
      bad: true,
    );
  }
}

// ── The table's QR card ─────────────────────────────────────────────────────

/// Live / print / switch off / replace (spec §5B).
///
/// The three actions are the ones `TableService` already performs, so a
/// printed code keeps working exactly as it did: switching off flips
/// `metadata.qr.disabled` and leaves the token, and only "Replace" mints a new
/// one — which is why replacing asks first. "Print" opens the table editor,
/// where the printable plate, the PNG download and the share sheet live.
class _QrCard extends ConsumerWidget {
  const _QrCard({required this.row});

  final CoffeeShopTable? row;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = CafePalette.of(context);
    final l10n = AppLocalizations.of(context)!;
    final table = row;
    final link = table?.qrCodeUrl?.trim() ?? '';
    final hasCode = link.isNotEmpty;
    final off = table?.qrDisabled ?? false;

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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(
                Icons.qr_code_2,
                size: AgoraTokens.icon19,
                color: palette.inkSecondary,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  l10n.cafeTableCode,
                  style: ref
                      .localizedStyle(AgoraTokens.title135)
                      .copyWith(color: palette.ink),
                ),
              ),
              Text(
                !hasCode
                    ? l10n.cafeQrNone
                    : off
                        ? l10n.cafeQrOff
                        : l10n.cafeQrLive,
                style: ref.localizedStyle(AgoraTokens.label115).copyWith(
                      color: !hasCode || off
                          ? palette.inkDim
                          : palette.available,
                    ),
              ),
            ],
          ),
          const SizedBox(height: AgoraTokens.s10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: <Widget>[
              CafeButton(
                label: l10n.cafeQrPrint,
                compact: true,
                onPressed: table == null
                    ? null
                    : () {
                        final router = GoRouter.of(context);
                        Navigator.of(context).pop();
                        router.go('/CreateTables', extra: table);
                      },
                disabledReason: l10n.cafeQrNone,
              ),
              CafeButton(
                label: off ? l10n.cafeQrSwitchOn : l10n.cafeQrSwitchOff,
                compact: true,
                onPressed: !hasCode || table == null
                    ? null
                    : () => _flipQr(context, ref, table.id, enable: off),
                disabledReason: l10n.cafeQrNone,
              ),
              CafeButton(
                label: l10n.cafeQrReplace,
                compact: true,
                onPressed: !hasCode || table == null
                    ? null
                    : () => _replaceQr(context, ref, table.id),
                disabledReason: l10n.cafeQrNone,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

Future<void> _flipQr(
  BuildContext context,
  WidgetRef ref,
  String tableId, {
  required bool enable,
}) async {
  final l10n = AppLocalizations.of(context)!;
  final service = ref.read(tableServiceProvider);
  final ok = enable
      ? await service.enableTableQr(tableId)
      : await service.disableTableQr(tableId);
  ref.invalidate(tablesProvider);
  if (!context.mounted) return;
  cafeSay(
    context,
    ref,
    ok
        ? (enable ? l10n.cafeQrSwitchedOn : l10n.cafeQrSwitchedOff)
        : l10n.cafeQrFailed,
    bad: !ok,
  );
}

Future<void> _replaceQr(
  BuildContext context,
  WidgetRef ref,
  String tableId,
) async {
  final l10n = AppLocalizations.of(context)!;

  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => CafeSurface(
      child: Builder(
        builder: (context) => AlertDialog(
          backgroundColor: CafePalette.of(context).card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(CafeMetrics.radiusCard),
          ),
          title: Text(
            l10n.cafeQrReplaceTitle,
            style: ref.localizedStyle(AgoraTokens.title17),
          ),
          content: Text(
            l10n.cafeQrReplaceBody,
            style: ref.localizedStyle(AgoraTokens.body135),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(l10n.cancel),
            ),
            CafeButton(
              label: l10n.cafeQrReplace,
              tone: CafeButtonTone.alarm,
              compact: true,
              onPressed: () => Navigator.of(dialogContext).pop(true),
            ),
          ],
        ),
      ),
    ),
  );

  if (confirmed != true) return;

  try {
    await ref.read(tableServiceProvider).regenerateTableQr(tableId);
    ref.invalidate(tablesProvider);
    if (!context.mounted) return;
    cafeSay(context, ref, l10n.cafeQrReplaced);
  } catch (error) {
    if (!context.mounted) return;
    cafeSay(context, ref, l10n.cafeQrFailed, bad: true);
  }
}
