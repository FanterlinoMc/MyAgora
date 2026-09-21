import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/app_localizations.dart';
import '../cafe/cafe_floor_core.dart' show CafeFloorTable;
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

/// A simple, fixed notification panel that listens to `activeOrdersProvider`
/// and shows recent events. Tapping a notification opens the café table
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
    final theme = Theme.of(context);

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

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.all(12),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceVariant,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          const Icon(Icons.notifications_active_outlined),
          const SizedBox(width: 8),
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: _items.map((n) {
                  return Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: ActionChip(
                      avatar: Icon(
                        n.type == _NotifType.created
                            ? Icons.add_alert
                            : n.type == _NotifType.updated
                                ? Icons.update
                                : Icons.check_circle,
                        size: 18,
                      ),
                      label: Text(
                        '${_tableLabelFor(n.tableId, tableNumbers, l10n)} ${n.customerName}'
                            .trim(),
                      ),
                      onPressed: () {
                        // Navigate to order details; keep navigation consistent
                        // We'll push to the order details route if available
                        // Using GoRouter navigation is handled by top-level app
                        // Order id is available as n.id
                        // Mark as viewed by clearing notifications
                        _openTab(context, n, tables);
                        _clear();
                      },
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.clear_all),
            tooltip: l10n.posClear,
            onPressed: _clear,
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
