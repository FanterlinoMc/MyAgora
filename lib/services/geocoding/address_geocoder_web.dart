// Web: the Google Maps JavaScript geocoder, loaded by `web/index.html`.
//
// Selected by the conditional import in `address_geocoder.dart`. See the note
// there: as of 2026-09-11 the web key answers REQUEST_DENIED, so this returns
// [GeocodeFailure.unavailable] until the Geocoding API is enabled for it.
//
// Written with `dart:js_interop_unsafe` property access rather than declared
// extension types: the package's language version is 3.0 (pubspec
// `sdk: >=3.0.0`) and extension types need 3.3. Raising the language version
// for the whole app to save a few lines here is not a trade worth making.

import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'geocode_types.dart';

/// Set on the first REQUEST_DENIED. The answer will not change until the key's
/// configuration does, and the address field asks on every pause in typing —
/// so after one refusal this stops asking for the rest of the session.
bool _deniedThisSession = false;

/// `google.maps.Geocoder`, or null when the Maps script is not on the page.
/// `index.html` loads it without `async`, but it is a network fetch and can
/// fail.
JSFunction? _geocoderConstructor() {
  final google = globalContext.getProperty<JSObject?>('google'.toJS);
  if (google == null) return null;
  final maps = google.getProperty<JSObject?>('maps'.toJS);
  if (maps == null) return null;
  return maps.getProperty<JSFunction?>('Geocoder'.toJS);
}

/// A plain `{}`. Built through the page's own `Object` constructor so it
/// does not depend on which `JSObject` constructors this SDK exposes.
JSObject _newObject() =>
    globalContext.getProperty<JSFunction>('Object'.toJS).callAsConstructor();

/// Maps a rejected request to a failure. `fulfillOnZeroResults` makes "no
/// match" resolve with an empty list, so a rejection is the service refusing
/// or failing, not the address being wrong — except INVALID_REQUEST.
GeocodeFailure _classify(Object error) {
  final text = error.toString();
  if (text.contains('REQUEST_DENIED')) {
    _deniedThisSession = true;
    return GeocodeFailure.unavailable;
  }
  if (text.contains('ZERO_RESULTS') || text.contains('INVALID_REQUEST')) {
    return GeocodeFailure.notFound;
  }
  return GeocodeFailure.failed;
}

/// Runs one `geocode` request. Null means there is no geocoder to ask.
Future<List<JSObject>?> _run(JSObject request) async {
  final constructor = _geocoderConstructor();
  if (constructor == null) return null;
  final geocoder = constructor.callAsConstructor<JSObject>();
  final promise =
      geocoder.callMethod<JSPromise<JSObject>>('geocode'.toJS, request);
  final response = await promise.toDart;
  final results = response.getProperty<JSArray<JSObject>?>('results'.toJS);
  return results?.toDart ?? const <JSObject>[];
}

Future<GeocodeResult<GeoPoint>> geocodeAddress(
  String address, {
  required String languageCode,
}) async {
  if (_deniedThisSession) {
    return const GeocodeResult<GeoPoint>.failed(GeocodeFailure.unavailable);
  }
  try {
    final request = _newObject()
      ..setProperty('address'.toJS, address.toJS)
      // A bias, not a restriction: a bare street name resolves against
      // Egyptian places first, and a full address anywhere still resolves.
      ..setProperty('region'.toJS, 'eg'.toJS)
      ..setProperty('language'.toJS, languageCode.toJS)
      ..setProperty('fulfillOnZeroResults'.toJS, true.toJS);

    final results = await _run(request);
    if (results == null) {
      return const GeocodeResult<GeoPoint>.failed(GeocodeFailure.unavailable);
    }
    if (results.isEmpty) {
      return const GeocodeResult<GeoPoint>.failed(GeocodeFailure.notFound);
    }

    final location = results.first
        .getProperty<JSObject>('geometry'.toJS)
        .getProperty<JSObject>('location'.toJS);
    return GeocodeResult<GeoPoint>.found(GeoPoint(
      location.callMethod<JSNumber>('lat'.toJS).toDartDouble,
      location.callMethod<JSNumber>('lng'.toJS).toDartDouble,
    ));
  } catch (error) {
    return GeocodeResult<GeoPoint>.failed(_classify(error));
  }
}

Future<GeocodeResult<String>> reverseGeocode(
  GeoPoint point, {
  required String languageCode,
}) async {
  if (_deniedThisSession) {
    return const GeocodeResult<String>.failed(GeocodeFailure.unavailable);
  }
  try {
    final latLng = _newObject()
      ..setProperty('lat'.toJS, point.latitude.toJS)
      ..setProperty('lng'.toJS, point.longitude.toJS);
    final request = _newObject()
      ..setProperty('location'.toJS, latLng)
      ..setProperty('language'.toJS, languageCode.toJS)
      ..setProperty('fulfillOnZeroResults'.toJS, true.toJS);

    final results = await _run(request);
    if (results == null) {
      return const GeocodeResult<String>.failed(GeocodeFailure.unavailable);
    }
    if (results.isEmpty) {
      return const GeocodeResult<String>.failed(GeocodeFailure.notFound);
    }

    // The most specific result can be a bare Plus Code ("4Q7C+XR Cairo"),
    // which is a real address to Google and meaningless to a courier.
    final readable = results.firstWhere(
      (r) => !_types(r).contains('plus_code'),
      orElse: () => results.first,
    );
    final formatted =
        readable.getProperty<JSString?>('formatted_address'.toJS)?.toDart ??
            '';
    final line = withoutTrailingCountry(formatted);
    return line.isEmpty
        ? const GeocodeResult<String>.failed(GeocodeFailure.notFound)
        : GeocodeResult<String>.found(line);
  } catch (error) {
    return GeocodeResult<String>.failed(_classify(error));
  }
}

List<String> _types(JSObject result) {
  final types = result.getProperty<JSArray<JSString>?>('types'.toJS);
  return types?.toDart.map((t) => t.toDart).toList() ?? const <String>[];
}
