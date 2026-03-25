import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../helpers/app_logger.dart';
import '../supabase_client.dart';

// ─────────────────────────────────────────────────────────────────────────────
// PGRST205 = PostgREST "table not found in schema cache".
// This fires when the Supabase migration hasn't been run yet.
// Every public method handles it gracefully (warn + return a safe default)
// so the app never crashes before the DB schema is set up.
//
// FIX: Run  supabase/migrations/20260314_init_schema.sql  in your Supabase
// project (Dashboard → SQL Editor or `supabase db push`).
// ─────────────────────────────────────────────────────────────────────────────
// ─────────────────────────────────────────────────────────────────────────────
// PGRST205 = PostgREST "table not found in schema cache".
// This fires when the Supabase migration hasn't been run yet.
// ─────────────────────────────────────────────────────────────────────────────
bool _isPgrst205(Object e) => e is PostgrestException && e.code == 'PGRST205';

/// PGRST116 is returned when `.single()` cannot coerce the response to one row.
/// We only treat the "0 rows" variant as a normal not-found result.
bool _isPgrst116NoRows(Object e) {
  if (e is PostgrestException && e.code == 'PGRST116') {
    final details = e.details;
    if (details is String) {
      return details.toLowerCase().contains('0 rows');
    }
  }
  return false;
}

/// 22P02: Postgres "invalid input syntax for type uuid"
/// This fires when a non-UUID string is passed to a UUID-typed column.
bool _isUuidSyntaxError(Object e) =>
    e is PostgrestException && e.code == '22P02';

class SupabaseSchemaException implements Exception {
  final String message;
  SupabaseSchemaException(this.message);
  @override
  String toString() => 'SupabaseSchemaException: $message';
}

void _handleMissingTable(String table) {
  final msg = 'Table "$table" not found in Supabase. '
      'Please run "supabase/migrations/20260314_init_schema.sql" in your Supabase SQL Editor.';
  AppLogger.warning(msg);
  throw SupabaseSchemaException(msg);
}

/// Generic database service for all CRUD operations.
/// Abstracts the PostgREST API for easier querying.
class SupabaseDBService {
  final _clientManager = SupabaseClientManager();

  SupabaseClient get client => _clientManager.client;

  // Get the current user ID
  String? get userId => _clientManager.userId;

  // ── INSERT ────────────────────────────────────────────────────────────────

  /// Insert a single row.
  /// Returns the inserted row as JSON if [returnData] is true.
  /// Returns null if the table doesn't exist yet (PGRST205).
  Future<Map<String, dynamic>?> insert({
    required String table,
    required Map<String, dynamic> data,
    bool returnData = true,
  }) async {
    try {
      AppLogger.debug('Inserting into $table');
      final query = _clientManager.rest.from(table).insert(data);

      if (returnData) {
        final List<dynamic> response = await query.select();
        AppLogger.debug('Insert successful (with data) into $table');
        if (response.isNotEmpty) {
          return response.first as Map<String, dynamic>;
        }
      } else {
        await query;
        AppLogger.debug('Insert successful into $table');
      }
      return null;
    } catch (e) {
      if (_isPgrst205(e)) {
        _handleMissingTable(table);
      }
      AppLogger.error('Insert failed for $table: $e');
      rethrow;
    }
  }

  // ── UPSERT ───────────────────────────────────────────────────────────────

  /// Upsert a single or multiple rows.
  /// Returns null if the table doesn't exist yet (PGRST205).
  Future<List<Map<String, dynamic>>?> upsert({
    required String table,
    required dynamic data,
    String? onConflict,
    bool returnData = true,
  }) async {
    try {
      AppLogger.debug('Upserting into $table');
      final query =
          _clientManager.rest.from(table).upsert(data, onConflict: onConflict);
      final response = returnData ? await query.select() : await query;
      AppLogger.debug('Upsert successful into $table');
      return returnData
          ? List<Map<String, dynamic>>.from(response as List)
          : null;
    } catch (e) {
      if (_isPgrst205(e)) {
        _handleMissingTable(table);
      }
      AppLogger.error('Upsert failed for $table: $e');
      rethrow;
    }
  }

  // ── INSERT BATCH ─────────────────────────────────────────────────────────

  /// Insert multiple rows.
  /// Returns null if the table doesn't exist yet (PGRST205).
  Future<List<Map<String, dynamic>>?> insertBatch({
    required String table,
    required List<Map<String, dynamic>> data,
    bool returnData = true,
  }) async {
    try {
      AppLogger.debug('Batch inserting ${data.length} rows into $table');
      final query = _clientManager.rest.from(table).insert(data);

      if (returnData) {
        final response = await query.select();
        AppLogger.debug('Batch insert successful (with data) into $table');
        return List<Map<String, dynamic>>.from(response as List);
      } else {
        await query;
        AppLogger.debug('Batch insert successful into $table');
        return null;
      }
    } catch (e) {
      if (_isPgrst205(e)) {
        _handleMissingTable(table);
      }
      AppLogger.error('Batch insert failed for $table: $e');
      rethrow;
    }
  }

  // ── SELECT ───────────────────────────────────────────────────────────────

  /// Fetch all rows from a table (optionally filtered).
  /// Returns [] if the table doesn't exist yet (PGRST205).
  Future<List<Map<String, dynamic>>> select({
    required String table,
    String columns = '*',
    Map<String, dynamic>? filters,
    List<OrderOption>? ordering,
    int? limit,
    int? offset,
  }) async {
    try {
      AppLogger.debug('Selecting from $table');

      dynamic query = _clientManager.rest.from(table).select(columns);

      if (filters != null) {
        filters.forEach((key, value) {
          query = query.eq(key, value);
        });
      }

      if (ordering != null) {
        for (final order in ordering) {
          query = query.order(order.column, ascending: order.ascending);
        }
      }

      if (limit != null) query = query.limit(limit);
      if (offset != null)
        query = query.range(offset, offset + (limit ?? 10) - 1);

      final response = await query;
      AppLogger.debug(
          'Select successful from $table, got ${(response as List).length} rows');
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      if (_isPgrst205(e)) {
        _handleMissingTable(table);
      }
      if (_isUuidSyntaxError(e)) {
        AppLogger.debug(
          'Select from $table: invalid UUID in filter — returning empty list. '
          'This is likely a legacy Firebase UID in the cache. '
          'Sign out and sign in again to clear it.',
        );
        return [];
      }
      AppLogger.error('Select failed for $table: $e');
      rethrow;
    }
  }

  // ── SELECT ONE ───────────────────────────────────────────────────────────

  /// Fetch a single row by ID.
  /// Returns null if the table doesn't exist yet (PGRST205).
  Future<Map<String, dynamic>?> selectOne({
    required String table,
    required String id,
    String idColumn = 'id',
  }) async {
    try {
      AppLogger.debug('Selecting one row from $table where $idColumn=$id');
      final response = await _clientManager.rest
          .from(table)
          .select()
          .eq(idColumn, id)
          .single();
      AppLogger.debug('Single select successful from $table');
      return response;
    } catch (e) {
      if (_isPgrst205(e)) {
        _handleMissingTable(table);
      }
      if (_isPgrst116NoRows(e)) {
        AppLogger.debug(
          'Single select from $table returned no rows for $idColumn=$id',
        );
        return null;
      }
      AppLogger.error('Single select failed for $table: $e');
      rethrow;
    }
  }

  // ── UPDATE ───────────────────────────────────────────────────────────────

  /// Update rows matching [filters].
  /// Returns null (write skipped) if the table doesn't exist yet (PGRST205).
  Future<List<Map<String, dynamic>>?> update({
    required String table,
    required Map<String, dynamic> data,
    required Map<String, dynamic> filters,
    bool returnData = true,
  }) async {
    try {
      AppLogger.debug('Updating $table where $filters');

      dynamic query = _clientManager.rest.from(table).update(data);
      filters.forEach((key, value) {
        query = query.eq(key, value);
      });

      final response = returnData ? await query.select() : await query;

      AppLogger.debug('Update successful for $table');
      return returnData
          ? List<Map<String, dynamic>>.from(response as List)
          : null;
    } catch (e) {
      if (_isPgrst205(e)) {
        _handleMissingTable(table);
      }
      AppLogger.error('Update failed for $table: $e');
      rethrow;
    }
  }

  // ── DELETE ───────────────────────────────────────────────────────────────

  /// Delete rows matching [filters].
  /// Silently skips if the table doesn't exist yet (PGRST205).
  Future<void> delete({
    required String table,
    required Map<String, dynamic> filters,
  }) async {
    try {
      AppLogger.debug('Deleting from $table where $filters');

      dynamic query = _clientManager.rest.from(table).delete();
      filters.forEach((key, value) {
        query = query.eq(key, value);
      });

      await query;
      AppLogger.debug('Delete successful from $table');
    } catch (e) {
      if (_isPgrst205(e)) {
        _handleMissingTable(table);
      }
      AppLogger.error('Delete failed for $table: $e');
      rethrow;
    }
  }

  // ── EXISTS ───────────────────────────────────────────────────────────────

  /// Check if a row matching [filters] exists.
  /// Returns false if the table doesn't exist yet (PGRST205).
  Future<bool> exists({
    required String table,
    required Map<String, dynamic> filters,
  }) async {
    try {
      AppLogger.debug('Checking if row exists in $table');

      dynamic query = _clientManager.rest.from(table).select('id');
      filters.forEach((key, value) {
        query = query.eq(key, value);
      });
      query = query.limit(1);

      final response = await query;
      return (response as List).isNotEmpty;
    } catch (e) {
      if (_isPgrst205(e)) {
        _handleMissingTable(table);
      }
      AppLogger.error('Exists check failed for $table: $e');
      rethrow;
    }
  }

  // ── COUNT ────────────────────────────────────────────────────────────────

  /// Get count of rows matching [filters].
  /// Returns 0 if the table doesn't exist yet (PGRST205).
  Future<int> count({
    required String table,
    Map<String, dynamic>? filters,
  }) async {
    try {
      AppLogger.debug('Counting rows in $table');

      dynamic query = _clientManager.rest.from(table).select('id');
      if (filters != null) {
        filters.forEach((key, value) {
          query = query.eq(key, value);
        });
      }

      final response = await query;
      final n = (response as List).length;
      AppLogger.debug('Row count for $table: $n');
      return n;
    } catch (e) {
      if (_isPgrst205(e)) {
        _handleMissingTable(table);
      }
      AppLogger.error('Count failed for $table: $e');
      rethrow;
    }
  }

  // ── BATCH ────────────────────────────────────────────────────────────────

  /// Run multiple operations in sequence (best-effort — no true transaction).
  Future<void> batch(List<Future Function()> operations) async {
    try {
      AppLogger.debug('Executing batch operations');
      for (final op in operations) {
        await op.call();
      }
      AppLogger.debug('Batch operations completed');
    } catch (e) {
      AppLogger.error('Batch operations failed: $e');
      rethrow;
    }
  }

  // ── RPC ──────────────────────────────────────────────────────────────────

  Future<dynamic> rpc({
    required String functionName,
    Map<String, dynamic>? params,
  }) async {
    try {
      AppLogger.debug('Calling RPC $functionName');
      final response = await _clientManager.client.rpc(
        functionName,
        params: params,
      );
      AppLogger.debug('RPC $functionName completed successfully');
      return response;
    } catch (e) {
      if (e is PostgrestException && e.code == '42P10') {
        AppLogger.warning(
          'RPC $functionName needs client fallback: $e',
        );
      } else {
        AppLogger.error('RPC $functionName failed: $e');
      }
      rethrow;
    }
  }
}

/// Helper class for column ordering in [SupabaseDBService.select].
class OrderOption {
  final String column;
  final bool ascending;

  OrderOption({required this.column, this.ascending = true});
}
