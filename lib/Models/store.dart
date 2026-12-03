import 'dart:convert';

import '../helpers/media_url_resolver.dart';
import 'opening_hours.dart';

class StoreModel {
  final String id;
  final String ownerId;
  final String businessName;
  final String city;
  final String categories;
  final String phone;
  final String address;
  final String workingHours;
  final String photoUrl;
  final String email;
  final String description;
  final double latitude;
  final double longitude;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final double rating;
  final int reviewCount;
  final String productType; // 'DELIVERY' or 'IN_STORE'
  final String productType0;
  final String productType1;
  final String productType2;
  final String productType3;

  /// `stores.product_group_names`: every product group, in order, kept by the
  /// server (20261202_store_product_groups.sql). Empty on a database without
  /// it. Read-only: `updateStore` never sends it. Use [productGroups].
  final List<String> productGroupNames;

  /// Structured weekly hours (`stores.opening_hours`, feature 11), or null
  /// when the store has none, the value is malformed, or the database has no
  /// such column yet. Null means: never claim open or closed; show
  /// [workingHours].
  final OpeningHours? openingHours;

  /// `stores.is_active`. **Read-only: [toMap] never sends it.** `updateStore`
  /// writes `toMap()`, and a model built without reading the row would
  /// otherwise switch the store off (the same shape as the old `rating`
  /// reset). Missing or null in the map reads as true, so a round-trip
  /// through [toMap] never makes a store look inactive. False is what
  /// `marketplace_add_to_cart` and both checkout functions refuse.
  final bool isActive;

  /// `is_open_now(stores)`, the computed column of
  /// 20260918_store_open_now.sql: true or false by the store's structured
  /// hours in Cairo time, null when unknown (no hours, the column was not
  /// selected, or the database is unmigrated). Present only on rows read with
  /// `select('*, is_open_now')`. **Read-only: [toMap] never sends it**, since
  /// PostgREST refuses a write to a computed column.
  final bool? isOpenNow;

  /// `stores.sub_type` (20261122_store_sub_type.sql), an id from
  /// `lib/config/store_sub_types.dart` such as `pets.grooming`, or null when
  /// the store has none or the database has no such column yet. Blank reads
  /// as null. [toMap] sends it only when set (the `opening_hours` rule); to
  /// clear it, use `StoreRepository.updateSubType(storeId, null)`.
  final String? subType;

  StoreModel({
    required this.id,
    required this.ownerId,
    required this.businessName,
    required this.city,
    required this.categories,
    required this.phone,
    required this.address,
    required this.workingHours,
    required this.photoUrl,
    required this.email,
    this.description = '',
    required this.latitude,
    required this.longitude,
    this.createdAt,
    this.updatedAt,
    this.rating = 0.0,
    this.reviewCount = 0,
    this.productType = 'DELIVERY',
    this.productType0 = '',
    this.productType1 = '',
    this.productType2 = '',
    this.productType3 = '',
    this.productGroupNames = const <String>[],
    this.openingHours,
    this.isActive = true,
    this.isOpenNow,
    this.subType,
  });

  /// `opening_hours` is written only when [openingHours] is set, for two
  /// reasons. A database without the column refuses any write that names it
  /// (PGRST204), which would break every store save by every team. And a
  /// model built without reading the row (the store form once did, and reset
  /// every store's rating that way) would otherwise erase saved hours. To
  /// clear hours, use `StoreRepository.updateOpeningHours(storeId, null)`.
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'owner_id': ownerId,
      'business_name': businessName,
      'city': city,
      'category': categories,
      'phone': phone,
      'address': address,
      'working_hours': workingHours,
      'photo_url': photoUrl,
      'email': email,
      'description': description,
      'latitude': latitude,
      'longitude': longitude,
      'rating': rating,
      'review_count': reviewCount,
      'product_type': productType,
      'productType0': productType0,
      'productType1': productType1,
      'productType2': productType2,
      'productType3': productType3,
      // Only when set, so creating a store never names the column.
      if (productGroupNames.isNotEmpty)
        'product_group_names': productGroupNames,
      if (openingHours != null) 'opening_hours': openingHours!.toJson(),
      // Only when set: an unmigrated database refuses the key (PGRST204,
      // which `StoreRepository` drops and retries), and a model built without
      // reading the row must not erase a saved sub-type.
      if (subType != null) 'sub_type': subType,
      'updated_at': DateTime.now().toIso8601String(),
    };
  }

  factory StoreModel.fromMap(Map<String, dynamic> map) {
    return StoreModel(
      id: map['id'] ?? '',
      ownerId: map['owner_id'] ?? '',
      businessName: map['business_name'] ?? map['businessName'] ?? '',
      city: map['city'] ?? '',
      categories: map['category'] ?? map['categories'] ?? '',
      phone: map['phone'] ?? map['businessPhone'] ?? '',
      address: map['address'] ?? map['businesaddress'] ?? '',
      workingHours: map['working_hours'] ?? map['workingHours'] ?? '',
      photoUrl: resolveMediaUrl(
        map['photo_url'] ?? map['photoUrl'] ?? '',
        bucketCandidates: storeImageBuckets,
      ),
      email: map['email'] ?? map['businessEmail'] ?? '',
      description: map['description'] ?? '',
      latitude: (map['latitude'] ?? 0.0).toDouble(),
      longitude: (map['longitude'] ?? 0.0).toDouble(),
      rating: (map['rating'] ?? 0.0).toDouble(),
      reviewCount: map['review_count'] ?? 0,
      productType: map['product_type'] ?? 'DELIVERY',
      productType0: map['productType0'] ?? '',
      productType1: map['productType1'] ?? '',
      productType2: map['productType2'] ?? '',
      productType3: map['productType3'] ?? '',
      productGroupNames: _readGroupNames(map['product_group_names']),
      // Never throws: a missing key, null or malformed value reads as null.
      openingHours: OpeningHours.tryParse(map['opening_hours']),
      isActive: map['is_active'] != false,
      isOpenNow: map['is_open_now'] is bool ? map['is_open_now'] as bool : null,
      subType: _readSubType(map['sub_type']),
      createdAt: map['created_at'] != null ? DateTime.parse(map['created_at']) : null,
      updatedAt: map['updated_at'] != null ? DateTime.parse(map['updated_at']) : null,
    );
  }

  static List<String> _readGroupNames(Object? raw) => raw is List
      ? <String>[for (final name in raw) name?.toString().trim() ?? '']
      : const <String>[];

  /// The group names of a raw `stores` row by position, the number
  /// `products.group_index` holds. A database without
  /// `product_group_names` gives the four old slots, where a slot may be
  /// blank.
  static List<String> groupSlotsOf(Map<String, dynamic> row) {
    final names = _readGroupNames(row['product_group_names']);
    if (names.isNotEmpty) return names;
    return <String>[
      for (var slot = 0; slot < 4; slot++)
        row['productType$slot']?.toString().trim() ?? '',
    ];
  }

  /// The store's product groups, in the owner's order.
  List<String> get productGroups => <String>{
        for (final name in productGroupNames.isNotEmpty
            ? productGroupNames
            : <String>[productType0, productType1, productType2, productType3])
          if (name.trim().isNotEmpty) name.trim(),
      }.toList();

  /// `sub_type` as stored, trimmed; missing, non-string or blank is null.
  static String? _readSubType(Object? raw) {
    if (raw is! String) return null;
    final value = raw.trim();
    return value.isEmpty ? null : value;
  }

  /// [openingHours] null keeps the current hours; pass
  /// `clearOpeningHours: true` to drop them from the copy. Likewise
  /// [subType] null keeps the current one; `clearSubType: true` drops it.
  StoreModel copyWith({
    String? id,
    String? ownerId,
    String? businessName,
    String? city,
    String? categories,
    String? phone,
    String? address,
    String? workingHours,
    String? photoUrl,
    String? email,
    String? description,
    double? latitude,
    double? longitude,
    DateTime? createdAt,
    DateTime? updatedAt,
    double? rating,
    int? reviewCount,
    String? productType,
    String? productType0,
    String? productType1,
    String? productType2,
    String? productType3,
    OpeningHours? openingHours,
    bool clearOpeningHours = false,
    bool? isActive,
    bool? isOpenNow,
    String? subType,
    bool clearSubType = false,
  }) {
    return StoreModel(
      id: id ?? this.id,
      ownerId: ownerId ?? this.ownerId,
      businessName: businessName ?? this.businessName,
      city: city ?? this.city,
      categories: categories ?? this.categories,
      phone: phone ?? this.phone,
      address: address ?? this.address,
      workingHours: workingHours ?? this.workingHours,
      photoUrl: photoUrl ?? this.photoUrl,
      email: email ?? this.email,
      description: description ?? this.description,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rating: rating ?? this.rating,
      reviewCount: reviewCount ?? this.reviewCount,
      productType: productType ?? this.productType,
      productType0: productType0 ?? this.productType0,
      productType1: productType1 ?? this.productType1,
      productType2: productType2 ?? this.productType2,
      productType3: productType3 ?? this.productType3,
      productGroupNames: productGroupNames,
      openingHours:
          clearOpeningHours ? null : (openingHours ?? this.openingHours),
      isActive: isActive ?? this.isActive,
      isOpenNow: isOpenNow ?? this.isOpenNow,
      subType: clearSubType ? null : (subType ?? this.subType),
    );
  }

  String toJson() => json.encode(toMap());

  factory StoreModel.fromJson(String source) =>
      StoreModel.fromMap(json.decode(source));

  bool get exists => id.isNotEmpty;
}
