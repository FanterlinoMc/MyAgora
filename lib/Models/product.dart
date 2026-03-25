import 'dart:convert';

import '../helpers/media_url_resolver.dart';

class ProductModel {
  final String id;
  final String storeId;
  final String name;
  final String description;
  final double price;
  final int quantity;
  final String category;
  final String productType; // 'DELIVERY' or 'IN_STORE'
  final String? photoUrl;
  final String? storeName;
  final String? storePhotoUrl;
  final double? latitude;
  final double? longitude;
  final bool hasOffer;
  final String? offerText;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? city; // Keeping for legacy compatibility if needed

  ProductModel({
    required this.id,
    required this.storeId,
    required this.name,
    required this.description,
    required this.price,
    required this.quantity,
    required this.category,
    required this.productType,
    this.photoUrl,
    this.storeName,
    this.storePhotoUrl,
    this.latitude,
    this.longitude,
    this.hasOffer = false,
    this.offerText,
    this.isActive = true,
    required this.createdAt,
    required this.updatedAt,
    this.city,
  });

  ProductModel copyWith({
    String? id,
    String? storeId,
    String? name,
    String? description,
    double? price,
    int? quantity,
    String? category,
    String? productType,
    String? photoUrl,
    String? storeName,
    String? storePhotoUrl,
    double? latitude,
    double? longitude,
    bool? hasOffer,
    String? offerText,
    bool? isActive,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? city,
  }) {
    return ProductModel(
      id: id ?? this.id,
      storeId: storeId ?? this.storeId,
      name: name ?? this.name,
      description: description ?? this.description,
      price: price ?? this.price,
      quantity: quantity ?? this.quantity,
      category: category ?? this.category,
      productType: productType ?? this.productType,
      photoUrl: photoUrl ?? this.photoUrl,
      storeName: storeName ?? this.storeName,
      storePhotoUrl: storePhotoUrl ?? this.storePhotoUrl,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      hasOffer: hasOffer ?? this.hasOffer,
      offerText: offerText ?? this.offerText,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      city: city ?? this.city,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'productId': id, // Alias for legacy UI
      'store_id': storeId,
      'storeId': storeId, // Alias for legacy UI
      'name': name,
      'description': description,
      'price': price,
      'quantity': quantity,
      'category': category,
      'product_type': productType,
      'productType': productType, // Alias for legacy UI
      'photo_url': photoUrl,
      'photoUrl': photoUrl, // Alias for legacy UI
      'store_name': storeName,
      'storeName': storeName, // Alias for legacy UI
      'store_photo_url': storePhotoUrl,
      'storephotoUrl': storePhotoUrl, // Alias for legacy UI
      'latitude': latitude,
      'longitude': longitude,
      'has_offer': hasOffer,
      'hasOffer': hasOffer, // Alias for legacy UI
      'offer_text': offerText,
      'offerText': offerText, // Alias for legacy UI
      'is_active': isActive,
      'isActive': isActive, // Alias for legacy UI
      'created_at': createdAt.toIso8601String(),
      'onCreated': createdAt.toIso8601String(), // Alias for legacy sorting
      'updated_at': updatedAt.toIso8601String(),
      'city': city, // Include city if available for legacy UI filters
    };
  }

  /// Returns only the columns that exist in the Supabase `products` table,
  /// with null values removed to avoid PGRST204 "column not found" errors.
  Map<String, dynamic> toInsertMap() {
    final map = <String, dynamic>{
      'id': id,
      'store_id': storeId,
      'name': name,
      'description': description,
      'price': price,
      'quantity': quantity,
      'category': category,
      'product_type': productType,
      'has_offer': hasOffer,
      'is_active': isActive,
      'is_available': isActive,
    };
    // Only include optional fields if they have a value
    if (photoUrl != null && photoUrl!.isNotEmpty) map['photo_url'] = photoUrl;
    if (storeName != null && storeName!.isNotEmpty) map['store_name'] = storeName;
    if (storePhotoUrl != null && storePhotoUrl!.isNotEmpty) map['store_photo_url'] = storePhotoUrl;
    if (latitude != null) map['latitude'] = latitude;
    if (longitude != null) map['longitude'] = longitude;
    if (offerText != null && offerText!.isNotEmpty) map['offer_text'] = offerText;
    return map;
  }

  factory ProductModel.fromMap(Map<String, dynamic> map) {
    return ProductModel(
      id: map['id']?.toString() ?? map['productId']?.toString() ?? '',
      storeId: map['store_id']?.toString() ?? map['storeId']?.toString() ?? '',
      name: map['name']?.toString() ?? '',
      description: map['description']?.toString() ?? '',
      price: (map['price'] as num?)?.toDouble() ?? 0.0,
      quantity: (map['quantity'] as num?)?.toInt() ?? 0,
      category: map['category']?.toString() ?? '',
      productType: map['product_type']?.toString() ?? map['productType']?.toString() ?? 'DELIVERY',
      photoUrl: resolveMediaUrl(
        map['photo_url']?.toString() ?? map['photoUrl']?.toString(),
        bucketCandidates: productImageBuckets,
      ),
      storeName: map['store_name']?.toString() ?? map['storeName']?.toString(),
      storePhotoUrl: resolveMediaUrl(
        map['store_photo_url']?.toString() ?? map['storephotoUrl']?.toString(),
        bucketCandidates: storeImageBuckets,
      ),
      latitude: (map['latitude'] as num?)?.toDouble(),
      longitude: (map['longitude'] as num?)?.toDouble(),
      hasOffer: map['has_offer'] ?? map['hasOffer'] ?? false,
      offerText: map['offer_text']?.toString() ?? map['offerText']?.toString(),
      isActive: map['is_active'] ?? map['isActive'] ?? true,
      createdAt: map['created_at'] != null 
          ? DateTime.parse(map['created_at']) 
          : (map['onCreated'] != null ? DateTime.now() : DateTime.now()), // Handle legacy or missing
      updatedAt: map['updated_at'] != null 
          ? DateTime.parse(map['updated_at']) 
          : DateTime.now(),
      city: map['city']?.toString(),
    );
  }

  String toJson() => json.encode(toMap());

  factory ProductModel.fromJson(String source) =>
      ProductModel.fromMap(json.decode(source));
}
