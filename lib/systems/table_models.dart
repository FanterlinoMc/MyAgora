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

  /// `tables.zone` — the café's own room name, free text (café spec §5A).
  ///
  /// Empty whenever `20260920_cafe_shop_and_table_settings.sql` is not applied
  /// (the column simply is not in the row) or the table has not been placed in
  /// a zone. An empty zone bands under "Unzoned"; it is never guessed from
  /// `location`, which is a different, older free-text field.
  final String zone;

  /// `tables.out_of_order_reason` — printed on an out-of-order tile ("Wobbly
  /// leg — Hany fixes it Thursday"). Null until that migration is applied.
  final String? outOfOrderReason;

  /// `metadata.qr.disabled` — the table's code is switched off, so a guest
  /// cannot order with it. Read-only here; it is written by
  /// `TableService.disableTableQr` / `enableTableQr`. False when the row
  /// carries no `qr` block at all, which is what an untouched table looks
  /// like.
  final bool qrDisabled;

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
    this.zone = '',
    this.outOfOrderReason,
    this.qrDisabled = false,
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
      // Absent on every row until the café settings migration is applied, and
      // absent from `public_tables` either way, so `''` is the normal answer.
      zone: (map['zone'] ?? map['tableZone'])?.toString().trim() ?? '',
      outOfOrderReason:
          (map['out_of_order_reason'] ?? map['outOfOrderReason'])?.toString(),
      qrDisabled:
          ((map['metadata'] as Map?)?['qr'] as Map?)?['disabled'] == true,
      createdAt: parseDate(map['created_at'] ?? map['createdAt']),
      updatedAt: map['updated_at'] != null || map['updatedAt'] != null 
          ? parseDate(map['updated_at'] ?? map['updatedAt'])
          : null,
    );
  }

  /// Deliberately WITHOUT `zone` and `out_of_order_reason`: this map is a
  /// write payload, and both columns exist only once
  /// `20260920_cafe_shop_and_table_settings.sql` is applied. Sending either
  /// one to an unmigrated database is PGRST204 on every table write.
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
    String? zone,
    String? outOfOrderReason,
    bool? qrDisabled,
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
      zone: zone ?? this.zone,
      outOfOrderReason: outOfOrderReason ?? this.outOfOrderReason,
      qrDisabled: qrDisabled ?? this.qrDisabled,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
