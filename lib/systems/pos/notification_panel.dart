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

  @override
  void initState() {
    super.initState();
    // Listen to active orders and push new notifications when detected
    // Using ref.listen in build-time via addPostFrameCallback isn't ideal
    // so we'll set up a Riverpod listener in didChangeDependencies instead.
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // cancel previous listener if any and attach
    final store = ref.read(currentStoreProvider)?.id;
    if (store == null || store.isEmpty) return;

    ref.listen<AsyncValue<List<Order>>>(
      activeOrdersProvider(store),
      (previous, next) {
        final prevList =
            previous?.maybeWhen(data: (l) => l, orElse: () => <Order>[]) ??
                <Order>[];
        final nextList =
            next.maybeWhen(data: (l) => l, orElse: () => <Order>[]);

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
      },
    );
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
