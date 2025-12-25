// providers/coffee_shop_providers.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart' hide Order;

import 'models.dart';
import 'servicescoffee_shop_service.dart.dart';
import 'table_models.dart';
import 'analytics_dashboard.dart';

// ==================== SERVICE PROVIDERS ====================
final coffeeShopServiceProvider = Provider<CoffeeShopService>((ref) {
  return CoffeeShopService();
});

// ==================== STORE PROVIDERS ====================
final currentStoreProvider = StateProvider<CoffeeShop?>((ref) => null);

final storeStreamProvider = StreamProvider.autoDispose.family<CoffeeShop?, String>((ref, storeId) {
  final service = ref.watch(coffeeShopServiceProvider);
  return service.getStoreStream(storeId);
});

// ==================== MENU PROVIDERS ====================
final menuCategoriesProvider = StreamProvider.autoDispose.family<List<MenuCategory>, String>((ref, storeId) {
  final service = ref.watch(coffeeShopServiceProvider);
  return service.getCategoriesStream(storeId);
});

final menuItemsProvider = StreamProvider.autoDispose.family<List<MenuItem>, String>((ref, storeId) {
  final service = ref.watch(coffeeShopServiceProvider);
  return service.getMenuItemsStream(storeId);
});

final menuItemsByCategoryProvider = StreamProvider.autoDispose.family<List<MenuItem>, ({String storeId, String categoryId})>((ref, params) {
  final service = ref.watch(coffeeShopServiceProvider);
  return service.getMenuItemsByCategoryStream(params.storeId, params.categoryId);
});

final selectedCategoryProvider = StateProvider<String?>((ref) => null);

// ==================== CART PROVIDERS ====================
final cartProvider = NotifierProvider<CartNotifier, List<CartItem>>(CartNotifier.new);

class CartNotifier extends Notifier<List<CartItem>> {
  @override
  List<CartItem> build() {
    return [];
  }

  void addItem(CartItem item) {
    final index = state.indexWhere((existing) => existing.menuItemId == item.menuItemId);
    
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
final activeOrdersProvider = StreamProvider.autoDispose.family<List<Order>, String>((ref, storeId) {
  final service = ref.watch(coffeeShopServiceProvider);
  return service.getActiveOrdersStream(storeId);
});

final tableOrdersProvider = StreamProvider.autoDispose.family<List<Order>, ({String storeId, String tableId})>((ref, params) {
  final service = ref.watch(coffeeShopServiceProvider);
  return service.getTableOrdersStream(params.storeId, params.tableId);
});

// Order History Provider - shows completed orders
final orderHistoryProvider = StreamProvider.autoDispose.family<List<Order>, ({String storeId, String? tableId})>((ref, params) {
  final service = ref.watch(coffeeShopServiceProvider);
  return service.getOrderHistoryStream(params.storeId, tableId: params.tableId);
});

// Analytics Provider
final analyticsProvider = StreamProvider.autoDispose.family<AnalyticsData, String>((ref, storeId) {
  final service = ref.watch(coffeeShopServiceProvider);
  return service.getAnalyticsStream(storeId);
});

final orderDetailsProvider = FutureProvider.autoDispose.family<Order?, String>((ref, orderId) async {
  final service = ref.watch(coffeeShopServiceProvider);
  return service.getOrder(orderId);
});

// ==================== TABLE PROVIDERS ====================
final currentTableProvider = StateProvider<String?>((ref) => null);

final tablesProvider = StreamProvider.autoDispose.family<List<CoffeeShopTable>, String>((ref, storeId) {
  final service = ref.watch(coffeeShopServiceProvider);
  return service.getTablesStream();
});