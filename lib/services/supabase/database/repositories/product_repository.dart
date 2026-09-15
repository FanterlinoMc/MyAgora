import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../helpers/app_logger.dart';
import '../../../../helpers/search_pattern.dart';
import '../../../../Models/product.dart';
import '../db_service.dart';

/// Repository for product-related database operations
class ProductRepository {
  final SupabaseDBService _dbService = SupabaseDBService();

  static const String _productsTable = 'products';
  static const String _deliveryProductsTable = 'delivery_products';
  static const String _inStoreProductsTable = 'in_store_products';

  /// Create a new product
  Future<ProductModel> createProduct(ProductModel product) async {
    try {
      AppLogger.info('Creating product: ${product.id} in store: ${product.storeId}');

      // Use toInsertMap() to only send columns that exist in the DB schema
      // toMap() includes legacy fields like 'city' that cause PGRST204 errors
      final data = product.toInsertMap();

      // Insert into the main products table
      final result = await _dbService.insert(table: _productsTable, data: data);

      AppLogger.info('Product created successfully: ${product.id}');
      return result != null ? ProductModel.fromMap(result) : product;
    } catch (e) {
      AppLogger.error('Failed to create product: $e');
      rethrow;
    }
  }

  /// Get product by ID
  Future<ProductModel?> getProductById(String productId) async {
    if (productId.isEmpty) return null;
    try {
      AppLogger.debug('Fetching product: $productId');

      final results = await _dbService.select(
        table: _productsTable,
        filters: {'id': productId},
        limit: 1,
      );

      return results.isNotEmpty ? ProductModel.fromMap(results.first) : null;
    } catch (e) {
      AppLogger.error('Failed to fetch product: $e');
      rethrow;
    }
  }

  /// Get all products for a store
  Future<List<ProductModel>> getStoreProducts({
    required String storeId,
    String? productType,
  }) async {
    if (storeId.isEmpty) {
      AppLogger.debug('getStoreProducts: storeId is empty, returning empty list');
      return [];
    }
    
    try {
      AppLogger.debug('Fetching products for store: $storeId');

      final table = productType == 'DELIVERY'
          ? _deliveryProductsTable
          : productType == 'IN_STORE'
              ? _inStoreProductsTable
              : _productsTable;

      final filters = productType != null
          ? {'store_id': storeId, 'product_type': productType}
          : {'store_id': storeId};

      final results = await _dbService.select(
        table: table,
        filters: filters,
      );

      AppLogger.debug('Found ${results.length} products for store: $storeId');
      return results.map((m) => ProductModel.fromMap(m)).toList();
    } catch (e) {
      AppLogger.error('Failed to fetch store products: $e');
      rethrow;
    }
  }

  /// Get products for discovery with complex filtering and sorting
  Future<List<ProductModel>> getDiscoveryProducts({
    String query = '',
    String category = 'All',
    String location = 'All',
    double minPrice = 0,
    double maxPrice = 100000,
    String sort = 'newest',
    int limit = 50,
  }) async {
    try {
      AppLogger.debug('Fetching discovery products: query=$query, category=$category');
      
      final client = Supabase.instance.client;
      dynamic request = client.from(_productsTable).select();
      
      // 1. Mandatory: Only active DELIVERY products
      request = request.eq('product_type', 'DELIVERY').eq('is_active', true);
      
      // 2. Search Query. Folds Arabic spelling variants server-side and
      // quotes the value; see search_pattern.dart.
      final match = foldedMatchOrFilter(const ['name', 'description'], query);
      if (match != null) {
        request = request.or(match);
      }
      
      // 3. Category Filter
      if (category != 'All') {
        request = request.eq('category', category);
      }
      
      // 4. Location Filter
      if (location != 'All') {
        request = request.eq('city', location);
      }
      
      // 5. Price Filter
      request = request.gte('price', minPrice).lte('price', maxPrice);
      
      // 6. Sorting
      switch (sort) {
        case 'newest':
          request = request.order('created_at', ascending: false);
          break;
        case 'oldest':
          request = request.order('created_at', ascending: true);
          break;
        case 'price_low_high':
          request = request.order('price', ascending: true);
          break;
        case 'price_high_low':
          request = request.order('price', ascending: false);
          break;
        case 'name_a_z':
          request = request.order('name', ascending: true);
          break;
        case 'name_z_a':
          request = request.order('name', ascending: false);
          break;
        default:
          // Without this, an unrecognised token skipped .order() entirely and
          // Postgres returned rows in whatever order it liked — no error, no
          // log, silently unordered results. Same class of defect as the
          // missing ORDER BY once carried by getFeedPosts. Found by the
          // design/search-split child while building screen 1c.
          request = request.order('created_at', ascending: false);
          break;
      }
      
      final results = await request.limit(limit);
      return (results as List).map((m) => ProductModel.fromMap(m)).toList();
    } catch (e) {
      // A missing table (PGRST205) is an unmigrated database, not an outage,
      // and still reads as "no products".
      if (_isPgrst205(e)) return [];
      AppLogger.error('Failed to fetch discovery products: $e');
      // Rethrown, not turned into []: an empty list made Search say "Nothing
      // matched" during an outage. Callers, checked 2026-09-14:
      // `discoveryProductsStreamProvider` (streams_providers.dart) catches it,
      // and `searchCategoryFacetsProvider` (search_providers.dart) surfaces it
      // as an AsyncError, which the filter rail renders as
      // `searchResultsUnavailable`.
      rethrow;
    }
  }

  bool _isPgrst205(Object e) => e is PostgrestException && e.code == 'PGRST205';

  /// Search products by name or description
  Future<List<ProductModel>> searchProducts(String query, {String? productType}) async {
    try {
      AppLogger.debug('Searching products for: $query');
      
      final client = Supabase.instance.client;
      var request = client.from(_productsTable).select();
      
      if (productType != null) {
        request = request.eq('product_type', productType);
      }
      
      final match = foldedMatchOrFilter(const ['name', 'description'], query);
      if (match != null) {
        request = request.or(match);
      }

      final results = await request.limit(50);
      return (results as List).map((m) => ProductModel.fromMap(m)).toList();
    } catch (e) {
      // Same reasoning as `getDiscoveryProducts`: an unmigrated database
      // (missing table) still reads as "no results", but a real failure must
      // not, or a search failure is indistinguishable from an empty one.
      if (_isPgrst205(e)) return [];
      AppLogger.error('Failed to search products: $e');
      rethrow;
    }
  }

  /// Get products by category
  Future<List<ProductModel>> getProductsByCategory(String category) async {
    try {
      AppLogger.debug('Fetching products in category: $category');

      final results = await _dbService.select(
        table: _productsTable,
        filters: {'category': category, 'is_active': true},
      );

      return results.map((m) => ProductModel.fromMap(m)).toList();
    } catch (e) {
      AppLogger.error('Failed to fetch products by category: $e');
      rethrow;
    }
  }

  /// Get featured/offer products
  Future<List<ProductModel>> getFeaturedProducts() async {
    try {
      AppLogger.debug('Fetching featured products');

      final results = await _dbService.select(
        table: _productsTable,
        filters: {'has_offer': true, 'is_active': true},
      );

      return results.map((m) => ProductModel.fromMap(m)).toList();
    } catch (e) {
      AppLogger.error('Failed to fetch featured products: $e');
      rethrow;
    }
  }

  /// Update product details
  Future<void> updateProduct(ProductModel product) async {
    if (product.id.isEmpty) return;
    try {
      AppLogger.info('Updating product: ${product.id}');

      final updates = product.toInsertMap();
      updates['updated_at'] = DateTime.now().toIso8601String();

      // Update in main table
      await _dbService.update(
        table: _productsTable,
        data: updates,
        filters: {'id': product.id},
        returnData: false,
      );

      AppLogger.info('Product updated successfully: ${product.id}');
    } catch (e) {
      AppLogger.error('Failed to update product: $e');
      rethrow;
    }
  }

  /// Update product quantity
  Future<void> updateProductQuantity({
    required String productId,
    required int newQuantity,
  }) async {
    if (productId.isEmpty) return;
    try {
      AppLogger.info(
          'Updating quantity for product: $productId to $newQuantity');

      final product = await getProductById(productId);
      if (product == null) {
        throw Exception('Product not found: $productId');
      }

      final updates = {
        'quantity': newQuantity,
        'updated_at': DateTime.now().toIso8601String(),
      };

      await _dbService.update(
        table: _productsTable,
        data: updates,
        filters: {'id': productId},
        returnData: false,
      );

      AppLogger.info('Product quantity updated: $productId');
    } catch (e) {
      AppLogger.error('Failed to update product quantity: $e');
      rethrow;
    }
  }

  /// Deactivate product (soft delete)
  Future<void> deactivateProduct(String productId) async {
    if (productId.isEmpty) return;
    try {
      AppLogger.info('Deactivating product: $productId');

      final product = await getProductById(productId);
      if (product == null) {
        throw Exception('Product not found: $productId');
      }

      final updates = {
        'is_active': false,
        'updated_at': DateTime.now().toIso8601String(),
      };

      await _dbService.update(
        table: _productsTable,
        data: updates,
        filters: {'id': productId},
        returnData: false,
      );

      AppLogger.info('Product deactivated: $productId');
    } catch (e) {
      AppLogger.error('Failed to deactivate product: $e');
      rethrow;
    }
  }

  /// Delete product (hard delete)
  Future<void> deleteProduct(String productId) async {
    if (productId.isEmpty) return;
    try {
      AppLogger.info('Deleting product: $productId');

      final product = await getProductById(productId);
      if (product == null) {
        throw Exception('Product not found: $productId');
      }

      await _dbService.delete(
        table: _productsTable,
        filters: {'id': productId},
      );

      AppLogger.info('Product deleted: $productId');
    } catch (e) {
      AppLogger.error('Failed to delete product: $e');
      rethrow;
    }
  }

  /// Get product count for a store
  Future<int> getStoreProductCount(String storeId) async {
    if (storeId.isEmpty) return 0;
    try {
      return await _dbService.count(
        table: _productsTable,
        filters: {'store_id': storeId},
      );
    } catch (e) {
      AppLogger.error('Failed to get store product count: $e');
      rethrow;
    }
  }

  /// Get all active products
  Future<List<ProductModel>> getAllActiveProducts() async {
    try {
      AppLogger.debug('Fetching all active products');

      final results = await _dbService.select(
        table: _productsTable,
        filters: {'is_active': true},
      );

      return results.map((m) => ProductModel.fromMap(m)).toList();
    } catch (e) {
      AppLogger.error('Failed to fetch active products: $e');
      rethrow;
    }
  }
}
