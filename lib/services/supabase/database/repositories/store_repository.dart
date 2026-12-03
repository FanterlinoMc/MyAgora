import 'dart:math';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../config/store_sub_types.dart' show isWellFormedSubTypeId;
import '../../../../helpers/app_logger.dart';
import '../../../../helpers/search_pattern.dart';
import '../../../../Models/opening_hours.dart';
import '../../../../Models/search_page.dart';
import '../../../../Models/store.dart';
import '../db_service.dart';

/// Thrown by [StoreRepository.searchStores] and
/// [StoreRepository.searchStoresPage] when `openNowOnly` is true and the
/// database has no `is_open_now` computed column yet
/// (20260918_store_open_now.sql not applied). The caller hides or disables
/// its "Open now" filter; it is not an empty result.
class OpenNowUnsupportedException implements Exception {
  const OpenNowUnsupportedException();

  @override
  String toString() =>
      'OpenNowUnsupportedException: stores.is_open_now is not available';
}

/// Repository for store operations
class StoreRepository {
  final SupabaseDBService _dbService = SupabaseDBService();

  static const String _storesTable = 'stores';

  /// `stores.opening_hours` (20260916_store_opening_hours.sql, not applied).
  static const String _openingHoursColumn = 'opening_hours';

  /// `stores.sub_type` (20261122_store_sub_type.sql, not applied).
  static const String _subTypeColumn = 'sub_type';

  /// Columns `StoreModel.toMap` sends only when set, and which an unmigrated
  /// database may not have. A write naming a missing one is retried without
  /// it (see [_writeDroppingMissingColumns]).
  static const Set<String> _optionalColumns = <String>{
    _openingHoursColumn,
    _subTypeColumn,
  };

  /// The column of [_optionalColumns] that [e] says is missing: PostgREST
  /// PGRST204 (not in the schema cache) or Postgres 42703 (undefined column)
  /// whose message names it. Null for any other error.
  static String? _missingOptionalColumn(Object e) {
    if (e is! PostgrestException) return null;
    if (e.code != 'PGRST204' && e.code != '42703') return null;
    for (final column in _optionalColumns) {
      if (e.message.contains(column)) return column;
    }
    return null;
  }

  /// True when [e] is PostgREST refusing a write because `opening_hours` is
  /// not a column yet (an unmigrated database).
  static bool _isMissingOpeningHoursColumn(Object e) =>
      _missingOptionalColumn(e) == _openingHoursColumn;

  /// Runs [write] with [data]; when it fails because one of
  /// [_optionalColumns] present in the payload is missing, drops that key and
  /// tries again, at most once per optional column. Any other error, or a
  /// missing column the payload does not carry, is rethrown.
  static Future<T> _writeDroppingMissingColumns<T>(
    Map<String, dynamic> data,
    Future<T> Function(Map<String, dynamic> payload) write,
  ) async {
    var payload = data;
    for (var attempt = 0;; attempt++) {
      try {
        return await write(payload);
      } catch (e) {
        final column = _missingOptionalColumn(e);
        if (column == null ||
            !payload.containsKey(column) ||
            attempt >= _optionalColumns.length) {
          rethrow;
        }
        AppLogger.warning('stores.$column is not migrated; writing without it');
        payload = Map<String, dynamic>.from(payload)..remove(column);
      }
    }
  }

  /// The computed column `is_open_now(stores)` (20260918_store_open_now.sql).
  /// Not part of `*`: it must be named in the select.
  static const String _openNowColumn = 'is_open_now';

  /// Whether this database has [_openNowColumn], learned once per session
  /// (static: callers construct repositories freely). Null until a probe or
  /// an `openNowOnly` search has answered.
  static bool? _openNowSupported;

  /// The cached answer, or null when nothing has asked yet.
  static bool? get openNowSupported => _openNowSupported;

  /// True when [e] means the column is missing: Postgres 42703 (undefined
  /// column), or PostgREST PGRST200 / PGRST204. Every query that checks this
  /// names no other column that could be missing.
  static bool _isMissingOpenNowColumn(Object e) =>
      e is PostgrestException &&
      (e.code == '42703' || e.code == 'PGRST200' || e.code == 'PGRST204');

  /// One cheap probe (`select('id, is_open_now').limit(1)`), cached for the
  /// session. False only when the column is missing (see
  /// [_isMissingOpenNowColumn]); any other error is rethrown and nothing is
  /// cached, so a later call probes again.
  Future<bool> supportsOpenNow() async {
    final cached = _openNowSupported;
    if (cached != null) return cached;
    try {
      await _dbService.client
          .from(_storesTable)
          .select('id, $_openNowColumn')
          .limit(1);
      return _openNowSupported = true;
    } catch (e) {
      if (_isMissingOpenNowColumn(e)) return _openNowSupported = false;
      AppLogger.error('Failed to probe stores.$_openNowColumn: $e');
      rethrow;
    }
  }

  /// Throws [InvalidOpeningHoursException] for hours the server's CHECK
  /// (`stores_opening_hours_valid`, SQLSTATE 23514) would refuse.
  static void _checkOpeningHours(OpeningHours? hours) {
    final issue = hours?.validate();
    if (issue != null) throw InvalidOpeningHoursException(issue);
  }

  /// Create a new store.
  ///
  /// `opening_hours` and `sub_type` are sent only when the model has them. On
  /// a database without either column (PGRST204 / 42703 naming it) the insert
  /// is retried without that key, once per optional column.
  Future<StoreModel> createStore(StoreModel store) async {
    _checkOpeningHours(store.openingHours);
    try {
      AppLogger.info('Creating store: ${store.id} for owner: ${store.ownerId}');
      final data = store.toMap();

      final Map<String, dynamic>? result = await _writeDroppingMissingColumns(
        data,
        (payload) => _dbService.insert(table: _storesTable, data: payload),
      );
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
  ///
  /// [openNowOnly] (Wave B) keeps only stores whose `is_open_now` is true
  /// (unknown is excluded) and reads that column into [StoreModel.isOpenNow].
  /// When the database lacks the column it throws
  /// [OpenNowUnsupportedException] and remembers that for the session. False
  /// (the default) sends exactly the query it always has.
  Future<List<StoreModel>> searchStores(
    String query, {
    int limit = 200,
    bool openNowOnly = false,
  }) async {
    if (openNowOnly && _openNowSupported == false) {
      throw const OpenNowUnsupportedException();
    }
    try {
      AppLogger.debug('Searching stores for: $query');

      final client = Supabase.instance.client;
      var request = openNowOnly
          ? client
              .from(_storesTable)
              .select('*, $_openNowColumn')
              .eq(_openNowColumn, true)
          : client.from(_storesTable).select();

      // Folds Arabic spelling variants server-side and quotes the value; see
      // search_pattern.dart.
      final match =
          foldedMatchOrFilter(const ['business_name', 'description'], query);
      if (match != null) {
        request = request.or(match);
      }

      final results = await request.limit(limit);
      if (openNowOnly) _openNowSupported = true;
      return (results as List).map((m) => StoreModel.fromMap(m)).toList();
    } catch (e) {
      if (openNowOnly && _isMissingOpenNowColumn(e)) {
        _openNowSupported = false;
        throw const OpenNowUnsupportedException();
      }
      // Rethrown (2026-09-15), as `searchStoresPage` does: returning [] made a
      // failed request read as "no stores". A database without the `stores`
      // table (PGRST205) is unmigrated, not failing, and stays empty.
      if (e is PostgrestException && e.code == 'PGRST205') return [];
      AppLogger.error('Failed to search stores: $e');
      rethrow;
    }
  }

  /// Most store ids [searchStoresPage] puts in one URL (about 5.6 KB).
  static const int maxIncludedStoreIds = 150;

  /// One page of Search's Stores half (spec 9a), filtered and ordered on the
  /// server. The server-side replacement for discovery's `_storeMatches` over
  /// the whole `stores` stream.
  ///
  /// A store is in the results when all of these hold:
  /// * it is active, unless [activeOnly] is false;
  /// * [location] is `'All'`, or its `city` equals [location] (Arabic spelling
  ///   folded, case and surrounding space ignored);
  /// * its id is in [alsoIncludeStoreIds] (the stores selling a matching
  ///   product: pass `countMatchingProductsByStore(...).counts.keys`), **or**
  ///   both: [category] is `'All'` or one entry of its comma-separated
  ///   `category` equals [category] (folded); and [query] folds to nothing or
  ///   is found in `business_name`, `description`, `category` or `city`
  ///   (folded `imatch`, double-quoted inside `or=`).
  ///
  /// Ordered by `business_name`, then `id`: alphabetical and nothing else, as
  /// 9a requires. Postgres collation orders the names, so hamza spellings may
  /// sort apart; do not re-sort a paged list in Dart.
  ///
  /// Range paging: [offset] rows skipped, [pageSize] (clamped to
  /// 1 ... [kSearchPageSizeMax]) returned, plus one probe row that sets
  /// [SearchPage.hasMore]. A store added or renamed between pages can shift a
  /// row into or out of the next page.
  ///
  /// When [alsoIncludeStoreIds] has more than [maxIncludedStoreIds] valid ids,
  /// the first [maxIncludedStoreIds] in the order given are kept and
  /// [SearchPage.partial] is true. Pass `StoreProductMatchCounts.storeIdsByCount`
  /// (most matches first) so the cut drops the stores with the fewest matches.
  ///
  /// [openNowOnly] (Wave B) adds `is_open_now = true` (unknown is excluded)
  /// and reads the column into [StoreModel.isOpenNow]. When the database lacks
  /// the column it throws [OpenNowUnsupportedException] and remembers that
  /// for the session. False (the default) sends exactly the old query.
  ///
  /// Errors are rethrown (as in [searchStores]); a database without the
  /// `stores` table (PGRST205) returns an empty page.
  Future<SearchPage<StoreModel>> searchStoresPage({
    String query = '',
    String category = 'All',
    String location = 'All',
    Iterable<String> alsoIncludeStoreIds = const <String>[],
    bool activeOnly = true,
    int offset = 0,
    int pageSize = kSearchPageSize,
    bool openNowOnly = false,
  }) async {
    final size = clampSearchPageSize(pageSize);
    final from = offset < 0 ? 0 : offset;
    if (openNowOnly && _openNowSupported == false) {
      throw const OpenNowUnsupportedException();
    }
    try {
      AppLogger.debug('Search stores page: query=$query, offset=$from');

      dynamic request = openNowOnly
          ? _dbService.client
              .from(_storesTable)
              .select('*, $_openNowColumn')
              .eq(_openNowColumn, true)
          : _dbService.client.from(_storesTable).select();
      if (activeOnly) {
        request = request.eq('is_active', true);
      }

      if (location != 'All') {
        final city = foldedEqualsPattern(location);
        if (city != null) {
          request = request.filter('city', 'imatch', city);
        }
      }

      // The store's own match: category entry and words, ANDed.
      final ownTerms = <String>[];
      if (category != 'All') {
        final entry = foldedListEntryPattern(category);
        if (entry != null) ownTerms.add('category.imatch."$entry"');
      }
      final words = foldedMatchOrFilter(
          const ['business_name', 'description', 'category', 'city'], query);
      if (words != null) ownTerms.add('or($words)');

      var partial = false;
      if (ownTerms.isNotEmpty) {
        final ids = alsoIncludeStoreIds
            .map((id) => id.trim())
            .where(_isValidUuid)
            .toSet() // keeps the caller's order
            .toList();
        if (ids.length > maxIncludedStoreIds) {
          ids.removeRange(maxIncludedStoreIds, ids.length);
          partial = true;
        }
        // Sorted after the cut, so the same set always builds the same URL.
        ids.sort();

        if (ids.isEmpty) {
          // No nesting needed: the category is a plain filter (ANDed by
          // PostgREST, value unquoted because it is not inside a list) and
          // the words are the one `or=`. postgrest-dart appends a second
          // `.or()` as a second `or` parameter, so never call it twice.
          if (category != 'All') {
            final entry = foldedListEntryPattern(category);
            if (entry != null) {
              request = request.filter('category', 'imatch', entry);
            }
          }
          if (words != null) request = request.or(words);
        } else {
          final own = ownTerms.length == 1
              ? (ownTerms.single.startsWith('or(')
                  ? ownTerms.single
                      .substring(3, ownTerms.single.length - 1)
                  : ownTerms.single)
              : 'and(${ownTerms.join(',')})';
          request = request.or('id.in.(${ids.join(',')}),$own');
        }
      }

      final rows = await request
          .order('business_name', ascending: true)
          .order('id', ascending: true)
          .range(from, from + size);
      if (openNowOnly) _openNowSupported = true;
      final list = (rows as List)
          .map((m) => StoreModel.fromMap(Map<String, dynamic>.from(m as Map)))
          .toList();
      final hasMore = list.length > size;
      return SearchPage<StoreModel>(
        items: hasMore ? list.sublist(0, size) : list,
        offset: from,
        hasMore: hasMore,
        partial: partial,
      );
    } catch (e) {
      if (openNowOnly && _isMissingOpenNowColumn(e)) {
        _openNowSupported = false;
        throw const OpenNowUnsupportedException();
      }
      if (e is PostgrestException && e.code == 'PGRST205') {
        return SearchPage.empty<StoreModel>(offset: from);
      }
      AppLogger.error('Failed to search stores page: $e');
      rethrow;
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
      // Rethrown (2026-09-15), for the reason given in `searchStores`.
      if (e is PostgrestException && e.code == 'PGRST205') return [];
      AppLogger.error('Failed to fetch stores in bounds: $e');
      rethrow;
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
  /// * The product groups: changed only through `ProductGroupRepository`. A
  ///   full-row save from a stale model used to write old names back.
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
    'productType0',
    'productType1',
    'productType2',
    'productType3',
    'product_group_names',
  };

  /// Update store details.
  ///
  /// Sends the owner-editable columns of [store] only; see
  /// [_serverOwnedColumns].
  ///
  /// `opening_hours` is sent only when the model has hours (see
  /// `StoreModel.toMap`), so callers that never touch hours cannot erase them
  /// or trip an unmigrated database; `sub_type` likewise. When either is sent
  /// and its column does not exist yet (PGRST204 / 42703), the update is
  /// retried without that key ([_writeDroppingMissingColumns]). Hours the
  /// server would refuse throw [InvalidOpeningHoursException] before sending.
  Future<void> updateStore(StoreModel store) async {
    _checkOpeningHours(store.openingHours);
    try {
      AppLogger.info('Updating store: ${store.id}');
      final updates = store.toMap()
        ..removeWhere((key, _) => _serverOwnedColumns.contains(key));

      await _writeDroppingMissingColumns(
        updates,
        (payload) => _dbService.update(
          table: _storesTable,
          data: payload,
          filters: {'id': store.id},
          returnData: false,
        ),
      );

      AppLogger.info('Store updated: ${store.id}');
    } catch (e) {
      AppLogger.error('Failed to update store: $e');
      rethrow;
    }
  }

  /// Writes only `stores.opening_hours` for [storeId]. [hours] null clears
  /// them (the store shows `working_hours` again).
  ///
  /// Returns true when written, false when the database has no such column
  /// yet (PGRST204, migration `20260916_store_opening_hours.sql` not applied):
  /// nothing was saved, so tell the owner hours cannot be saved yet.
  /// Throws [InvalidOpeningHoursException] for hours the server would refuse
  /// (checked here first; the server's 23514 is rethrown if it still fires),
  /// and rethrows every other error.
  Future<bool> updateOpeningHours(String storeId, OpeningHours? hours) async {
    if (storeId.isEmpty) return false;
    _checkOpeningHours(hours);
    try {
      AppLogger.info('Updating opening hours: $storeId');
      await _dbService.update(
        table: _storesTable,
        data: {
          _openingHoursColumn: hours?.toJson(),
          'updated_at': DateTime.now().toIso8601String(),
        },
        filters: {'id': storeId},
        returnData: false,
      );
      return true;
    } catch (e) {
      if (_isMissingOpeningHoursColumn(e)) {
        AppLogger.warning('stores.opening_hours is not migrated; not saved');
        return false;
      }
      AppLogger.error('Failed to update opening hours: $e');
      rethrow;
    }
  }

  /// Writes only `stores.sub_type` for [storeId]. [subType] null clears it,
  /// the only way to, since `StoreModel.toMap` omits a null sub-type.
  ///
  /// Returns true when written, false when the database has no such column
  /// yet (PGRST204 / 42703 naming it, `20261122_store_sub_type.sql` not
  /// applied): nothing was saved. Throws [ArgumentError] for an id the
  /// server's CHECK `stores_sub_type_format` would refuse (checked here with
  /// `isWellFormedSubTypeId`), and rethrows every other error, including the
  /// server's 23514 if it still fires.
  Future<bool> updateSubType(String storeId, String? subType) async {
    if (storeId.isEmpty) return false;
    if (subType != null && !isWellFormedSubTypeId(subType)) {
      throw ArgumentError.value(subType, 'subType', 'malformed sub-type id');
    }
    try {
      AppLogger.info('Updating sub-type: $storeId');
      await _dbService.update(
        table: _storesTable,
        data: {
          _subTypeColumn: subType,
          'updated_at': DateTime.now().toIso8601String(),
        },
        filters: {'id': storeId},
        returnData: false,
      );
      return true;
    } catch (e) {
      if (_missingOptionalColumn(e) == _subTypeColumn) {
        AppLogger.warning('stores.sub_type is not migrated; not saved');
        return false;
      }
      AppLogger.error('Failed to update sub-type: $e');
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
