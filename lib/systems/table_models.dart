import 'package:cloud_firestore/cloud_firestore.dart';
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

  factory CoffeeShopTable.fromMap(Map<String, dynamic> map) => CoffeeShopTable(
        id: map['id'] as String,
        storeId: map['storeId'] as String,
        tableNumber: map['tableNumber'] as String,
        capacity: map['capacity'] as int?,
        status: map['status'] as String? ?? 'available',
        location: map['location'] as String?,
        notes: map['notes'] as String?,
        qrCodeUrl: map['qrCodeUrl'] as String?,
        activeOrderId: map['activeOrderId'] as String?,
        createdAt: (map['createdAt'] as Timestamp).toDate(),
        updatedAt: map['updatedAt'] != null
            ? (map['updatedAt'] as Timestamp).toDate()
            : null,
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'storeId': storeId,
        'tableNumber': tableNumber,
        'capacity': capacity,
        'status': status,
        'location': location,
        'notes': notes,
        'qrCodeUrl': qrCodeUrl,
        'activeOrderId': activeOrderId,
        'createdAt': Timestamp.fromDate(createdAt),
        'updatedAt': updatedAt != null ? Timestamp.fromDate(updatedAt!) : null,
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
