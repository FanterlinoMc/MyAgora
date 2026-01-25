import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../Widgets/adaptive_appbar.dart';
import 'models.dart';
import 'pos/notification_panel.dart';
import 'pos/timer_badge.dart';
import 'pos/wall_display.dart';
import 'providers.dart' hide tablesProvider;
import 'providerstable_providers.dart';
import 'table_card.dart';
import 'table_models.dart';

class ManageTablesV2 extends ConsumerWidget {
  const ManageTablesV2({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final wallDisplay = ref.watch(wallDisplayModeProvider);

    // Show wall display mode if enabled
    if (wallDisplay) {
      return const WallDisplayMode();
    }

    final prioritiesAsync = ref.watch(tablePrioritiesProvider);
    final statsAsync = ref.watch(tableStatsProvider);
    final selectedTable = ref.watch(selectedTableProvider);

    return Scaffold(
      backgroundColor: theme.colorScheme.background,
      appBar: AdaptiveAppBar(
        title: const Text('Table Management'),
        actions: [
          // Wall display toggle
          Consumer(
            builder: (context, ref2, _) {
              final wall = ref2.watch(wallDisplayModeProvider);
              return IconButton(
                icon: Icon(wall ? Icons.tv : Icons.tv_off),
                tooltip: wall ? 'Exit Wall Display' : 'Wall Display',
                onPressed: () =>
                    ref2.read(wallDisplayModeProvider.notifier).state = !wall,
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.add),
            tooltip: 'Add New Table',
            onPressed: () => context.push('/CreateTables'),
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
            onPressed: () {
              ref.invalidate(tablePrioritiesProvider);
              ref.invalidate(tableStatsProvider);
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Notification panel (real-time POS alerts)
          const NotificationPanel(),
          // Statistics
          statsAsync.when(
            data: (stats) => TableStatsCard(stats: stats),
            loading: () => const LinearProgressIndicator(),
            error: (_, __) => Container(),
          ),

          // Priority Alert Banner
          prioritiesAsync.when(
            data: (priorities) {
              final urgentTables = priorities
                  .where((p) => p.priority == PriorityLevel.urgent)
                  .toList();
              if (urgentTables.isNotEmpty) {
                return _buildPriorityAlertBanner(context, urgentTables);
              }
              return const SizedBox.shrink();
            },
            loading: () => const SizedBox.shrink(),
            error: (_, __) => const SizedBox.shrink(),
          ),

          // Tables List
          Expanded(
            child: prioritiesAsync.when(
              data: (priorities) => priorities.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.table_restaurant_outlined,
                            size: 64,
                            color: theme.colorScheme.onSurface.withOpacity(0.3),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'No tables yet',
                            style: theme.textTheme.titleMedium,
                          ),
                          const SizedBox(height: 8),
                          ElevatedButton.icon(
                            onPressed: () => context.push('/CreateTables'),
                            icon: const Icon(Icons.add),
                            label: const Text('Create First Table'),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: priorities.length,
                      itemBuilder: (context, index) {
                        final priority = priorities[index];
                        return _buildPriorityTableCard(context, ref, priority);
                      },
                    ),
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, stack) => Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.error_outline,
                      size: 64,
                      color: theme.colorScheme.error,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Failed to load tables',
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    ElevatedButton.icon(
                      onPressed: () => ref.invalidate(tablePrioritiesProvider),
                      icon: const Icon(Icons.refresh),
                      label: const Text('Try Again'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<String?> _showAssignDialog(BuildContext context) async {
    String? name;
    return await showDialog<String?>(
      context: context,
      builder: (context) {
        final controller = TextEditingController();
        return AlertDialog(
          title: const Text('Assign Waiter'),
          content: TextField(
            controller: controller,
            decoration: const InputDecoration(labelText: 'Waiter name'),
            autofocus: true,
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Cancel')),
            ElevatedButton(
                onPressed: () =>
                    Navigator.of(context).pop(controller.text.trim()),
                child: const Text('Assign')),
          ],
        );
      },
    );
  }

  void _showDeleteDialog(
      BuildContext context, WidgetRef ref, CoffeeShopTable table) {
    showDialog(
      context: context,
      builder: (context) => AnimatedPadding(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
        padding: MediaQuery.of(context).viewInsets,
        child: AlertDialog(
          title: const Text('Delete Table'),
          content: Text(
              'Are you sure you want to delete Table ${table.tableNumber}? This action cannot be undone.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                final service = ref.read(tableServiceProvider);
                final success = await service.deleteTable(table.id);

                if (context.mounted) {
                  if (success) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Table ${table.tableNumber} deleted'),
                        backgroundColor: Colors.green,
                      ),
                    );
                    Navigator.of(context).pop();
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Failed to delete table'),
                        backgroundColor: Colors.red,
                      ),
                    );
                  }
                }
              },
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              child: const Text('Delete'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPriorityAlertBanner(
      BuildContext context, List<TablePriority> urgentTables) {
    final theme = Theme.of(context);
    final tableNames =
        urgentTables.map((p) => 'Table ${p.table.tableNumber}').join(', ');

    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.red.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.red.shade200),
      ),
      child: Row(
        children: [
          Icon(Icons.warning, color: Colors.red.shade700),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Urgent Attention Required',
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: Colors.red.shade700,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  '$tableNames have been waiting for 30+ minutes',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: Colors.red.shade600,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            icon: Icon(Icons.close, color: Colors.red.shade700),
            onPressed: () {
              // Could add logic to dismiss the alert temporarily
            },
            tooltip: 'Dismiss',
          ),
        ],
      ),
    );
  }

  void _showTableDetails(
      BuildContext context, WidgetRef ref, CoffeeShopTable table) {
    showModalBottomSheet(
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => _TableDetailsBottomSheet(
        table: table,
        onEdit: () {
          Navigator.of(context).pop();
          context.go('/CreateTables', extra: table);
        },
        onDelete: () => _showDeleteDialog(context, ref, table),
        onViewOrders: () {
          Navigator.of(context).pop();
          _showTableOrders(context, ref, table);
        },
        onViewHistory: () {
          Navigator.of(context).pop();
          _showTableOrders(context, ref, table);
        },
      ),
    );
  }

  void _showTableOrders(
      BuildContext context, WidgetRef ref, CoffeeShopTable table) {
    showDialog(
      context: context,
      builder: (context) => _TableOrdersDialog(
        storeId: table.storeId,
        tableId: table.id,
        tableNumber: table.tableNumber,
        onShowTableDetails: _showTableDetails,
        onShowTableOrders: _showTableOrders,
      ),
    );
  }

  Widget _buildPriorityTableCard(
      BuildContext context, WidgetRef ref, TablePriority priority) {
    final theme = Theme.of(context);
    final table = priority.table;

    // Get priority color
    Color priorityColor;
    IconData priorityIcon;
    String priorityText = '';

    switch (priority.priority) {
      case PriorityLevel.urgent:
        priorityColor = Colors.red;
        priorityIcon = Icons.warning;
        priorityText = priority.waitingTime != null
            ? '${priority.waitingTime!.inMinutes}m waiting'
            : 'Urgent';
        break;
      case PriorityLevel.high:
        priorityColor = Colors.orange;
        priorityIcon = Icons.schedule;
        priorityText = priority.waitingTime != null
            ? '${priority.waitingTime!.inMinutes}m waiting'
            : 'High Priority';
        break;
      case PriorityLevel.medium:
        priorityColor = Colors.yellow.shade700;
        priorityIcon = Icons.access_time;
        priorityText = priority.waitingTime != null
            ? '${priority.waitingTime!.inMinutes}m waiting'
            : 'Medium Priority';
        break;
      case PriorityLevel.low:
        priorityColor = Colors.green;
        priorityIcon = Icons.check_circle;
        priorityText = table.status == 'available' ? 'Available' : 'Ready';
        break;
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: priority.priority == PriorityLevel.urgent ? 4 : 2,
      child: InkWell(
        onTap: () => _showTableOrders(context, ref, table),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header with table number and priority indicator
              Row(
                children: [
                  Text(
                    'Table ${table.tableNumber}',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Show live timer when available
                  if (priority.oldestOrderTime != null) ...[
                    TimerBadge(start: priority.oldestOrderTime!),
                    const SizedBox(width: 8),
                  ],
                  const Spacer(),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: priorityColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: priorityColor.withOpacity(0.3)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(priorityIcon, size: 16, color: priorityColor),
                        const SizedBox(width: 4),
                        Text(
                          priorityText,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: priorityColor,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              // Status and order info
              Row(
                children: [
                  Icon(
                    table.status == 'available'
                        ? Icons.check_circle
                        : Icons.restaurant,
                    size: 18,
                    color: table.status == 'available'
                        ? Colors.green
                        : Colors.orange,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    table.status.toUpperCase(),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: table.status == 'available'
                          ? Colors.green
                          : Colors.orange,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  if (priority.activeOrdersCount > 0) ...[
                    const SizedBox(width: 16),
                    Icon(Icons.receipt,
                        size: 18, color: theme.colorScheme.primary),
                    const SizedBox(width: 4),
                    Text(
                      '${priority.activeOrdersCount} active order${priority.activeOrdersCount > 1 ? 's' : ''}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  ],
                ],
              ),

              // Capacity and location
              if (table.capacity != null || table.location != null) ...[
                const SizedBox(height: 4),
                Row(
                  children: [
                    if (table.capacity != null) ...[
                      Icon(Icons.people,
                          size: 16, color: theme.colorScheme.onSurfaceVariant),
                      const SizedBox(width: 4),
                      Text(
                        '${table.capacity} seats',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                    if (table.location != null) ...[
                      const SizedBox(width: 16),
                      Icon(Icons.location_on,
                          size: 16, color: theme.colorScheme.onSurfaceVariant),
                      const SizedBox(width: 4),
                      Text(
                        table.location!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ],

              // Action buttons
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton.icon(
                    onPressed: () => _showTableDetails(context, ref, table),
                    icon: const Icon(Icons.more_vert, size: 18),
                    label: const Text('Details'),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (table.status == 'occupied')
                    ElevatedButton.icon(
                      onPressed: () => _showTableOrders(context, ref, table),
                      icon: const Icon(Icons.receipt, size: 18),
                      label: Text('Orders (${priority.activeOrdersCount})'),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                      ),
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

// Table Details Bottom Sheet
class _TableDetailsBottomSheet extends StatelessWidget {
  final CoffeeShopTable table;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onViewOrders;
  final VoidCallback onViewHistory;

  const _TableDetailsBottomSheet({
    required this.table,
    required this.onEdit,
    required this.onDelete,
    required this.onViewOrders,
    required this.onViewHistory,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // Use a fixed-height container inside the modal so the sheet sits higher
    final height = MediaQuery.of(context).size.height * 0.50;
    final isDark = theme.brightness == Brightness.dark;
    final handleColor =
        theme.colorScheme.onSurface.withOpacity(isDark ? 0.2 : 0.12);
    return SizedBox(
      height: height,
      child: Container(
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          children: [
            Container(
              margin: const EdgeInsets.only(top: 12),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: handleColor,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Table ${table.tableNumber}',
                      style: theme.textTheme.headlineSmall,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    TableInfoCard(table: table),
                    const SizedBox(height: 16),
                    // Action Buttons
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: onViewOrders,
                            icon: const Icon(Icons.receipt_long),
                            label: const Text('View Orders'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: onViewHistory,
                            icon: const Icon(Icons.history),
                            label: const Text('History'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    // Edit and Delete buttons
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: onEdit,
                            icon: const Icon(Icons.edit),
                            label: const Text('Edit'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: onDelete,
                            icon: const Icon(Icons.delete),
                            label: const Text('Delete'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.red,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(
      BuildContext context, String label, String value, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        children: [
          Icon(icon, color: Theme.of(context).colorScheme.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                Text(
                  value,
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// Table Orders Dialog with Tabs
class _TableOrdersDialog extends ConsumerStatefulWidget {
  final String storeId;
  final String tableId;
  final String tableNumber;
  final void Function(BuildContext, WidgetRef, CoffeeShopTable)
      onShowTableDetails;
  final void Function(BuildContext, WidgetRef, CoffeeShopTable)
      onShowTableOrders;

  const _TableOrdersDialog({
    required this.storeId,
    required this.tableId,
    required this.tableNumber,
    required this.onShowTableDetails,
    required this.onShowTableOrders,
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
    final activeOrdersAsync = ref.watch(
      tableOrdersProvider((storeId: widget.storeId, tableId: widget.tableId)),
    );
    final historyOrdersAsync = ref.watch(
      orderHistoryProvider((storeId: widget.storeId, tableId: widget.tableId)),
    );

    return AlertDialog(
      title: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text('Table ${widget.tableNumber} Orders'),
          if (activeOrdersAsync.value != null &&
              activeOrdersAsync.value!.isNotEmpty)
            TextButton.icon(
              onPressed: () =>
                  _clearTable(context, ref, widget.storeId, widget.tableId),
              icon: const Icon(Icons.clear_all, size: 18),
              label: const Text('Clear Table'),
              style: TextButton.styleFrom(
                foregroundColor: theme.colorScheme.error,
              ),
            ),
        ],
      ),
      content: SizedBox(
        width: double.maxFinite,
        height: 500,
        child: Column(
          children: [
            TabBar(
              controller: _tabController,
              tabs: const [
                Tab(text: 'Active Orders'),
                Tab(text: 'History'),
              ],
            ),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  // Active Orders Tab
                  activeOrdersAsync.when(
                    data: (orders) {
                      if (orders.isEmpty) {
                        return Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.shopping_cart_outlined,
                                size: 48, color: Colors.grey),
                            const SizedBox(height: 16),
                            const Text('No active orders'),
                            const SizedBox(height: 8),
                            Text(
                              'Active orders for this table will appear here',
                              style: theme.textTheme.bodySmall,
                              textAlign: TextAlign.center,
                            ),
                          ],
                        );
                      }

                      return ListView.builder(
                        itemCount: orders.length,
                        itemBuilder: (context, index) {
                          final order = orders[index];
                          return _buildOrderCard(context, theme, ref, order);
                        },
                      );
                    },
                    loading: () => Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.shopping_cart_outlined,
                            size: 48, color: Colors.grey),
                        const SizedBox(height: 16),
                        const Text('No active orders'),
                        const SizedBox(height: 8),
                        Text(
                          'Active orders for this table will appear here',
                          style: theme.textTheme.bodySmall,
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                    error: (error, stack) => Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.error_outline,
                            size: 48, color: theme.colorScheme.error),
                        const SizedBox(height: 16),
                        Text(
                          'Error loading orders',
                          style: theme.textTheme.titleMedium,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          error.toString(),
                          style: theme.textTheme.bodySmall,
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                  // History Tab
                  historyOrdersAsync.when(
                    data: (orders) {
                      if (orders.isEmpty) {
                        return Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.history,
                                size: 48, color: Colors.grey),
                            const SizedBox(height: 16),
                            const Text('No order history'),
                            const SizedBox(height: 8),
                            Text(
                              'Completed orders will appear here',
                              style: theme.textTheme.bodySmall,
                              textAlign: TextAlign.center,
                            ),
                          ],
                        );
                      }

                      // Group by date
                      final groupedOrders = _groupOrdersByDate(orders);
                      return ListView.builder(
                        padding: const EdgeInsets.all(8),
                        itemCount: groupedOrders.length,
                        itemBuilder: (context, index) {
                          final dateGroup = groupedOrders[index];
                          return _buildHistoryDateGroup(
                              context, theme, dateGroup);
                        },
                      );
                    },
                    loading: () => const Center(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: CircularProgressIndicator(),
                      ),
                    ),
                    error: (error, stack) => Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.error_outline,
                            size: 48, color: theme.colorScheme.error),
                        const SizedBox(height: 16),
                        Text(
                          'Error loading history',
                          style: theme.textTheme.titleMedium,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          error.toString(),
                          style: theme.textTheme.bodySmall,
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Close'),
        ),
      ],
    );
  }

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

  Widget _buildHistoryDateGroup(
    BuildContext context,
    ThemeData theme,
    MapEntry<String, List<Order>> dateGroup,
  ) {
    final date = DateTime.parse(dateGroup.key);
    final isToday = _isToday(date);
    final isYesterday = _isYesterday(date);

    String dateLabel;
    if (isToday) {
      dateLabel = 'Today';
    } else if (isYesterday) {
      dateLabel = 'Yesterday';
    } else {
      dateLabel = DateFormat('MMM d, yyyy').format(date);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
          child: Row(
            children: [
              Container(
                width: 3,
                height: 16,
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                dateLabel,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '${dateGroup.value.length}',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
        ...dateGroup.value.map((order) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _buildHistoryOrderCard(context, theme, order),
            )),
        const SizedBox(height: 8),
      ],
    );
  }

  Widget _buildHistoryOrderCard(
      BuildContext context, ThemeData theme, Order order) {
    return Card(
      margin: EdgeInsets.zero,
      elevation: 1,
      child: InkWell(
        onTap: () => _showOrderDetails(context, theme, ref, order),
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Order #${order.id.substring(0, 8)}',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (order.customerName != null &&
                        order.customerName!.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        order.customerName!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurface.withOpacity(0.6),
                        ),
                      ),
                    ],
                    const SizedBox(height: 4),
                    Text(
                      DateFormat('h:mm a').format(order.createdAt),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurface.withOpacity(0.5),
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '\$${order.total.toStringAsFixed(2)}',
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${order.items.length} items',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurface.withOpacity(0.5),
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  bool _isToday(DateTime date) {
    final now = DateTime.now();
    return date.year == now.year &&
        date.month == now.month &&
        date.day == now.day;
  }

  bool _isYesterday(DateTime date) {
    final yesterday = DateTime.now().subtract(const Duration(days: 1));
    return date.year == yesterday.year &&
        date.month == yesterday.month &&
        date.day == yesterday.day;
  }

  Widget _buildOrderCard(
      BuildContext context, ThemeData theme, WidgetRef ref, Order order) {
    final statusColor = _getStatusColor(theme, order.status);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      child: InkWell(
        onTap: () => _showOrderDetails(context, theme, ref, order),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header Row
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              'Order #${order.id.substring(0, 8)}',
                              style: theme.textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Icon(
                              Icons.arrow_forward_ios,
                              size: 14,
                              color:
                                  theme.colorScheme.onSurface.withOpacity(0.4),
                            ),
                          ],
                        ),
                        if (order.customerName != null &&
                            order.customerName!.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              Icon(
                                Icons.person_outline,
                                size: 16,
                                color: theme.colorScheme.onSurface
                                    .withOpacity(0.6),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                order.customerName!,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: theme.colorScheme.onSurface
                                      .withOpacity(0.7),
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(width: 12),
                              // Waiter display / assignment
                              if (order.waiterName != null &&
                                  order.waiterName!.isNotEmpty)
                                Row(
                                  children: [
                                    const SizedBox(width: 6),
                                    CircleAvatar(
                                      radius: 10,
                                      child: Text(order.waiterName!
                                          .substring(0, 1)
                                          .toUpperCase()),
                                    ),
                                    const SizedBox(width: 6),
                                    Text(order.waiterName!,
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(
                                                fontWeight: FontWeight.w600)),
                                  ],
                                )
                              else
                                TextButton(
                                  onPressed: () async {
                                    final controller = TextEditingController();
                                    final name = await showDialog<String?>(
                                      context: context,
                                      builder: (context) => AnimatedPadding(
                                        duration:
                                            const Duration(milliseconds: 200),
                                        curve: Curves.easeOut,
                                        padding:
                                            MediaQuery.of(context).viewInsets,
                                        child: AlertDialog(
                                          title: const Text('Assign Waiter'),
                                          content: TextField(
                                            controller: controller,
                                            decoration: const InputDecoration(
                                                labelText: 'Waiter name'),
                                            autofocus: true,
                                          ),
                                          actions: [
                                            TextButton(
                                                onPressed: () =>
                                                    Navigator.of(context).pop(),
                                                child: const Text('Cancel')),
                                            ElevatedButton(
                                                onPressed: () =>
                                                    Navigator.of(context).pop(
                                                        controller.text.trim()),
                                                child: const Text('Assign')),
                                          ],
                                        ),
                                      ),
                                    );
                                    if (name != null &&
                                        name.trim().isNotEmpty) {
                                      await ref
                                          .read(coffeeShopServiceProvider)
                                          .assignWaiter(order.id, name.trim());
                                    }
                                  },
                                  child: const Text('Assign Waiter'),
                                ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: statusColor.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      order.status.toUpperCase(),
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: statusColor,
                        fontWeight: FontWeight.bold,
                        fontSize: 11,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Order Items List
              if (order.items.isNotEmpty) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceVariant.withOpacity(0.5),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    children: [
                      ...order.items.map((item) => Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: _buildOrderItemRow(theme, item),
                          )),
                      if (order.items.length > 1)
                        Divider(
                          height: 20,
                          thickness: 1,
                          color: theme.colorScheme.onSurface.withOpacity(0.1),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],

              // Total Price - Prominent Display
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: theme.colorScheme.primary.withOpacity(0.3),
                    width: 1,
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Total Amount',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      '\$${order.total.toStringAsFixed(2)}',
                      style: theme.textTheme.titleLarge?.copyWith(
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.bold,
                        fontSize: 20,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 12),

              // Quick Status Update Buttons (Cashier Features)
              if (order.status != 'completed' && order.status != 'cancelled')
                _buildQuickStatusButtons(
                    context, theme, ref, order, order.storeId, order.tableId),

              const SizedBox(height: 8),
              // Split / Assign / Actions Row
              Row(
                children: [
                  OutlinedButton.icon(
                    onPressed: () async {
                      final newId = await ref
                          .read(coffeeShopServiceProvider)
                          .splitOrder(order.id);
                      if (newId != null && context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                              content: Text(
                                  'Split created: ${newId.substring(0, 8)}')),
                        );
                      }
                    },
                    icon: const Icon(Icons.call_split),
                    label: const Text('Split'),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton.icon(
                    onPressed: () async {
                      // Load table model then open orders dialog
                      final service = ref.read(tableServiceProvider);
                      try {
                        final table =
                            await service.getTableStream(order.tableId).first;
                        if (table != null) {
                          widget.onShowTableOrders(context, ref, table);
                        } else {
                          if (context.mounted)
                            ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                    content: Text('Table info not available')));
                        }
                      } catch (e) {
                        if (context.mounted)
                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                              content: Text('Failed to load table: $e')));
                      }
                    },
                    icon: const Icon(Icons.receipt_long),
                    label: const Text('Orders'),
                  ),
                ],
              ),

              const SizedBox(height: 12),

              // Footer Info
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.access_time,
                        size: 14,
                        color: theme.colorScheme.onSurface.withOpacity(0.6),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        _formatDate(order.createdAt),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurface.withOpacity(0.6),
                        ),
                      ),
                    ],
                  ),
                  Text(
                    '${order.items.length} item${order.items.length != 1 ? 's' : ''}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurface.withOpacity(0.6),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),

              // Notes
              if (order.notes != null && order.notes!.isNotEmpty) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceVariant,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.note_outlined,
                        size: 18,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          order.notes!,
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOrderItemRow(ThemeData theme, CartItem item) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Item Image
        if (item.imageUrl != null && item.imageUrl!.isNotEmpty)
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: Image.network(
              item.imageUrl!,
              width: 50,
              height: 50,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => Container(
                width: 50,
                height: 50,
                color: theme.colorScheme.surfaceVariant,
                child: Icon(
                  Icons.image_not_supported,
                  size: 18,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          )
        else
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceVariant,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Icon(
              Icons.restaurant_menu,
              size: 18,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      item.name,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (item.quantity > 1)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primary.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        'x${item.quantity}',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                ],
              ),
              if (item.customizations != null &&
                  item.customizations!.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  item.customizations!.entries
                      .map((e) => '${e.key}: ${e.value}')
                      .join(' • '),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurface.withOpacity(0.6),
                    fontSize: 11,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(width: 8),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              '\$${item.basePrice.toStringAsFixed(2)}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurface.withOpacity(0.7),
                decoration:
                    item.quantity > 1 ? TextDecoration.lineThrough : null,
              ),
            ),
            if (item.quantity > 1)
              Text(
                '\$${item.total.toStringAsFixed(2)}',
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.primary,
                ),
              )
            else
              Text(
                '\$${item.total.toStringAsFixed(2)}',
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.primary,
                ),
              ),
          ],
        ),
      ],
    );
  }

  void _showOrderDetails(
      BuildContext context, ThemeData theme, WidgetRef ref, Order order) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _OrderDetailsBottomSheet(
        order: order,
        storeId: order.storeId,
        tableId: order.tableId,
      ),
    );
  }

  Widget _buildOrderItemImage(ThemeData theme, CartItem item) {
    return Stack(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: item.imageUrl != null && item.imageUrl!.isNotEmpty
              ? Image.network(
                  item.imageUrl!,
                  width: 60,
                  height: 60,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => Container(
                    width: 60,
                    height: 60,
                    color: theme.colorScheme.surfaceVariant,
                    child: Icon(
                      Icons.image_not_supported,
                      size: 20,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                )
              : Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceVariant,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    Icons.restaurant_menu,
                    size: 20,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
        ),
        if (item.quantity > 1)
          Positioned(
            top: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
              decoration: BoxDecoration(
                color: theme.colorScheme.primary,
                borderRadius: const BorderRadius.only(
                  topRight: Radius.circular(8),
                  bottomLeft: Radius.circular(8),
                ),
              ),
              child: Text(
                'x${item.quantity}',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onPrimary,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildQuickStatusButtons(
    BuildContext context,
    ThemeData theme,
    WidgetRef ref,
    Order order,
    String storeId,
    String tableId,
  ) {
    final service = ref.read(coffeeShopServiceProvider);
    final currentStatus = order.status.toLowerCase();

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        if (currentStatus != 'preparing')
          _buildStatusButton(
            context,
            theme,
            'Preparing',
            Colors.blue,
            () => _updateOrderStatus(
                context, ref, service, order.id, 'preparing', storeId, tableId),
          ),
        if (currentStatus != 'ready')
          _buildStatusButton(
            context,
            theme,
            'Ready',
            Colors.green,
            () => _updateOrderStatus(
                context, ref, service, order.id, 'ready', storeId, tableId),
          ),
        _buildStatusButton(
          context,
          theme,
          'Complete',
          Colors.grey,
          () => _updateOrderStatus(
              context, ref, service, order.id, 'completed', storeId, tableId),
        ),
      ],
    );
  }

  Widget _buildStatusButton(
    BuildContext context,
    ThemeData theme,
    String label,
    Color color,
    VoidCallback onPressed,
  ) {
    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        foregroundColor: color,
        side: BorderSide(color: color),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        minimumSize: const Size(0, 36),
      ),
      child: Text(
        label,
        style: theme.textTheme.labelSmall?.copyWith(
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Future<void> _updateOrderStatus(
    BuildContext context,
    WidgetRef ref,
    dynamic service,
    String orderId,
    String status,
    String storeId,
    String tableId,
  ) async {
    try {
      await service.updateOrderStatus(orderId, status);

      // Invalidate providers to refresh UI in real-time
      ref.invalidate(tableOrdersProvider((storeId: storeId, tableId: tableId)));
      ref.invalidate(
          orderHistoryProvider((storeId: storeId, tableId: tableId)));
      ref.invalidate(orderDetailsProvider(orderId));

      if (context.mounted) {
        final message = status == 'completed'
            ? 'Order completed and moved to history'
            : 'Order status updated to ${status.toUpperCase()}';

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(message),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 2),
          ),
        );

        // If order is completed, check if all orders are completed and update table status
        if (status == 'completed') {
          // Check if there are any remaining active orders for this table
          final remainingActiveOrders =
              await service.getActiveOrdersForTable(storeId, tableId);
          if (remainingActiveOrders.isEmpty) {
            // No more active orders, set table to available
            final tableService = ref.read(tableServiceProvider);
            await tableService.updateTable(
              tableId: tableId,
              status: 'available',
            );
            // Invalidate tables provider to update status
            ref.invalidate(tablesProvider);
          }

          Navigator.of(context).pop(); // Close order details bottom sheet
        }
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error updating order status: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _clearTable(
    BuildContext context,
    WidgetRef ref,
    String storeId,
    String tableId,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AnimatedPadding(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
        padding: MediaQuery.of(context).viewInsets,
        child: AlertDialog(
          title: const Text('Clear Table'),
          content: const Text(
            'This will mark all active orders for this table as completed and set the table status to available. Continue?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(true),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
              child: const Text('Clear Table'),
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
            // Invalidate providers to refresh data
            ref.invalidate(tablesProvider);
            ref.invalidate(
                tableOrdersProvider((storeId: storeId, tableId: tableId)));
            ref.invalidate(
                orderHistoryProvider((storeId: storeId, tableId: tableId)));

            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text(
                    'Table cleared successfully. Orders moved to history.'),
                backgroundColor: Colors.green,
              ),
            );
            // Switch to history tab to show cleared orders
            _tabController.animateTo(1);
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Failed to clear table'),
                backgroundColor: Colors.red,
              ),
            );
          }
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error clearing table: ${e.toString()}'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  Color _getStatusColor(ThemeData theme, String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return Colors.orange;
      case 'preparing':
        return Colors.blue;
      case 'ready':
        return Colors.green;
      case 'completed':
        return Colors.grey;
      case 'cancelled':
        return Colors.red;
      default:
        return theme.colorScheme.primary;
    }
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inDays == 0) {
      if (difference.inHours == 0) {
        if (difference.inMinutes == 0) {
          return 'Just now';
        }
        return '${difference.inMinutes}m ago';
      }
      return '${difference.inHours}h ago';
    } else if (difference.inDays == 1) {
      return 'Yesterday';
    } else if (difference.inDays < 7) {
      return '${difference.inDays}d ago';
    } else {
      return '${date.day}/${date.month}/${date.year}';
    }
  }

  Widget _buildPriorityAlertBanner(
      BuildContext context, List<TablePriority> urgentTables) {
    final theme = Theme.of(context);
    final tableNames =
        urgentTables.map((p) => 'Table ${p.table.tableNumber}').join(', ');

    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.red.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.red.shade200),
      ),
      child: Row(
        children: [
          Icon(Icons.warning, color: Colors.red.shade700),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Urgent Attention Required',
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: Colors.red.shade700,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  '$tableNames have been waiting for 30+ minutes',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: Colors.red.shade600,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            icon: Icon(Icons.close, color: Colors.red.shade700),
            onPressed: () {
              // Could add logic to dismiss the alert temporarily
            },
            tooltip: 'Dismiss',
          ),
        ],
      ),
    );
  }

  Widget _buildPriorityTableCard(
      BuildContext context, WidgetRef ref, TablePriority priority) {
    final theme = Theme.of(context);
    final table = priority.table;

    // Get priority color
    Color priorityColor;
    IconData priorityIcon;
    String priorityText = '';

    switch (priority.priority) {
      case PriorityLevel.urgent:
        priorityColor = Colors.red;
        priorityIcon = Icons.warning;
        priorityText = priority.waitingTime != null
            ? '${priority.waitingTime!.inMinutes}m waiting'
            : 'Urgent';
        break;
      case PriorityLevel.high:
        priorityColor = Colors.orange;
        priorityIcon = Icons.schedule;
        priorityText = priority.waitingTime != null
            ? '${priority.waitingTime!.inMinutes}m waiting'
            : 'High Priority';
        break;
      case PriorityLevel.medium:
        priorityColor = Colors.yellow.shade700;
        priorityIcon = Icons.access_time;
        priorityText = priority.waitingTime != null
            ? '${priority.waitingTime!.inMinutes}m waiting'
            : 'Medium Priority';
        break;
      case PriorityLevel.low:
        priorityColor = Colors.green;
        priorityIcon = Icons.check_circle;
        priorityText = table.status == 'available' ? 'Available' : 'Ready';
        break;
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: priority.priority == PriorityLevel.urgent ? 4 : 2,
      child: InkWell(
        onTap: () {},

        /// _showTableOrders(context, ref, table),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header with table number and priority indicator
              Row(
                children: [
                  Text(
                    'Table ${table.tableNumber}',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Spacer(),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: priorityColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: priorityColor.withOpacity(0.3)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(priorityIcon, size: 16, color: priorityColor),
                        const SizedBox(width: 4),
                        Text(
                          priorityText,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: priorityColor,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              // Status and order info
              Row(
                children: [
                  Icon(
                    table.status == 'available'
                        ? Icons.check_circle
                        : Icons.restaurant,
                    size: 18,
                    color: table.status == 'available'
                        ? Colors.green
                        : Colors.orange,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    table.status.toUpperCase(),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: table.status == 'available'
                          ? Colors.green
                          : Colors.orange,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  if (priority.activeOrdersCount > 0) ...[
                    const SizedBox(width: 16),
                    Icon(Icons.receipt,
                        size: 18, color: theme.colorScheme.primary),
                    const SizedBox(width: 4),
                    Text(
                      '${priority.activeOrdersCount} active order${priority.activeOrdersCount > 1 ? 's' : ''}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  ],
                ],
              ),

              // Capacity and location
              if (table.capacity != null || table.location != null) ...[
                const SizedBox(height: 4),
                Row(
                  children: [
                    if (table.capacity != null) ...[
                      Icon(Icons.people,
                          size: 16, color: theme.colorScheme.onSurfaceVariant),
                      const SizedBox(width: 4),
                      Text(
                        '${table.capacity} seats',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                    if (table.location != null) ...[
                      const SizedBox(width: 16),
                      Icon(Icons.location_on,
                          size: 16, color: theme.colorScheme.onSurfaceVariant),
                      const SizedBox(width: 4),
                      Text(
                        table.location!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ],

              // Action buttons
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton.icon(
                    onPressed: () {},
                    // _showTableDetails(context, ref, table),
                    icon: const Icon(Icons.more_vert, size: 18),
                    label: const Text('Details'),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (table.status == 'occupied')
                    ElevatedButton.icon(
                      onPressed: () {},

                      /// _showTableOrders(context, ref, table),
                      icon: const Icon(Icons.receipt, size: 18),
                      label: Text('Orders (${priority.activeOrdersCount})'),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                      ),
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

// Order Details Bottom Sheet
class _OrderDetailsBottomSheet extends ConsumerWidget {
  final Order order;
  final String storeId;
  final String tableId;

  const _OrderDetailsBottomSheet({
    required this.order,
    required this.storeId,
    required this.tableId,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    // Watch order stream to get real-time updates
    final orderAsync = ref.watch(orderDetailsProvider(order.id));
    final currentOrder = orderAsync.valueOrNull ?? order;
    final statusColor =
        _getStatusColorForBottomSheet(theme, currentOrder.status);

    return DraggableScrollableSheet(
      initialChildSize: 0.9,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (context, scrollController) {
        return Container(
          decoration: BoxDecoration(
            color: theme.scaffoldBackgroundColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Column(
            children: [
              // Handle bar
              Container(
                margin: const EdgeInsets.only(top: 12),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: theme.colorScheme.onSurface.withOpacity(0.3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),

              // Header
              Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Order Details',
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Order #${order.id.substring(0, 8)}',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurface.withOpacity(0.6),
                          ),
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: statusColor.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        order.status.toUpperCase(),
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: statusColor,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Content
              Expanded(
                child: SingleChildScrollView(
                  controller: scrollController,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Customer Info
                      if (currentOrder.customerName != null &&
                          currentOrder.customerName!.isNotEmpty) ...[
                        _buildInfoCard(
                          theme,
                          icon: Icons.person_outline,
                          title: 'Customer',
                          value: currentOrder.customerName!,
                        ),
                        const SizedBox(height: 12),
                      ],

                      // Order Items
                      Text(
                        'Items (${currentOrder.items.length})',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      ...currentOrder.items.map((item) => Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: _buildDetailedItemCard(theme, item),
                          )),

                      const SizedBox(height: 20),

                      // Notes
                      if (currentOrder.notes != null &&
                          currentOrder.notes!.isNotEmpty) ...[
                        _buildInfoCard(
                          theme,
                          icon: Icons.note_outlined,
                          title: 'Special Notes',
                          value: currentOrder.notes!,
                        ),
                        const SizedBox(height: 20),
                      ],

                      // Order Info
                      _buildInfoCard(
                        theme,
                        icon: Icons.access_time,
                        title: 'Placed',
                        value:
                            _formatDateForBottomSheet(currentOrder.createdAt),
                      ),
                      const SizedBox(height: 12),
                      _buildInfoCard(
                        theme,
                        icon: Icons.receipt_long,
                        title: 'Total Items',
                        value:
                            '${currentOrder.items.length} item${currentOrder.items.length != 1 ? 's' : ''}',
                      ),
                    ],
                  ),
                ),
              ),

              // Total Price Footer
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withOpacity(0.1),
                  border: Border(
                    top: BorderSide(
                      color: theme.colorScheme.primary.withOpacity(0.2),
                      width: 1,
                    ),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Total Amount',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      '\$${order.total.toStringAsFixed(2)}',
                      style: theme.textTheme.headlineSmall?.copyWith(
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildInfoCard(ThemeData theme,
      {required IconData icon, required String title, required String value}) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceVariant.withOpacity(0.5),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Icon(icon, size: 20, color: theme.colorScheme.onSurfaceVariant),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurface.withOpacity(0.6),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailedItemCard(ThemeData theme, CartItem item) {
    return Card(
      elevation: 1,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Item Image
            if (item.imageUrl != null && item.imageUrl!.isNotEmpty)
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.network(
                  item.imageUrl!,
                  width: 70,
                  height: 70,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => Container(
                    width: 70,
                    height: 70,
                    color: theme.colorScheme.surfaceVariant,
                    child: Icon(
                      Icons.image_not_supported,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              )
            else
              Container(
                width: 70,
                height: 70,
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceVariant,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  Icons.restaurant_menu,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          item.name,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      if (item.quantity > 1)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.primary.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            'x${item.quantity}',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: theme.colorScheme.primary,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                    ],
                  ),
                  if (item.customizations != null &&
                      item.customizations!.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: item.customizations!.entries.map((entry) {
                        return Chip(
                          label: Text('${entry.key}: ${entry.value}'),
                          labelStyle: theme.textTheme.labelSmall,
                          padding: EdgeInsets.zero,
                          materialTapTargetSize:
                              MaterialTapTargetSize.shrinkWrap,
                          visualDensity: VisualDensity.compact,
                        );
                      }).toList(),
                    ),
                  ],
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      if (item.quantity > 1)
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '\$${item.basePrice.toStringAsFixed(2)} × ${item.quantity}',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurface
                                    .withOpacity(0.6),
                              ),
                            ),
                            Text(
                              '\$${item.total.toStringAsFixed(2)}',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: theme.colorScheme.primary,
                              ),
                            ),
                          ],
                        )
                      else
                        Text(
                          '\$${item.total.toStringAsFixed(2)}',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: theme.colorScheme.primary,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _getStatusColorForBottomSheet(ThemeData theme, String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return Colors.orange;
      case 'preparing':
        return Colors.blue;
      case 'ready':
        return Colors.green;
      case 'completed':
        return Colors.grey;
      case 'cancelled':
        return Colors.red;
      default:
        return theme.colorScheme.primary;
    }
  }

  String _formatDateForBottomSheet(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inDays == 0) {
      if (difference.inHours == 0) {
        if (difference.inMinutes == 0) {
          return 'Just now';
        }
        return '${difference.inMinutes}m ago';
      }
      return '${difference.inHours}h ago';
    } else if (difference.inDays == 1) {
      return 'Yesterday';
    } else if (difference.inDays < 7) {
      return '${difference.inDays}d ago';
    } else {
      return '${date.day}/${date.month}/${date.year}';
    }
  }
}
