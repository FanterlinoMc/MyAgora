import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../models.dart';
import '../providers.dart';
import '../providerstable_providers.dart';
import 'timer_badge.dart';

/// Kitchen Display System (KDS) / Wall Display Mode
/// Optimized for large screens (TV / Wall display)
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final currentStore = ref.watch(currentStoreProvider);
    final allOrdersAsync = ref.watch(allActiveOrdersProvider);
    final prioritiesAsync = ref.watch(tablePrioritiesProvider);
    final timeStr = DateFormat('HH:mm:ss').format(DateTime.now());

    return WillPopScope(
      onWillPop: () async {
        ref.read(wallDisplayModeProvider.notifier).state = false;
        return false;
      },
      child: Scaffold(
        backgroundColor: Colors.black87,
        appBar: AppBar(
          backgroundColor: Colors.black,
          elevation: 0,
          title: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Kitchen Display System'),
              Row(
                children: [
                  Text(timeStr,
                      style: const TextStyle(
                          fontFamily: 'monospace', fontSize: 16)),
                  const SizedBox(width: 16),
                  _buildStatusIndicator(allOrdersAsync),
                ],
              ),
            ],
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: () {
                ref.invalidate(allActiveOrdersProvider);
                ref.invalidate(tablePrioritiesProvider);
              },
            ),
            IconButton(
              icon: const Icon(Icons.close),
              onPressed: () =>
                  ref.read(wallDisplayModeProvider.notifier).state = false,
            ),
          ],
        ),
        body: currentStore == null || currentStore.id.isEmpty
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.store_mall_directory,
                          size: 72, color: Colors.white54),
                      const SizedBox(height: 16),
                      const Text('No store selected',
                          style: TextStyle(color: Colors.white70)),
                      const SizedBox(height: 8),
                      ElevatedButton(
                        onPressed: () {
                          // Help users get to table management to pick a store
                          ref.read(wallDisplayModeProvider.notifier).state =
                              false;
                        },
                        child: const Text('Open Table Management'),
                      ),
                    ],
                  ),
                ),
              )
            : allOrdersAsync.when(
                data: (orders) {
                  if (orders.isEmpty) {
                    return prioritiesAsync.when(
                      data: (priorities) {
                        final occupied = priorities
                            .where((p) => p.table.status == 'occupied')
                            .toList();

                        if (occupied.isEmpty) {
                          return _buildEmptyState(theme);
                        }

                        return _buildOccupiedTablesGrid(theme, occupied);
                      },
                      loading: () =>
                          const Center(child: CircularProgressIndicator()),
                      error: (e, _) =>
                          _errorText('Error loading table priorities'),
                    );
                  }

                  final tableMap = <String, List<Order>>{};
                  for (final o in orders) {
                    tableMap.putIfAbsent(o.tableId, () => []).add(o);
                  }

                  return GridView.builder(
                    padding: const EdgeInsets.all(16),
                    gridDelegate:
                        const SliverGridDelegateWithMaxCrossAxisExtent(
                      maxCrossAxisExtent: 500,
                      childAspectRatio: 1.2,
                      crossAxisSpacing: 16,
                      mainAxisSpacing: 16,
                    ),
                    itemCount: tableMap.length,
                    itemBuilder: (_, i) {
                      final tableId = tableMap.keys.elementAt(i);
                      return _buildWallTableCard(
                          context, theme, tableId, tableMap[tableId]!);
                    },
                  );
                },
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (_, __) => _errorText('Error loading orders'),
              ),
      ),
    );
  }

  // ───────────────────────── UI HELPERS ─────────────────────────

  Widget _buildEmptyState(ThemeData theme) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.check_circle_outline, size: 96, color: Colors.green),
          const SizedBox(height: 24),
          Text('All Caught Up!',
              style: theme.textTheme.headlineSmall
                  ?.copyWith(color: Colors.white70)),
          const SizedBox(height: 8),
          const Text('No active orders',
              style: TextStyle(color: Colors.white54)),
        ],
      ),
    );
  }

  Widget _buildOccupiedTablesGrid(ThemeData theme, List<TablePriority> tables) {
    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 500,
        childAspectRatio: 1.2,
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
      ),
      itemCount: tables.length,
      itemBuilder: (_, i) => _buildEmptyTableCard(context, theme, tables[i]),
    );
  }

  Widget _errorText(String text) {
    return Center(
        child: Text(text, style: const TextStyle(color: Colors.white)));
  }

  // ───────────────────────── TABLE CARD ─────────────────────────

  Widget _buildWallTableCard(
    BuildContext context,
    ThemeData theme,
    String tableId,
    List<Order> orders,
  ) {
    final oldest =
        orders.reduce((a, b) => a.createdAt.isBefore(b.createdAt) ? a : b);
    final minutes = DateTime.now().difference(oldest.createdAt).inMinutes;

    final Color border = minutes >= 20
        ? Colors.red
        : minutes >= 15
            ? Colors.orange
            : minutes >= 10
                ? Colors.amber
                : Colors.grey;

    // Count items and status breakdown
    final totalItems = orders.fold<int>(0, (sum, o) => sum + o.items.length);
    final statusCounts = <String, int>{};
    for (final order in orders) {
      statusCounts[order.status] = (statusCounts[order.status] ?? 0) + 1;
    }

    return Container(
      decoration: BoxDecoration(
        color: Colors.grey.shade900,
        border: Border.all(color: border, width: 3),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          // Header with table info and timer
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: border.withOpacity(0.2),
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(9)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('TABLE $tableId',
                          style: theme.textTheme.headlineSmall
                              ?.copyWith(color: Colors.white)),
                      const SizedBox(height: 4),
                      Text(
                        '${orders.length} orders • $totalItems items',
                        style: const TextStyle(
                          color: Colors.white54,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                TimerBadge(start: oldest.createdAt),
              ],
            ),
          ),
          // Order details section
          Expanded(
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Status summary
                    _buildStatusSummary(statusCounts),
                    const SizedBox(height: 12),
                    // Order items list
                    _buildOrderItemsList(context, orders),
                  ],
                ),
              ),
            ),
          ),
          // Action buttons footer
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              border: Border(
                top: BorderSide(color: Colors.grey.shade700, width: 1),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildActionButton(
                  context,
                  'READY',
                  Icons.check_circle,
                  Colors.green,
                  () => _updateAllOrdersStatus(context, orders, 'ready'),
                ),
                _buildActionButton(
                  context,
                  'PREPARING',
                  Icons.hourglass_top,
                  Colors.blue,
                  () => _updateAllOrdersStatus(context, orders, 'preparing'),
                ),
                _buildActionButton(
                  context,
                  'CLEAR',
                  Icons.clear_all,
                  Colors.red,
                  () => _clearAllOrders(context, orders),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton(
    BuildContext context,
    String label,
    IconData icon,
    Color color,
    VoidCallback onPressed,
  ) {
    return SizedBox(
      height: 40,
      child: ElevatedButton.icon(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: color.withOpacity(0.2),
          foregroundColor: color,
          side: BorderSide(color: color, width: 1.5),
          padding: const EdgeInsets.symmetric(horizontal: 8),
        ),
        icon: Icon(icon, size: 18),
        label: Text(
          label,
          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }

  Widget _buildStatusSummary(Map<String, int> statusCounts) {
    final statuses = [
      ('pending', Colors.amber),
      ('preparing', Colors.blue),
      ('ready', Colors.green),
    ];

    return Row(
      children: [
        for (final (status, color) in statuses)
          if (statusCounts.containsKey(status) && statusCounts[status]! > 0)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: _buildStatusBadge(
                status,
                statusCounts[status]!,
                color,
              ),
            ),
      ],
    );
  }

  Widget _buildStatusBadge(String status, int count, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.2),
        border: Border.all(color: color, width: 1),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 4),
          Text(
            '$count ${status.toUpperCase()}',
            style: TextStyle(
                color: color, fontSize: 11, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  Widget _buildOrderItemsList(BuildContext context, List<Order> orders) {
    final allItems = <MapEntry<String, (CartItem, String, String)>>[];

    for (int i = 0; i < orders.length; i++) {
      final order = orders[i];
      for (final item in order.items) {
        allItems.add(MapEntry(
          '${order.id}-${item.cartItemId}',
          (item, order.status, order.id),
        ));
      }
    }

    if (allItems.isEmpty) {
      return const Text(
        'No items',
        style: TextStyle(color: Colors.white54, fontSize: 12),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: allItems.map((entry) {
        final item = entry.value.$1;
        final status = entry.value.$2;
        final orderId = entry.value.$3;
        final statusColor = status == 'ready'
            ? Colors.green
            : status == 'preparing'
                ? Colors.blue
                : Colors.amber;

        return GestureDetector(
          onLongPress: () => _showItemActions(context, orderId, status),
          child: Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.black26,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 4,
                    height: 50,
                    decoration: BoxDecoration(
                      color: statusColor,
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(6),
                        bottomLeft: Radius.circular(6),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${item.quantity}x ${item.name}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          if (item.customizations != null &&
                              item.customizations!.isNotEmpty)
                            Text(
                              item.customizations!.values.join(', '),
                              style: const TextStyle(
                                color: Colors.white54,
                                fontSize: 10,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          '\$${item.total.toStringAsFixed(2)}',
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 11,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: statusColor.withOpacity(0.3),
                            borderRadius: BorderRadius.circular(3),
                          ),
                          child: Text(
                            status.toUpperCase(),
                            style: TextStyle(
                              color: statusColor,
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildEmptyTableCard(
      BuildContext context, ThemeData theme, TablePriority priority) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.grey.shade800,
        border: Border.all(color: Colors.grey),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            'TABLE ${priority.table.tableNumber}',
            style: theme.textTheme.titleLarge?.copyWith(color: Colors.white),
          ),
          const SizedBox(height: 8),
          Icon(
            priority.table.status == 'available'
                ? Icons.check_circle_outline
                : Icons.info_outline,
            color: priority.table.status == 'available'
                ? Colors.green
                : Colors.grey,
            size: 36,
          ),
          const SizedBox(height: 8),
          Text(
            'No active orders',
            style: const TextStyle(color: Colors.white54, fontSize: 12),
          ),
          if (priority.table.capacity != null)
            Text(
              'Capacity: ${priority.table.capacity}',
              style: const TextStyle(color: Colors.white38, fontSize: 11),
            ),
        ],
      ),
    );
  }

  Widget _buildStatusIndicator(AsyncValue<List<Order>> ordersAsync) {
    return ordersAsync.when(
      data: (orders) {
        final c = orders.length;
        final color = c > 5
            ? Colors.red
            : c > 3
                ? Colors.orange
                : Colors.green;
        return Row(
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 8),
            Text('$c Orders', style: const TextStyle(color: Colors.white)),
          ],
        );
      },
      loading: () => const SizedBox(
          width: 16,
          height: 16,
          child: CircularProgressIndicator(strokeWidth: 2)),
      error: (_, __) => const Text('ERR', style: TextStyle(color: Colors.red)),
    );
  }

  // ───────────────────────── ORDER MANAGEMENT ─────────────────────────

  Future<void> _updateAllOrdersStatus(
    BuildContext context,
    List<Order> orders,
    String status,
  ) async {
    final service = ref.read(coffeeShopServiceProvider);

    try {
      for (final order in orders) {
        await service.updateOrderStatus(order.id, status);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${orders.length} order(s) marked as $status'),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 2),
          ),
        );
      }

      ref.invalidate(allActiveOrdersProvider);
      ref.invalidate(tablePrioritiesProvider);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error updating orders: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _clearAllOrders(
    BuildContext context,
    List<Order> orders,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.grey.shade900,
        title:
            const Text('Clear Orders?', style: TextStyle(color: Colors.white)),
        content: Text(
          'Mark ${orders.length} order(s) as completed?',
          style: const TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Clear', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await _updateAllOrdersStatus(context, orders, 'completed');
    }
  }

  void _showItemActions(BuildContext context, String orderId, String status) {
    showModalBottomSheet(
      isScrollControlled: true,
      context: context,
      backgroundColor: Colors.grey.shade900,
      builder: (ctx) => Container(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Order Status',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: Colors.white,
                  ),
            ),
            const SizedBox(height: 16),
            _buildStatusOption(
              ctx,
              'Pending',
              Colors.amber,
              'pending',
              orderId,
              status,
            ),
            const SizedBox(height: 8),
            _buildStatusOption(
              ctx,
              'Preparing',
              Colors.blue,
              'preparing',
              orderId,
              status,
            ),
            const SizedBox(height: 8),
            _buildStatusOption(
              ctx,
              'Ready',
              Colors.green,
              'ready',
              orderId,
              status,
            ),
            const SizedBox(height: 8),
            _buildStatusOption(
              ctx,
              'Completed',
              Colors.teal,
              'completed',
              orderId,
              status,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusOption(
    BuildContext context,
    String label,
    Color color,
    String statusValue,
    String orderId,
    String currentStatus,
  ) {
    final isSelected = currentStatus == statusValue;

    return Container(
      decoration: BoxDecoration(
        color: isSelected ? color.withOpacity(0.3) : Colors.transparent,
        border: Border.all(
          color: color,
          width: isSelected ? 2 : 1,
        ),
        borderRadius: BorderRadius.circular(8),
      ),
      child: ListTile(
        title: Text(
          label,
          style: TextStyle(
            color: color,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          ),
        ),
        trailing: isSelected ? Icon(Icons.check_circle, color: color) : null,
        onTap: isSelected
            ? null
            : () async {
                Navigator.pop(context);
                await _updateOrderStatus(orderId, statusValue);
              },
      ),
    );
  }

  Future<void> _updateOrderStatus(String orderId, String status) async {
    try {
      final service = ref.read(coffeeShopServiceProvider);
      await service.updateOrderStatus(orderId, status);

      ref.invalidate(allActiveOrdersProvider);
      ref.invalidate(tablePrioritiesProvider);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Order updated to $status'),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 1),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }
}
