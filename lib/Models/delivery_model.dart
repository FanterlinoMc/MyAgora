import 'dart:convert';

class DeliveryModel {
  ///?Store + Product
  final String name;
  final String city;
  final String store;
  final String description;
  final String price;
  final String photoUrl;
  final String storephotoUrl;
  final String productType;
  final String storeId;
  final String productId;
  final double latitude;
  final double longitude;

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
    required this.latitude,
    required this.longitude,
    required this.userName,
    required this.userPhone,
    required this.useraddress,
    required this.userLat,
    required this.userLgn,
    required this.pickUp,
    required this.dropOff,
    required this.orderStatus,
    DateTime? orderDate,
    String? orderNumber,
    this.isOrderPlaced = false,
  })  : orderDate = orderDate ?? DateTime.now(),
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
      'latitude': latitude,
      'longitude': longitude,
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
    };
  }

  factory DeliveryModel.fromMap(Map<String, dynamic> map) {
    return DeliveryModel(
      name: map['name'] ?? '',
      city: map['city'] ?? '',
      store: map['store'] ?? '',
      description: map['description'] ?? '',
      price: map['price']?.toDouble() ?? 0.0,
      photoUrl: map['photoUrl'] ?? '',
      storephotoUrl: map['storephotoUrl'] ?? '',
      productType: map['productType'] ?? '',
      storeId: map['storeId'] ?? '',
      productId: map['productId'] ?? '',
      latitude: map['latitude']?.toDouble() ?? 0.0,
      longitude: map['longitude']?.toDouble() ?? 0.0,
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
    );
  }

  String toJson() => json.encode(toMap());

  factory DeliveryModel.fromJson(String source) =>
      DeliveryModel.fromMap(json.decode(source));
}
