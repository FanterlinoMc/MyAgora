// Android and iOS: the platform geocoder, through `package:geocoding`. No key.
//
// Selected by the conditional import in `address_geocoder.dart`; the web build
// never compiles this file.

import 'package:flutter/services.dart' show MissingPluginException;
import 'package:geocoding/geocoding.dart' as geocoding;

import '../../helpers/app_logger.dart';
import 'geocode_types.dart';

/// The platform's locale identifier for [languageCode], anchored to Egypt so
/// a bare street name resolves against Egyptian places first.
String _localeFor(String languageCode) => '${languageCode}_EG';

Future<void> _setLocale(String languageCode) async {
  try {
    await geocoding.setLocaleIdentifier(_localeFor(languageCode));
  } catch (_) {
    // A locale the platform will not take is not a reason to fail the lookup;
    // the device default is still a usable answer.
  }
}

Future<GeocodeResult<GeoPoint>> geocodeAddress(
  String address, {
  required String languageCode,
}) async {
  try {
    await _setLocale(languageCode);
    final locations = await geocoding.locationFromAddress(address);
    if (locations.isEmpty) {
      return const GeocodeResult<GeoPoint>.failed(GeocodeFailure.notFound);
    }
    final first = locations.first;
    return GeocodeResult<GeoPoint>.found(
      GeoPoint(first.latitude, first.longitude),
    );
  } on geocoding.NoResultFoundException {
    return const GeocodeResult<GeoPoint>.failed(GeocodeFailure.notFound);
  } on MissingPluginException {
    return const GeocodeResult<GeoPoint>.failed(GeocodeFailure.unavailable);
  } catch (error) {
    AppLogger.warning('Geocoding "$address" failed: $error');
    return const GeocodeResult<GeoPoint>.failed(GeocodeFailure.failed);
  }
}

Future<GeocodeResult<String>> reverseGeocode(
  GeoPoint point, {
  required String languageCode,
}) async {
  try {
    await _setLocale(languageCode);
    final placemarks = await geocoding.placemarkFromCoordinates(
      point.latitude,
      point.longitude,
    );
    if (placemarks.isEmpty) {
      return const GeocodeResult<String>.failed(GeocodeFailure.notFound);
    }

    final place = placemarks.firstWhere(
      (p) => p.isoCountryCode == 'EG',
      orElse: () => placemarks.first,
    );
    // Street first, then the neighbourhood and city a courier navigates by.
    // The country is left off: every store on this marketplace is in Egypt,
    // and "Egypt" on a delivery label is noise.
    final line = joinAddressParts(<String?>[
      place.street,
      place.thoroughfare,
      place.subLocality,
      place.locality,
      place.administrativeArea,
    ]);
    return line.isEmpty
        ? const GeocodeResult<String>.failed(GeocodeFailure.notFound)
        : GeocodeResult<String>.found(line);
  } on geocoding.NoResultFoundException {
    return const GeocodeResult<String>.failed(GeocodeFailure.notFound);
  } on MissingPluginException {
    return const GeocodeResult<String>.failed(GeocodeFailure.unavailable);
  } catch (error) {
    AppLogger.warning('Reverse geocoding failed: $error');
    return const GeocodeResult<String>.failed(GeocodeFailure.failed);
  }
}
