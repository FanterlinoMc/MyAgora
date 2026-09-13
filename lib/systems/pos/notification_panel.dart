import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../l10n/app_localizations.dart';
import '../models.dart';
import '../providers.dart';
import '../providerstable_providers.dart';

/// A simple, fixed notification panel that listens to `activeOrdersProvider`
/// and shows recent events. Tapping a notification navigates to the order.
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
        tableNumber: order.tableId,
        customerName: order.customerName ?? '',
        time: DateTime.now(),
        type: type,
      ),
    );
    // Keep small history
    if (_items.length > 8) _items.removeRange(8, _items.length);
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
                        '${l10n.tableLabel} ${n.tableNumber} ${n.customerName}',
                      ),
                      onPressed: () {
                        // Navigate to order details; keep navigation consistent
                        // We'll push to the order details route if available
                        // Using GoRouter navigation is handled by top-level app
                        // Order id is available as n.id
                        // Mark as viewed by clearing notifications
                        _navigateToOrder(context, n.id);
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

  void _navigateToOrder(BuildContext context, String orderId) {
    if (orderId.trim().isEmpty) {
      return;
    }

    context.pushNamed(
      'OrderDetail',
      extra: orderId,
    );
  }
}

enum _NotifType { created, updated, closed }

class _NotifItem {
  final String id;
  final String tableNumber;
  final String customerName;
  final DateTime time;
  final _NotifType type;

  _NotifItem(
      {required this.id,
      required this.tableNumber,
      required this.customerName,
      required this.time,
      required this.type});
}
