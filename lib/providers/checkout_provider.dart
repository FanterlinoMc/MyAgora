import 'package:flutter/material.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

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







