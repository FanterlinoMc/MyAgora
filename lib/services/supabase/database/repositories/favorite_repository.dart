import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../../../marketplace/realtime_merge.dart';
import '../../../../helpers/app_logger.dart';
import '../db_service.dart';

/// Repository for favorite operations with duplicate-safe writes.
class FavoriteRepository {
  final SupabaseDBService _dbService = SupabaseDBService();

  static const String _favoritesTable = 'favorites';
  static const String _savedPostsTable = 'saved_posts';
  static final RegExp _uuidPattern = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );

  Stream<List<Map<String, dynamic>>> observeFavorites(String userId) {
    return _dbService.client
        .from(_favoritesTable)
        .stream(primaryKey: const ['id']).map(
      (rows) => RealtimeMerge.dedupeByLatest(
        rows.where((row) => row['user_id'] == userId).toList(),
      ),
    );
  }

  Future<Map<String, dynamic>> addFavoriteStore({
    required String favoriteId,
    required String userId,
    required String storeId,
  }) async {
    try {
      final normalizedId = _coerceUuid(favoriteId);
      final existing = await _dbService.select(
        table: _favoritesTable,
        filters: {
          'user_id': userId,
          'store_id': storeId,
          'type': 'store',
        },
        limit: 1,
      );

      if (existing.isNotEmpty) {
        return existing.first;
      }

      final created = await _dbService.insert(
        table: _favoritesTable,
        data: {
          'id': normalizedId,
          'user_id': userId,
          'store_id': storeId,
          'type': 'store',
        },
      );

      if (created != null) {
        return created;
      }

      return {
        'id': normalizedId,
        'user_id': userId,
        'store_id': storeId,
        'type': 'store',
      };
    } catch (error, stackTrace) {
      AppLogger.error(
          'Failed to add favorite store: $error', error, stackTrace);
      rethrow;
    }
  }

  Future<void> removeFavoriteStore({
    required String userId,
    required String storeId,
  }) async {
    try {
      await _dbService.delete(
        table: _favoritesTable,
        filters: {'user_id': userId, 'store_id': storeId, 'type': 'store'},
      );
    } catch (error, stackTrace) {
      AppLogger.error(
        'Failed to remove favorite store: $error',
        error,
        stackTrace,
      );
      rethrow;
    }
  }

  Future<List<Map<String, dynamic>>> getUserFavorites(String userId) async {
    try {
      final results = await _dbService.select(
        table: _favoritesTable,
        filters: {'user_id': userId, 'type': 'store'},
        ordering: [OrderOption(column: 'created_at', ascending: false)],
      );

      return RealtimeMerge.dedupeByLatest(results);
    } catch (error, stackTrace) {
      AppLogger.error(
        'Failed to fetch favorite stores: $error',
        error,
        stackTrace,
      );
      rethrow;
    }
  }

  Stream<List<Map<String, dynamic>>> observeFavoriteStores(String userId) {
    return _dbService.client.from(_favoritesTable).stream(primaryKey: const [
      'id'
    ]).map((rows) => RealtimeMerge.dedupeByLatest(
          rows
              .where(
                  (row) => row['user_id'] == userId && row['type'] == 'store')
              .toList(),
        ));
  }

  Future<bool> isFavoriteStore({
    required String userId,
    required String storeId,
  }) async {
    return _dbService.exists(
      table: _favoritesTable,
      filters: {'user_id': userId, 'store_id': storeId, 'type': 'store'},
    );
  }

  Future<bool> isFavorite({
    required String userId,
    required String storeId,
  }) {
    return isFavoriteStore(userId: userId, storeId: storeId);
  }

  Future<void> addFavorite({
    required String userId,
    required String storeId,
  }) async {
    await addFavoriteStore(
      favoriteId: const Uuid().v4(),
      userId: userId,
      storeId: storeId,
    );
  }

  Future<void> removeFavorite({
    required String userId,
    required String storeId,
  }) async {
    await removeFavoriteStore(userId: userId, storeId: storeId);
  }

  Future<Map<String, dynamic>> addFavoriteProduct({
    required String favoriteId,
    required String userId,
    required String storeId,
    required String productId,
  }) async {
    try {
      final normalizedId = _coerceUuid(favoriteId);
      final existing = await _dbService.select(
        table: _favoritesTable,
        filters: {
          'user_id': userId,
          'product_id': productId,
          'type': 'product',
        },
        limit: 1,
      );

      if (existing.isNotEmpty) {
        return existing.first;
      }

      final created = await _dbService.insert(
        table: _favoritesTable,
        data: {
          'id': normalizedId,
          'user_id': userId,
          'store_id': storeId,
          'product_id': productId,
          'type': 'product',
        },
      );

      if (created != null) {
        return created;
      }

      return {
        'id': normalizedId,
        'user_id': userId,
        'store_id': storeId,
        'product_id': productId,
        'type': 'product',
      };
    } catch (error, stackTrace) {
      AppLogger.error(
        'Failed to add favorite product: $error',
        error,
        stackTrace,
      );
      rethrow;
    }
  }

  Future<void> removeFavoriteProduct({
    required String userId,
    required String productId,
  }) async {
    try {
      await _dbService.delete(
        table: _favoritesTable,
        filters: {
          'user_id': userId,
          'product_id': productId,
          'type': 'product'
        },
      );
    } catch (error, stackTrace) {
      AppLogger.error(
        'Failed to remove favorite product: $error',
        error,
        stackTrace,
      );
      rethrow;
    }
  }

  Future<List<Map<String, dynamic>>> getUserFavoriteProducts(
      String userId) async {
    try {
      final results = await _dbService.select(
        table: _favoritesTable,
        filters: {'user_id': userId, 'type': 'product'},
        ordering: [OrderOption(column: 'created_at', ascending: false)],
      );

      return RealtimeMerge.dedupeByLatest(results);
    } catch (error, stackTrace) {
      AppLogger.error(
        'Failed to fetch favorite products: $error',
        error,
        stackTrace,
      );
      rethrow;
    }
  }

  Stream<List<Map<String, dynamic>>> observeFavoriteProducts(String userId) {
    return _dbService.client.from(_favoritesTable).stream(primaryKey: const [
      'id'
    ]).map((rows) => RealtimeMerge.dedupeByLatest(
          rows
              .where(
                  (row) => row['user_id'] == userId && row['type'] == 'product')
              .toList(),
        ));
  }

  Future<bool> isFavoriteProduct({
    required String userId,
    required String productId,
  }) {
    return _dbService.exists(
      table: _favoritesTable,
      filters: {'user_id': userId, 'product_id': productId, 'type': 'product'},
    );
  }

  /// The customers who favourited [storeId], newest first, for the owner's
  /// "Saved by N" count and customer sheet.
  ///
  /// The rows are queried by `store_id` on the server. The old stream
  /// subscribed to the whole table and filtered in Dart, and under
  /// `favorites_own` that only ever returned the owner's own favourite.
  /// `20260914_store_owner_reads_favorites.sql` lets an owner read their
  /// store's rows. Unmigrated, the same query simply returns the owner's own
  /// rows, as before, and does not error.
  ///
  /// Why not `.stream().eq('store_id', …)`: a filtered realtime subscription
  /// matches DELETE events on the old record, which carries only the primary
  /// key unless the table has `REPLICA IDENTITY FULL` (no migration sets it).
  /// An un-favourite would never leave the list. So the channel stays
  /// unfiltered, and an event triggers a re-query only when it touches this
  /// store (insert/update) or a row already in the list (delete).
  Stream<List<Map<String, dynamic>>> observeStoreFavoriteCustomers(
    String storeId,
  ) {
    final client = _dbService.client;
    late final StreamController<List<Map<String, dynamic>>> controller;
    RealtimeChannel? channel;
    Set<String> currentIds = <String>{};
    bool loading = false;
    bool reloadQueued = false;

    Future<void> load() async {
      if (loading) {
        reloadQueued = true;
        return;
      }
      loading = true;
      try {
        do {
          reloadQueued = false;
          final rows = await client
              .from(_favoritesTable)
              .select()
              .eq('store_id', storeId)
              .eq('type', 'store');
          final favorites = RealtimeMerge.dedupeByLatest(
            rows.map((row) => Map<String, dynamic>.from(row)).toList(),
          );
          currentIds = favorites
              .map((row) => row['id']?.toString() ?? '')
              .where((id) => id.isNotEmpty)
              .toSet();
          final hydrated = await _hydrateStoreFavoriteCustomers(favorites);
          if (!controller.isClosed) {
            controller.add(hydrated);
          }
        } while (reloadQueued && !controller.isClosed);
      } catch (error, stackTrace) {
        AppLogger.error(
          'Failed to load store favorites for $storeId: $error',
          error,
          stackTrace,
        );
        if (!controller.isClosed) {
          controller.addError(error, stackTrace);
        }
      } finally {
        loading = false;
      }
    }

    controller = StreamController<List<Map<String, dynamic>>>(
      onListen: () {
        channel = client
            .channel('store-favorites-$storeId-${const Uuid().v4()}')
            .onPostgresChanges(
              event: PostgresChangeEvent.all,
              schema: 'public',
              table: _favoritesTable,
              callback: (payload) {
                final bool touchesStore;
                if (payload.eventType == PostgresChangeEvent.delete) {
                  touchesStore = currentIds
                      .contains(payload.oldRecord['id']?.toString() ?? '');
                } else {
                  touchesStore =
                      payload.newRecord['store_id']?.toString() == storeId ||
                          currentIds.contains(
                            payload.newRecord['id']?.toString() ?? '',
                          );
                }
                if (touchesStore) {
                  load();
                }
              },
            )
            .subscribe();
        load();
      },
      onCancel: () async {
        final active = channel;
        channel = null;
        if (active != null) {
          await client.removeChannel(active);
        }
        await controller.close();
      },
    );

    return controller.stream;
  }

  Future<int> getStoreFavoriteCount(String storeId) async {
    return _dbService.count(
      table: _favoritesTable,
      filters: {'store_id': storeId, 'type': 'store'},
    );
  }

  Future<List<Map<String, dynamic>>> _hydrateStoreFavoriteCustomers(
    List<Map<String, dynamic>> favorites,
  ) async {
    if (favorites.isEmpty) {
      return const <Map<String, dynamic>>[];
    }

    final normalizedFavorites = favorites
        .map((favorite) => Map<String, dynamic>.from(favorite))
        .toList()
      ..sort(
        (left, right) => _parseDate(right['created_at'])
            .compareTo(_parseDate(left['created_at'])),
      );

    final userIds = normalizedFavorites
        .map((favorite) => favorite['user_id']?.toString() ?? '')
        .where((userId) => userId.isNotEmpty)
        .toSet()
        .toList();

    final usersById = <String, Map<String, dynamic>>{};
    if (userIds.isNotEmpty) {
      try {
        // `public_profiles` first, `users` second — and this is the only read
        // in the app that needs the pair.
        //
        // `20260912_protect_user_contact.sql` replaces the `users_select_all`
        // policy, which let any caller read every shopper's phone and email,
        // with one that admits a store owner only to the contacts of people
        // who have ORDERED from them. Favouriting a store is not ordering from
        // it, so after that migration this read returns zero rows against
        // `users` and the owner's favourites list loses every name. The view
        // is the sanctioned public shape: name and photo for anyone, contact
        // for nobody.
        //
        // The fallback is not belt-and-braces — the user applies migrations by
        // hand, so on a database where that one has not run yet the view does
        // not exist and the old table is both present and readable.
        List<dynamic> userRows;
        try {
          userRows = await _dbService.client
              .from('public_profiles')
              .select('id,name,email,photo_url')
              .inFilter('id', userIds) as List<dynamic>;
        } catch (_) {
          userRows = await _dbService.client
              .from('users')
              .select('id,name,email,photo_url')
              .inFilter('id', userIds) as List<dynamic>;
        }

        for (final user in userRows.cast<Map<String, dynamic>>()) {
          final userId = user['id']?.toString();
          if (userId == null || userId.isEmpty) {
            continue;
          }
          usersById[userId] = Map<String, dynamic>.from(user);
        }
      } catch (error, stackTrace) {
        AppLogger.error(
          'Failed to load users for store favorites: $error',
          error,
          stackTrace,
        );
      }
    }

    return normalizedFavorites.map((favorite) {
      final userId = favorite['user_id']?.toString() ?? '';
      final user = usersById[userId];
      final name = (user?['name'] ?? '').toString().trim();
      final email = (user?['email'] ?? '').toString().trim();
      final photoUrl = (user?['photo_url'] ?? '').toString().trim();

      return <String, dynamic>{
        'favorite_id': favorite['id']?.toString() ?? '',
        'user_id': userId,
        'store_id': favorite['store_id']?.toString() ?? '',
        'created_at': favorite['created_at'],
        // Null, not an English 'Customer': the owner's sheet
        // (profile_textrow.dart) already falls back to the localised
        // `customer` string when the name is null.
        'name': name.isNotEmpty ? name : null,
        'email': email,
        'photo_url': photoUrl,
      };
    }).toList();
  }

  Future<Map<String, dynamic>> savePost({
    required String savedId,
    required String userId,
    required String postId,
  }) async {
    try {
      final existing = await _dbService.select(
        table: _savedPostsTable,
        filters: {'user_id': userId, 'post_id': postId},
        limit: 1,
      );

      if (existing.isNotEmpty) {
        return existing.first;
      }

      final created = await _dbService.insert(
        table: _savedPostsTable,
        data: {
          'id': savedId,
          'user_id': userId,
          'post_id': postId,
        },
      );

      return created ??
          {
            'id': savedId,
            'user_id': userId,
            'post_id': postId,
          };
    } catch (error, stackTrace) {
      AppLogger.error('Failed to save post: $error', error, stackTrace);
      rethrow;
    }
  }

  Future<void> unsavePost({
    required String userId,
    required String postId,
  }) async {
    await _dbService.delete(
      table: _savedPostsTable,
      filters: {'user_id': userId, 'post_id': postId},
    );
  }

  Future<List<Map<String, dynamic>>> getUserSavedPosts(String userId) async {
    return _dbService.select(
      table: _savedPostsTable,
      filters: {'user_id': userId},
      ordering: [OrderOption(column: 'created_at', ascending: false)],
    );
  }

  Future<bool> isPostSaved({
    required String userId,
    required String postId,
  }) {
    return _dbService.exists(
      table: _savedPostsTable,
      filters: {'user_id': userId, 'post_id': postId},
    );
  }

  String _coerceUuid(String candidate) {
    if (_uuidPattern.hasMatch(candidate)) {
      return candidate;
    }
    return const Uuid().v4();
  }

  DateTime _parseDate(dynamic raw) {
    if (raw is DateTime) {
      return raw;
    }
    return DateTime.tryParse(raw?.toString() ?? '') ??
        DateTime.fromMillisecondsSinceEpoch(0);
  }
}
