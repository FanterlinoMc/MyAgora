import 'package:cloud_firestore/cloud_firestore.dart';

class TableModel {
  final String tableId;
  final String tableNumber;
  final String storeId;
  final String? qrCodeUrl;
  final int? capacity;
  final String? status; // e.g., 'available', 'occupied', 'reserved'
  final String? location; // e.g., 'indoor', 'outdoor', 'window'
  final String? notes;
  final Timestamp createdAt;
  final Timestamp? updatedAt;

  TableModel({
    required this.tableId,
    required this.tableNumber,
    required this.storeId,
    this.qrCodeUrl,
    this.capacity,
    this.status,
    this.location,
    this.notes,
    required this.createdAt,
    this.updatedAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'tableId': tableId,
      'tableNumber': tableNumber,
      'storeId': storeId,
      'qrCodeUrl': qrCodeUrl,
      'capacity': capacity,
      'status': status ?? 'available',
      'location': location,
      'notes': notes,
      'createdAt': createdAt,
      'updatedAt': updatedAt ?? FieldValue.serverTimestamp(),
    };
  }

  factory TableModel.fromMap(Map<String, dynamic> map) {
    return TableModel(
      tableId: map['tableId'] ?? '',
      tableNumber: map['tableNumber'] ?? '',
      storeId: map['storeId'] ?? '',
      qrCodeUrl: map['qrCodeUrl'],
      capacity: map['capacity'],
      status: map['status'] ?? 'available',
      location: map['location'],
      notes: map['notes'],
      createdAt: map['createdAt'] as Timestamp? ?? Timestamp.now(),
      updatedAt: map['updatedAt'] as Timestamp?,
    );
  }

  TableModel copyWith({
    String? tableId,
    String? tableNumber,
    String? storeId,
    String? qrCodeUrl,
    int? capacity,
    String? status,
    String? location,
    String? notes,
    Timestamp? createdAt,
    Timestamp? updatedAt,
  }) {
    return TableModel(
      tableId: tableId ?? this.tableId,
      tableNumber: tableNumber ?? this.tableNumber,
      storeId: storeId ?? this.storeId,
      qrCodeUrl: qrCodeUrl ?? this.qrCodeUrl,
      capacity: capacity ?? this.capacity,
      status: status ?? this.status,
      location: location ?? this.location,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

