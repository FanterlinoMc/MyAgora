import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geocoding/geocoding.dart' as geocoding;
import 'package:location/location.dart';

import '../helpers/app_logger.dart';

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
  bool _isUpdatingLocation = false;
  StreamSubscription<LocationData>? _locationSubscription;

  double get storeLat => _storeLat ?? 0;
  double get storeLng => _storeLng ?? 0;
  double get customerLat => _customerLat ?? 0;
  double get customerLng => _customerLng ?? 0;
  String? get customerAddressAr => _customerAddressAr;
  String? get customerAddressInput => _customerAddressInput;

  // Add getters
  String? get error => _error;
  bool get isLoading => _isLoading;

  @override
  void dispose() {
    _locationSubscription?.cancel();
    super.dispose();
  }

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
      List<geocoding.Location> locations = await geocoding.locationFromAddress(
        address,
        // Set locale to Egypt/Arabic
      );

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

  /// Get user's current location and calculate delivery fee
  Future<bool> getCurrentLocation() async {
    if (_isUpdatingLocation) return false;
    _isUpdatingLocation = true;
    _error = null;
    _isLoading = true;
    notifyListeners();

    try {
      Location location = Location();

      // Special handling for web platform
      if (kIsWeb) {
        try {
          // Get initial location with a timeout
          final locationData = await location.getLocation().timeout(
                const Duration(seconds: 10),
                onTimeout: () =>
                    throw TimeoutException('Location request timed out'),
              );
          if (locationData.latitude != null && locationData.longitude != null) {
            _updateLocation(locationData.latitude!, locationData.longitude!);
            _isLoading = false;
            notifyListeners();
            return true;
          }
          _error = 'فشل في الحصول على الموقع';
          _isLoading = false;
          notifyListeners();
          return false;
        } catch (e) {
          AppLogger.debug('Web location error: $e');
          _error = 'فشل في الحصول على الموقع';
          _isLoading = false;
          notifyListeners();
          return false;
        }
      }

      // Mobile platform handling
      bool serviceEnabled = await location.serviceEnabled();
      if (!serviceEnabled) {
        serviceEnabled = await location.requestService();
        if (!serviceEnabled) {
          AppLogger.debug('Location services are disabled');
          _error = 'خدمات الموقع معطلة';
          _isLoading = false;
          notifyListeners();
          return false;
        }
      }

      PermissionStatus permission = await location.hasPermission();
      if (permission == PermissionStatus.denied) {
        permission = await location.requestPermission();
        if (permission != PermissionStatus.granted) {
          AppLogger.debug('Location permissions are denied');
          _error = 'تم رفض إذن الموقع';
          _isLoading = false;
          notifyListeners();
          return false;
        }
      }

      // Get initial location with timeout
      final locationData = await location.getLocation().timeout(
            const Duration(seconds: 10),
            onTimeout: () =>
                throw TimeoutException('Location request timed out'),
          );

      if (locationData.latitude != null && locationData.longitude != null) {
        _updateLocation(locationData.latitude!, locationData.longitude!);

        // Get Arabic address for current location
        _customerAddressAr = await getArabicAddress(
            locationData.latitude!, locationData.longitude!);
      }

      // Setup location change subscription with error handling
      _locationSubscription?.cancel();
      _locationSubscription = location.onLocationChanged
          .handleError((error) {
            AppLogger.debug('Location subscription error: $error');
            _locationSubscription?.cancel();
          })
          .timeout(
            const Duration(seconds: 5),
            onTimeout: (sink) => sink.addError('Location update timed out'),
          )
          .listen(
            (LocationData event) {
              if (event.latitude != null && event.longitude != null) {
                _updateLocation(event.latitude!, event.longitude!);
              }
            },
            onError: (error) {
              AppLogger.debug('Location listen error: $error');
            },
          );

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      AppLogger.debug('Location error: $e');
      _error = 'حدث خطأ في الحصول على الموقع';
      _isLoading = false;
      notifyListeners();
      return false;
    } finally {
      _isUpdatingLocation = false;
    }
  }

  void _updateLocation(double lat, double lng) {
    _customerLat = lat;
    _customerLng = lng;
    notifyListeners();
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

  // Clear location data
  void clearLocation() {
    _customerLat = null;
    _customerLng = null;
    _customerAddressAr = null;
    _customerAddressInput = null;
    _error = null;
    _locationSubscription?.cancel();
    notifyListeners();
  }

  /// Set manual address without geocoding
  void setManualAddress(String address) {
    _customerAddressInput = address;
    _customerAddressAr = address;
    _error = null;
    // Keep existing coordinates if available, otherwise set to null
    if (_customerLat == null || _customerLng == null) {
      _customerLat = null;
      _customerLng = null;
    }
    notifyListeners();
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
    List<geocoding.Placemark> placemarks =
        await geocoding.placemarkFromCoordinates(
      lat,
      lng,
    );

    if (placemarks.isEmpty) {
      return 'العنوان غير متوفر';
    }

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
    ].where((e) => e != null && e.toString().isNotEmpty).join(', ');
  } catch (e) {
    return 'العنوان غير متوفر';
  }
}

// Add a Riverpod provider
final deliveryFeeProvider = ChangeNotifierProvider<DeliveryFeeNotifier>((ref) {
  return DeliveryFeeNotifier();
});


