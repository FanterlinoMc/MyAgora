// Turning a typed address into a point, and a point back into a line of text.
//
// WHY THERE ARE TWO IMPLEMENTATIONS. `package:geocoding` ships Android and iOS
// implementations only. On the web build every call failed — its platform
// instance is absent there — and `DeliveryFeeNotifier` swallowed the failure.
// So on myagoraz.web.app a typed address has never produced a delivery fee,
// and "Use my location" never filled the address field. The web half uses the
// Google Maps JavaScript geocoder that `web/index.html` already loads.
//
// ⚠️ THE WEB KEY IS NOT YET ALLOWED TO GEOCODE. Tested on the live site on
// 2026-09-11: every forward and reverse request answered REQUEST_DENIED, "The
// webpage is not allowed to use the geocoder". The Geocoding API is not enabled
// for that key. Until it is, every web call returns
// [GeocodeFailure.unavailable], and checkout says so and points the shopper at
// "Use my location" — which prices delivery from the browser's own coordinates
// and needs no geocoder at all. Enabling the Geocoding API for the key in
// Google Cloud turns typed addresses on with no code change.

import 'address_geocoder_io.dart'
    if (dart.library.js_interop) 'address_geocoder_web.dart' as impl;
import 'geocode_types.dart';

export 'geocode_types.dart';

/// The point a typed address refers to.
///
/// [languageCode] biases the service towards results worded in the shopper's
/// language; it does not restrict which addresses can be found.
Future<GeocodeResult<GeoPoint>> geocodeAddress(
  String address, {
  required String languageCode,
}) {
  final trimmed = address.trim();
  if (trimmed.isEmpty) {
    return Future<GeocodeResult<GeoPoint>>.value(
      const GeocodeResult<GeoPoint>.failed(GeocodeFailure.notFound),
    );
  }
  return impl.geocodeAddress(trimmed, languageCode: languageCode);
}

/// A readable one-line address for [point], or the reason there is none.
Future<GeocodeResult<String>> reverseGeocode(
  GeoPoint point, {
  required String languageCode,
}) =>
    impl.reverseGeocode(point, languageCode: languageCode);
