import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'models.dart';

import 'providers.dart';
import 'servicestable_service.dart';
import 'table_models.dart';

// ==================== SERVICE PROVIDER ====================
final tableServiceProvider = Provider<TableService>((ref) {
  return TableService();
});

// ==================== STORE TABLES ====================
final tablesProvider = StreamProvider.autoDispose<List<CoffeeShopTable>>((ref) {
  final service = ref.watch(tableServiceProvider);
  return service.getTablesStream();
});

// ==================== SINGLE TABLE ====================
final tableProvider = StreamProvider.autoDispose.family<CoffeeShopTable?, String>((ref, tableId) {
  final service = ref.watch(tableServiceProvider);
  return service.getTableStream(tableId);
});

// ==================== TABLE STATISTICS ====================
final tableStatsProvider = StreamProvider.autoDispose<Map<String, int>>((ref) {
  // Watch tables stream and calculate stats in real-time
  final service = ref.watch(tableServiceProvider);
  return service.getTablesStream().map((tables) {
    final stats = <String, int>{
      'available': 0,
      'occupied': 0,
      'reserved': 0,
      'out_of_order': 0,
    };
    for (final table in tables) {
      final status = table.status;
      if (stats.containsKey(status)) {
        stats[status] = stats[status]! + 1;
      }
    }
    return stats;
  });
});

// ==================== SELECTED TABLE ====================
final selectedTableProvider = StateProvider<CoffeeShopTable?>((ref) => null);

// ==================== EDIT TABLE STATE ====================
final editTableProvider = NotifierProvider<EditTableNotifier, CoffeeShopTable?>(EditTableNotifier.new);

class EditTableNotifier extends Notifier<CoffeeShopTable?> {
  @override
  CoffeeShopTable? build() {
    return null;
  }

  void setTable(CoffeeShopTable table) {
    state = table;
  }

  void updateField({
    String? tableNumber,
    int? capacity,
    String? status,
    String? location,
    String? notes,
  }) {
    if (state != null) {
      state = state!.copyWith(
        tableNumber: tableNumber,
        capacity: capacity,
        status: status,
        location: location,
        notes: notes,
        updatedAt: DateTime.now(),
      );
    }
  }

  void clear() {
    state = null;
  }
}

// ==================== TABLE PRIORITIES ====================
class TablePriority {
  final CoffeeShopTable table;
  final DateTime? oldestOrderTime;
  final int activeOrdersCount;
  final Duration? waitingTime;
  final PriorityLevel priority;

  const TablePriority({
    required this.table,
    this.oldestOrderTime,
    required this.activeOrdersCount,
    this.waitingTime,
    required this.priority,
  });
}

enum PriorityLevel {
  low,
  medium,
  high,
  urgent,
}

final tablePrioritiesProvider = StreamProvider.autoDispose<List<TablePriority>>((ref) {
  final tablesAsync = ref.watch(tablesProvider);
  final coffeeShopService = ref.watch(coffeeShopServiceProvider);

  return tablesAsync.when(
    data: (tables) async* {
      final priorities = <TablePriority>[];

      for (final table in tables) {
        if (table.status == 'occupied') {
          try {
            // Get active orders for this table
            final orders = await coffeeShopService.getActiveOrdersForTable(table.storeId, table.id);

            if (orders.isNotEmpty) {
              final oldestOrder = orders.reduce((a, b) => a.createdAt.isBefore(b.createdAt) ? a : b);
              final waitingTime = DateTime.now().difference(oldestOrder.createdAt);
              final priority = _calculatePriority(waitingTime, orders.length);

              priorities.add(TablePriority(
                table: table,
                oldestOrderTime: oldestOrder.createdAt,
                activeOrdersCount: orders.length,
                waitingTime: waitingTime,
                priority: priority,
              ));
            } else {
              // Table marked as occupied but no active orders - should be available
              priorities.add(TablePriority(
                table: table,
                activeOrdersCount: 0,
                priority: PriorityLevel.low,
              ));
            }
          } catch (e) {
            // If we can't get orders, treat as low priority
            priorities.add(TablePriority(
              table: table,
              activeOrdersCount: 0,
              priority: PriorityLevel.low,
            ));
          }
        } else {
          // Available tables have no priority
          priorities.add(TablePriority(
            table: table,
            activeOrdersCount: 0,
            priority: PriorityLevel.low,
          ));
        }
      }

      // Sort by priority (urgent first, then by waiting time)
      priorities.sort((a, b) {
        if (a.priority != b.priority) {
          return b.priority.index.compareTo(a.priority.index); // Higher priority first
        }
        if (a.waitingTime != null && b.waitingTime != null) {
          return b.waitingTime!.compareTo(a.waitingTime!); // Longer waiting first
        }
        return a.table.tableNumber.compareTo(b.table.tableNumber);
      });

      yield priorities;
    },
    loading: () async* {
      yield [];
    },
    error: (error, stackTrace) async* {
      yield [];
    },
  );
});

PriorityLevel _calculatePriority(Duration waitingTime, int orderCount) {
  final minutes = waitingTime.inMinutes;

  if (minutes >= 30 || orderCount >= 3) {
    return PriorityLevel.urgent;
  } else if (minutes >= 15 || orderCount >= 2) {
    return PriorityLevel.high;
  } else if (minutes >= 5) {
    return PriorityLevel.medium;
  } else {
    return PriorityLevel.low;
  }
}