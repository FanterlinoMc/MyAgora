import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../../providers/delivery_fee.dart';
import '../../../../providers/realtime_ranking_providers.dart';
import '../category_theme.dart' show localizedCategoryTitle;

/// Derivations shared by the Ranked board's hero and its ladder.
///
/// Everything here is sourced from data the app actually has. Nothing in this
/// file invents a number: where a value cannot be derived it returns null and
/// the caller renders an honest absence instead.

/// How much weight the ranking maths gives this store's rating.
///
/// This is not a display invention — it is the same `confidence` term
/// `RealtimeRankingService.calculateRankingScore` multiplies the base rating
/// by: `min(1, log10(reviewCount + 1))`. It reaches 1 at nine reviews.
double rankConfidence(int reviewCount) {
  if (reviewCount <= 0) return 0;
  return math.min(1.0, math.log(reviewCount + 1) / math.ln10);
}

/// True once the rating carries its full weight in the ranking (9+ reviews).
/// Compared against 0.999 rather than 1 because log10(10) lands a float
/// epsilon short of one.
bool ratingIsAtFullStrength(int reviewCount) =>
    rankConfidence(reviewCount) >= 0.999;

final Map<String, NumberFormat> _intFormats = <String, NumberFormat>{};

NumberFormat _intFormatFor(String languageCode) => _intFormats.putIfAbsent(
    languageCode, () => NumberFormat.decimalPattern(languageCode));

/// Western digits, always. The spec keeps rank plates and scores in Roboto 900
/// Western numerals even in Arabic (page 1f), matching how
/// `DiscoveryProductCard` already renders prices.
String latinInt(int value) => _intFormatFor('en').format(value);

/// A 0–5 rating as the spec writes it: one decimal, Western digits.
String latinScore(double value) => value.toStringAsFixed(1);

/// Counts that read as prose rather than as a plate numeral follow the locale.
/// Spec page 1f renders "٨٦ مراجعة" beside a Western "4.6"; this is the "٨٦".
String localeInt(BuildContext context, int value) =>
    _intFormatFor(Localizations.localeOf(context).languageCode).format(value);

/// One decimal, in the locale's digits — used for "2.1 km".
String localeDistance(BuildContext context, double km) {
  final languageCode = Localizations.localeOf(context).languageCode;
  return NumberFormat('0.0', languageCode).format(km);
}

/// The store's own category label, trimmed to a single word-group.
///
/// `RankedStoreWithMovement.category` arrives either from `stores.categories`
/// (a comma-separated list) or from the `top_ranks` row (a single value), so
/// the first segment is the only part that can be relied on.
String primaryCategory(RankedStoreWithMovement store) {
  final raw = (store.category ?? '').trim();
  if (raw.isEmpty) return '';
  final first = raw.split(',').first.trim();
  return first == 'All' ? '' : first;
}

/// The place a store is in, preferring the city over the street address.
String storePlace(RankedStoreWithMovement store) {
  final city = (store.city ?? '').trim();
  if (city.isNotEmpty) return city;
  return (store.address ?? '').trim();
}

/// Straight-line distance from the shopper to the store, or null.
///
/// Null is the normal case: it means either the shopper has not granted a
/// location signal or the store never recorded coordinates. Callers drop the
/// distance from the meta line entirely rather than showing a placeholder.
double? storeDistanceKm(
  RankedStoreWithMovement store,
  DeliveryFeeNotifier delivery,
) {
  final storeLat = store.latitude;
  final storeLng = store.longitude;
  if (storeLat == null || storeLng == null) return null;
  if (storeLat == 0 && storeLng == 0) return null;

  final customerLat = delivery.customerLat;
  final customerLng = delivery.customerLng;
  if (customerLat == 0 && customerLng == 0) return null;

  return calculateDistanceKm(storeLat, storeLng, customerLat, customerLng);
}

/// "Fashion · Zamalek · 2.1 km", with every absent part simply missing.
///
/// The category is localised here, for display only; [primaryCategory] stays
/// the stored spelling because filters and lookups compare against it.
String storeMetaLine(
  BuildContext context,
  RankedStoreWithMovement store, {
  double? distanceKm,
}) {
  final l10n = AppLocalizations.of(context);
  final category = primaryCategory(store);
  final parts = <String>[
    if (category.isNotEmpty)
      l10n == null ? category : localizedCategoryTitle(l10n, category),
    if (storePlace(store).isNotEmpty) storePlace(store),
    if (distanceKm != null && l10n != null)
      l10n.rankedKmAway(localeDistance(context, distanceKm)),
  ];
  return parts.join(' · ');
}

/// The city the board is ranking, or null when no ranked store names one.
///
/// Taken as the most common city across the ranked stores rather than from a
/// location permission: the board's title describes the *board*, and it stays
/// truthful for a shopper browsing from elsewhere.
String? boardCity(List<RankedStoreWithMovement> stores) {
  final counts = <String, int>{};
  for (final store in stores) {
    final city = (store.city ?? '').trim();
    if (city.isEmpty) continue;
    counts[city] = (counts[city] ?? 0) + 1;
  }
  if (counts.isEmpty) return null;

  var best = counts.entries.first;
  for (final entry in counts.entries) {
    if (entry.value > best.value) best = entry;
  }
  return best.key;
}
