import 'package:cloud_firestore/cloud_firestore.dart';

import 'cart_item_model.dart';

class TableOrderModel {
  final String orderId;
  final String tableId;
  final String storeId;
  final List<OrderItem> items;
  final double totalAmount;
  final OrderStatus status;
  final String? notes;
  final Timestamp createdAt;
  final Timestamp? updatedAt;
  final String? cashierId;
  final String? paymentMethod;
  final bool isPaid;

  TableOrderModel({
    required this.orderId,
    required this.tableId,
    required this.storeId,
    required this.items,
    required this.totalAmount,
    this.status = OrderStatus.pending,
    this.notes,
    required this.createdAt,
    this.updatedAt,
    this.cashierId,
    this.paymentMethod,
    this.isPaid = false,
  });

  Map<String, dynamic> toMap() {
    return {
      'orderId': orderId,
      'tableId': tableId,
      'storeId': storeId,
      'items': items.map((e) => e.toMap()).toList(),
      'totalAmount': totalAmount,
      'status': status.toString().split('.').last,
      'notes': notes,
      'createdAt': createdAt,
      'updatedAt': updatedAt ?? FieldValue.serverTimestamp(),
      'cashierId': cashierId,
      'paymentMethod': paymentMethod,
      'isPaid': isPaid,
    };
  }

  factory TableOrderModel.fromMap(Map<String, dynamic> map) {
    return TableOrderModel(
      orderId: map['orderId'] ?? '',
      tableId: map['tableId'] ?? '',
      storeId: map['storeId'] ?? '',
      items: (map['items'] as List<dynamic>?)
              ?.map((e) => OrderItem.fromMap(e))
              .toList() ??
          [],
      totalAmount: (map['totalAmount'] as num?)?.toDouble() ?? 0.0,
      status: OrderStatus.fromString(map['status'] ?? 'pending'),
      notes: map['notes'],
      createdAt: map['createdAt'] as Timestamp? ?? Timestamp.now(),
      updatedAt: map['updatedAt'] as Timestamp?,
      cashierId: map['cashierId'],
      paymentMethod: map['paymentMethod'],
      isPaid: map['isPaid'] ?? false,
    );
  }

  TableOrderModel copyWith({
    String? orderId,
    String? tableId,
    String? storeId,
    List<OrderItem>? items,
    double? totalAmount,
    OrderStatus? status,
    String? notes,
    Timestamp? createdAt,
    Timestamp? updatedAt,
    String? cashierId,
    String? paymentMethod,
    bool? isPaid,
  }) {
    return TableOrderModel(
      orderId: orderId ?? this.orderId,
      tableId: tableId ?? this.tableId,
      storeId: storeId ?? this.storeId,
      items: items ?? this.items,
      totalAmount: totalAmount ?? this.totalAmount,
      status: status ?? this.status,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      cashierId: cashierId ?? this.cashierId,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      isPaid: isPaid ?? this.isPaid,
    );
  }
}

class OrderItem {
  final String menuItemId;
  final String name;
  final double basePrice;
  final int quantity;
  final ItemCustomization? customization;
  final double itemTotal;

  OrderItem({
    required this.menuItemId,
    required this.name,
    required this.basePrice,
    this.quantity = 1,
    this.customization,
    required this.itemTotal,
  });

  Map<String, dynamic> toMap() {
    return {
      'menuItemId': menuItemId,
      'name': name,
      'basePrice': basePrice,
      'quantity': quantity,
      'customization': customization?.toMap(),
      'itemTotal': itemTotal,
    };
  }

  factory OrderItem.fromMap(Map<String, dynamic> map) {
    return OrderItem(
      menuItemId: map['menuItemId'] ?? '',
      name: map['name'] ?? '',
      basePrice: (map['basePrice'] as num?)?.toDouble() ?? 0.0,
      quantity: map['quantity'] ?? 1,
      customization: map['customization'] != null
          ? ItemCustomization.fromMap(map['customization'])
          : null,
      itemTotal: (map['itemTotal'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

enum OrderStatus {
  pending,
  preparing,
  ready,
  paid,
  cancelled;

  static OrderStatus fromString(String value) {
    return OrderStatus.values.firstWhere(
      (e) => e.toString().split('.').last == value,
      orElse: () => OrderStatus.pending,
    );
  }

  String get displayName {
    switch (this) {
      case OrderStatus.pending:
        return 'Pending';
      case OrderStatus.preparing:
        return 'Preparing';
      case OrderStatus.ready:
        return 'Ready';
      case OrderStatus.paid:
        return 'Paid';
      case OrderStatus.cancelled:
        return 'Cancelled';
    }
  }
}

