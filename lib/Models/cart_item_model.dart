import 'package:cloud_firestore/cloud_firestore.dart';

class CartItemModel {
  final String cartItemId;
  final String menuItemId;
  final String name;
  final double basePrice;
  final int quantity;
  final ItemCustomization? customization;
  final double itemTotal;
  final String userId;
  final Timestamp addedAt;

  CartItemModel({
    required this.cartItemId,
    required this.menuItemId,
    required this.name,
    required this.basePrice,
    this.quantity = 1,
    this.customization,
    required this.itemTotal,
    required this.userId,
    required this.addedAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'cartItemId': cartItemId,
      'menuItemId': menuItemId,
      'name': name,
      'basePrice': basePrice,
      'quantity': quantity,
      'customization': customization?.toMap(),
      'itemTotal': itemTotal,
      'userId': userId,
      'addedAt': addedAt,
    };
  }

  factory CartItemModel.fromMap(Map<String, dynamic> map) {
    return CartItemModel(
      cartItemId: map['cartItemId'] ?? '',
      menuItemId: map['menuItemId'] ?? '',
      name: map['name'] ?? '',
      basePrice: (map['basePrice'] as num?)?.toDouble() ?? 0.0,
      quantity: map['quantity'] ?? 1,
      customization: map['customization'] != null
          ? ItemCustomization.fromMap(map['customization'])
          : null,
      itemTotal: (map['itemTotal'] as num?)?.toDouble() ?? 0.0,
      userId: map['userId'] ?? '',
      addedAt: map['addedAt'] as Timestamp? ?? Timestamp.now(),
    );
  }

  CartItemModel copyWith({
    String? cartItemId,
    String? menuItemId,
    String? name,
    double? basePrice,
    int? quantity,
    ItemCustomization? customization,
    double? itemTotal,
    String? userId,
    Timestamp? addedAt,
  }) {
    return CartItemModel(
      cartItemId: cartItemId ?? this.cartItemId,
      menuItemId: menuItemId ?? this.menuItemId,
      name: name ?? this.name,
      basePrice: basePrice ?? this.basePrice,
      quantity: quantity ?? this.quantity,
      customization: customization ?? this.customization,
      itemTotal: itemTotal ?? this.itemTotal,
      userId: userId ?? this.userId,
      addedAt: addedAt ?? this.addedAt,
    );
  }
}

class ItemCustomization {
  final String? size;
  final String? milkType;
  final List<String> addOns;
  final Map<String, dynamic>? extras;

  ItemCustomization({
    this.size,
    this.milkType,
    this.addOns = const [],
    this.extras,
  });

  Map<String, dynamic> toMap() {
    return {
      'size': size,
      'milkType': milkType,
      'addOns': addOns,
      if (extras != null) 'extras': extras,
    };
  }

  factory ItemCustomization.fromMap(Map<String, dynamic> map) {
    return ItemCustomization(
      size: map['size'],
      milkType: map['milkType'],
      addOns: (map['addOns'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      extras: map['extras'] as Map<String, dynamic>?,
    );
  }

  String get displayText {
    final parts = <String>[];
    if (size != null) parts.add(size!);
    if (milkType != null) parts.add(milkType!);
    if (addOns.isNotEmpty) parts.addAll(addOns);
    return parts.join(', ');
  }
}

