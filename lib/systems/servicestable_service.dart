import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import 'table_models.dart';
import '../services/supabase/database/db_service.dart';

class TableService {
  final SupabaseDBService _dbService = SupabaseDBService();
  final _client = Supabase.instance.client;
  final _uuid = const Uuid();

  bool _isBlank(String value) => value.trim().isEmpty;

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
            .map((row) => CoffeeShopTable.fromMap(row))
            .toList()
          ..sort((a, b) => a.tableNumber.compareTo(b.tableNumber));
        return tables;
      });
    });
  }

  /// Get a specific table by ID
  Stream<CoffeeShopTable?> getTableStream(String tableId) {
    if (_isBlank(tableId)) return const Stream.empty();
    return _client
        .from('tables')
        .stream(primaryKey: ['id'])
        .eq('id', tableId)
        .map((data) => data.isNotEmpty ? CoffeeShopTable.fromMap(data.first) : null);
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
  }) async {
    if (_isBlank(tableId) || currentUserId == null) return false;

    try {
      // Fetch existing metadata to preserve other fields
      final existing = await _dbService.selectOne(table: 'tables', id: tableId);
      final metadata = Map<String, dynamic>.from(existing?['metadata'] as Map? ?? {});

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

      await _dbService.update(
        table: 'tables',
        data: updates,
        filters: {'id': tableId},
        returnData: false,
      );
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

    final storeId = table['store_id'];
    return 'https://myagoraz.com/cloudehub/menu?storeId=$storeId&tableId=$tableId&qr=$qrToken';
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

  /// Regenerate QR code for a table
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

  /// Disable QR code for a table
  Future<bool> disableTableQr(String tableId) async {
    if (_isBlank(tableId)) return false;

    try {
      final table = await _dbService.selectOne(table: 'tables', id: tableId);
      if (table == null) return false;

      final metadata = Map<String, dynamic>.from(table['metadata'] as Map? ?? {});
      final qrData = Map<String, dynamic>.from(metadata['qr'] as Map? ?? {});
      
      qrData['disabled'] = true;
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
