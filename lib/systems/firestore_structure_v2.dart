import '../services/supabase/supabase_client.dart';

/// Supabase structure for System
/// Tables are designed for efficient queries and minimal nesting
class SystemDatabase {
  static final _supabase = SupabaseClientManager();

  static String? _getUserId() => _supabase.userId;

  // ==================== STORES ====================
  static const String _storesTable = 'stores';

  static Future<List<dynamic>?> getStore(String storeId) async {
    try {
      final data = await _supabase.client
          .from(_storesTable)
          .select()
          .eq('id', storeId)
          .maybeSingle();
      return data != null ? [data] : null;
    } catch (e) {
      print('Error fetching store: $e');
      return null;
    }
  }

  // ==================== PRODUCTS/MENU ITEMS ====================
  static const String _productsTable = 'products';

  static Future<List<dynamic>> getProductsByStore(String storeId) async {
    try {
      final data = await _supabase.client
          .from(_productsTable)
          .select()
          .eq('store_id', storeId);
      return data ?? [];
    } catch (e) {
      print('Error fetching products: $e');
      return [];
    }
  }

  static Future<List<dynamic>> getProductsByType(String productType) async {
    try {
      final data = await _supabase.client
          .from(_productsTable)
          .select()
          .eq('product_type', productType);
      return data ?? [];
    } catch (e) {
      print('Error fetching products by type: $e');
      return [];
    }
  }

  // ==================== TABLES ====================
  static const String _tablesTable = 'tables';

  static Future<List<dynamic>> getTables(String storeId) async {
    final userId = _getUserId();
    if (userId == null || userId.trim().isEmpty) {
      throw StateError('User must be logged in to access tables');
    }

    try {
      final data = await _supabase.client
          .from(_tablesTable)
          .select()
          .eq('store_id', storeId);
      return data ?? [];
    } catch (e) {
      print('Error fetching tables: $e');
      return [];
    }
  }

  // ==================== ORDERS ====================
  static const String _ordersTable = 'orders';

  static Future<List<dynamic>> getOrdersByStore(String storeId) async {
    try {
      final data = await _supabase.client
          .from(_ordersTable)
          .select()
          .eq('store_id', storeId);
      return data ?? [];
    } catch (e) {
      print('Error fetching orders: $e');
      return [];
    }
  }

  // ==================== CARTS ====================
  static const String _cartsTable = 'carts';

  static Future<List<dynamic>> getCartsByTable(
      String storeId, String tableId) async {
    try {
      final data = await _supabase.client
          .from(_cartsTable)
          .select()
          .eq('store_id', storeId)
          .eq('table_id', tableId);
      return data ?? [];
    } catch (e) {
      print('Error fetching carts: $e');
      return [];
    }
  }

  static String generateCartId(String storeId, String tableId, String userId) =>
      '${storeId}_${tableId}_$userId';

  // ==================== CATEGORIES ====================
  static const String _categoriesTable = 'categories';

  static Future<List<dynamic>> getCategoriesByStore(String storeId) async {
    try {
      final data = await _supabase.client
          .from(_categoriesTable)
          .select()
          .eq('store_id', storeId);
      return data ?? [];
    } catch (e) {
      print('Error fetching categories: $e');
      return [];
    }
  }
}
