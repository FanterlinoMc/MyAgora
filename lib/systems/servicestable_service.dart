import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import 'table_models.dart';
import '../services/supabase/database/db_service.dart';

/// A table's code as the owner's editor needs it: the link to print, and
/// whether the code is switched off.
class TableQrState {
  const TableQrState({required this.link, required this.disabled});

  final String link;
  final bool disabled;
}

/// What the owner's table editor needs beyond [CoffeeShopTable]: the row with
/// its zone and out-of-order reason resolved from either home, and the
/// reservation note, which lives only in `metadata`.
class TableOwnerDetails {
  const TableOwnerDetails({required this.table, required this.reservedNote});

  final CoffeeShopTable table;

  /// `metadata.reserved_note` — who and what time, the owner's own words.
  /// `''` when there is none. There is no booking entity behind it.
  final String reservedNote;
}

// ── Café table fields before and after the migration (café pass 2B) ─────────
//
// `tables.zone` and `tables.out_of_order_reason` arrive with
// `20260920_cafe_shop_and_table_settings.sql`, which is NOT applied. Until it
// is, a write that names either column answers PGRST204 / 42703, and
// [TableService.updateTable] retries WITHOUT the columns, keeping the values
// in `metadata` instead:
//
//   * `metadata.zone`                 — a plain string, `''`/absent = unzoned
//   * `metadata.out_of_order_reason`  — a plain string, NOT nested
//
// Every owner read ([TableService.tableFromOwnerRow]) takes the column when it
// holds text and the metadata copy otherwise, so the floor bands and labels by
// zone from either source. A write that reaches the columns removes the
// metadata copies it replaces, so the two homes never disagree afterwards.
//
// That migration ABORTS if any table is out of order with no reason IN ITS
// COLUMN. So, just before it (its own `ADD COLUMN IF NOT EXISTS` then
// no-ops on the column this adds):
//
//   ALTER TABLE public.tables ADD COLUMN IF NOT EXISTS out_of_order_reason TEXT;
//   UPDATE public.tables
//      SET out_of_order_reason = left(btrim(metadata->>'out_of_order_reason'), 120)
//    WHERE status = 'out_of_order'
//      AND btrim(COALESCE(out_of_order_reason, '')) = ''
//      AND btrim(COALESCE(metadata->>'out_of_order_reason', '')) <> '';
//
// A table out of order with NO reason anywhere (set before this pass) still
// aborts it: give it one in the editor first. And for the zone, AFTER the
// file (it adds `zone` as NOT NULL DEFAULT '', which a pre-step must not
// pre-empt):
//
//   UPDATE public.tables SET zone = left(btrim(metadata->>'zone'), 40)
//    WHERE btrim(COALESCE(zone, '')) = ''
//      AND btrim(COALESCE(metadata->>'zone', '')) <> '';

class TableService {
  final SupabaseDBService _dbService = SupabaseDBService();
  final _client = Supabase.instance.client;
  final _uuid = const Uuid();

  bool _isBlank(String value) => value.trim().isEmpty;

  /// The café columns answered "missing" once this session, so later saves go
  /// straight to the metadata fallback instead of paying a failing PATCH (and
  /// an error log line) every time. Reset when a fallback write fails.
  bool _cafeColumnsMissing = false;

  /// The columns a guest may read about a table. `public_tables` (backend,
  /// `20260915_pos_submit_order.sql`) exposes exactly these, with no
  /// `metadata` and no `qr_code`, because the QR token is a secret.
  static const _publicTableColumns =
      'id, store_id, table_number, capacity, status, created_at, updated_at';

  /// The printed link. The one place its host and shape are written (Known
  /// issue 21: the host is hard-coded).
  String _tableLink(String storeId, String tableId, String qrToken) =>
      'https://myagoraz.com/cloudehub/menu?storeId=$storeId&tableId=$tableId&qr=$qrToken';

  /// PostgREST cannot find the relation (PGRST205, schema cache) or Postgres
  /// has no such table or view (42P01): the migration that adds it is not
  /// applied yet.
  bool _isMissingRelation(Object error, String relation) {
    if (error is! PostgrestException) return false;
    final code = error.code ?? '';
    if (code == 'PGRST205' || code == '42P01') return true;
    final text = '${error.message} ${error.details ?? ''} ${error.hint ?? ''}'
        .toLowerCase();
    return text.contains(relation) &&
        (text.contains('schema cache') || text.contains('does not exist'));
  }

  /// PostgREST does not know the column (PGRST204, schema cache) or Postgres
  /// has no such column (42703): the café settings migration is not applied.
  bool _isMissingColumn(Object error) {
    if (error is! PostgrestException) return false;
    final code = error.code ?? '';
    if (code == 'PGRST204' || code == '42703') return true;
    final text = '${error.message} ${error.details ?? ''} ${error.hint ?? ''}'
        .toLowerCase();
    return text.contains('column') &&
        (text.contains('schema cache') || text.contains('does not exist'));
  }

  static String _text(dynamic value) => value?.toString().trim() ?? '';

  /// An owner's `tables` row as the floor and the editor read it: the zone and
  /// the out-of-order reason from their columns when those hold text, else
  /// from the `metadata` copies the pre-migration fallback writes. See the
  /// note above [TableService].
  static CoffeeShopTable tableFromOwnerRow(Map<String, dynamic> row) {
    final table = CoffeeShopTable.fromMap(row);
    final metadata = row['metadata'] is Map
        ? Map<String, dynamic>.from(row['metadata'] as Map)
        : const <String, dynamic>{};
    final columnZone = _text(row['zone']);
    final metadataZone = _text(metadata['zone']);
    final columnReason = _text(row['out_of_order_reason']);
    final metadataReason = _text(metadata['out_of_order_reason']);
    return table.copyWith(
      zone: columnZone.isNotEmpty ? columnZone : metadataZone,
      outOfOrderReason: columnReason.isNotEmpty
          ? columnReason
          : (metadataReason.isNotEmpty ? metadataReason : null),
    );
  }

  /// One of the owner's tables, with the reservation note, or null when the
  /// row is gone. Owner only: it reads `tables` (metadata included).
  Future<TableOwnerDetails?> getOwnerTable(String tableId) async {
    if (_isBlank(tableId)) return null;
    final row = await _dbService.selectOne(table: 'tables', id: tableId);
    if (row == null) return null;
    final metadata = row['metadata'] is Map
        ? Map<String, dynamic>.from(row['metadata'] as Map)
        : const <String, dynamic>{};
    return TableOwnerDetails(
      table: tableFromOwnerRow(row),
      reservedNote: _text(metadata['reserved_note']),
    );
  }

  Future<Set<String>> _ownedStoreIds() async {
    final uid = currentUserId;
    if (uid == null || _isBlank(uid)) {
      return <String>{};
    }

    final stores = await _client
        .from('stores')
        .select('id')
        .eq('owner_id', uid);

    return List<Map<String, dynamic>>.from(stores)
        .map((row) => row['id']?.toString() ?? '')
        .where((id) => id.isNotEmpty)
        .toSet();
  }

  // Use Supabase Auth for user ID
  String? get currentUserId => _client.auth.currentUser?.id;

  /// Get all tables for the current store
  Stream<List<CoffeeShopTable>> getTablesStream() {
    if (currentUserId == null || _isBlank(currentUserId!)) {
      return Stream.value(const <CoffeeShopTable>[]);
    }

    return Stream.fromFuture(_ownedStoreIds()).asyncExpand((storeIds) {
      if (storeIds.isEmpty) {
        return Stream.value(const <CoffeeShopTable>[]);
      }

      return _client.from('tables').stream(primaryKey: ['id']).map((data) {
        final tables = data
            .where((row) => storeIds.contains(row['store_id']?.toString() ?? ''))
            // The zone and reason from either home (café pass 2B).
            .map((row) => tableFromOwnerRow(row))
            .toList()
          ..sort((a, b) => a.tableNumber.compareTo(b.tableNumber));
        return tables;
      });
    });
  }

  /// One table, as a guest may see it (`tableProvider` -> `TablePageV2`).
  ///
  /// A single read, not a realtime stream: once backend's migration drops
  /// `tables_select_all`, only the owner can read `tables`, and the guest-safe
  /// `public_tables` is a view, which realtime cannot stream. Until that view
  /// exists (PGRST205 / 42P01) the same columns are read from `tables`, so the
  /// guest sees the same fields on both sides of the migration and the token
  /// never reaches a guest client. `location` and `notes` live in `metadata`
  /// and are therefore no longer shown to guests.
  Stream<CoffeeShopTable?> getTableStream(String tableId) {
    if (_isBlank(tableId)) return const Stream.empty();
    return Stream.fromFuture(getPublicTable(tableId));
  }

  /// See [getTableStream]. Errors other than a missing view propagate, so a
  /// failed read is never shown as "table not found".
  Future<CoffeeShopTable?> getPublicTable(String tableId) async {
    final id = tableId.trim();
    if (id.isEmpty) return null;
    try {
      final row = await _client
          .from('public_tables')
          .select(_publicTableColumns)
          .eq('id', id)
          .maybeSingle();
      return row == null
          ? null
          : CoffeeShopTable.fromMap(Map<String, dynamic>.from(row));
    } catch (error) {
      if (!_isMissingRelation(error, 'public_tables')) rethrow;
    }
    final row = await _client
        .from('tables')
        .select(_publicTableColumns)
        .eq('id', id)
        .maybeSingle();
    return row == null
        ? null
        : CoffeeShopTable.fromMap(Map<String, dynamic>.from(row));
  }

  /// Create a new table
  Future<String> createTable({
    required String tableNumber,
    int? capacity,
    String? location,
    String? notes,
    String? qrCodeUrl,
  }) async {
    final uid = currentUserId;
    if (uid == null || _isBlank(uid) || _isBlank(tableNumber)) {
      throw ArgumentError('User must be logged in and tableNumber must not be empty');
    }

    // Since a user might have multiple stores, we need a target store_id.
    // For now, we'll fetch the first active store owned by this user.
    final storeResponse = await _client
        .from('stores')
        .select('id')
        .eq('owner_id', uid)
        .limit(1)
        .maybeSingle();
    
    final storeId = storeResponse?['id'] as String?;
    if (storeId == null) {
      throw StateError('No active store found for user $uid. Please create a store first.');
    }

    final tableId = _uuid.v4();
    final qrToken = _uuid.v4();

    final tableData = {
      'id': tableId,
      'store_id': storeId,
      'table_number': tableNumber,
      'capacity': capacity ?? 4,
      'status': 'available',
      'qr_code': qrCodeUrl,
      'metadata': {
        'location': location,
        'notes': notes,
        'qr': {
          'token': qrToken,
          'version': 0,
          'regenerated_at': DateTime.now().toIso8601String(),
          'disabled': false,
        },
      },
      'created_at': DateTime.now().toIso8601String(),
      'updated_at': DateTime.now().toIso8601String(),
    };

    await _dbService.insert(table: 'tables', data: tableData);
    return tableId;
  }

  /// Update table information
  Future<bool> updateTable({
    required String tableId,
    String? tableNumber,
    int? capacity,
    String? status,
    String? location,
    String? notes,
    String? qrCodeUrl,
    String? activeOrderId,
    bool clearActiveOrderId = false,
    // A null field above means "leave it" (the floor grid sends `status`
    // alone). These write null, for the optional fields an owner emptied.
    bool clearCapacity = false,
    bool clearLocation = false,
    bool clearNotes = false,
    // Café pass 2B. Null = leave; `''` = clear. `zone` and
    // `outOfOrderReason` go to their columns, falling back to `metadata` on
    // an unmigrated database (see the note above this class);
    // `reservedNote` lives in `metadata.reserved_note` only.
    String? zone,
    String? outOfOrderReason,
    String? reservedNote,
    // Null = leave. Written into `metadata.qr.disabled` in THIS update, so
    // "out of order" and "code off" land together or not at all.
    bool? qrDisabled,
  }) async {
    if (_isBlank(tableId) || currentUserId == null) return false;

    try {
      // Fetch existing metadata to preserve other fields
      final existing = await _dbService.selectOne(table: 'tables', id: tableId);
      final metadata = Map<String, dynamic>.from(existing?['metadata'] as Map? ?? {});

      if (reservedNote != null) {
        final note = reservedNote.trim();
        if (note.isEmpty) {
          metadata.remove('reserved_note');
        } else {
          metadata['reserved_note'] = note;
        }
      }
      if (qrDisabled != null) {
        // Only an existing code block is flipped; the token, version and
        // printed link are kept, so switching back on revives the same code.
        final qrData = Map<String, dynamic>.from(metadata['qr'] as Map? ?? {});
        if (qrData.isNotEmpty) {
          qrData['disabled'] = qrDisabled;
          metadata['qr'] = qrData;
        }
      }

      if (clearLocation) {
        metadata['location'] = null;
      } else if (location != null) {
        metadata['location'] = location;
      }
      if (clearNotes) {
        metadata['notes'] = null;
      } else if (notes != null) {
        metadata['notes'] = notes;
      }

      final updates = <String, dynamic>{
        'updated_at': DateTime.now().toIso8601String(),
        'metadata': metadata,
      };

      if (tableNumber != null) updates['table_number'] = tableNumber;
      if (clearCapacity) {
        updates['capacity'] = null;
      } else if (capacity != null) {
        updates['capacity'] = capacity;
      }
      if (status != null) updates['status'] = status;
      if (qrCodeUrl != null) updates['qr_code'] = qrCodeUrl;
      
      // Note: active_order_id handling might need a separate table or column 
      // depending on how table_orders is implemented in Supabase.
      // For now, we use a metadata field or a dedicated column if available.
      if (clearActiveOrderId) {
        metadata['active_order_id'] = null;
      } else if (activeOrderId != null) {
        metadata['active_order_id'] = activeOrderId;
      }

      // The café columns, first as columns. A write that reaches them drops
      // the metadata copies they replace, so the two homes cannot disagree.
      final cafeColumns = <String, dynamic>{};
      final columnMetadata = Map<String, dynamic>.from(metadata);
      if (zone != null) {
        cafeColumns['zone'] = zone.trim();
        columnMetadata.remove('zone');
      }
      if (outOfOrderReason != null) {
        final reason = outOfOrderReason.trim();
        cafeColumns['out_of_order_reason'] = reason.isEmpty ? null : reason;
        columnMetadata.remove('out_of_order_reason');
      }

      if (cafeColumns.isEmpty) {
        await _dbService.update(
          table: 'tables',
          data: updates,
          filters: {'id': tableId},
          returnData: false,
        );
        return true;
      }

      if (!_cafeColumnsMissing) {
        try {
          await _dbService.update(
            table: 'tables',
            data: <String, dynamic>{
              ...updates,
              ...cafeColumns,
              'metadata': columnMetadata,
            },
            filters: {'id': tableId},
            returnData: false,
          );
          return true;
        } catch (error) {
          if (!_isMissingColumn(error)) rethrow;
          _cafeColumnsMissing = true;
        }
      }

      // Unmigrated database: the same update without the columns, the values
      // kept in `metadata` (plain strings), where [tableFromOwnerRow] reads
      // them back and a pre-step copies them into the columns later.
      if (zone != null) {
        if (zone.trim().isEmpty) {
          metadata.remove('zone');
        } else {
          metadata['zone'] = zone.trim();
        }
      }
      if (outOfOrderReason != null) {
        if (outOfOrderReason.trim().isEmpty) {
          metadata.remove('out_of_order_reason');
        } else {
          metadata['out_of_order_reason'] = outOfOrderReason.trim();
        }
      }
      try {
        await _dbService.update(
          table: 'tables',
          data: <String, dynamic>{...updates, 'metadata': metadata},
          filters: {'id': tableId},
          returnData: false,
        );
      } catch (_) {
        // If the migration landed mid-session, its CHECK refuses an
        // out-of-order row whose reason is only in metadata. Forget the
        // remembered answer so the next save tries the columns again.
        _cafeColumnsMissing = false;
        rethrow;
      }
      return true;
    } catch (e) {
      return false;
    }
  }

  /// Delete a table
  Future<bool> deleteTable(String tableId) async {
    if (_isBlank(tableId)) return false;
    try {
      await _dbService.delete(table: 'tables', filters: {'id': tableId});
      return true;
    } catch (e) {
      return false;
    }
  }

  /// Generate deep link for table with QR token validation
  Future<String> generateTableLink({required String tableId}) async {
    final uid = currentUserId;
    if (_isBlank(tableId) || uid == null) {
      throw ArgumentError('tableId and userId must not be empty');
    }

    final table = await _dbService.selectOne(table: 'tables', id: tableId);
    if (table == null) {
      throw ArgumentError('Table with ID $tableId does not exist');
    }

    final metadata = table['metadata'] as Map<String, dynamic>?;
    final qrData = metadata?['qr'] as Map<String, dynamic>?;
    final qrToken = qrData?['token'] as String?;

    if (qrToken == null || _isBlank(qrToken)) {
      throw StateError('QR token not initialized for table $tableId.');
    }

    final storeId = table['store_id']?.toString() ?? '';
    return _tableLink(storeId, tableId, qrToken);
  }

  /// The owner's table code, made if the row has none, with `qr_code` kept
  /// equal to it.
  ///
  /// `pos_submit_order` refuses every guest order at a table whose
  /// `metadata.qr.token` is missing or disabled, so the table editor calls
  /// this when it opens a table. A missing token is minted (enabled unless the
  /// row already says disabled). A `qr_code` that is blank, or whose `qr=` is
  /// not the current token (a code regenerated before `regenerateTableQr`
  /// rewrote the link), is rewritten, in the same update. Owner only: it reads
  /// `tables`. The token is never logged.
  Future<TableQrState> ensureTableQr(String tableId) async {
    if (_isBlank(tableId)) throw ArgumentError('tableId must not be empty');

    final table = await _dbService.selectOne(table: 'tables', id: tableId);
    if (table == null) throw ArgumentError('Table not found');

    final metadata = Map<String, dynamic>.from(table['metadata'] as Map? ?? {});
    final qrData = Map<String, dynamic>.from(metadata['qr'] as Map? ?? {});
    final storeId = table['store_id']?.toString() ?? '';
    final disabled = qrData['disabled'] == true;

    final updates = <String, dynamic>{};
    var token = qrData['token']?.toString().trim() ?? '';
    if (token.isEmpty) {
      token = _uuid.v4();
      qrData['token'] = token;
      qrData['version'] = qrData['version'] is num
          ? (qrData['version'] as num).toInt() + 1
          : 0;
      qrData['regenerated_at'] = DateTime.now().toIso8601String();
      qrData['disabled'] = disabled;
      metadata['qr'] = qrData;
      updates['metadata'] = metadata;
    }

    final link = _tableLink(storeId, tableId, token);
    final stored = table['qr_code']?.toString().trim() ?? '';
    final storedToken = stored.isEmpty
        ? ''
        : (Uri.tryParse(stored)?.queryParameters['qr'] ?? '');
    if (storedToken != token) updates['qr_code'] = link;

    if (updates.isNotEmpty) {
      updates['updated_at'] = DateTime.now().toIso8601String();
      await _dbService.update(
        table: 'tables',
        data: updates,
        filters: {'id': tableId},
        returnData: false,
      );
    }

    return TableQrState(
      link: updates.containsKey('qr_code') ? link : stored,
      disabled: disabled,
    );
  }

  /// Get table status statistics
  Future<Map<String, int>> getTableStats() async {
    final uid = currentUserId;
    if (uid == null) {
      return {'available': 0, 'occupied': 0, 'reserved': 0, 'out_of_order': 0};
    }

    try {
      final storeIds = await _ownedStoreIds();
      if (storeIds.isEmpty) {
        return {'available': 0, 'occupied': 0, 'reserved': 0, 'out_of_order': 0};
      }

      final results = await _client
          .from('tables')
          .select('status, store_id');

      final stats = {'available': 0, 'occupied': 0, 'reserved': 0, 'out_of_order': 0};
      for (final row in List<Map<String, dynamic>>.from(results)) {
        final storeId = row['store_id']?.toString() ?? '';
        if (!storeIds.contains(storeId)) {
          continue;
        }
        final status = row['status'] as String? ?? 'available';
        if (stats.containsKey(status)) {
          stats[status] = stats[status]! + 1;
        }
      }
      return stats;
    } catch (e) {
      return {'available': 0, 'occupied': 0, 'reserved': 0, 'out_of_order': 0};
    }
  }

  /// Regenerate QR code for a table: a new token, switched on, and the saved
  /// link (`qr_code`) rewritten to carry it, in ONE update, so the row's token
  /// and the link the owner prints never disagree. Every code printed before
  /// this stops working (the server compares against the new token).
  Future<String> regenerateTableQr(String tableId) async {
    if (_isBlank(tableId)) throw ArgumentError('tableId must not be empty');

    final newToken = _uuid.v4();
    final table = await _dbService.selectOne(table: 'tables', id: tableId);
    if (table == null) throw ArgumentError('Table not found');

    final metadata = Map<String, dynamic>.from(table['metadata'] as Map? ?? {});
    final qrData = Map<String, dynamic>.from(metadata['qr'] as Map? ?? {});

    qrData['token'] = newToken;
    qrData['version'] = (qrData['version'] as num? ?? 0).toInt() + 1;
    qrData['regenerated_at'] = DateTime.now().toIso8601String();
    qrData['disabled'] = false;

    metadata['qr'] = qrData;

    await _dbService.update(
      table: 'tables',
      data: {
        'metadata': metadata,
        'qr_code': _tableLink(
          table['store_id']?.toString() ?? '',
          tableId,
          newToken,
        ),
        'updated_at': DateTime.now().toIso8601String(),
      },
      filters: {'id': tableId},
    );

    return newToken;
  }

  /// Validate QR token for a table
  Future<bool> validateQr(String tableId, String qrToken) async {
    if (_isBlank(tableId) || _isBlank(qrToken)) return false;

    try {
      final table = await _dbService.selectOne(table: 'tables', id: tableId);
      if (table == null) return false;

      final metadata = table['metadata'] as Map<String, dynamic>?;
      final qrData = metadata?['qr'] as Map<String, dynamic>?;

      if (qrData == null) return false;

      final storedToken = qrData['token'] as String?;
      final isDisabled = qrData['disabled'] as bool? ?? false;

      return !isDisabled && storedToken == qrToken;
    } catch (e) {
      return false;
    }
  }

  /// Disable QR code for a table. The token and the printed link are kept, so
  /// [enableTableQr] brings the same printed code back.
  Future<bool> disableTableQr(String tableId) =>
      _setTableQrDisabled(tableId, true);

  /// Switch a disabled code back on WITHOUT a new token (unlike
  /// [regenerateTableQr], which would kill every printed code). Writes a
  /// literal `false`, matching `createTable`.
  Future<bool> enableTableQr(String tableId) =>
      _setTableQrDisabled(tableId, false);

  Future<bool> _setTableQrDisabled(String tableId, bool disabled) async {
    if (_isBlank(tableId)) return false;

    try {
      final table = await _dbService.selectOne(table: 'tables', id: tableId);
      if (table == null) return false;

      final metadata = Map<String, dynamic>.from(table['metadata'] as Map? ?? {});
      final qrData = Map<String, dynamic>.from(metadata['qr'] as Map? ?? {});

      qrData['disabled'] = disabled;
      metadata['qr'] = qrData;

      await _dbService.update(
        table: 'tables',
        data: {
          'metadata': metadata,
          'updated_at': DateTime.now().toIso8601String(),
        },
        filters: {'id': tableId},
      );
      return true;
    } catch (e) {
      return false;
    }
  }
}
