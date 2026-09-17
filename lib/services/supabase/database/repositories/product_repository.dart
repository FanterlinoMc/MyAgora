import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../helpers/app_logger.dart';
import '../../../../helpers/search_pattern.dart';
import '../../../../Models/product.dart';
import '../../../../Models/search_page.dart';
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

  /// The filters Search's product queries share: active DELIVERY products,
  /// folded words on `name` / `description`, the raw `category`, and the
  /// store's city through the `stores` embed (product rows do not reliably
  /// carry a city). [select] must embed `stores!inner(city)` when [location]
  /// is not `'All'`.
  dynamic _searchFilters(
    dynamic request, {
    required String query,
    required String category,
    required String location,
  }) {
    request = request.eq('product_type', 'DELIVERY').eq('is_active', true);
    final match = foldedMatchOrFilter(const ['name', 'description'], query);
    if (match != null) request = request.or(match);
    if (category != 'All') request = request.eq('category', category);
    final city = location == 'All' ? null : foldedEqualsPattern(location);
    if (city != null) request = request.filter('stores.city', 'imatch', city);
    return request;
  }

  static String _searchSelect(String columns, String location) =>
      location == 'All' || foldedEqualsPattern(location) == null
          ? columns
          : '$columns,stores!inner(city)';

  /// One page of Search's Products half (spec 9a), filtered, ordered and paged
  /// on the server.
  ///
  /// The same product set as [getDiscoveryProducts] (active, `DELIVERY`,
  /// folded words, raw `category`), plus:
  /// * [location] is matched on the **store's** `city` on the server, through
  ///   the `products.store_id` foreign key (`stores!inner`), folded and
  ///   case-insensitive. Discovery's Dart city pass is no longer needed.
  /// * [minPrice] / [maxPrice] null means no bound (no `1e12` stand-in).
  ///
  /// [sort] takes [getDiscoveryProducts]'s tokens (`newest` default, `oldest`,
  /// `price_low_high`, `price_high_low`, `name_a_z`, `name_z_a`); an unknown
  /// token sorts newest. `id` ascending breaks ties, so a page boundary never
  /// falls between equal prices at random.
  ///
  /// Range paging as in `StoreRepository.searchStoresPage`: one probe row past
  /// the page sets [SearchPage.hasMore]. Errors are rethrown; PGRST205 returns
  /// an empty page.
  Future<SearchPage<ProductModel>> searchProductsPage({
    String query = '',
    String category = 'All',
    String location = 'All',
    double? minPrice,
    double? maxPrice,
    String sort = 'newest',
    int offset = 0,
    int pageSize = kSearchPageSize,
  }) async {
    final size = clampSearchPageSize(pageSize);
    final from = offset < 0 ? 0 : offset;
    try {
      AppLogger.debug('Search products page: query=$query, offset=$from');

      dynamic request = Supabase.instance.client
          .from(_productsTable)
          .select(_searchSelect('*', location));
      request = _searchFilters(request,
          query: query, category: category, location: location);
      if (minPrice != null) request = request.gte('price', minPrice);
      if (maxPrice != null) request = request.lte('price', maxPrice);

      switch (sort) {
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
        case 'newest':
        default:
          request = request.order('created_at', ascending: false);
          break;
      }
      request = request.order('id', ascending: true);

      final rows = await request.range(from, from + size);
      final list = (rows as List)
          .map((m) =>
              ProductModel.fromMap(Map<String, dynamic>.from(m as Map)))
          .toList();
      final hasMore = list.length > size;
      return SearchPage<ProductModel>(
        items: hasMore ? list.sublist(0, size) : list,
        offset: from,
        hasMore: hasMore,
      );
    } catch (e) {
      if (_isPgrst205(e)) return SearchPage.empty<ProductModel>(offset: from);
      AppLogger.error('Failed to search products page: $e');
      rethrow;
    }
  }

  /// Rows read per request by [countMatchingProductsByStore], below Supabase's
  /// default `max-rows` of 1000.
  static const int _countChunk = 500;

  /// How many products match Search in each store, **ignoring price**
  /// (feature 12): the Stores half and its "N matching products" must not be
  /// narrowed by a price range set on the Products half.
  ///
  /// The same filters as [searchProductsPage] minus price. Reads only
  /// `store_id` (plus the embedded city when [location] is set), in id order,
  /// [_countChunk] rows a request, up to [maxRows]. The first request asks for
  /// an exact count, so [StoreProductMatchCounts.truncated] is exact: true only
  /// when matches remain unread, whatever the server's `max-rows`. PostgREST
  /// cannot group without a migration, so the tally is made here.
  ///
  /// Errors are rethrown; PGRST205 returns [StoreProductMatchCounts.empty].
  Future<StoreProductMatchCounts> countMatchingProductsByStore({
    String query = '',
    String category = 'All',
    String location = 'All',
    int maxRows = 2000,
  }) async {
    try {
      final counts = <String, int>{};
      var read = 0;
      int? total;

      while (read < maxRows) {
        final want = (maxRows - read) < _countChunk ? maxRows - read : _countChunk;
        dynamic request = Supabase.instance.client
            .from(_productsTable)
            .select(_searchSelect('store_id', location));
        request = _searchFilters(request,
            query: query, category: category, location: location);
        request = request.order('id', ascending: true).range(read, read + want - 1);

        final List<dynamic> rows;
        if (total == null) {
          final response = await request.count(CountOption.exact);
          total = response.count as int;
          rows = response.data as List<dynamic>;
        } else {
          rows = await request as List<dynamic>;
        }

        for (final row in rows) {
          final id = (row as Map)['store_id']?.toString() ?? '';
          if (id.isEmpty) continue;
          counts[id] = (counts[id] ?? 0) + 1;
        }
        read += rows.length;
        if (rows.isEmpty || read >= total) break;
      }

      return StoreProductMatchCounts(
        counts: counts,
        totalProducts: total ?? read,
        truncated: read < (total ?? read),
      );
    } catch (e) {
      if (_isPgrst205(e)) return StoreProductMatchCounts.empty;
      AppLogger.error('Failed to count matching products by store: $e');
      rethrow;
    }
  }

  /// Exact per-category counts for Search's facets, from the RPC
  /// `search_product_category_counts`
  /// (`supabase/migrations/20260918_search_product_category_counts.sql`).
  ///
  /// The patterns are built here, next to [_searchFilters], so the facets and
  /// the grid ([searchProductsPage]) cannot drift: `p_name_pattern` is
  /// `foldedMatchPattern(query)` (null = any) and `p_city_pattern` is
  /// `foldedEqualsPattern(location)`, or null for `'All'`. [minPrice] /
  /// [maxPrice] are sent as given; null is no bound, so the caller passes null
  /// for a bound at the slider's end, as it does for the grid.
  ///
  /// Returns the server's rows as sent (raw `category`, exact
  /// `product_count`), keeping only Map rows. **Rethrows every error** with no
  /// logging or fallback: the caller tells PGRST202 / PGRST203 / 42883 (the
  /// function is not deployed) apart from other failures.
  Future<List<Map<String, dynamic>>> searchProductCategoryCounts({
    String query = '',
    String location = 'All',
    double? minPrice,
    double? maxPrice,
  }) async {
    final result = await Supabase.instance.client.rpc(
      'search_product_category_counts',
      params: <String, dynamic>{
        'p_name_pattern': foldedMatchPattern(query),
        'p_city_pattern':
            location == 'All' ? null : foldedEqualsPattern(location),
        'p_min_price': minPrice,
        'p_max_price': maxPrice,
      },
    );
    return <Map<String, dynamic>>[
      for (final row in (result as List? ?? const <dynamic>[]))
        if (row is Map) Map<String, dynamic>.from(row),
    ];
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
