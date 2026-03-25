import '../../../../helpers/app_logger.dart';
import '../db_service.dart';

/// Repository for menu items (restaurant features)
class MenuRepository {
  final SupabaseDBService _dbService = SupabaseDBService();

  static const String _menuItemsTable = 'menu_items';
  static const String _tablesTable = 'tables';
  static const String _tableOrdersTable = 'table_orders';

  /// Create a menu item
  Future<Map<String, dynamic>> createMenuItem({
    required String menuItemId,
    required String storeId,
    required String name,
    required String description,
    required double price,
    String? category,
    String? photoUrl,
    bool isAvailable = true,
  }) async {
    try {
      AppLogger.info('Creating menu item: $menuItemId in store: $storeId');

      final data = {
        'id': menuItemId,
        'store_id': storeId,
        'name': name,
        'description': description,
        'price': price,
        'category': category,
        'photo_url': photoUrl,
        'is_available': isAvailable,
        'created_at': DateTime.now().toIso8601String(),
        'updated_at': DateTime.now().toIso8601String(),
      };

      final result =
          await _dbService.insert(table: _menuItemsTable, data: data);
      AppLogger.info('Menu item created');

      return result ?? data;
    } catch (e) {
      AppLogger.error('Failed to create menu item: $e');
      rethrow;
    }
  }

  /// Get store's menu
  Future<List<Map<String, dynamic>>> getStoreMenu({
    required String storeId,
    String? category,
  }) async {
    try {
      AppLogger.debug('Fetching menu for store: $storeId');

      final filters = {'store_id': storeId, 'is_available': true};
      if (category != null) {
        filters['category'] = category;
      }

      final results = await _dbService.select(
        table: _menuItemsTable,
        filters: filters,
      );

      return results;
    } catch (e) {
      AppLogger.error('Failed to fetch store menu: $e');
      rethrow;
    }
  }

  /// Get menu categories for a store
  Future<List<String>> getMenuCategories(String storeId) async {
    try {
      final menu = await getStoreMenu(storeId: storeId);

      final categories = <String>{};
      for (var item in menu) {
        if (item['category'] != null) {
          categories.add(item['category']);
        }
      }

      return categories.toList();
    } catch (e) {
      AppLogger.error('Failed to fetch menu categories: $e');
      rethrow;
    }
  }

  /// Update menu item
  Future<void> updateMenuItem({
    required String menuItemId,
    String? name,
    String? description,
    double? price,
    String? photoUrl,
    bool? isAvailable,
  }) async {
    try {
      AppLogger.info('Updating menu item: $menuItemId');

      final updates = <String, dynamic>{
        if (name != null) 'name': name,
        if (description != null) 'description': description,
        if (price != null) 'price': price,
        if (photoUrl != null) 'photo_url': photoUrl,
        if (isAvailable != null) 'is_available': isAvailable,
        'updated_at': DateTime.now().toIso8601String(),
      };

      await _dbService.update(
        table: _menuItemsTable,
        data: updates,
        filters: {'id': menuItemId},
        returnData: false,
      );

      AppLogger.info('Menu item updated');
    } catch (e) {
      AppLogger.error('Failed to update menu item: $e');
      rethrow;
    }
  }

  /// Delete menu item
  Future<void> deleteMenuItem(String menuItemId) async {
    try {
      AppLogger.info('Deleting menu item: $menuItemId');

      await _dbService.delete(
        table: _menuItemsTable,
        filters: {'id': menuItemId},
      );

      AppLogger.info('Menu item deleted');
    } catch (e) {
      AppLogger.error('Failed to delete menu item: $e');
      rethrow;
    }
  }

  /// Create a table in a store
  Future<Map<String, dynamic>> createTable({
    required String tableId,
    required String storeId,
    required int tableNumber,
    required int capacity,
  }) async {
    try {
      AppLogger.info('Creating table: $tableNumber in store: $storeId');

      final data = {
        'id': tableId,
        'store_id': storeId,
        'table_number': tableNumber,
        'capacity': capacity,
        'is_available': true,
        'created_at': DateTime.now().toIso8601String(),
      };

      final result = await _dbService.insert(table: _tablesTable, data: data);
      AppLogger.info('Table created');

      return result ?? data;
    } catch (e) {
      AppLogger.error('Failed to create table: $e');
      rethrow;
    }
  }

  /// Get available tables in a store
  Future<List<Map<String, dynamic>>> getAvailableTables(
    String storeId, {
    int? minCapacity,
  }) async {
    try {
      AppLogger.debug('Fetching available tables for store: $storeId');

      final results = await _dbService.select(
        table: _tablesTable,
        filters: {'store_id': storeId, 'is_available': true},
      );

      if (minCapacity != null) {
        return results
            .where((t) => (t['capacity'] as num).toInt() >= minCapacity)
            .toList();
      }

      return results;
    } catch (e) {
      AppLogger.error('Failed to fetch available tables: $e');
      rethrow;
    }
  }

  /// Mark table as occupied
  Future<void> occupyTable(String tableId) async {
    try {
      AppLogger.info('Occupying table: $tableId');

      await _dbService.update(
        table: _tablesTable,
        data: {'is_available': false},
        filters: {'id': tableId},
        returnData: false,
      );

      AppLogger.info('Table marked as occupied');
    } catch (e) {
      AppLogger.error('Failed to occupy table: $e');
      rethrow;
    }
  }

  /// Release table (mark as available)
  Future<void> releaseTable(String tableId) async {
    try {
      AppLogger.info('Releasing table: $tableId');

      await _dbService.update(
        table: _tablesTable,
        data: {'is_available': true},
        filters: {'id': tableId},
        returnData: false,
      );

      AppLogger.info('Table marked as available');
    } catch (e) {
      AppLogger.error('Failed to release table: $e');
      rethrow;
    }
  }

  /// Create a table order (for in-store dining)
  Future<Map<String, dynamic>> createTableOrder({
    required String tableOrderId,
    required String tableId,
    required String userId,
    required String orderId,
  }) async {
    try {
      AppLogger.info('Creating table order for table: $tableId');

      final data = {
        'id': tableOrderId,
        'table_id': tableId,
        'user_id': userId,
        'order_id': orderId,
        'created_at': DateTime.now().toIso8601String(),
      };

      final result =
          await _dbService.insert(table: _tableOrdersTable, data: data);
      AppLogger.info('Table order created');

      return result ?? data;
    } catch (e) {
      AppLogger.error('Failed to create table order: $e');
      rethrow;
    }
  }

  /// Get orders for a table
  Future<List<Map<String, dynamic>>> getTableOrders(String tableId) async {
    try {
      AppLogger.debug('Fetching orders for table: $tableId');

      final results = await _dbService.select(
        table: _tableOrdersTable,
        filters: {'table_id': tableId},
      );

      return results;
    } catch (e) {
      AppLogger.error('Failed to fetch table orders: $e');
      rethrow;
    }
  }
}
