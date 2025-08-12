import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';

class OrderModel {
  final String productName;
  final String productPrice;
  final String productPhotoUrl;
  final String storeId;
  final String orderId;
  final String userNumber;
  final String userName;
  final String productId;
  final String productType;

  OrderModel({
    required this.productName,
    required this.productPrice,
    required this.productPhotoUrl,
    required this.storeId,
    required this.orderId,
    required this.userNumber,
    required this.userName,
    required this.productId,
    required this.productType,
  });

  Map<String, dynamic> toMap() {
    return {
      'productName': productName,
      'productPrice': productPrice,
      'productPhotoUrl': productPhotoUrl,
      'storeId': storeId,
      'orderId': orderId,
      'userNumber': userNumber,
      'userName': userName,
      'productId': productId,
      'productType': productType,
    };
  }

  factory OrderModel.fromMap(Map<String, dynamic> map) {
    return OrderModel(
      productName: map['productName'] ?? '',
      productPrice: map['productPrice'] ?? '',
      productPhotoUrl: map['productPhotoUrl'] ?? '',
      storeId: map['storeId'] ?? '',
      orderId: map['orderId'] ?? '',
      userNumber: map['userNumber'] ?? '',
      userName: map['userName'] ?? '',
      productId: map['productId'] ?? '',
      productType: map['productType'] ?? '',
    );
  }

  String toJson() => json.encode(toMap());

  factory OrderModel.fromJson(String source) =>
      OrderModel.fromMap(json.decode(source));
}

///? CartModel
class CartModel {
  final String productName;
  final double productPrice;
  final String productPhotoUrl;
  final String storeId;
  final String cartId;
  final String storeName;
  final String productId;
  final String productType;
  final String city;
  final String description;
  final double quantity;
  final String storephotoUrl;
  final double latitude;
  final double longitude;
  final DateTime? createdAt;

  CartModel({
    required this.productName,
    required this.productPrice,
    required this.productPhotoUrl,
    required this.storeId,
    required this.cartId,
    required this.storeName,
    required this.productId,
    required this.productType,
    required this.city,
    required this.description,
    required this.quantity,
    required this.storephotoUrl,
    required this.latitude,
    required this.longitude,
    this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'productName': productName,
      'productPrice': productPrice,
      'productPhotoUrl': productPhotoUrl,
      'storeId': storeId,
      'cartId': cartId,
      'storeName': storeName,
      'productId': productId,
      'productType': productType,
      'city': city,
      'description': description,
      'quantity': quantity,
      'storephotoUrl': storephotoUrl,
      'latitude': latitude,
      'longitude': longitude,
      'createdAt': createdAt?.toIso8601String(),
    };
  }

  factory CartModel.fromMap(Map<String, dynamic> map) {
    // Handle price conversion
    double price = 0.0;
    if (map['productPrice'] != null) {
      if (map['productPrice'] is String) {
        price = double.tryParse(map['productPrice']) ?? 0.0;
      } else if (map['productPrice'] is num) {
        price = (map['productPrice'] as num).toDouble();
      }
    }

    // Handle timestamp conversion
    DateTime? createdAt;
    if (map['createdAt'] != null) {
      if (map['createdAt'] is Timestamp) {
        createdAt = (map['createdAt'] as Timestamp).toDate();
      } else if (map['createdAt'] is String) {
        createdAt = DateTime.tryParse(map['createdAt']);
      }
    }

    return CartModel(
      productName: map['productName'] ?? '',
      productPrice: price,
      productPhotoUrl: map['productPhotoUrl'] ?? '',
      storeId: map['storeId'] ?? '',
      cartId: map['cartId'] ?? '',
      storeName: map['storeName'] ?? '',
      productId: map['productId'] ?? '',
      productType: map['productType'] ?? '',
      city: map['city'] ?? '',
      description: map['description'] ?? '',
      quantity:
          (map['quantity'] is num) ? (map['quantity'] as num).toDouble() : 0.0,
      storephotoUrl: map['storephotoUrl'] ?? '',
      latitude:
          (map['latitude'] is num) ? (map['longitude'] as num).toDouble() : 0.0,
      longitude: (map['longitude'] is num)
          ? (map['longitude'] as num).toDouble()
          : 0.0,
      createdAt: createdAt,
    );
  }

  String toJson() => json.encode(toMap());

  factory CartModel.fromJson(String source) =>
      CartModel.fromMap(json.decode(source));
}







