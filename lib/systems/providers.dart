// providers/coffee_shop_providers.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'analytics_dashboard.dart';
import 'models.dart';
import 'providerstable_providers.dart';
import 'servicescoffee_shop_service.dart';
import 'table_models.dart';

// ==================== SERVICE PROVIDERS ====================
final coffeeShopServiceProvider = Provider<CoffeeShopService>((ref) {
  return CoffeeShopService();
});

// ==================== STORE PROVIDERS ====================
final currentStoreProvider = StateProvider<CoffeeShop?>((ref) => null);

final storeStreamProvider =
    StreamProvider.autoDispose.family<CoffeeShop?, String>((ref, storeId) {
  final service = ref.watch(coffeeShopServiceProvider);
  return service.getStoreStream(storeId);
});

// ==================== MENU PROVIDERS ====================
final menuCategoriesProvider = StreamProvider.autoDispose
    .family<List<MenuCategory>, String>((ref, storeId) {
  final service = ref.watch(coffeeShopServiceProvider);
  return service.getCategoriesStream(storeId);
});

final menuItemsProvider =
    StreamProvider.autoDispose.family<List<MenuItem>, String>((ref, storeId) {
  final service = ref.watch(coffeeShopServiceProvider);
  return service.getMenuItemsStream(storeId);
});

final menuItemsByCategoryProvider = StreamProvider.autoDispose
    .family<List<MenuItem>, ({String storeId, String categoryId})>(
        (ref, params) {
  final service = ref.watch(coffeeShopServiceProvider);
  return service.getMenuItemsByCategoryStream(
      params.storeId, params.categoryId);
});

/// Not read by any pos screen any more. Merchant's forms still use it
/// (`drop_down.dart`, `add_business_from.dart`, `product_type.dart`), so it
/// stays declared here until it moves to a merchant file.
final selectedCategoryProvider = StateProvider<String?>((ref) => null);

/// The café menu's category filter (a category id, or null for all).
///
/// Pos-local on purpose. The menu used to write `selectedCategoryProvider`,
/// which it shared with other screens, so opening or closing a café menu reset
/// their category.
final posMenuCategoryProvider = StateProvider<String?>((ref) => null);

// ==================== CART PROVIDERS ====================
final cartProvider =
    NotifierProvider<CartNotifier, List<CartItem>>(CartNotifier.new);

class CartNotifier extends Notifier<List<CartItem>> {
  @override
  List<CartItem> build() {
    return [];
  }

  void addItem(CartItem item) {
    final index =
        state.indexWhere((existing) => existing.menuItemId == item.menuItemId);

    if (index != -1) {
      final existing = state[index];
      final updated = existing.copyWith(
        quantity: existing.quantity + item.quantity,
        total: existing.basePrice * (existing.quantity + item.quantity),
      );
      state = [...state]..[index] = updated;
    } else {
      state = [...state, item];
    }

    // Save to Firestore if we have the required IDs
    // This will be handled by the cart screen when it's opened
  }

  void updateQuantity(String cartItemId, int quantity) {
    if (quantity <= 0) {
      removeItem(cartItemId);
      return;
    }

    final index = state.indexWhere((item) => item.cartItemId == cartItemId);
    if (index != -1) {
      final item = state[index];
      final updated = item.copyWith(
        quantity: quantity,
        total: item.basePrice * quantity,
      );
      state = [...state]..[index] = updated;
    }
  }

  void removeItem(String cartItemId) {
    state = state.where((item) => item.cartItemId != cartItemId).toList();
  }

  void clear() {
    state = [];
  }

  double get total => state.fold(0.0, (sum, item) => sum + (item.total));
}

// ==================== ORDER PROVIDERS ====================
final activeOrdersProvider =
    StreamProvider.autoDispose.family<List<Order>, String>((ref, storeId) {
  final service = ref.watch(coffeeShopServiceProvider);
  return service.getActiveOrdersStream(storeId);
});

final tableOrdersProvider = StreamProvider.autoDispose
    .family<List<Order>, ({String storeId, String tableId})>((ref, params) {
  final service = ref.watch(coffeeShopServiceProvider);
  return service.getTableOrdersStream(params.storeId, params.tableId);
});

// Order History Provider - shows completed orders
final orderHistoryProvider = StreamProvider.autoDispose
    .family<List<Order>, ({String storeId, String? tableId})>((ref, params) {
  final service = ref.watch(coffeeShopServiceProvider);
  return service.getOrderHistoryStream(params.storeId, tableId: params.tableId);
});

// Analytics Provider
final analyticsProvider =
    StreamProvider.autoDispose.family<AnalyticsData, String>((ref, storeId) {
  final service = ref.watch(coffeeShopServiceProvider);
  return service.getAnalyticsStream(storeId);
});

final orderDetailsProvider =
    FutureProvider.autoDispose.family<Order?, String>((ref, orderId) async {
  final service = ref.watch(coffeeShopServiceProvider);
  return service.getOrder(orderId);
});

final orderStreamProvider =
    StreamProvider.autoDispose.family<Order?, String>((ref, orderId) {
  final service = ref.watch(coffeeShopServiceProvider);
  return service.getOrderStream(orderId);
});

// ==================== TABLE PROVIDERS ====================
final currentTableProvider = StateProvider<String?>((ref) => null);

// Current active order for the customer session (optional)
final currentOrderProvider = StateProvider<String?>((ref) => null);

final tablesProvider = StreamProvider.autoDispose
    .family<List<CoffeeShopTable>, String>((ref, storeId) {
  final service = ref.watch(coffeeShopServiceProvider);
  return service.getTablesStream();
});

// ==================== TABLE GRID MANAGEMENT ====================
// Filter state for table grid (All, Available, Occupied, Reserved)
enum TableStatusFilter { all, available, occupied, reserved }

final tableStatusFilterProvider = StateProvider<TableStatusFilter>((ref) {
  return TableStatusFilter.all;
});

// View mode: grid or list
enum TableViewMode { grid, list }

final tableViewModeProvider = StateProvider<TableViewMode>((ref) {
  return TableViewMode.grid;
});

// Filtered and sorted table stream for grid display
final filteredTablePrioritiesProvider =
    StreamProvider.autoDispose<List<TablePriority>>((ref) {
  final prioritiesAsync = ref.watch(tablePrioritiesProvider);
  final statusFilter = ref.watch(tableStatusFilterProvider);

  return prioritiesAsync.when(
    data: (priorities) async* {
      // Filter by status
      final filtered = priorities.where((p) {
        final status = p.table.status.toLowerCase();
        switch (statusFilter) {
          case TableStatusFilter.available:
            return status == 'available';
          case TableStatusFilter.occupied:
            return status == 'occupied';
          case TableStatusFilter.reserved:
            return status == 'reserved';
          case TableStatusFilter.all:
            return true;
        }
      }).toList();

      // Sort: urgent first, then by priority
      filtered.sort((a, b) {
        if (a.priority != b.priority) {
          return b.priority.index.compareTo(a.priority.index);
        }
        return a.table.tableNumber.compareTo(b.table.tableNumber);
      });

      yield filtered;
    },
    loading: () async* {
      yield [];
    },
    error: (_, __) async* {
      yield [];
    },
  );
});
