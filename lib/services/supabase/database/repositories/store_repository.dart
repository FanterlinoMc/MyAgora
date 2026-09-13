import 'dart:math';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../helpers/app_logger.dart';
import '../../../../helpers/search_pattern.dart';
import '../../../../Models/store.dart';
import '../db_service.dart';

/// Repository for store operations
class StoreRepository {
  final SupabaseDBService _dbService = SupabaseDBService();

  static const String _storesTable = 'stores';

  /// Create a new store
  Future<StoreModel> createStore(StoreModel store) async {
    try {
      AppLogger.info('Creating store: ${store.id} for owner: ${store.ownerId}');
      final data = store.toMap();

      final result = await _dbService.insert(table: _storesTable, data: data);
      AppLogger.info('Store created successfully: ${store.id}');

      return result != null ? StoreModel.fromMap(result) : store;
    } catch (e) {
      AppLogger.error('Failed to create store: $e');
      rethrow;
    }
  }

  /// Get store by ID
  Future<StoreModel?> getStoreById(String storeId) async {
    if (storeId.isEmpty) return null;
    if (!_isValidUuid(storeId)) {
      AppLogger.debug(
          'getStoreById: "$storeId" is not a valid UUID — skipping query.');
      return null;
    }
    try {
      AppLogger.debug('Fetching store: $storeId');

      final results = await _dbService.select(
        table: _storesTable,
        filters: {'id': storeId},
        limit: 1,
      );

      return results.isNotEmpty ? StoreModel.fromMap(results.first) : null;
    } catch (e) {
      AppLogger.error('Failed to fetch store: $e');
      rethrow;
    }
  }

  /// Stores for a set of ids, in one round trip.
  ///
  /// Added for screen 4d: the desktop feed's left rail lists the stores the
  /// user follows, and `store_follows` carries ids only. Calling
  /// [getStoreById] per id would be one request per followed store.
  ///
  /// Non-UUID ids are dropped rather than sent: `stores.id` is UUID-typed and
  /// a single malformed value fails the whole `in` filter with 22P02, which
  /// would empty the rail because of one bad row.
  Future<List<StoreModel>> getStoresByIds(List<String> storeIds) async {
    final ids = storeIds
        .map((id) => id.trim())
        .where((id) => id.isNotEmpty && _isValidUuid(id))
        .toSet()
        .toList();
    if (ids.isEmpty) return [];

    try {
      AppLogger.debug('Fetching ${ids.length} stores by id');

      final results = await _dbService.client
          .from(_storesTable)
          .select()
          .inFilter('id', ids);

      return List<Map<String, dynamic>>.from(results)
          .map(StoreModel.fromMap)
          .toList();
    } catch (e) {
      AppLogger.error('Failed to fetch stores by id: $e');
      rethrow;
    }
  }

  /// The most recently created active stores — screen 4d's "new stores worth a
  /// look".
  ///
  /// "New" is `created_at`, which is the only recency the schema records for a
  /// store. It is deliberately not filtered by review count: a store with no
  /// reviews yet is exactly the kind this panel exists to surface, and the row
  /// prints whatever `review_count` says rather than implying a threshold.
  Future<List<StoreModel>> getNewStores({int limit = 8}) async {
    try {
      AppLogger.debug('Fetching newest stores');

      final results = await _dbService.select(
        table: _storesTable,
        filters: {'is_active': true},
        ordering: [OrderOption(column: 'created_at', ascending: false)],
        limit: limit,
      );

      return results.map(StoreModel.fromMap).toList();
    } catch (e) {
      AppLogger.error('Failed to fetch new stores: $e');
      rethrow;
    }
  }

  /// Get stores by owner
  Future<List<StoreModel>> getOwnerStores(String ownerId) async {
    if (ownerId.isEmpty) return [];

    // Guard: Supabase owner_id column is UUID-typed; a Firebase UID (non-UUID)
    // will cause a 22P02 error. Return empty rather than crash.
    if (!_isValidUuid(ownerId)) {
      AppLogger.debug(
        'getOwnerStores: "$ownerId" is not a valid UUID — skipping query. '
        'This may be a legacy Firebase UID stored in cache. '
        'Please sign out and sign in with Supabase to refresh.',
      );
      return [];
    }

    try {
      AppLogger.debug('Fetching stores for owner: $ownerId');

      final results = await _dbService.select(
        table: _storesTable,
        filters: {'owner_id': ownerId, 'is_active': true},
      );

      return results.map((m) => StoreModel.fromMap(m)).toList();
    } catch (e) {
      AppLogger.error('Failed to fetch owner stores: $e');
      rethrow;
    }
  }

  /// Returns true if [value] is a valid UUID (v1–v5 or any 8-4-4-4-12 format)
  static bool _isValidUuid(String value) {
    const uuidPattern =
        r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$';
    return RegExp(uuidPattern).hasMatch(value);
  }

  static String _normalizeCategoryToken(String value) {
    return value
        .toLowerCase()
        .replaceAll('&', 'and')
        .replaceAll(RegExp(r'[^a-z0-9]+'), ' ')
        .trim();
  }

  static Iterable<String> _categoryKeywords(String? category) sync* {
    if (category == null || category.isEmpty) return;

    final normalized = _normalizeCategoryToken(category);
    if (normalized.isEmpty || normalized == 'all') return;

    yield normalized;

    switch (normalized) {
      case 'shopping':
        yield 'general';
        yield 'retail';
        break;
      case 'tech stores':
        yield 'tech';
        yield 'electronic';
        yield 'electronics';
        break;
      case 'local flavor':
        yield 'local and flavor';
        break;
    }
  }

  static bool _matchesCategory(Map<String, dynamic> store, String? category) {
    final keywords = _categoryKeywords(category).toList();
    if (keywords.isEmpty) return true;

    final rawCategory = [
      store['category'],
      store['categories'],
    ].whereType<String>().join(' ');
    final normalizedCategory = _normalizeCategoryToken(rawCategory);

    if (normalizedCategory.isEmpty) return false;

    return keywords.any(normalizedCategory.contains);
  }

  /// Stream stores by owner
  Stream<List<StoreModel>> streamOwnerStores(String ownerId) {
    if (ownerId.isEmpty) return Stream.value([]);
    return Supabase.instance.client
        .from(_storesTable)
        .stream(primaryKey: ['id'])
        .eq('owner_id', ownerId)
        .map((data) => data.map((m) => StoreModel.fromMap(m)).toList());
  }

  /// Get stores by category
  Future<List<StoreModel>> getStoresByCategory(String category) async {
    try {
      AppLogger.debug('Fetching stores in category: $category');

      final results = await _dbService.select(
        table: _storesTable,
        filters: {'category': category, 'is_active': true},
      );

      return results.map((m) => StoreModel.fromMap(m)).toList();
    } catch (e) {
      AppLogger.error('Failed to fetch stores by category: $e');
      rethrow;
    }
  }

  /// Get stores by location (simple distance-based)
  Future<List<StoreModel>> getStoresNearby({
    required double latitude,
    required double longitude,
    double radiusKm = 10.0,
    String? category,
  }) async {
    try {
      AppLogger.debug('Fetching stores near $latitude, $longitude');

      // This would ideally use PostGIS for accurate distance calculation
      // For now, returning all active stores sorted by proximity
      final results = await _dbService.select(
        table: _storesTable,
        filters: {'is_active': true},
      );

      // Simple distance calculation (Haversine formula)
      final nearby = results
          .where((store) {
            final storeLat = (store['latitude'] as num?)?.toDouble();
            final storeLon = (store['longitude'] as num?)?.toDouble();
            if (storeLat == null || storeLon == null) {
              return false;
            }

            if (!_matchesCategory(store, category)) {
              return false;
            }

            final distance =
                _calculateDistance(latitude, longitude, storeLat, storeLon);
            return distance <= radiusKm;
          })
          .map((m) => StoreModel.fromMap(m))
          .toList()
        ..sort((left, right) {
          final leftDistance = _calculateDistance(
            latitude,
            longitude,
            left.latitude,
            left.longitude,
          );
          final rightDistance = _calculateDistance(
            latitude,
            longitude,
            right.latitude,
            right.longitude,
          );
          return leftDistance.compareTo(rightDistance);
        });

      return nearby;
    } catch (e) {
      AppLogger.error('Failed to fetch nearby stores: $e');
      rethrow;
    }
  }

  /// Search stores using server-side filtering
  /// Searches stores, or returns all of them when [query] is empty.
  ///
  /// [limit] defaults to 200 rather than the previous hardcoded 50. Callers
  /// browse with this — `browsingStoresProvider` passes an empty query to list
  /// every store — so a 50-row cap silently truncated the Ranked tab's browse
  /// grid and its store count with no error and no log. Found by the
  /// design/search-split child while building screen 1c, which had to route
  /// around the same cap for its own Stores count.
  Future<List<StoreModel>> searchStores(String query, {int limit = 200}) async {
    try {
      AppLogger.debug('Searching stores for: $query');

      final client = Supabase.instance.client;
      var request = client.from(_storesTable).select();

      // Folds Arabic spelling variants server-side and quotes the value; see
      // search_pattern.dart.
      final match =
          foldedMatchOrFilter(const ['business_name', 'description'], query);
      if (match != null) {
        request = request.or(match);
      }

      final results = await request.limit(limit);
      return (results as List).map((m) => StoreModel.fromMap(m)).toList();
    } catch (e) {
      AppLogger.error('Failed to search stores: $e');
      return [];
    }
  }

  /// Get stores within a bounding box (efficient for Maps)
  Future<List<StoreModel>> getStoresInBounds({
    required double north,
    required double south,
    required double east,
    required double west,
    String? category,
    int limit = 100,
  }) async {
    try {
      AppLogger.debug(
          'Fetching stores in bounds: N=$north, S=$south, E=$east, W=$west');

      final client = Supabase.instance.client;
      dynamic request = client
          .from(_storesTable)
          .select()
          .gte('latitude', south)
          .lte('latitude', north)
          .gte('longitude', west)
          .lte('longitude', east)
          .eq('is_active', true);

      final results = await request.limit(limit);
      return (results as List)
          .whereType<Map>()
          .map((m) => Map<String, dynamic>.from(m))
          .where((store) => _matchesCategory(store, category))
          .map(StoreModel.fromMap)
          .toList();
    } catch (e) {
      AppLogger.error('Failed to fetch stores in bounds: $e');
      return [];
    }
  }

  /// Columns [updateStore] never sends, because the server writes them.
  ///
  /// * `rating`, `review_count`: recomputed from `reviews` by the
  ///   `update_store_stats` trigger (20260317_fix_top_ranks_and_rls.sql:77-102).
  ///   `StoreModel` defaults both to 0, so a model built without reading the
  ///   row (the store form did exactly that) reset every store's stars and
  ///   review count until its next review.
  /// * `ranking_score`, `created_at`: server defaults, never the client's.
  /// * `id`: the row is addressed by the filter, not rewritten.
  ///
  /// `toMap` does not emit the last three today; they are listed so a future
  /// field on the model cannot start writing them through this method.
  /// [updateStoreRating] still writes the rating columns on purpose.
  static const Set<String> _serverOwnedColumns = <String>{
    'id',
    'rating',
    'review_count',
    'ranking_score',
    'created_at',
  };

  /// Update store details.
  ///
  /// Sends the owner-editable columns of [store] only; see
  /// [_serverOwnedColumns].
  Future<void> updateStore(StoreModel store) async {
    try {
      AppLogger.info('Updating store: ${store.id}');
      final updates = store.toMap()
        ..removeWhere((key, _) => _serverOwnedColumns.contains(key));

      await _dbService.update(
        table: _storesTable,
        data: updates,
        filters: {'id': store.id},
        returnData: false,
      );

      AppLogger.info('Store updated: ${store.id}');
    } catch (e) {
      AppLogger.error('Failed to update store: $e');
      rethrow;
    }
  }

  /// Update store rating
  Future<void> updateStoreRating({
    required String storeId,
    required double newRating,
    required int reviewCount,
  }) async {
    if (storeId.isEmpty) return;
    try {
      AppLogger.info('Updating rating for store: $storeId');

      await _dbService.update(
        table: _storesTable,
        data: {
          'rating': newRating,
          'review_count': reviewCount,
          'updated_at': DateTime.now().toIso8601String(),
        },
        filters: {'id': storeId},
        returnData: false,
      );

      AppLogger.info('Store rating updated: $storeId');
    } catch (e) {
      AppLogger.error('Failed to update store rating: $e');
      rethrow;
    }
  }

  /// Deactivate store
  Future<void> deactivateStore(String storeId) async {
    if (storeId.isEmpty) return;
    try {
      AppLogger.info('Deactivating store: $storeId');

      await _dbService.update(
        table: _storesTable,
        data: {
          'is_active': false,
          'updated_at': DateTime.now().toIso8601String(),
        },
        filters: {'id': storeId},
        returnData: false,
      );

      AppLogger.info('Store deactivated: $storeId');
    } catch (e) {
      AppLogger.error('Failed to deactivate store: $e');
      rethrow;
    }
  }

  /// Delete a store permanently.
  Future<void> deleteStore(String storeId) async {
    if (storeId.isEmpty) return;
    try {
      AppLogger.info('Deleting store: $storeId');
      await _dbService.delete(
        table: _storesTable,
        filters: {'id': storeId},
      );
      AppLogger.info('Store deleted: $storeId');
    } catch (e) {
      AppLogger.error('Failed to delete store: $e');
      rethrow;
    }
  }

  /// Get all stores (paginated)
  Future<List<StoreModel>> getAllStores({
    int limit = 20,
    int offset = 0,
  }) async {
    try {
      AppLogger.debug('Fetching all stores');

      final results = await _dbService.select(
        table: _storesTable,
        filters: {'is_active': true},
        limit: limit,
        offset: offset,
      );

      return results.map((m) => StoreModel.fromMap(m)).toList();
    } catch (e) {
      AppLogger.error('Failed to fetch all stores: $e');
      rethrow;
    }
  }

  /// Calculate distance between two coordinates (Haversine formula)
  double _calculateDistance(
      double lat1, double lon1, double lat2, double lon2) {
    const earthRadiusKm = 6371.0;

    final dLat = _toRadians(lat2 - lat1);
    final dLon = _toRadians(lon2 - lon1);

    final a = (sin(dLat / 2) * sin(dLat / 2)) +
        (cos(_toRadians(lat1)) *
            cos(_toRadians(lat2)) *
            sin(dLon / 2) *
            sin(dLon / 2));

    final c = 2 * atan2(sqrt(a), sqrt(1 - a));

    return earthRadiusKm * c;
  }

  double _toRadians(double degrees) {
    return degrees * (3.14159265359 / 180);
  }
}
