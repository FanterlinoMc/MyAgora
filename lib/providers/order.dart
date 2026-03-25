// import 'package:flutter/foundation.dart';
// import 'package:flutter/material.dart';
// import 'package:uuid/uuid.dart';

// import '../Models/order.dart';
// import '../helpers/change_notifiiers.dart';

// class OrderProvider extends ChangeNotifier {
//   final uuid = const Uuid();
//   late String _productName;
//   late String _productPrice;
//   late String _productPhotoUrl;
//   late String _storeId;
//   late String _orderId;
//   late String _userNumber;
//   late String _userName;
//   late String _productId;
//   late String _productType;

//   ///? getters

//   String get productName => _productName;
//   String get productPrice => _productPrice;
//   String get productPhotoUrl => _productPhotoUrl;
//   String get storeId => _storeId;
//   String get orderId => _orderId;
//   String get userNumber => _userNumber;
//   String get userName => _userName;
//   String get productId => _productId;
//   String get productType => _productType;

//   ///?Setters

//   chnageProductName(String value) {
//     _productName = (value);
//   }

//   chnageProductPrice(String value) {
//     _productPrice = (value);
//   }

//   chnageProductproductPhotoUrl(String value) {
//     _productPhotoUrl = (value);
//   }

//   chnagestoreId(String value) {
//     _storeId = (value);
//   }

//   chnageUserName(String? value) {
//     _userName = (value)!;
//   }

//   chnageUserNumber(String value) {
//     _userNumber = (value);
//   }

//   chnageProductId(String value) {
//     _productId = (value);
//   }

//   chnageProductType(String value) {
//     _productType = (value);
//   }

//   saveOrder(String storeId) {
//     var saveorder = OrderModel(
//       productPhotoUrl: productPhotoUrl,
//       productName: productName,
//       productPrice: productPrice,
//       orderId: uuid.v4(),
//       storeId: storeId,
//       userNumber: userNumber,
//       userName: userName,
//       productId: productId,
//       productType: productType,
//     );
//     firestoreService.storeOrders(saveorder, storeId);
//   }
// }

// ///? CartProvider
//
import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

class CartProvider extends ChangeNotifier {
  final uuid = const Uuid();
  String _productName = '';
  String _productPrice = '';
  String _productPhotoUrl = '';
  String _storeId = '';
  final String _cartId = '';
  String _storeName = '';
  String _productId = '';
  String _productType = '';
  String _city = 'Cairo'; // Default city
  String _description = '';
  double _quantity = 1.0; // Default quantity
  String _storephotoUrl = '';
  double _latitude = 0.0;
  double _longitude = 0.0;
//
  ///? getters
//
  String get productName => _productName;
  String get productPrice => _productPrice;
  String get productPhotoUrl => _productPhotoUrl;
  String get storeId => _storeId;
  String get cartId => _cartId;
  // String get storeNumber => _storeNumber;
  String get storeName => _storeName;
  String get productId => _productId;
  String get productType => _productType;
  String get city => _city;
  String get description => _description;
  double get quantity => _quantity;
  String get storephotoUrl => _storephotoUrl;
  double get latitude => _latitude;
  double get longitude => _longitude;
//
  ///?Setters
//
  chnageProductName(String value) {
    _productName = value;
    notifyListeners();
  }

  chnageProductPrice(String value) {
    _productPrice = value;
    notifyListeners();
  }

  chnageProductPhotoUrl(String value) {
    _productPhotoUrl = value;
    notifyListeners();
  }

  chnagestoreId(String value) {
    _storeId = value;
    notifyListeners();
  }

  chnageStoreName(String? value) {
    _storeName = value ?? '';
    notifyListeners();
  }

  chnageProductId(String value) {
    _productId = value;
    notifyListeners();
  }

//
  chnageProductType(String value) {
    _productType = (value);
    notifyListeners();
  }

  changeCity(String value) {
    _city = value.isNotEmpty ? value : 'Cairo';
    notifyListeners();
  }

  changeDescription(String value) {
    _description = value;
    notifyListeners();
  }

  changeQuantity(double value) {
    _quantity = value > 0 ? value : 1.0;
    notifyListeners();
  }

  changeStorephotoUrl(String value) {
    _storephotoUrl = value;
    notifyListeners();
  }

  changeCoordinates(double lat, double lng) {
    _latitude = lat;
    _longitude = lng;
    notifyListeners();
  }

//
  // Deprecated: this legacy entry point should no longer be used.
  saveCart() {
    // DEPRECATED: Old Firebase cart save - use Riverpod addToCartProvider
    throw UnimplementedError('Use Riverpod addToCartProvider instead');
    // // Validate price format
    // double price;
    // try {
    //   price = double.parse(_productPrice);
    // } catch (e) {
    //   price = 0.0;
    // }
    //
    // var saveCartr = CartModel(
    //   productPhotoUrl: productPhotoUrl,
    //   productName: productName,
    //   productPrice: price,
    //   storeId: storeId,
    //   cartId: uuid.v4(),
    //   storeName: storeName,
    //   productId: productId,
    //   productType: productType,
    //   city: city,
    //   description: description,
    //   quantity: quantity,
    //   storephotoUrl: storephotoUrl,
    //   latitude: latitude,
    //   longitude: longitude,
    //   createdAt: DateTime.now(),
    // );
    // firestoreService.userCart(saveCartr);
    // notifyListeners();
  }

  // Clear all cart data
  clearCart() {
    _productName = '';
    _productPrice = '';
    _productPhotoUrl = '';
    _storeId = '';
    _storeName = '';
    _productId = '';
    _productType = '';
    _city = 'Cairo';
    _description = '';
    _quantity = 1.0;
    _storephotoUrl = '';
    _latitude = 0.0;
    _longitude = 0.0;
    notifyListeners();
  }
}
//
