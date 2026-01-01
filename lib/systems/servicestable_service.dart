import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:uuid/uuid.dart';

import 'firestore_structure_v2.dart';
import 'table_models.dart';

class TableService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final _uuid = const Uuid();

  bool _isBlank(String value) => value.trim().isEmpty;

  String? get currentUserId => _auth.currentUser?.uid;

  /// Get all tables for the current user
  Stream<List<CoffeeShopTable>> getTablesStream() {
    if (currentUserId == null || _isBlank(currentUserId!))
      return const Stream.empty();
    return CoffeeShopFirestore.tablesCollection()
        .orderBy('tableNumber')
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) {
              final data = doc.data() as Map<String, dynamic>? ?? {};
              return CoffeeShopTable.fromMap({
                'id': doc.id,
                ...data,
              });
            }).toList());
  }

  /// Get a specific table by ID
  Stream<CoffeeShopTable?> getTableStream(String tableId) {
    if (_isBlank(tableId)) return const Stream.empty();
    return CoffeeShopFirestore.tableDoc(tableId).snapshots().map((snapshot) {
      if (!snapshot.exists) return null;
      final data = snapshot.data() as Map<String, dynamic>? ?? {};
      return CoffeeShopTable.fromMap({
        'id': snapshot.id,
        ...data,
      });
    });
  }

  /// Create a new table
  Future<String> createTable({
    required String tableNumber,
    int? capacity,
    String? location,
    String? notes,
    String? qrCodeUrl,
  }) async {
    if (currentUserId == null ||
        _isBlank(currentUserId!) ||
        _isBlank(tableNumber)) {
      throw ArgumentError(
          'User must be logged in and tableNumber must not be empty');
    }

    // Create a new document to get a Firestore-generated ID and use that
    final docRef = CoffeeShopFirestore.tablesCollection().doc();
    final tableId = docRef.id;
    final newQrToken = _uuid.v4();

    // Store both `id` and `tableId` to maintain backwards compatibility
    // while ensuring the single source of truth is the Firestore doc ID.
    // Initialize QR code immediately to avoid "table does not exist" errors
    final tableData = {
      'id': tableId,
      'tableId': tableId,
      'storeId': currentUserId!,
      'tableNumber': tableNumber,
      'capacity': capacity,
      'status': 'available',
      'location': location,
      'notes': notes,
      'qrCodeUrl': qrCodeUrl,
      'qr': {
        'token': newQrToken,
        'version': 0,
        'regeneratedAt': FieldValue.serverTimestamp(),
        'disabled': false,
      },
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };

    await docRef.set(tableData);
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
  }) async {
    if (_isBlank(tableId) ||
        currentUserId == null ||
        _isBlank(currentUserId!)) {
      return false;
    }
    try {
      final updateData = <String, dynamic>{
        'updatedAt': FieldValue.serverTimestamp(),
      };

      if (tableNumber != null) updateData['tableNumber'] = tableNumber;
      if (capacity != null) updateData['capacity'] = capacity;
      if (status != null) updateData['status'] = status;
      if (location != null) updateData['location'] = location;
      if (notes != null) updateData['notes'] = notes;
      if (qrCodeUrl != null) updateData['qrCodeUrl'] = qrCodeUrl;
      // Handle activeOrderId updates / clearing
      if (clearActiveOrderId) {
        updateData['activeOrderId'] = FieldValue.delete();
      } else if (activeOrderId != null) {
        updateData['activeOrderId'] = activeOrderId;
      }

      await CoffeeShopFirestore.tableDoc(tableId).update(updateData);
      return true;
    } catch (e) {
      return false;
    }
  }

  /// Delete a table
  Future<bool> deleteTable(String tableId) async {
    if (_isBlank(tableId)) return false;
    try {
      await CoffeeShopFirestore.tableDoc(tableId).delete();
      return true;
    } catch (e) {
      return false;
    }
  }

  /// Generate deep link for table with QR token validation
  /// Returns a link in format: https://cloudestores.com/cloudehub/menu?storeId={storeId}&tableId={tableId}&qr={token}
  Future<String> generateTableLink({
    required String tableId,
  }) async {
    // Validate inputs
    if (_isBlank(tableId) ||
        currentUserId == null ||
        _isBlank(currentUserId!)) {
      throw ArgumentError('tableId and userId must not be empty');
    }

    // Fetch the table to get the current QR token
    final tableDoc = await CoffeeShopFirestore.tableDoc(tableId).get();
    if (!tableDoc.exists) {
      throw ArgumentError('Table with ID $tableId does not exist');
    }

    final data = tableDoc.data() as Map<String, dynamic>? ?? {};
    final qrData = data['qr'] as Map<String, dynamic>?;
    final qrToken = qrData?['token'] as String?;

    if (qrToken == null || _isBlank(qrToken)) {
      throw StateError(
          'QR token not initialized for table $tableId. Call regenerateTableQr first.');
    }

    // Format: https://cloudestores.com/cloudehub/menu?storeId={storeId}&tableId={tableId}&qr={token}
    return 'https://cloudestores.com/cloudehub/menu?storeId=${currentUserId!}&tableId=$tableId&qr=$qrToken';
  }

  /// Get table status statistics
  Future<Map<String, int>> getTableStats() async {
    if (currentUserId == null || _isBlank(currentUserId!)) {
      return {'available': 0, 'occupied': 0, 'reserved': 0, 'out_of_order': 0};
    }
    final tables = await CoffeeShopFirestore.tablesCollection().get();
    final stats = {
      'available': 0,
      'occupied': 0,
      'reserved': 0,
      'out_of_order': 0
    };

    for (final doc in tables.docs) {
      final data = doc.data() as Map<String, dynamic>? ?? {};
      final status = data['status'] as String? ?? 'available';
      if (stats.containsKey(status)) {
        stats[status] = stats[status]! + 1;
      }
    }

    return stats;
  }

  /// Regenerate QR code for a table using Firestore transaction
  /// Generates a new UUID token and atomically increments version
  /// Old QR codes become invalid immediately after regeneration
  ///
  /// Returns: new QR token on success
  /// Throws: ArgumentError if tableId is invalid
  /// Throws: Exception on Firestore transaction failure
  Future<String> regenerateTableQr(String tableId) async {
    if (_isBlank(tableId)) {
      throw ArgumentError('tableId must not be empty');
    }

    final newToken = _uuid.v4();
    final now = DateTime.now();

    try {
      final result = await _db.runTransaction<String>((transaction) async {
        final docRef = CoffeeShopFirestore.tableDoc(tableId);
        final snapshot = await transaction.get(docRef);

        if (!snapshot.exists) {
          throw ArgumentError('Table with ID $tableId does not exist');
        }

        final data = snapshot.data() as Map<String, dynamic>? ?? {};
        final qrData = data['qr'] as Map<String, dynamic>? ?? {};
        final currentVersion = (qrData['version'] as num?)?.toInt() ?? 0;

        // Atomically update QR data
        final updateData = {
          'qr': {
            'token': newToken,
            'version': currentVersion + 1,
            'regeneratedAt': Timestamp.fromDate(now),
            'disabled': false,
          },
          'updatedAt': FieldValue.serverTimestamp(),
        };

        transaction.update(docRef, updateData);
        return newToken;
      });

      return result;
    } catch (e) {
      rethrow;
    }
  }

  /// Validate QR token for a table
  /// Performs strict validation:
  /// - Table must exist (identified by Firestore doc ID)
  /// - QR token must match exactly
  /// - QR must not be disabled
  ///
  /// Returns: true if QR is valid
  /// Returns: false if any validation fails
  Future<bool> validateQr(String tableId, String qrToken) async {
    if (_isBlank(tableId) || _isBlank(qrToken)) {
      return false;
    }

    try {
      final snapshot = await CoffeeShopFirestore.tableDoc(tableId).get();

      // Reject if table does not exist
      if (!snapshot.exists) {
        return false;
      }

      final data = snapshot.data() as Map<String, dynamic>? ?? {};
      final qrData = data['qr'] as Map<String, dynamic>?;

      // Reject if QR data is missing
      if (qrData == null) {
        return false;
      }

      final storedToken = qrData['token'] as String?;
      final isDisabled = qrData['disabled'] as bool? ?? false;

      // Reject if disabled
      if (isDisabled) {
        return false;
      }

      // Reject if token doesn't match
      if (storedToken != qrToken) {
        return false;
      }

      // All checks passed
      return true;
    } catch (e) {
      return false;
    }
  }

  /// Disable QR code for a table immediately
  /// Sets qr.disabled = true, making all existing QR links invalid
  /// Does not regenerate; used when revoking access to a table
  ///
  /// Returns: true on success
  /// Returns: false on failure
  Future<bool> disableTableQr(String tableId) async {
    if (_isBlank(tableId)) {
      return false;
    }

    try {
      final updateData = {
        'qr': {
          'disabled': true,
        },
        'updatedAt': FieldValue.serverTimestamp(),
      };

      await CoffeeShopFirestore.tableDoc(tableId).update(updateData);
      return true;
    } catch (e) {
      return false;
    }
  }
}
