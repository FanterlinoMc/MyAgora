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

/// The QR token each table was opened with this session, keyed by table id.
///
/// Café orders require the table's code (CTO decision 2026-09-15):
/// `pos_submit_order` takes `p_qr_token` and refuses a guest without the
/// right one (`invalid_table_token`). The token comes from the scanned link
/// only (`/cloudehub/menu?...&qr=`), never from the `tables` row, which a
/// guest may not be allowed to read. Keyed by table so a second round at the
/// same table keeps it and another table's token is never sent.
final posTableQrTokensProvider =
    StateProvider<Map<String, String>>((ref) => const <String, String>{});

/// Marks a map entry as a token the server refused for that table
/// (`invalid_table_token`). Tokens are UUIDs, so no real token has this prefix.
const _posRejectedQrPrefix = 'rejected:';

/// [fromLink] when the screen's own URL carried one, else the token this
/// session remembered for [tableId], else null.
///
/// A token the server refused for this table is never returned, even when the
/// URL still carries it: the guest then sees the scan notice and the pre-send
/// guidance instead of sending the same dead code again. A different token (a
/// freshly scanned code) is used as normal.
String? posResolveQrToken(
  Map<String, String> tokens,
  String tableId, [
  String? fromLink,
]) {
  final entry = tokens[tableId.trim()]?.trim() ?? '';
  final rejected = entry.startsWith(_posRejectedQrPrefix)
      ? entry.substring(_posRejectedQrPrefix.length)
      : null;
  final linked = fromLink?.trim() ?? '';
  if (linked.isNotEmpty && linked != rejected) return linked;
  if (rejected != null || entry.isEmpty) return null;
  return entry;
}

/// Records [token] for [tableId] (no-op for a blank one, and for the token
/// already refused for this table, so reopening the same link does not
/// revive it).
void posRememberQrToken(WidgetRef ref, String tableId, String? token) {
  final key = tableId.trim();
  final value = token?.trim() ?? '';
  if (key.isEmpty || value.isEmpty) return;
  final current = ref.read(posTableQrTokensProvider);
  final existing = current[key] ?? '';
  if (existing == value || existing == '$_posRejectedQrPrefix$value') return;
  ref.read(posTableQrTokensProvider.notifier).state = {
    ...current,
    key: value,
  };
}

/// After the server refused [rejectedToken] for [tableId]: remember it as
/// refused, so [posResolveQrToken] stops returning it even from the URL. With
/// no token given, the table's entry is simply removed.
void posForgetQrToken(WidgetRef ref, String tableId, [String? rejectedToken]) {
  final key = tableId.trim();
  if (key.isEmpty) return;
  final value = rejectedToken?.trim() ?? '';
  final current = ref.read(posTableQrTokensProvider);
  if (value.isNotEmpty) {
    ref.read(posTableQrTokensProvider.notifier).state = {
      ...current,
      key: '$_posRejectedQrPrefix$value',
    };
    return;
  }
  if (!current.containsKey(key)) return;
  ref.read(posTableQrTokensProvider.notifier).state = {
    for (final entry in current.entries)
      if (entry.key != key) entry.key: entry.value,
  };
}

/// Whether the signed-in user owns [storeId]. The server exempts the owner
/// from the table code, so the till may order without one. False when signed
/// out; an error stays an error, and screens treat anything but a resolved
/// `false` as "let the server decide".
final posIsStoreOwnerProvider =
    FutureProvider.autoDispose.family<bool, String>((ref, storeId) {
  final service = ref.watch(coffeeShopServiceProvider);
  return service.isCurrentUserStoreOwner(storeId);
});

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
