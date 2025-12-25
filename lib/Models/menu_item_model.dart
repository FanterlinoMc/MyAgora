import 'package:cloud_firestore/cloud_firestore.dart';

class MenuItemModel {
  final String itemId;
  final String storeId;
  final String name;
  final String description;
  final double price;
  final String categoryId;
  final String? imageUrl;
  final bool isAvailable;
  final MenuCustomizations? customizations;
  final int order;
  final Timestamp createdAt;
  final Timestamp? updatedAt;

  MenuItemModel({
    required this.itemId,
    required this.storeId,
    required this.name,
    required this.description,
    required this.price,
    required this.categoryId,
    this.imageUrl,
    this.isAvailable = true,
    this.customizations,
    this.order = 0,
    required this.createdAt,
    this.updatedAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'itemId': itemId,
      'storeId': storeId,
      'name': name,
      'description': description,
      'price': price,
      'categoryId': categoryId,
      'imageUrl': imageUrl,
      'isAvailable': isAvailable,
      'customizations': customizations?.toMap(),
      'order': order,
      'createdAt': createdAt,
      'updatedAt': updatedAt ?? FieldValue.serverTimestamp(),
    };
  }

  factory MenuItemModel.fromMap(Map<String, dynamic> map) {
    return MenuItemModel(
      itemId: map['itemId'] ?? '',
      storeId: map['storeId'] ?? '',
      name: map['name'] ?? '',
      description: map['description'] ?? '',
      price: (map['price'] as num?)?.toDouble() ?? 0.0,
      categoryId: map['categoryId'] ?? '',
      imageUrl: map['imageUrl'],
      isAvailable: map['isAvailable'] ?? true,
      customizations: map['customizations'] != null
          ? MenuCustomizations.fromMap(map['customizations'])
          : null,
      order: map['order'] ?? 0,
      createdAt: map['createdAt'] as Timestamp? ?? Timestamp.now(),
      updatedAt: map['updatedAt'] as Timestamp?,
    );
  }

  MenuItemModel copyWith({
    String? itemId,
    String? storeId,
    String? name,
    String? description,
    double? price,
    String? categoryId,
    String? imageUrl,
    bool? isAvailable,
    MenuCustomizations? customizations,
    int? order,
    Timestamp? createdAt,
    Timestamp? updatedAt,
  }) {
    return MenuItemModel(
      itemId: itemId ?? this.itemId,
      storeId: storeId ?? this.storeId,
      name: name ?? this.name,
      description: description ?? this.description,
      price: price ?? this.price,
      categoryId: categoryId ?? this.categoryId,
      imageUrl: imageUrl ?? this.imageUrl,
      isAvailable: isAvailable ?? this.isAvailable,
      customizations: customizations ?? this.customizations,
      order: order ?? this.order,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

class MenuCustomizations {
  final List<CustomizationOption> sizes;
  final List<CustomizationOption> milkTypes;
  final List<CustomizationOption> addOns;
  final List<CustomizationOption>? extras;

  MenuCustomizations({
    this.sizes = const [],
    this.milkTypes = const [],
    this.addOns = const [],
    this.extras,
  });

  Map<String, dynamic> toMap() {
    return {
      'sizes': sizes.map((e) => e.toMap()).toList(),
      'milkTypes': milkTypes.map((e) => e.toMap()).toList(),
      'addOns': addOns.map((e) => e.toMap()).toList(),
      if (extras != null) 'extras': extras!.map((e) => e.toMap()).toList(),
    };
  }

  factory MenuCustomizations.fromMap(Map<String, dynamic> map) {
    return MenuCustomizations(
      sizes: (map['sizes'] as List<dynamic>?)
              ?.map((e) => CustomizationOption.fromMap(e))
              .toList() ??
          [],
      milkTypes: (map['milkTypes'] as List<dynamic>?)
              ?.map((e) => CustomizationOption.fromMap(e))
              .toList() ??
          [],
      addOns: (map['addOns'] as List<dynamic>?)
              ?.map((e) => CustomizationOption.fromMap(e))
              .toList() ??
          [],
      extras: (map['extras'] as List<dynamic>?)
          ?.map((e) => CustomizationOption.fromMap(e))
          .toList(),
    );
  }
}

class CustomizationOption {
  final String name;
  final double price;
  final bool isDefault;

  CustomizationOption({
    required this.name,
    this.price = 0.0,
    this.isDefault = false,
  });

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'price': price,
      'isDefault': isDefault,
    };
  }

  factory CustomizationOption.fromMap(Map<String, dynamic> map) {
    return CustomizationOption(
      name: map['name'] ?? '',
      price: (map['price'] as num?)?.toDouble() ?? 0.0,
      isDefault: map['isDefault'] ?? false,
    );
  }
}

class MenuCategoryModel {
  final String categoryId;
  final String storeId;
  final String name;
  final int order;
  final bool isActive;
  final Timestamp createdAt;

  MenuCategoryModel({
    required this.categoryId,
    required this.storeId,
    required this.name,
    this.order = 0,
    this.isActive = true,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'categoryId': categoryId,
      'storeId': storeId,
      'name': name,
      'order': order,
      'isActive': isActive,
      'createdAt': createdAt,
    };
  }

  factory MenuCategoryModel.fromMap(Map<String, dynamic> map) {
    return MenuCategoryModel(
      categoryId: map['categoryId'] ?? '',
      storeId: map['storeId'] ?? '',
      name: map['name'] ?? '',
      order: map['order'] ?? 0,
      isActive: map['isActive'] ?? true,
      createdAt: map['createdAt'] as Timestamp? ?? Timestamp.now(),
    );
  }
}

