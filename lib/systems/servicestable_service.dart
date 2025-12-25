import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:uuid/uuid.dart';

import '../Data/fire_store_streams.dart';
import 'table_models.dart';
import 'firestore_structure_v2.dart';

class TableService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final _uuid = const Uuid();

  bool _isBlank(String value) => value.trim().isEmpty;

  String? get currentUserId => _auth.currentUser?.uid;

  /// Get all tables for the current user
  Stream<List<CoffeeShopTable>> getTablesStream() {
    if (uid == null || _isBlank(uid!)) return const Stream.empty();
    return CoffeeShopFirestore.tablesCollection()
        .orderBy('tableNumber')
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) {
              final data = doc.data() as Map<String, dynamic>? ?? {};
              return CoffeeShopTable.fromMap({
                'id': doc.id,
                ...data,
              });
            })
            .toList());
  }

  /// Get a specific table by ID
  Stream<CoffeeShopTable?> getTableStream( String tableId) {
    if ( _isBlank(tableId)) return const Stream.empty();
    return CoffeeShopFirestore.tableDoc( tableId)
        .snapshots()
        .map((snapshot) {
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
    if (uid == null || _isBlank(uid!) || _isBlank(tableNumber)) {
      throw ArgumentError('User must be logged in and tableNumber must not be empty');
    }
    
    final tableId = _uuid.v4();
    
    final tableData = {
      'id': tableId,
      'storeId': uid!,
      'tableNumber': tableNumber,
      'capacity': capacity,
      'status': 'available',
      'location': location,
      'notes': notes,
      'qrCodeUrl': qrCodeUrl,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };

    await CoffeeShopFirestore.tableDoc(tableId).set(tableData);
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
  }) async {
    if (_isBlank(tableId) || uid == null || _isBlank(uid!)) {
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

      await CoffeeShopFirestore.tableDoc(tableId).update(updateData);
      return true;
    } catch (e) {
      return false;
    }
  }

  /// Delete a table
  Future<bool> deleteTable( String tableId) async {
    if ( _isBlank(tableId)) return false;
    try {
      await CoffeeShopFirestore.tableDoc( tableId).delete();
      return true;
    } catch (e) {
      return false;
    }
  }

  /// Generate deep link for table
  Future<String> generateTableLink({
    required String tableId,
  }) async {
    if (_isBlank(tableId) || uid == null || _isBlank(uid!)) {
      throw ArgumentError('tableId and userId must not be empty');
    }
    // Format: https://yourdomain.com/cloudehub/menu?tableId={tableId}&storeId={storeId}
    // This keeps the URL consistent when navigating to the menu
    return 'https://cloudestores.com/cloudehub/menu?tableId=$tableId&storeId=$uid';
  }

  /// Get table status statistics
  Future<Map<String, int>> getTableStats() async {
    if (uid == null || _isBlank(uid!)) {
      return {'available': 0, 'occupied': 0, 'reserved': 0, 'out_of_order': 0};
    }
    final tables = await CoffeeShopFirestore.tablesCollection().get();
    final stats = {'available': 0, 'occupied': 0, 'reserved': 0, 'out_of_order': 0};

    for (final doc in tables.docs) {
      final data = doc.data() as Map<String, dynamic>? ?? {};
      final status = data['status'] as String? ?? 'available';
      if (stats.containsKey(status)) {
        stats[status] = stats[status]! + 1;
      }
    }

    return stats;
  }
}