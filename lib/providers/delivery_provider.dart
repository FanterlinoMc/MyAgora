import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

import '../../helpers/app_logger.dart';
import '../Models/delivery_model.dart';
// import '../Models/multi_order_model.dart'; // Using DeliveryModel instead
import '../helpers/change_notifiiers.dart';

class Delivery with ChangeNotifier {
  // final auth = FirebaseAuth.instance.currentUser;
  final uuid = const Uuid();

  ///?Store + Product
  String _name = '';
  String _city = 'Cairo';
  String _store = '';
  String _description = '';
  String _price = '0.0';
  String _photoUrl = '';
  String _storephotoUrl = '';
  String _productType = '';
  String _storeId = '';
  String _productId = '';
  double _latitude = 0.0;
  double _longitude = 0.0;

  ///?User
  String _userName = '';
  String _userPhone = '';
  String _useraddress = 'Maadi Cairo';
  double _userLat = 30.0444; // Default Cairo latitude
  double _userLgn = 31.2357; // Default Cairo longitude

  ///?Order
  bool _pickUp = false;
  bool _dropOff = false;
  String _orderStatus = 'Pending';
  late final String _orderNumber =
      'ORD-${DateTime.now().millisecondsSinceEpoch}';
  // late String _orderId

  ///?getters
  String get name => _name;
  String get city => _city;
  String get store => _store;
  String get description => _description;
  String get price => _price;
  String get photoUrl => _photoUrl.toString();
  String get storephotoUrl => _storephotoUrl;
  String get productType => _productType;
  String get storeId => _storeId;
  String get productId => _productId;
  double get latitude => _latitude;
  double get longitude => _longitude;

  ///?User
  String get userName => _userName;
  String get userPhone => _userPhone;
  String get useraddress => _useraddress;
  double get userLat => _userLat;
  double get userLgn => _userLgn;

  ///?order
  bool get pickUp => _pickUp;
  bool get dropOff => _dropOff;
  String get orderStatus => _orderStatus;
  String get orderNumber => _orderNumber;
  // bool get _dropOff => _d__orderNumberopOff;

  changeName(String value) {
    _name = value;
  }

  changeCity(String value) {
    _city = value.isNotEmpty ? value : 'Cairo';
    notifyListeners();
  }

  changeStore(String value) {
    _store = value;
  }

  changeDescription(String value) {
    _description = value;
  }

  changePrice(String value) {
    // Convert string price to double if needed
    try {
      double.parse(value);
      _price = value;
    } catch (e) {
      _price = '0.0';
    }
    notifyListeners();
  }

  changPhotoUrl(String value) {
    _photoUrl = value;
  }

  changeStorephotoUrl(String value) {
    _storephotoUrl = value;
  }

  changeProductType(String value) {
    _productType = value;
  }

  changeStoreId(String value) {
    _storeId = value;
  }

  changeProductId(String value) {
    _productId = value;
  }

  changeLatitude(double value) {
    _latitude = value;
  }

  changeLongitude(double value) {
    _longitude = value;
  }

  ///? user

  changeUserName(String value) {
    _userName = value;
  }

  changeUserPhone(String value) {
    _userPhone = value;
  }

  changeUseraddress(String? value) {
    _useraddress = (value?.trim().isEmpty ?? true) ? 'Maadi Cairo' : value!;
    notifyListeners();
  }

  changeUserLat(double value) {
    _userLat = value;
  }

  changeUserLgn(double value) {
    _userLgn = value;
  }

  ///?Order
  changePickUp(bool value) {
    _pickUp = value;
  }

  changeDropOff(bool value) {
    _dropOff = value;
  }

  changeOrderStatus(String value) {
    _orderStatus = value;
  }

  // changeOrderId(String value) {
  // _orderId = value;
  // }

  // setDlivery({String? storesId}) {
  // var setDelivery = DeliveryModel(
  // name: name,
  // city: city,
  // store: store,
  // description: description,
  // price: price,
  // photoUrl: photoUrl,
  // storephotoUrl: storephotoUrl,
  // productType: productType,
  // storeId: storeId,
  // productId: productId,
  // storeLat: latitude,
  // storeLng: longitude,
  // userName: userName,
  // userPhone: userPhone,
  // useraddress: useraddress,
  // userLat: userLat,
  // userLgn: userLgn,
  // pickUp: pickUp,
  // dropOff: dropOff,
  // orderStatus: orderStatus,
  // orderNumber: orderNumber);
  // firestoreService.setDelivery(setDelivery);
  //   firestoreService.storeOrders(setDelivery,storesId!);
  // firestoreService.userOrders(setDelivery);
  // }

  // setStoreOrders({String? storesId}) {
  // var setDelivery = DeliveryModel(
  // name: name,
  // city: city,
  // store: store,
  // description: description,
  // price: price,
  // photoUrl: photoUrl,
  // storephotoUrl: storephotoUrl,
  // productType: productType,
  // storeId: storeId,
  // productId: productId,
  // storeLat: latitude,
  // storeLng: longitude,
  // userName: userName,
  // userPhone: userPhone,
  // useraddress: useraddress,
  // userLat: userLat,
  // userLgn: userLgn,
  // pickUp: pickUp,
  // dropOff: dropOff,
  // orderStatus: orderStatus,
  // orderNumber: orderNumber);
  //  firestoreService.setDelivery(setDelivery);
  // firestoreService.storeOrders(setDelivery, storesId!);
  //firestoreService.userOrders(setDelivery);
  // }

  Future<bool> placeOrder({required String storeId}) async {
    try {
      // Validate required fields
      if (_userName.isEmpty || _userPhone.isEmpty || _useraddress.isEmpty) {
        throw Exception('Please fill in all required fields');
      }

      if (_userLat == 0.0 || _userLgn == 0.0) {
        throw Exception('Please select a valid delivery address');
      }

      final orderDate = DateTime.now();

      var orderData = DeliveryModel(
        name: _name,
        city: _city,
        store: _store,
        description: _description,
        price: double.tryParse(_price) ?? 0.0,
        photoUrl: _photoUrl,
        storephotoUrl: _storephotoUrl,
        productType: _productType,
        storeId: storeId,
        productId: _productId,
        storeLat: _latitude,
        storeLng: _longitude,
        userName: _userName,
        userPhone: _userPhone,
        useraddress: _useraddress,
        userLat: _userLat,
        userLgn: _userLgn,
        pickUp: false,
        dropOff: false,
        orderStatus: 'Pending',
        orderNumber: _orderNumber,
        isOrderPlaced: true,
        orderDate: orderDate,
      );

      // Store order in multiple collections atomically
      await Future.wait([
        firestoreService.setDelivery(orderData),
        firestoreService.storeOrders(orderData, storeId),
        firestoreService.userOrders(orderData),
      ]);

      _clearOrderData();
      return true;
    } catch (e) {
      AppLogger.debug('Error placing order: $e');
      rethrow;
    }
  }

//
  /// Places multiple products as a single order
  Future<bool> placeMultipleOrders({
    required String userId,
    required String sharedOrderNumber,
    required List<Map<String, dynamic>> products,
  }) async {
    final orderDate = DateTime.now();
    try {
      // Initialize required fields with default values if not set
      if (!_isInitialized()) {
        _initializeDefaultValues();
      }
      // Debug logging
      AppLogger.debug('DEBUG: placeMultipleOrders called with:');
      AppLogger.debug('  userId: $userId');
      AppLogger.debug('  sharedOrderNumber: $sharedOrderNumber');
      AppLogger.debug('  products count: ${products.length}');
      AppLogger.debug('  _userName: $_userName');
      AppLogger.debug('  _userPhone: $_userPhone');
      AppLogger.debug('  _useraddress: $_useraddress');
      AppLogger.debug('  _city: $_city');

      // Validate userId parameter
      if (userId.isEmpty) {
        throw Exception('User ID is empty - user must be authenticated');
      }

      // Validate shared order number
      if (sharedOrderNumber.isEmpty) {
        throw Exception('Order number is empty');
      }

      // Validate user data
      if (_userName.isEmpty) {
        throw Exception('User name is empty');
      }
      if (_userPhone.isEmpty) {
        throw Exception('User phone is empty');
      }
      if (_useraddress.trim().isEmpty) {
        throw Exception('Please provide a delivery address');
      }
      // City validation is now handled by _initializeDefaultValues()

      // Validate products list
      if (products.isEmpty) {
        throw Exception('No products in cart');
      }

      // Convert cart products to OrderItem objects
      final List<OrderItem> orderItems = products.map((product) {
        // Extract and validate required fields
        final storeId = product['storeId']?.toString() ?? '';
        final productId = product['productId']?.toString() ?? '';
        final productName = product['productName'] ?? product['name'] ?? '';
        final price = product['productPrice']?.toString() ??
            product['price']?.toString() ??
            '0';

        // Validate required fields
        if (storeId.isEmpty) {
          throw Exception(
              'Product is missing storeId: ${productName.isEmpty ? 'Unknown' : productName}');
        }
        if (productId.isEmpty) {
          throw Exception(
              'Product is missing productId: ${productName.isEmpty ? 'Unknown' : productName}');
        }
        if (productName.isEmpty) {
          throw Exception('Product name is missing for product ID: $productId');
        }
        if (double.tryParse(price) == null) {
          throw Exception('Invalid price format for product: $productName');
        }

        // Convert coordinates
        double lat = (product['latitude'] is num)
            ? (product['latitude'] as num).toDouble()
            : (product['lattitude'] is num)
                ? (product['lattitude'] as num).toDouble()
                : 0.0;
        double lng = (product['longitude'] is num)
            ? (product['longitude'] as num).toDouble()
            : 0.0;

        return OrderItem(
          productId: productId,
          productName: product['productName'] ?? product['name'] ?? '',
          description: product['description'] ?? '',
          price: double.parse(price),
          photoUrl: product['productPhotoUrl'] ?? product['photoUrl'] ?? '',
          productType: product['productType'] ?? '',
          storeId: storeId,
          storeName: product['storeName'] ?? '',
          storephotoUrl: product['storephotoUrl'] ?? '',
          storeLat: lat,
          storeLng: lng,
        );
      }).toList();

      // Total amount is calculated automatically in DeliveryModel.multiProduct constructor

      // Create multi-product delivery model
      final multiOrder = DeliveryModel.multiProduct(
          items: orderItems,
          userName: _userName,
          userPhone: _userPhone,
          useraddress: _useraddress,
          userLat: _userLat,
          userLgn: _userLgn,
          city: _city,
          orderStatus: 'Pending',
          orderNumber: sharedOrderNumber,
          isOrderPlaced: true,
          pickUp: false,
          dropOff: false,
          orderDate: orderDate);

      // Place the multi-order using FirestoreService
      final success = await firestoreService.placeMultiOrder(multiOrder);

      if (success) {
        _clearOrderData();
      }

      return success;
    } catch (e) {
      AppLogger.debug('Error placing multiple orders: $e');
      rethrow;
    }
  }

  void _clearOrderData() {
    _userName = '';
    _userPhone = '';
    _useraddress = '';
    _pickUp = false;
    _dropOff = false;
    notifyListeners();
  }

  bool _isInitialized() {
    try {
      return _city.isNotEmpty && _useraddress.isNotEmpty;
    } catch (e) {
      return false;
    }
  }

  void _initializeDefaultValues() {
    // Set default city if not initialized
    if (!_isFieldInitialized(() => _city)) {
      _city = 'Cairo';
    }

    // Set default coordinates if not initialized
    if (!_isFieldInitialized(() => _userLat)) {
      _userLat = 30.0444; // Default Cairo latitude
    }
    if (!_isFieldInitialized(() => _userLgn)) {
      _userLgn = 31.2357; // Default Cairo longitude
    }

    // Set default order status if not initialized
    if (!_isFieldInitialized(() => _orderStatus)) {
      _orderStatus = 'Pending';
    }

    // Set default address if not initialized or empty
    if (!_isFieldInitialized(() => _useraddress) ||
        _useraddress.trim().isEmpty) {
      _useraddress = 'Maadi Cairo';
    }

    notifyListeners();
  }

  bool _isFieldInitialized(Function fieldGetter) {
    try {
      final value = fieldGetter();
      return value != null;
    } catch (e) {
      return false;
    }
  }
}


