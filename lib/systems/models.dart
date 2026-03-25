// models/coffee_shop_models.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../helpers/media_url_resolver.dart';

class CoffeeShop {
  final String id;
  final String name;
  final String? logoUrl;
  final String? address;
  final bool isActive;
  final DateTime createdAt;

  CoffeeShop({
    required this.id,
    required this.name,
    this.logoUrl,
    this.address,
    this.isActive = true,
    required this.createdAt,
  });

  factory CoffeeShop.fromMap(Map<String, dynamic> map) => CoffeeShop(
        id: map['id'] as String,
        name: map['name'] as String,
        logoUrl: resolveMediaUrl(
          map['logoUrl'] as String?,
          bucketCandidates: storeImageBuckets,
        ),
        address: map['address'] as String?,
        isActive: (map['isActive'] as bool?) ?? true,
        createdAt: (map['createdAt'] as Timestamp).toDate(),
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'logoUrl': logoUrl,
        'address': address,
        'isActive': isActive,
        'createdAt': Timestamp.fromDate(createdAt),
      };
}

@immutable
class MenuCategory {
  final String id;
  final String storeId;
  final String name;
  final String? description;
  final int order;
  final String? icon;
  final bool isActive;

  const MenuCategory({
    required this.id,
    required this.storeId,
    required this.name,
    this.description,
    this.order = 0,
    this.icon,
    this.isActive = true,
  });

  factory MenuCategory.fromMap(Map<String, dynamic> map) => MenuCategory(
        id: map['id'] as String,
        storeId: map['storeId'] as String,
        name: map['name'] as String,
        description: map['description'] as String?,
        order: (map['order'] as int?) ?? 0,
        icon: map['icon'] as String?,
        isActive: (map['isActive'] as bool?) ?? true,
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'storeId': storeId,
        'name': name,
        'description': description,
        'order': order,
        'icon': icon,
        'isActive': isActive,
      };
}

@immutable
class MenuItem {
  final String id;
  final String storeId;
  final String categoryId; // Maps to productType
  final String name;
  final String description;
  final double price;
  final String? imageUrl; // Maps to photoUrl
  final bool isAvailable;
  final int order;
  final List<CustomizationOption>? customizations;
  final DateTime createdAt;

  // Additional fields from ProductModel structure
  final String? city;
  final String? storeName;
  final String? storeCategory;
  final String? storephotoUrl;
  final double? quantity;
  final double? latitude;
  final double? longitude;
  final bool hasOffer;
  final String? offerText;
  final double rating;

  const MenuItem({
    required this.id,
    required this.storeId,
    required this.categoryId,
    required this.name,
    required this.description,
    required this.price,
    this.imageUrl,
    this.isAvailable = true,
    this.order = 0,
    this.customizations,
    required this.createdAt,
    // Additional fields
    this.city,
    this.storeName,
    this.storeCategory,
    this.storephotoUrl,
    this.quantity,
    this.latitude,
    this.longitude,
    this.hasOffer = false,
    this.offerText,
    this.rating = 0.0,
  });

  factory MenuItem.fromMap(Map<String, dynamic> map) {
    final createdAtValue = map['createdAt'] ?? map['onCreated'];
    DateTime createdAtDate;
    if (createdAtValue is Timestamp) {
      createdAtDate = createdAtValue.toDate();
    } else if (createdAtValue is DateTime) {
      createdAtDate = createdAtValue;
    } else {
      createdAtDate = DateTime.now();
    }

    return MenuItem(
      id: map['id'] as String? ?? map['productId'] as String? ?? '',
      storeId: map['storeId'] as String? ?? '',
      categoryId:
          map['categoryId'] as String? ?? map['productType'] as String? ?? '',
      name: map['name'] as String? ?? '',
      description: map['description'] as String? ?? '',
      price: (map['price'] as num?)?.toDouble() ?? 0.0,
      imageUrl: resolveMediaUrl(
        map['imageUrl'] as String? ?? map['photoUrl'] as String?,
        bucketCandidates: productImageBuckets,
      ),
      isAvailable: (map['isAvailable'] as bool?) ?? true,
      order: (map['order'] as int?) ?? 0,
      customizations: map['customizations'] != null
          ? (map['customizations'] as List)
              .map(
                  (c) => CustomizationOption.fromMap(c as Map<String, dynamic>))
              .toList()
          : null,
      createdAt: createdAtDate,
      // Additional fields
      city: map['city'] as String?,
      storeName: map['storeName'] as String?,
      storeCategory: map['storeCategory'] as String?,
      storephotoUrl: resolveMediaUrl(
        map['storephotoUrl'] as String?,
        bucketCandidates: storeImageBuckets,
      ),
      quantity: (map['quantity'] as num?)?.toDouble(),
      latitude: (map['latitude'] as num?)?.toDouble(),
      longitude: (map['longitude'] as num?)?.toDouble(),
      hasOffer: (map['hasOffer'] as bool?) ?? false,
      offerText: map['offerText'] as String?,
      rating: (map['averageRating'] as num?)?.toDouble() ??
          (map['rating'] as num?)?.toDouble() ??
          0.0,
    );
  }

  Map<String, dynamic> toMap() {
    final map = <String, dynamic>{
      'id': id,
      'productId': id, // For compatibility with ProductModel
      'storeId': storeId,
      'categoryId': categoryId,
      'productType': categoryId, // For compatibility with ProductModel
      'name': name,
      'description': description,
      'price': price,
      'imageUrl': imageUrl,
      'photoUrl': imageUrl, // For compatibility with ProductModel
      'isAvailable': isAvailable,
      'order': order,
      'createdAt': Timestamp.fromDate(createdAt),
      'onCreated':
          Timestamp.fromDate(createdAt), // For compatibility with ProductModel
    };

    // Add optional fields
    if (customizations != null) {
      map['customizations'] = customizations!.map((c) => c.toMap()).toList();
    }
    if (city != null) map['city'] = city;
    if (storeName != null) map['storeName'] = storeName;
    if (storeCategory != null) map['storeCategory'] = storeCategory;
    if (storephotoUrl != null) map['storephotoUrl'] = storephotoUrl;
    if (quantity != null) map['quantity'] = quantity;
    if (latitude != null) map['latitude'] = latitude;
    if (longitude != null) map['longitude'] = longitude;
    if (hasOffer) map['hasOffer'] = hasOffer;
    if (offerText != null) map['offerText'] = offerText;
    map['rating'] = rating;
    map['averageRating'] = rating;

    return map;
  }

  MenuItem copyWith({
    String? id,
    String? storeId,
    String? categoryId,
    String? name,
    String? description,
    double? price,
    String? imageUrl,
    bool? isAvailable,
    int? order,
    List<CustomizationOption>? customizations,
    DateTime? createdAt,
    String? city,
    String? storeName,
    String? storeCategory,
    String? storephotoUrl,
    double? quantity,
    double? latitude,
    double? longitude,
    bool? hasOffer,
    String? offerText,
    double? rating,
  }) {
    return MenuItem(
      id: id ?? this.id,
      storeId: storeId ?? this.storeId,
      categoryId: categoryId ?? this.categoryId,
      name: name ?? this.name,
      description: description ?? this.description,
      price: price ?? this.price,
      imageUrl: imageUrl ?? this.imageUrl,
      isAvailable: isAvailable ?? this.isAvailable,
      order: order ?? this.order,
      customizations: customizations ?? this.customizations,
      createdAt: createdAt ?? this.createdAt,
      city: city ?? this.city,
      storeName: storeName ?? this.storeName,
      storeCategory: storeCategory ?? this.storeCategory,
      storephotoUrl: storephotoUrl ?? this.storephotoUrl,
      quantity: quantity ?? this.quantity,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      hasOffer: hasOffer ?? this.hasOffer,
      offerText: offerText ?? this.offerText,
      rating: rating ?? this.rating,
    );
  }
}

@immutable
class CustomizationOption {
  final String type; // 'size', 'milk', 'addon'
  final String name;
  final double price;
  final bool isDefault;

  const CustomizationOption({
    required this.type,
    required this.name,
    required this.price,
    this.isDefault = false,
  });

  factory CustomizationOption.fromMap(Map<String, dynamic> map) =>
      CustomizationOption(
        type: map['type'] as String,
        name: map['name'] as String,
        price: (map['price'] as num).toDouble(),
        isDefault: (map['isDefault'] as bool?) ?? false,
      );

  Map<String, dynamic> toMap() => {
        'type': type,
        'name': name,
        'price': price,
        'isDefault': isDefault,
      };
}

@immutable
class CartItem {
  final String cartItemId;
  final String menuItemId;
  final String storeId;
  final String tableId;
  final String name;
  final double basePrice;
  final int quantity;
  final double total;
  final String? imageUrl; // Product image URL
  final Map<String, String>?
      customizations; // e.g., {'size': 'Large', 'milk': 'Almond'}
  final DateTime createdAt;

  const CartItem({
    required this.cartItemId,
    required this.menuItemId,
    required this.storeId,
    required this.tableId,
    required this.name,
    required this.basePrice,
    this.quantity = 1,
    double? total,
    this.imageUrl,
    this.customizations,
    required this.createdAt,
  }) : total = total ?? (basePrice * quantity);

  CartItem copyWith({
    String? cartItemId,
    String? menuItemId,
    String? storeId,
    String? tableId,
    String? name,
    double? basePrice,
    int? quantity,
    double? total,
    String? imageUrl,
    Map<String, String>? customizations,
    DateTime? createdAt,
  }) {
    final qty = quantity ?? this.quantity;
    final price = basePrice ?? this.basePrice;
    return CartItem(
      cartItemId: cartItemId ?? this.cartItemId,
      menuItemId: menuItemId ?? this.menuItemId,
      storeId: storeId ?? this.storeId,
      tableId: tableId ?? this.tableId,
      name: name ?? this.name,
      basePrice: price,
      quantity: qty,
      total: total ?? (price * qty),
      imageUrl: imageUrl ?? this.imageUrl,
      customizations: customizations ?? this.customizations,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  factory CartItem.fromMap(Map<String, dynamic> map) {
    // Handle createdAt - can be Timestamp or DateTime
    DateTime createdAtDate;
    final createdAtValue = map['createdAt'];
    if (createdAtValue is Timestamp) {
      createdAtDate = createdAtValue.toDate();
    } else if (createdAtValue is DateTime) {
      createdAtDate = createdAtValue;
    } else {
      createdAtDate = DateTime.now();
    }

    return CartItem(
      cartItemId: map['cartItemId'] as String? ?? '',
      menuItemId: map['menuItemId'] as String? ?? '',
      storeId: map['storeId'] as String? ?? '',
      tableId: map['tableId'] as String? ?? '',
      name: map['name'] as String? ?? '',
      basePrice: (map['basePrice'] as num?)?.toDouble() ?? 0.0,
      quantity: (map['quantity'] as int?) ?? 1,
      total: (map['total'] as num?)?.toDouble(),
      imageUrl: map['imageUrl'] as String?,
      customizations: map['customizations'] != null
          ? Map<String, String>.from(map['customizations'] as Map)
          : null,
      createdAt: createdAtDate,
    );
  }

  Map<String, dynamic> toMap() => {
        'cartItemId': cartItemId,
        'menuItemId': menuItemId,
        'storeId': storeId,
        'tableId': tableId,
        'name': name,
        'basePrice': basePrice,
        'quantity': quantity,
        'total': total,
        if (imageUrl != null) 'imageUrl': imageUrl,
        'customizations': customizations,
        'createdAt': Timestamp.fromDate(createdAt),
      };
}

@immutable
class Order {
  final String id;
  final String storeId;
  final String tableId;
  final String userId;
  final String? customerName; // Customer name for the order
  final String? waiterName; // Assigned waiter for the order
  final List<CartItem> items;
  final double total;
  final String? notes; // Special notes/instructions
  final String status; // pending, preparing, ready, completed, cancelled
  final DateTime createdAt;
  final DateTime? updatedAt;

  const Order({
    required this.id,
    required this.storeId,
    required this.tableId,
    required this.userId,
    this.customerName,
    this.waiterName,
    required this.items,
    required this.total,
    this.notes,
    this.status = 'pending',
    required this.createdAt,
    this.updatedAt,
  });

  factory Order.fromMap(Map<String, dynamic> map) {
    // Handle createdAt - can be Timestamp or DateTime
    DateTime createdAtDate;
    final createdAtValue = map['createdAt'];
    if (createdAtValue is Timestamp) {
      createdAtDate = createdAtValue.toDate();
    } else if (createdAtValue is DateTime) {
      createdAtDate = createdAtValue;
    } else {
      createdAtDate = DateTime.now();
    }

    // Handle updatedAt - can be Timestamp, DateTime, or null
    DateTime? updatedAtDate;
    final updatedAtValue = map['updatedAt'];
    if (updatedAtValue is Timestamp) {
      updatedAtDate = updatedAtValue.toDate();
    } else if (updatedAtValue is DateTime) {
      updatedAtDate = updatedAtValue;
    }

    return Order(
      id: map['id'] as String? ?? '',
      storeId: map['storeId'] as String? ?? '',
      tableId: map['tableId'] as String? ?? '',
      userId: map['userId'] as String? ?? '',
      customerName: map['customerName'] as String?,
      waiterName: map['waiterName'] as String?,
      items: (map['items'] as List<dynamic>?)
              ?.map((item) {
                try {
                  return CartItem.fromMap(item as Map<String, dynamic>);
                } catch (e) {
                  return null;
                }
              })
              .whereType<CartItem>()
              .toList() ??
          [],
      total: (map['total'] as num?)?.toDouble() ?? 0.0,
      notes: map['notes'] as String?,
      status: (map['status'] as String?) ?? 'pending',
      createdAt: createdAtDate,
      updatedAt: updatedAtDate,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'storeId': storeId,
        'tableId': tableId,
        'userId': userId,
        'items': items.map((item) => item.toMap()).toList(),
        'total': total,
        'notes': notes,
        if (waiterName != null) 'waiterName': waiterName,
        'status': status,
        'createdAt': Timestamp.fromDate(createdAt),
        'updatedAt': updatedAt != null ? Timestamp.fromDate(updatedAt!) : null,
      };
}
