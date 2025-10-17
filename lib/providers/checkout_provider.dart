import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../Data/firestore_service.dart';
import '../Models/delivery_model.dart';
import '../helpers/app_logger.dart';

class CheckoutProvider extends ChangeNotifier {
  // Form Controllers
  final nameController = TextEditingController();
  final phoneController = TextEditingController();
  final addressController = TextEditingController();
  final cardNumberController = TextEditingController();
  final expiryDateController = TextEditingController();
  final cvcController = TextEditingController();

  // State variables
  bool saveCardData = false;
  String selectedAddress = '';
  List<bool> expansionStates = [true, false, false, false];
  String? error;
  bool isLoading = false;

  // Map related state
  LatLng? selectedLocation;
  double storeLat = 0.0;
  double storeLng = 0.0;

  void setSaveCardData(bool value) {
    saveCardData = value;
    notifyListeners();
  }

  void handlePanelExpansion(int index) {
    for (int i = 0; i < expansionStates.length; i++) {
      expansionStates[i] = i == index;
    }
    notifyListeners();
  }

  void handlePanelSnap(int index) {
    if (expansionStates[index]) {
      expansionStates[index] = false;
    } else {
      for (int i = 0; i < expansionStates.length; i++) {
        expansionStates[i] = false;
      }
      expansionStates[index] = true;
    }
    notifyListeners();
  }

  void handleNextPanel(int currentIndex) {
    if (currentIndex < expansionStates.length - 1) {
      handlePanelSnap(currentIndex + 1);
    }
  }

  Future<void> getCurrentLocation() async {
    try {
      isLoading = true;
      notifyListeners();

      final position = await Geolocator.getCurrentPosition();
      selectedLocation = LatLng(position.latitude, position.longitude);
      await getAddressFromLatLng(selectedLocation!);

      isLoading = false;
      notifyListeners();
    } catch (e) {
      error = 'Error getting location: $e';
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> getAddressFromLatLng(LatLng latLng) async {
    try {
      List<Placemark> placemarks = await placemarkFromCoordinates(
        latLng.latitude,
        latLng.longitude,
      );

      if (placemarks.isNotEmpty) {
        Placemark place = placemarks[0];
        selectedAddress =
            '${place.street}, ${place.subLocality}, ${place.locality}, ${place.administrativeArea}, ${place.country}';
        addressController.text = selectedAddress;
        notifyListeners();
      }
    } catch (e) {
      error = 'Error getting address: $e';
      selectedAddress = 'Address not found';
      notifyListeners();
    }
  }

  Future<void> updateLocationFromMap(LatLng location, String address) async {
    selectedLocation = location;
    selectedAddress = address;
    addressController.text = address;
    notifyListeners();
  }

  void setStoreLocation(double lat, double lng) {
    storeLat = lat;
    storeLng = lng;
    notifyListeners();
  }

  /// Save the entire order (single product or multiple items)
  Future<bool> saveOrder({
    required List<Map<String, dynamic>> items,
    required double deliveryFee,
    required String deliveryAddress,
    required double customerLat,
    required double customerLng,
  }) async {
    try {
      isLoading = true;
      error = null;
      notifyListeners();

      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        throw Exception('User not authenticated');
      }

      final firestoreService = FirestoreService();
      final orderDate = DateTime.now();
      final orderNumber = 'ORD-${DateTime.now().millisecondsSinceEpoch}';

      if (items.length == 1) {
        // Single product order
        await _saveSingleProductOrder(
          firestoreService,
          items.first,
          deliveryFee,
          deliveryAddress,
          customerLat,
          customerLng,
          orderNumber,
          orderDate,
          user.uid,
        );
      } else {
        // Multiple items order
        await _saveMultipleItemsOrder(
          firestoreService,
          items,
          deliveryFee,
          deliveryAddress,
          customerLat,
          customerLng,
          orderNumber,
          orderDate,
          user.uid,
        );
      }

      isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      AppLogger.debug('Error saving order: $e');
      error = 'Failed to save order: ${e.toString()}';
      isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Save single product order
  Future<void> _saveSingleProductOrder(
    FirestoreService firestoreService,
    Map<String, dynamic> product,
    double deliveryFee,
    String deliveryAddress,
    double customerLat,
    double customerLng,
    String orderNumber,
    DateTime orderDate,
    String userId,
  ) async {
    final productPrice = double.tryParse(product['productPrice']?.toString() ??
            product['price']?.toString() ??
            '0') ??
        0.0;
    final totalAmount = productPrice + deliveryFee;

    final orderData = DeliveryModel(
      name: product['productName'] ?? product['name'] ?? '',
      city: product['city'] ?? 'Cairo',
      store: product['storeName'] ?? 'Unknown Store',
      description: product['description'] ?? '',
      price: totalAmount,
      photoUrl: product['productPhotoUrl'] ?? product['photoUrl'] ?? '',
      storephotoUrl: product['storephotoUrl'] ?? '',
      productType: product['productType'] ?? '',
      storeId: product['storeId'] ?? '',
      productId: product['productId'] ?? '',
      storeLat: product['latitude'] ?? 0.0,
      storeLng: product['longitude'] ?? 0.0,
      userName: nameController.text,
      userPhone: phoneController.text,
      useraddress: deliveryAddress,
      userLat: customerLat,
      userLgn: customerLng,
      pickUp: false,
      dropOff: false,
      orderStatus: 'Pending',
      orderNumber: orderNumber,
      isOrderPlaced: true,
      orderDate: orderDate,
    );

    // Save to multiple collections
    await Future.wait([
      firestoreService.setDelivery(orderData),
      firestoreService.storeOrders(orderData, product['storeId'] ?? ''),
      firestoreService.userOrders(orderData),
    ]);
  }

  /// Save multiple items order
  Future<void> _saveMultipleItemsOrder(
    FirestoreService firestoreService,
    List<Map<String, dynamic>> items,
    double deliveryFee,
    String deliveryAddress,
    double customerLat,
    double customerLng,
    String orderNumber,
    DateTime orderDate,
    String userId,
  ) async {
    // Calculate total amount
    double totalAmount = 0.0;
    for (var item in items) {
      final price = double.tryParse(item['productPrice']?.toString() ??
              item['price']?.toString() ??
              '0') ??
          0.0;
      totalAmount += price;
    }
    totalAmount += deliveryFee;

    // Create order items
    final orderItems = items
        .map((item) => OrderItem(
              productId: item['productId'] ?? '',
              productName: item['productName'] ?? item['name'] ?? '',
              price: double.tryParse(item['productPrice']?.toString() ??
                      item['price']?.toString() ??
                      '0') ??
                  0.0,
              storeId: item['storeId'] ?? '',
              storeName: item['storeName'] ?? '',
              photoUrl: item['productPhotoUrl'] ?? item['photoUrl'] ?? '',
              description: item['description'] ?? '',
              productType: item['productType'] ?? '',
              storephotoUrl: item['storephotoUrl'] ?? '',
              storeLat: item['latitude'] ?? 0.0,
              storeLng: item['longitude'] ?? 0.0,
            ))
        .toList();

    // Create multi-product order
    final multiOrder = DeliveryModel.multiProduct(
      items: orderItems,
      userName: nameController.text,
      userPhone: phoneController.text,
      useraddress: deliveryAddress,
      userLat: customerLat,
      userLgn: customerLng,
      city: 'Cairo',
      pickUp: false,
      dropOff: false,
      orderStatus: 'Pending',
      orderDate: orderDate,
      orderNumber: orderNumber,
    );

    // Save multi-product order
    await firestoreService.placeMultiOrder(multiOrder);
  }

  /// Clear form data after successful order
  void clearForm() {
    nameController.clear();
    phoneController.clear();
    addressController.clear();
    cardNumberController.clear();
    expiryDateController.clear();
    cvcController.clear();
    selectedAddress = '';
    selectedLocation = null;
    error = null;
    notifyListeners();
  }

  @override
  void dispose() {
    nameController.dispose();
    phoneController.dispose();
    addressController.dispose();
    cardNumberController.dispose();
    expiryDateController.dispose();
    cvcController.dispose();
    super.dispose();
  }
}
