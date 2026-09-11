// The vocabulary shared by both geocoder implementations. See
// `address_geocoder.dart` for why there are two.

/// A coordinate pair. Kept as one value so a caller cannot use half of it.
class GeoPoint {
  const GeoPoint(this.latitude, this.longitude);

  final double latitude;
  final double longitude;
}

/// Why a lookup produced nothing. The three cases call for different words
/// on screen, because only the first is something the shopper can fix.
enum GeocodeFailure {
  /// The service answered and found nothing for this text. Rewording the
  /// address, or adding the area and city, may fix it.
  notFound,

  /// There is no service to ask: no implementation on this platform, or the
  /// key is not permitted to use it. No amount of retyping fixes this.
  unavailable,

  /// The service was asked and the request failed — network, quota. Worth
  /// trying again later.
  failed,
}

/// Either a value or the reason there is none — never a placeholder.
///
/// The old `getArabicAddress` returned the string "العنوان غير متوفر" ("address
/// unavailable") on failure, and checkout wrote whatever came back into the
/// address field, so the placeholder could be sent to a store as the address.
/// A failure here has no text to write.
class GeocodeResult<T extends Object> {
  const GeocodeResult.found(T this.value) : failure = null;
  const GeocodeResult.failed(GeocodeFailure this.failure) : value = null;

  final T? value;
  final GeocodeFailure? failure;

  bool get isFound => value != null;
}

/// Joins address parts into one line, dropping blanks and repeats.
///
/// Platform geocoders often return one value in two fields — the street as
/// both `street` and `thoroughfare`, the city as both `locality` and
/// `administrativeArea` — which would read "Tahrir, Tahrir, Cairo, Cairo".
/// Lives here so both implementations format alike.
String joinAddressParts(Iterable<String?> parts) {
  final seen = <String>{};
  final kept = <String>[];
  for (final part in parts) {
    final value = part?.trim() ?? '';
    if (value.isEmpty) continue;
    if (seen.add(value.toLowerCase())) kept.add(value);
  }
  // An Arabic address takes the Arabic comma, as Google writes it; a Latin
  // comma between Arabic words reads as a typo on the delivery label.
  final arabic = kept.any((p) => _arabicLetter.hasMatch(p));
  return kept.join(arabic ? '، ' : ', ');
}

final RegExp _arabicLetter = RegExp(r'[؀-ۿ]');

/// Drops a trailing ", Egypt" / "، مصر" from a formatted address, and tidies
/// the rest through [joinAddressParts].
///
/// Google's formatted addresses end in the country; the mobile geocoder's
/// placemark parts are assembled without it. Every store on this marketplace
/// is in Egypt, so on a delivery label the country is noise, and both
/// platforms should write the same shape of line.
String withoutTrailingCountry(String formatted) {
  final parts = formatted
      .split(RegExp(r'[,،]'))
      .map((p) => p.trim())
      .where((p) => p.isNotEmpty)
      .toList();
  if (parts.length > 1) {
    final last = parts.last.toLowerCase();
    if (last == 'egypt' || last == 'مصر') parts.removeLast();
  }
  return joinAddressParts(parts);
}
