import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geocoding/geocoding.dart';

class DeliveryFeeNotifier extends ChangeNotifier {
  double? _storeLat;
  double? _storeLng;
  double? _customerLat;
  double? _customerLng;
  String? _customerAddressAr;
  String? _customerAddressInput;

  // Add new properties for delivery fee status
  String? _error;
  bool _isLoading = false;

  double get storeLat => _storeLat ?? 0;
  double get storeLng => _storeLng ?? 0;
  double get customerLat => _customerLat ?? 0;
  double get customerLng => _customerLng ?? 0;
  String? get customerAddressAr => _customerAddressAr;
  String? get customerAddressInput => _customerAddressInput;

  // Add getters
  String? get error => _error;
  bool get isLoading => _isLoading;

  void setStoreLocation(double lat, double lng) {
    _storeLat = lat;
    _storeLng = lng;
    notifyListeners();
  }

  /// Sets customer address from search input and calculates delivery fee
  Future<void> setCustomerAddressBySearch(String address) async {
    _error = null;
    _isLoading = true;
    _customerAddressInput = address;
    notifyListeners();

    try {
      // Get coordinates from address
      List<Location> locations = await locationFromAddress(
        address,
        // Set locale to Egypt/Arabic
      );
//13th Street. 47 W 13th St, New York13
      if (locations.isNotEmpty) {
        _customerLat = locations.first.latitude;
        _customerLng = locations.first.longitude;

        // Get formatted Arabic address
        _customerAddressAr =
            await getArabicAddress(_customerLat!, _customerLng!);

        // Calculate distance and fee
        final distance = distanceKm;
        final fee = deliveryFee;

        _error = null;
      } else {
        _error = 'لم يتم العثور على العنوان'; // Address not found
      }
    } catch (e) {
      _error = 'حدث خطأ في العثور على العنوان'; // Error finding address
      _customerAddressAr = null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Get distance in kilometers
  double get distanceKm {
    if (_storeLat == null ||
        _storeLng == null ||
        _customerLat == null ||
        _customerLng == null) {
      return 0.0;
    }
    return calculateDistanceKm(
        _storeLat!, _storeLng!, _customerLat!, _customerLng!);
  }

  // Calculate delivery fee based on distance
  double get deliveryFee => calculateDeliveryFee(distanceKm);

  // Format the delivery fee as a string with currency
  String get formattedDeliveryFee => '${deliveryFee.toStringAsFixed(2)} EGP';

  void setCustomerLocation(double latitude, double longitude) {
    _customerLat = latitude;
    _customerLng = longitude;
    notifyListeners(); // Important: Notify listeners that the state has changed
  }
}

// Haversine formula
double calculateDistanceKm(double lat1, double lon1, double lat2, double lon2) {
  const earthRadius = 6371; // in kilometers
  final dLat = _deg2rad(lat2 - lat1);
  final dLon = _deg2rad(lon2 - lon1);
  final a = sin(dLat / 2) * sin(dLat / 2) +
      cos(_deg2rad(lat1)) * cos(_deg2rad(lat2)) * sin(dLon / 2) * sin(dLon / 2);
  final c = 2 * atan2(sqrt(a), sqrt(1 - a));
  return earthRadius * c;
}

double _deg2rad(double deg) => deg * (pi / 180);

double calculateDeliveryFee(double distanceKm) {
  const baseFee = 0.0;
  const perKmFee = 5.0;
  return baseFee + (distanceKm * perKmFee);
}

Future<String> getArabicAddress(double lat, double lng) async {
  try {
    List<Placemark> placemarks = await placemarkFromCoordinates(
      lat,
      lng,
      // Arabic
    );
    final egyptPlacemark = placemarks.firstWhere(
      (p) =>
          (p.country?.contains('مصر') ?? false) || (p.isoCountryCode == 'EG'),
      orElse: () => placemarks.first,
    );
    return [
      egyptPlacemark.street,
      egyptPlacemark.subLocality,
      egyptPlacemark.locality,
      egyptPlacemark.administrativeArea,
      egyptPlacemark.country
    ].where((e) => e != null && e.isNotEmpty).join(', ');
  } catch (e) {
    return 'العنوان غير متوفر';
  }
}

// Add a Riverpod provider
final deliveryFeeProvider = ChangeNotifierProvider<DeliveryFeeNotifier>((ref) {
  return DeliveryFeeNotifier();
});
