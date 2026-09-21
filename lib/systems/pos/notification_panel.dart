import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../Widgets/cafe_palette.dart';
import '../../Widgets/design_tokens.dart';
import '../../helpers/localization_helper.dart';
import '../../l10n/app_localizations.dart';
import '../cafe/cafe_floor_core.dart' show CafeFloorTable;
import '../cafe/cafe_floor_parts.dart'
    show CafeHitArea, cafeClockTime, cafeProse;
import '../cafe/cafe_table_detail.dart' show showCafeTableDetail;
import '../cafe/cafe_till_providers.dart'
    show cafeTillModeProvider, cafeTillTargetProvider;
import '../models.dart';
// `providers.dart` has its own dead `tablesProvider` (a family); hide it so
// `providerstable_providers.dart`'s live one (table id -> table number) is
// unambiguous, the same fix table_management_grid.dart already uses.
import '../providers.dart' hide tablesProvider;
import '../providerstable_providers.dart';
import '../table_models.dart';

/// A fixed notification strip that listens to `activeOrdersProvider` and
/// shows recent events, on the café palette (redesign pass, 2026-09-21; it
/// was a `surfaceVariant` box of Material `ActionChip`s). Tapping a notification opens the café table
/// detail for its table, or the till's "No table" group (café pass 2B; it
/// used to push the marketplace `OrderDetail`).
class NotificationPanel extends ConsumerStatefulWidget {
  const NotificationPanel({super.key});

  @override
  ConsumerState<NotificationPanel> createState() => _NotificationPanelState();
}

class _NotificationPanelState extends ConsumerState<NotificationPanel> {
  final List<_NotifItem> _items = [];

  /// Compares two emissions of the store's active orders and records what
  /// changed.
  ///
  /// Only a data-to-data change counts. The first data is the baseline, not
  /// news: without that, every order already open when the floor opens would
  /// arrive as "new". A loading or error emission is skipped too, since reading
  /// it as an empty list would report every open order as closed.
  void _onOrdersChanged(
    AsyncValue<List<Order>>? previous,
    AsyncValue<List<Order>> next,
  ) {
    if (previous is! AsyncData<List<Order>> || next is! AsyncData<List<Order>>) {
      return;
    }
    final prevList = previous.value;
    final nextList = next.value;

    final prevMap = {for (var o in prevList) o.id: o};
    final nextMap = {for (var o in nextList) o.id: o};

    for (final order in nextList) {
      if (!prevMap.containsKey(order.id)) {
        _addNotification(order, _NotifType.created);
      } else {
        final prev = prevMap[order.id]!;
        if (prev.status != order.status) {
          _addNotification(order, _NotifType.updated);
        }
      }
    }

    for (final order in prevList) {
      if (!nextMap.containsKey(order.id)) {
        _addNotification(order, _NotifType.closed);
      }
    }

    if (mounted) setState(() {});
  }

  void _addNotification(Order order, _NotifType type) {
    _items.insert(
      0,
      _NotifItem(
        id: order.id,
        tableId: order.tableId,
        customerName: order.customerName ?? '',
        time: DateTime.now(),
        type: type,
      ),
    );
    // Keep small history
    if (_items.length > 8) _items.removeRange(8, _items.length);
  }

  /// The table's number for [tableId], from the floor's own table list, never
  /// the raw uuid. `tableId` is `orders.metadata.table_id`
  /// (`_tableIdFromOrderRow`), a `tables.id`, not a `table_number`. Falls back
  /// to the neutral "Table" label when the id cannot be resolved (table
  /// deleted, list not loaded yet).
  String _tableLabelFor(
    String tableId,
    Map<String, String> tableNumbers,
    AppLocalizations l10n,
  ) {
    final number = tableNumbers[tableId];
    if (number == null || number.trim().isEmpty) return l10n.tableLabel;
    return l10n.tableWithNumber(number);
  }

  void _clear() {
    setState(() => _items.clear());
  }

  @override
  Widget build(BuildContext context) {
    // Listened HERE, in `build`, and before either early return below. It used
    // to be attached in `didChangeDependencies`, which Riverpod asserts against
    // and closes at the next build, and only when `currentStoreProvider` was
    // set, which `/ManageTables` never does. The store is the one the wall
    // display resolves: the scanned store, else the owner's own.
    final storeId = ref.watch(posActiveStoreIdProvider).valueOrNull;
    if (storeId != null) {
      ref.listen<AsyncValue<List<Order>>>(
        activeOrdersProvider(storeId),
        _onOrdersChanged,
      );
    }

    // Watched here too, before either early return below, so this build
    // always registers the subscription (autoDispose re-diffs watches every
    // build; a build that returns early does not watch it, and the provider
    // can go stale between the builds that do). The floor's own table list
    // (already loaded for `/ManageTables`), keyed by id, so a chip shows the
    // table's number instead of its uuid.
    final tables = ref.watch(tablesProvider).valueOrNull ??
        const <CoffeeShopTable>[];
    final tableNumbers = <String, String>{
      for (final table in tables) table.id: table.tableNumber,
    };

    final isWall = ref.watch(wallDisplayModeProvider);

    if (isWall) return const SizedBox.shrink();

    if (_items.isEmpty) return const SizedBox.shrink();

    final l10n = AppLocalizations.of(context)!;
    // Drawn inside `/ManageTables`' `CafeSurface`, so the palette is in scope.
    final palette = CafePalette.of(context);

    // A strip under the app bar, on the card ground with one hairline under
    // it: the café's top-bar shape, not a floating grey box.
    return Container(
      width: double.infinity,
      padding: const EdgeInsetsDirectional.fromSTEB(
        AgoraTokens.s16,
        AgoraTokens.s10,
        AgoraTokens.s10,
        AgoraTokens.s10,
      ),
      decoration: BoxDecoration(
        color: palette.card,
        border: BorderDirectional(
          bottom: BorderSide(
            color: palette.hairline(0.12),
            width: AgoraTokens.hairlineWidth,
          ),
        ),
      ),
      child: Row(
        children: <Widget>[
          Icon(
            Icons.notifications_active_outlined,
            size: AgoraTokens.icon20,
            color: palette.accentDeep,
          ),
          const SizedBox(width: AgoraTokens.s10),
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: _items.map((n) {
                  return Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: _NotifChip(
                      item: n,
                      label: _tableLabelFor(n.tableId, tableNumbers, l10n),
                      onTap: () {
                        // The chip opens the tab it is about, then the strip
                        // is cleared: it has been seen.
                        _openTab(context, n, tables);
                        _clear();
                      },
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
          const SizedBox(width: 6),
          Tooltip(
            message: l10n.posClear,
            child: CafeHitArea(
              semanticLabel: l10n.posClear,
              onTap: _clear,
              child: Icon(
                Icons.clear_all,
                size: AgoraTokens.icon22,
                color: palette.inkSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Where a chip goes (café pass 2B): the café's own surfaces, never the
  /// marketplace `OrderDetail`, which knows nothing of rounds, the table or
  /// the status step.
  ///
  /// Every chip is an in-store order: `activeOrdersProvider` reads
  /// `getActiveOrdersStream`, which keeps only `_isInStoreRow` rows. So the
  /// branch is on the TABLE: a table this floor knows opens its table detail
  /// (the same panel a tile tap opens); no table, or one that has since been
  /// deleted, opens the till, whose "No table" group lists exactly those tabs.
  void _openTab(
    BuildContext context,
    _NotifItem item,
    List<CoffeeShopTable> tables,
  ) {
    final tableId = item.tableId.trim();
    CoffeeShopTable? table;
    if (tableId.isNotEmpty) {
      for (final candidate in tables) {
        if (candidate.id == tableId) {
          table = candidate;
          break;
        }
      }
    }

    if (table == null) {
      ref.read(cafeTillTargetProvider.notifier).state = null;
      ref.read(cafeTillModeProvider.notifier).state = true;
      return;
    }

    showCafeTableDetail(
      context,
      // The panel reads its own tab; it needs only the store, the id and the
      // number to draw while that read lands.
      CafeFloorTable(
        id: table.id,
        storeId: table.storeId,
        tableNumber: table.tableNumber,
        rawStatus: table.status,
        zone: table.zone,
        seats: table.capacity,
        outOfOrderReason: table.outOfOrderReason,
        qrLink: table.qrCodeUrl,
      ),
    );
  }
}

enum _NotifType { created, updated, closed }

class _NotifItem {
  final String id;
  final String tableId;
  final String customerName;
  final DateTime time;
  final _NotifType type;

  _NotifItem(
      {required this.id,
      required this.tableId,
      required this.customerName,
      required this.time,
      required this.type});
}

/// One event, as a café chip: the table, the guest's name when the order
/// carries one, and the clock time it arrived (an event that happened, which
/// spec §2 allows). The icon's SHAPE says what kind of event it was, so the
/// kind is not carried by colour alone.
class _NotifChip extends ConsumerWidget {
  const _NotifChip({
    required this.item,
    required this.label,
    required this.onTap,
  });

  final _NotifItem item;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = CafePalette.of(context);
    final name = item.customerName.trim();

    final IconData icon;
    final Color iconInk;
    switch (item.type) {
      case _NotifType.created:
        icon = Icons.add_alert;
        iconInk = palette.accentDeep;
        break;
      case _NotifType.updated:
        icon = Icons.update;
        iconInk = palette.reservedInk;
        break;
      case _NotifType.closed:
        icon = Icons.check_circle;
        iconInk = palette.availableInk;
        break;
    }

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: CafeMetrics.minTapTarget),
      child: Material(
        color: palette.page,
        borderRadius: BorderRadius.circular(CafeMetrics.radiusChip),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(CafeMetrics.radiusChip),
          child: Container(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: 12,
              vertical: 8,
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(CafeMetrics.radiusChip),
              border: Border.all(
                color: palette.hairline(0.16),
                width: AgoraTokens.hairlineWidth,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(icon, size: AgoraTokens.icon18, color: iconInk),
                const SizedBox(width: 6),
                // "Table 4" is a phrase with a figure in it: prose, so the
                // Arabic word keeps Alexandria and the digits stay Western
                // (they are Western in the string).
                Text(
                  label,
                  maxLines: 1,
                  style: cafeProse(ref, AgoraTokens.label13).copyWith(
                    color: palette.ink,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (name.isNotEmpty) ...<Widget>[
                  const SizedBox(width: 6),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 140),
                    child: Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: cafeProse(ref, AgoraTokens.label125)
                          .copyWith(color: palette.inkSecondary),
                    ),
                  ),
                ],
                const SizedBox(width: 6),
                Text(
                  cafeClockTime(context, item.time),
                  maxLines: 1,
                  style: cafeProse(ref, AgoraTokens.label115)
                      .copyWith(color: palette.inkMuted),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
