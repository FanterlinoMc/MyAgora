import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../helpers/app_logger.dart';
import '../db_service.dart';

/// Repository for table management (in-store dining experiences)
class TableRepository {
  final SupabaseDBService _dbService = SupabaseDBService();

  static const String _tablesTable = 'tables';
  static const String _tableOrdersTable = 'table_orders';
  static const String _tableReservationsTable = 'table_reservations';

  /// Get all tables for a store
  Future<List<Map<String, dynamic>>> getStoreTables(String storeId) async {
    try {
      AppLogger.debug('Fetching all tables for store: $storeId');

      final results = await _dbService.select(
        table: _tablesTable,
        filters: {'store_id': storeId},
      );

      return results;
    } catch (e) {
      AppLogger.error('Failed to fetch store tables: $e');
      rethrow;
    }
  }

  /// Get table by ID
  Future<Map<String, dynamic>?> getTableById(String tableId) async {
    try {
      AppLogger.debug('Fetching table: $tableId');

      final result = await _dbService.selectOne(
        table: _tablesTable,
        id: tableId,
      );

      return result;
    } catch (e) {
      AppLogger.error('Failed to fetch table: $e');
      rethrow;
    }
  }

  /// Update table details
  Future<void> updateTable({
    required String tableId,
    int? capacity,
    bool? isAvailable,
  }) async {
    try {
      AppLogger.info('Updating table: $tableId');

      final updates = <String, dynamic>{
        if (capacity != null) 'capacity': capacity,
        if (isAvailable != null) 'is_available': isAvailable,
      };

      if (updates.isEmpty) return;

      await _dbService.update(
        table: _tablesTable,
        data: updates,
        filters: {'id': tableId},
        returnData: false,
      );

      AppLogger.info('Table updated');
    } catch (e) {
      AppLogger.error('Failed to update table: $e');
      rethrow;
    }
  }

  /// Delete table
  Future<void> deleteTable(String tableId) async {
    try {
      AppLogger.info('Deleting table: $tableId');

      await _dbService.delete(
        table: _tablesTable,
        filters: {'id': tableId},
      );

      AppLogger.info('Table deleted');
    } catch (e) {
      AppLogger.error('Failed to delete table: $e');
      rethrow;
    }
  }

  /// Get table occupancy rate for a store
  Future<double> getTableOccupancyRate(String storeId) async {
    try {
      AppLogger.debug('Computing occupancy rate for store: $storeId');

      final allTables = await _dbService.select(
        table: _tablesTable,
        filters: {'store_id': storeId},
      );

      if (allTables.isEmpty) return 0.0;

      final occupiedCount =
          allTables.where((t) => !(t['is_available'] as bool)).length;
      return occupiedCount / allTables.length;
    } catch (e) {
      AppLogger.error('Failed to compute occupancy rate: $e');
      rethrow;
    }
  }

  /// Get current occupied tables
  Future<List<Map<String, dynamic>>> getOccupiedTables(String storeId) async {
    try {
      AppLogger.debug('Fetching occupied tables for store: $storeId');

      final results = await _dbService.select(
        table: _tablesTable,
        filters: {'store_id': storeId, 'is_available': false},
      );

      return results;
    } catch (e) {
      AppLogger.error('Failed to fetch occupied tables: $e');
      rethrow;
    }
  }

  /// Create table reservation
  Future<Map<String, dynamic>> createReservation({
    required String reservationId,
    required String tableId,
    required String userId,
    required DateTime reservedAt,
    required DateTime estimatedEndTime,
  }) async {
    try {
      AppLogger.info('Creating reservation for table: $tableId');

      final data = {
        'id': reservationId,
        'table_id': tableId,
        'user_id': userId,
        'reserved_at': reservedAt.toIso8601String(),
        'estimated_end_time': estimatedEndTime.toIso8601String(),
        'status': 'confirmed',
        'created_at': DateTime.now().toIso8601String(),
      };

      final result = await _dbService.insert(
        table: _tableReservationsTable,
        data: data,
      );

      AppLogger.info('Reservation created');
      return result ?? data;
    } catch (e) {
      AppLogger.error('Failed to create reservation: $e');
      rethrow;
    }
  }

  /// Get user's reservations
  Future<List<Map<String, dynamic>>> getUserReservations(String userId) async {
    try {
      AppLogger.debug('Fetching reservations for user: $userId');

      final results = await _dbService.select(
        table: _tableReservationsTable,
        filters: {'user_id': userId, 'status': 'confirmed'},
      );

      return results;
    } catch (e) {
      AppLogger.error('Failed to fetch user reservations: $e');
      rethrow;
    }
  }

  /// Get reservations for a table
  Future<List<Map<String, dynamic>>> getTableReservations(
      String tableId) async {
    try {
      AppLogger.debug('Fetching reservations for table: $tableId');

      final results = await _dbService.select(
        table: _tableReservationsTable,
        filters: {'table_id': tableId, 'status': 'confirmed'},
      );

      return results;
    } catch (e) {
      AppLogger.error('Failed to fetch table reservations: $e');
      rethrow;
    }
  }

  /// Check if table is available for given time slot
  Future<bool> isTableAvailableForTimeSlot({
    required String tableId,
    required DateTime startTime,
    required DateTime endTime,
  }) async {
    try {
      AppLogger.debug('Checking availability for table: $tableId');

      final reservations = await getTableReservations(tableId);

      for (var reservation in reservations) {
        final reservedStart =
            DateTime.parse(reservation['reserved_at'] as String);
        final reservedEnd =
            DateTime.parse(reservation['estimated_end_time'] as String);

        // Check for overlap
        if (startTime.isBefore(reservedEnd) && endTime.isAfter(reservedStart)) {
          return false;
        }
      }

      return true;
    } catch (e) {
      AppLogger.error('Failed to check table availability: $e');
      rethrow;
    }
  }

  /// Cancel reservation
  Future<void> cancelReservation(String reservationId) async {
    try {
      AppLogger.info('Cancelling reservation: $reservationId');

      await _dbService.update(
        table: _tableReservationsTable,
        data: {'status': 'cancelled'},
        filters: {'id': reservationId},
        returnData: false,
      );

      AppLogger.info('Reservation cancelled');
    } catch (e) {
      AppLogger.error('Failed to cancel reservation: $e');
      rethrow;
    }
  }

  /// Get available time slots for a table on a specific day
  Future<List<Map<String, dynamic>>> getAvailableTimeSlots({
    required String tableId,
    required DateTime date,
    int slotDurationMinutes = 60,
  }) async {
    try {
      AppLogger.debug(
        'Getting available slots for table: $tableId on ${date.toIso8601String()}',
      );

      final dayStart = DateTime(date.year, date.month, date.day, 10, 0);
      final dayEnd = DateTime(date.year, date.month, date.day, 23, 0);

      final slots = <Map<String, dynamic>>[];
      var currentSlot = dayStart;

      while (currentSlot.isBefore(dayEnd)) {
        final slotEnd = currentSlot.add(Duration(minutes: slotDurationMinutes));
        final available = await isTableAvailableForTimeSlot(
          tableId: tableId,
          startTime: currentSlot,
          endTime: slotEnd,
        );

        if (available) {
          slots.add({
            'start': currentSlot.toIso8601String(),
            'end': slotEnd.toIso8601String(),
          });
        }

        currentSlot = slotEnd;
      }

      return slots;
    } catch (e) {
      AppLogger.error('Failed to get available slots: $e');
      rethrow;
    }
  }

  Stream<List<Map<String, dynamic>>> onTableOrdersChange(String tableId) {
    try {
      AppLogger.debug('Subscribing to table order changes: $tableId');

      return _dbService.client
          .from(_tableOrdersTable)
          .stream(primaryKey: const ['id']).map(
        (rows) => rows
            .where((row) => row['table_id']?.toString() == tableId)
            .map((row) => Map<String, dynamic>.from(row))
            .toList(),
      );
    } catch (e) {
      AppLogger.error('Failed to subscribe to table orders: $e');
      rethrow;
    }
  }

  /// Stream table availability changes
  Stream<List<Map<String, dynamic>>> onTableAvailabilityChange(String storeId) {
    try {
      AppLogger.debug('Subscribing to table availability changes: $storeId');

      return _dbService.client
          .from(_tablesTable)
          .stream(primaryKey: const ['id']).map(
        (rows) => rows
            .where((row) => row['store_id']?.toString() == storeId)
            .map((row) => Map<String, dynamic>.from(row))
            .toList(),
      );
    } catch (e) {
      AppLogger.error('Failed to subscribe to table availability: $e');
      rethrow;
    }
  }
}
