import 'dart:convert';

import '../helpers/media_url_resolver.dart';

// Model for individual order items
class OrderItem {
  final String productId;
  final String productName;
  final String description;
  final double price;
  final String photoUrl;
  final String productType;
  final String storeId;
  final String storeName;
  final String storephotoUrl;
  final double storeLat;
  final double storeLng;

  OrderItem({
    required this.productId,
    required this.productName,
    required this.description,
    required this.price,
    required this.photoUrl,
    required this.productType,
    required this.storeId,
    required this.storeName,
    required this.storephotoUrl,
    required this.storeLat,
    required this.storeLng,
  });

  Map<String, dynamic> toMap() {
    return {
      'productId': productId,
      'productName': productName,
      'description': description,
      'price': price,
      'photoUrl': photoUrl,
      'productType': productType,
      'storeId': storeId,
      'storeName': storeName,
      'storephotoUrl': storephotoUrl,
      'storeLat': storeLat,
      'storeLng': storeLng,
    };
  }

  factory OrderItem.fromMap(Map<String, dynamic> map) {
    return OrderItem(
      productId: map['productId'] ?? '',
      productName: map['productName'] ?? '',
      description: map['description'] ?? '',
      price: map['price'] ?? '',
      photoUrl: resolveMediaUrl(
        map['photoUrl'] ?? '',
        bucketCandidates: productImageBuckets,
      ),
      productType: map['productType'] ?? '',
      storeId: map['storeId'] ?? '',
      storeName: map['storeName'] ?? '',
      storephotoUrl: resolveMediaUrl(
        map['storephotoUrl'] ?? '',
        bucketCandidates: storeImageBuckets,
      ),
      storeLat: (map['storeLat'] as num?)?.toDouble() ?? 0.0,
      storeLng: (map['storeLng'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

class DeliveryModel {
  ///?Store + Product (for single product compatibility)
  final String name;
  final String city;
  final String store;
  final String description;
  final double price;
  final String photoUrl;
  final String storephotoUrl;
  final String productType;
  final String storeId;
  final String productId;
  final double storeLat;
  final double storeLng;

  ///?Multiple Products Support
  final List<OrderItem>? items;

  ///?User
  final String userName;
  final String userPhone;
  final String useraddress;
  final double userLat;
  final double userLgn;

  ///?Order
  final bool pickUp;
  final bool dropOff;
  final String orderStatus;
  final DateTime orderDate;
  final String orderNumber;
  final bool isOrderPlaced;

  DeliveryModel({
    required this.name,
    required this.city,
    required this.store,
    required this.description,
    required this.price,
    required this.photoUrl,
    required this.storephotoUrl,
    required this.productType,
    required this.storeId,
    required this.productId,
    required this.storeLat,
    required this.storeLng,
    required this.userName,
    required this.userPhone,
    required this.useraddress,
    required this.userLat,
    required this.userLgn,
    required this.pickUp,
    required this.dropOff,
    required this.orderStatus,
    this.items,
    DateTime? orderDate,
    String? orderNumber,
    this.isOrderPlaced = false,
  })  : orderDate = orderDate ?? DateTime.now(),
        orderNumber =
            orderNumber ?? 'ORD-${DateTime.now().millisecondsSinceEpoch}';

  // Constructor for multi-product orders
  DeliveryModel.multiProduct({
    required List<OrderItem> items,
    required this.userName,
    required this.userPhone,
    required this.useraddress,
    required this.userLat,
    required this.userLgn,
    required this.city,
    required this.pickUp,
    required this.dropOff,
    required this.orderStatus,
    DateTime? orderDate,
    String? orderNumber,
    this.isOrderPlaced = false,
  })  : items = items,
        name = items.isNotEmpty ? items.first.productName.toString() : '',
        store = items.isNotEmpty ? items.first.storeName : '',
        description = items.length > 1
            ? '${items.length} items'
            : (items.isNotEmpty ? items.first.description : ''),
        price = items.fold<double>(0.0, (sum, item) => sum + item.price),
        photoUrl = items.isNotEmpty ? items.first.photoUrl : '',
        storephotoUrl = items.isNotEmpty ? items.first.storephotoUrl : '',
        productType = items.length > 1
            ? 'Multiple'
            : (items.isNotEmpty ? items.first.productType : ''),
        storeId = items.isNotEmpty ? items.first.storeId : '',
        productId = items.isNotEmpty ? items.first.productId : '',
        storeLat = items.isNotEmpty ? items.first.storeLat : 0.0,
        storeLng = items.isNotEmpty ? items.first.storeLng : 0.0,
        orderDate = orderDate ?? DateTime.now(),
        orderNumber =
            orderNumber ?? 'ORD-${DateTime.now().millisecondsSinceEpoch}';

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'city': city,
      'store': store,
      'description': description,
      'price': price,
      'photoUrl': photoUrl,
      'storephotoUrl': storephotoUrl,
      'productType': productType,
      'storeId': storeId,
      'productId': productId,
      'storeLat': storeLat,
      'storeLng': storeLng,
      'userName': userName,
      'userPhone': userPhone,
      'useraddress': useraddress,
      'userLat': userLat,
      'userLgn': userLgn,
      'pickUp': pickUp,
      'dropOff': dropOff,
      'orderStatus': orderStatus,
      'orderDate': orderDate.toIso8601String(),
      'orderNumber': orderNumber,
      'isOrderPlaced': isOrderPlaced,
      'items': items?.map((item) => item.toMap()).toList(),
      'storeIds': storeIds, // Add storeIds for easy querying
    };
  }

  factory DeliveryModel.fromMap(Map<String, dynamic> map) {
    return DeliveryModel(
      name: map['name'] ?? '',
      city: map['city'] ?? '',
      store: map['store'] ?? '',
      description: map['description'] ?? '',
      price: (map['price'] is num) ? (map['price'] as num).toDouble() : 0.0,
      photoUrl: resolveMediaUrl(
        map['photoUrl'] ?? '',
        bucketCandidates: productImageBuckets,
      ),
      storephotoUrl: resolveMediaUrl(
        map['storephotoUrl'] ?? '',
        bucketCandidates: storeImageBuckets,
      ),
      productType: map['productType'] ?? '',
      storeId: map['storeId'] ?? '',
      productId: map['productId'] ?? '',
      storeLat: map['storeLat']?.toDouble() ?? 0.0,
      storeLng: map['storeLng']?.toDouble() ?? 0.0,
      userName: map['userName'] ?? '',
      userPhone: map['userPhone'] ?? '',
      useraddress: map['useraddress'] ?? '',
      userLat: map['userLat']?.toDouble() ?? 0.0,
      userLgn: map['userLgn']?.toDouble() ?? 0.0,
      pickUp: map['pickUp'] ?? false,
      dropOff: map['dropOff'] ?? false,
      orderStatus: map['orderStatus'] ?? '',
      orderDate:
          DateTime.parse(map['orderDate'] ?? DateTime.now().toIso8601String()),
      orderNumber:
          map['orderNumber'] ?? 'ORD-${DateTime.now().millisecondsSinceEpoch}',
      isOrderPlaced: map['isOrderPlaced'] ?? false,
      items: map['items'] != null
          ? List<OrderItem>.from(
              map['items']?.map((x) => OrderItem.fromMap(x)) ?? const [])
          : null,
    );
  }

  String toJson() => json.encode(toMap());

  factory DeliveryModel.fromJson(String source) =>
      DeliveryModel.fromMap(json.decode(source));

  // Helper methods for multi-product orders
  List<String> get storeIds =>
      items?.map((item) => item.storeId).toSet().toList() ?? [storeId];

  List<OrderItem> getItemsByStore(String storeId) {
    return items?.where((item) => item.storeId == storeId).toList() ?? [];
  }

  double getTotalForStore(String storeId) {
    return getItemsByStore(storeId).fold(0.0, (sum, item) => sum + item.price);
  }

  // Check if this is a multi-product order
  bool get isMultiProduct => items != null && items!.isNotEmpty;

  // Get total amount as double
  double get totalAmount => price;
}







