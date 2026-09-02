import 'package:flutter/material.dart';

@immutable
class CoffeeShopTable {
  final String id;
  final String storeId;
  final String tableNumber;
  final int? capacity;
  final String status; // available, occupied, reserved, out_of_order
  final String? location;
  final String? notes;
  final String? qrCodeUrl;
  final String? activeOrderId;
  final DateTime createdAt;
  final DateTime? updatedAt;

  const CoffeeShopTable({
    required this.id,
    required this.storeId,
    required this.tableNumber,
    this.capacity,
    this.status = 'available',
    this.location,
    this.notes,
    this.qrCodeUrl,
    this.activeOrderId,
    required this.createdAt,
    this.updatedAt,
  });

  factory CoffeeShopTable.fromMap(Map<String, dynamic> map) {
    DateTime parseDate(dynamic value) {
      if (value == null) return DateTime.now();
      if (value is DateTime) return value;
      if (value is String) return DateTime.tryParse(value) ?? DateTime.now();
      return DateTime.now();
    }

    return CoffeeShopTable(
      id: map['id']?.toString() ?? '',
      storeId: (map['store_id'] ?? map['storeId'])?.toString() ?? '',
      tableNumber: (map['table_number'] ?? map['tableNumber'])?.toString() ?? '1',
      capacity: map['capacity'] is num ? (map['capacity'] as num).toInt() : null,
      status: map['status']?.toString() ?? 'available',
      location: map['location']?.toString() ?? (map['metadata'] as Map?)?['location']?.toString(),
      notes: map['notes']?.toString() ?? (map['metadata'] as Map?)?['notes']?.toString(),
      qrCodeUrl: (map['qr_code'] ?? map['qrCodeUrl'])?.toString(),
      activeOrderId: (map['active_order_id'] ??
              map['activeOrderId'] ??
              (map['metadata'] as Map?)?['active_order_id'])?.toString(),
      createdAt: parseDate(map['created_at'] ?? map['createdAt']),
      updatedAt: map['updated_at'] != null || map['updatedAt'] != null 
          ? parseDate(map['updated_at'] ?? map['updatedAt'])
          : null,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'store_id': storeId,
        'table_number': tableNumber,
        'capacity': capacity,
        'status': status,
        'qr_code': qrCodeUrl,
        if (activeOrderId != null) 'active_order_id': activeOrderId,
        'metadata': {
          if (location != null) 'location': location,
          if (notes != null) 'notes': notes,
          if (activeOrderId != null) 'active_order_id': activeOrderId,
        },
        'created_at': createdAt.toIso8601String(),
        'updated_at': updatedAt?.toIso8601String(),
      };

  CoffeeShopTable copyWith({
    String? id,
    String? storeId,
    String? tableNumber,
    int? capacity,
    String? status,
    String? location,
    String? notes,
    String? qrCodeUrl,
    String? activeOrderId,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return CoffeeShopTable(
      id: id ?? this.id,
      storeId: storeId ?? this.storeId,
      tableNumber: tableNumber ?? this.tableNumber,
      capacity: capacity ?? this.capacity,
      status: status ?? this.status,
      location: location ?? this.location,
      notes: notes ?? this.notes,
      qrCodeUrl: qrCodeUrl ?? this.qrCodeUrl,
      activeOrderId: activeOrderId ?? this.activeOrderId,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
