import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:location/location.dart';

import '../helpers/app_logger.dart';
import '../services/geocoding/address_geocoder.dart';

/// Where the customer's end of the delivery distance came from.
///
/// Since the CTO's "typed street re-locates" decision (2026-09-17) the checkout
/// treats both alike once the shopper edits the address text: the point is
/// dropped and the typed address looked up again, so a fee is never priced
/// against a spot the text no longer describes. The source still decides the
/// fee row's footnote ("from your current location").
enum CustomerLocationSource { none, device, search }

/// Why the customer's location is unknown, as a code the screen words in the
/// reader's language.
///
/// This used to be a hard-coded Arabic string on the notifier, so English
/// readers were told what went wrong in Arabic.
enum DeliveryLocationIssue {
  /// A lookup ran and found nothing for the typed text.
  addressNotFound,

  /// There is no address lookup to ask on this platform or key. On the web
  /// build this is the state until the Geocoding API is enabled; see
  /// `lib/services/geocoding/address_geocoder.dart`.
  lookupUnavailable,

  /// The lookup was asked and failed — network or quota.
  lookupFailed,

  /// The shopper, or the browser, refused the location permission.
  locationDenied,

  /// Location services are switched off on the device.
  locationServicesOff,

  /// A location was asked for and did not arrive.
  locationFailed,
}

class DeliveryFeeNotifier extends ChangeNotifier {
  double? _storeLat;
  double? _storeLng;
  double? _customerLat;
  double? _customerLng;
  String? _customerAddressAr;
  String? _customerAddressInput;
  CustomerLocationSource _source = CustomerLocationSource.none;

  DeliveryLocationIssue? _issue;
  bool _isLoading = false;
  bool _isUpdatingLocation = false;
  StreamSubscription<LocationData>? _locationSubscription;

  /// Incremented by every search. A result is applied only if no newer
  /// search has started since — the address field searches on each pause in
  /// typing, and an answer for "Zamal" must not land after one for
  /// "Zamalek, Cairo".
  int _searchSeq = 0;

  double get storeLat => _storeLat ?? 0;
  double get storeLng => _storeLng ?? 0;
  double get customerLat => _customerLat ?? 0;
  double get customerLng => _customerLng ?? 0;

  /// A readable address for the customer's location, when one is known.
  ///
  /// Named for its history (the geocoder was asked for Arabic); it now holds
  /// the address in the reader's language. Null when there is none — never a
  /// placeholder, which checkout would otherwise write into the address field.
  String? get customerAddressAr => _customerAddressAr;
  String? get customerAddressInput => _customerAddressInput;
  CustomerLocationSource get locationSource => _source;

  DeliveryLocationIssue? get issue => _issue;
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

  /// Locates a typed address and, if found, uses it as the customer's end.
  ///
  /// On failure the customer's coordinates are cleared rather than kept: they
  /// belonged to different text, and a fee priced from them would be a fee
  /// for somewhere the shopper did not ask to be delivered.
  Future<void> setCustomerAddressBySearch(
    String address, {
    required String languageCode,
  }) async {
    final seq = ++_searchSeq;
    _issue = null;
    _isLoading = true;
    _customerAddressInput = address;
    notifyListeners();

    final result = await geocodeAddress(address, languageCode: languageCode);
    if (seq != _searchSeq) return; // A newer search owns the state now.

    final point = result.value;
    if (point != null) {
      _customerLat = point.latitude;
      _customerLng = point.longitude;
      _source = CustomerLocationSource.search;
      // The shopper's own words are the address. The geocoder's rewording of
      // them is not written back over what they typed.
      _customerAddressAr = address;
      _issue = null;
    } else {
      _customerLat = null;
      _customerLng = null;
      _customerAddressAr = null;
      _source = CustomerLocationSource.none;
      _issue = switch (result.failure) {
        GeocodeFailure.notFound => DeliveryLocationIssue.addressNotFound,
        GeocodeFailure.unavailable => DeliveryLocationIssue.lookupUnavailable,
        _ => DeliveryLocationIssue.lookupFailed,
      };
    }
    _isLoading = false;
    notifyListeners();
  }

  /// Gets the device's location and uses it as the customer's end.
  ///
  /// Returns true when coordinates arrived, which is what prices delivery.
  /// A readable address for them is a separate, optional lookup: when it
  /// fails the fix still stands, [customerAddressAr] stays null, and the
  /// checkout asks the shopper to type the street rather than inventing one.
  Future<bool> getCurrentLocation({required String languageCode}) async {
    if (_isUpdatingLocation) return false;
    _isUpdatingLocation = true;
    // A search still in flight would otherwise land after this fix and
    // overwrite it.
    _searchSeq++;
    _issue = null;
    _isLoading = true;
    notifyListeners();

    try {
      final location = Location();

      if (!kIsWeb) {
        var serviceEnabled = await location.serviceEnabled();
        if (!serviceEnabled) {
          serviceEnabled = await location.requestService();
          if (!serviceEnabled) {
            return _locationFailed(DeliveryLocationIssue.locationServicesOff);
          }
        }

        var permission = await location.hasPermission();
        if (permission == PermissionStatus.denied) {
          permission = await location.requestPermission();
        }
        if (permission != PermissionStatus.granted &&
            permission != PermissionStatus.grantedLimited) {
          return _locationFailed(DeliveryLocationIssue.locationDenied);
        }
      }

      // On the web, `getLocation` is what raises the browser's permission
      // prompt, and a refusal arrives as an error from it.
      final data = await location.getLocation().timeout(
            const Duration(seconds: 10),
            onTimeout: () =>
                throw TimeoutException('Location request timed out'),
          );
      final lat = data.latitude;
      final lng = data.longitude;
      if (lat == null || lng == null) {
        return _locationFailed(DeliveryLocationIssue.locationFailed);
      }

      _customerLat = lat;
      _customerLng = lng;
      _source = CustomerLocationSource.device;
      notifyListeners();

      final address = await reverseGeocode(
        GeoPoint(lat, lng),
        languageCode: languageCode,
      );
      _customerAddressAr = address.value;
      _customerAddressInput = address.value;

      if (!kIsWeb) _followDevice(location);

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (error) {
      AppLogger.debug('Location error: $error');
      final text = error.toString().toLowerCase();
      return _locationFailed(
        text.contains('denied') || text.contains('permission')
            ? DeliveryLocationIssue.locationDenied
            : DeliveryLocationIssue.locationFailed,
      );
    } finally {
      _isUpdatingLocation = false;
    }
  }

  bool _locationFailed(DeliveryLocationIssue issue) {
    _issue = issue;
    _isLoading = false;
    notifyListeners();
    return false;
  }

  /// Keeps the fix current while the device settles, then stops.
  void _followDevice(Location location) {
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
          (event) {
            final lat = event.latitude;
            final lng = event.longitude;
            // Only while the device is still the source: once the shopper has
            // located a typed address, the device must not drag it back.
            if (lat != null &&
                lng != null &&
                _source == CustomerLocationSource.device) {
              _customerLat = lat;
              _customerLng = lng;
              notifyListeners();
            }
          },
          onError: (error) => AppLogger.debug('Location listen error: $error'),
        );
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

  // The fee is whole pounds (see [calculateDeliveryFee]). No caller today.
  String get formattedDeliveryFee => '${deliveryFee.toStringAsFixed(0)} EGP';

  void setCustomerLocation(double latitude, double longitude) {
    _customerLat = latitude;
    _customerLng = longitude;
    _source = CustomerLocationSource.device;
    notifyListeners();
  }

  /// Forgets the customer's end — coordinates, address and any issue about
  /// them. The store's end stays.
  ///
  /// [DeliveryLocationIssue.lookupUnavailable] is kept: it is a fact about the
  /// platform, not about the text, and the address field calls this on every
  /// edit — clearing it would flicker the step's note between "add your
  /// address" and "lookup unavailable" at each keystroke.
  void clearLocation() {
    _searchSeq++;
    _customerLat = null;
    _customerLng = null;
    _customerAddressAr = null;
    _customerAddressInput = null;
    _source = CustomerLocationSource.none;
    if (_issue != DeliveryLocationIssue.lookupUnavailable) _issue = null;
    _isLoading = false;
    _locationSubscription?.cancel();
    notifyListeners();
  }

  /// Records typed text without looking it up. Coordinates, if any, stay.
  void setManualAddress(String address) {
    _customerAddressInput = address;
    _customerAddressAr = address;
    _issue = null;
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

/// The delivery fee in whole pounds: 5 EGP per straight-line km, no base,
/// rounded to the nearest 1 EGP with halves up (12.5 -> 13, 12.49 -> 12).
///
/// Must match the server's `public.marketplace_delivery_fee_egp`,
/// `round((km * 5.0)::numeric)` (20260918_checkout_rounding_location.sql).
/// Dart's `roundToDouble` breaks ties away from zero, as Postgres'
/// `round(numeric)` does, and a fee is never negative. Change both together.
/// The distance itself stays unrounded.
double calculateDeliveryFee(double distanceKm) {
  const baseFee = 0.0;
  const perKmFee = 5.0;
  return (baseFee + distanceKm * perKmFee).roundToDouble();
}

// Add a Riverpod provider
final deliveryFeeProvider = ChangeNotifierProvider<DeliveryFeeNotifier>((ref) {
  return DeliveryFeeNotifier();
});
