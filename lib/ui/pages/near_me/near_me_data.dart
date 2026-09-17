import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../Models/opening_hours.dart';
import '../../../Models/store.dart';
import '../../../helpers/app_logger.dart';
import '../../../helpers/change_notifiiers.dart';
import '../../../helpers/search_text.dart';
import '../../../l10n/app_localizations.dart';
import '../../../providers/delivery_fee.dart';
import '../../../providers/realtime_ranking_providers.dart';
import '../../../providers/repository_providers.dart';
import '../explore/category_theme.dart'
    show localizedCategoryTitle, normalizeDiscoverCategory;
import '../explore/components/ranked_formatting.dart';
import '../explore/discover_providers.dart';

/// The row model behind Near me — one store as the map and the list both
/// need it.
///
/// Neither source the screen draws on is sufficient alone.
/// `rankingStreamProvider` covers only stores that have a ranking row;
/// `browsingStoresProvider` covers every store. This joins them. Rank is no
/// longer shown on the located screen (spec 9b: "the ranking lives on
/// Ranked"); the join is kept because it is still the complete set of stores.
class NearMeStore {
  final String id;

  /// The profile the storefront route opens. `stores.owner_id`.
  final String profileId;
  final String name;
  final String? photoUrl;
  final String? category;
  final String? city;
  final String? address;

  /// `stores.working_hours`, verbatim. See [hoursLabel].
  final String workingHours;
  final double? latitude;
  final double? longitude;

  /// Straight-line distance from the shopper, or null.
  ///
  /// Null is the ordinary case, not an error: the shopper has given no
  /// location signal, or this store never recorded coordinates. Callers drop
  /// the distance rather than printing a placeholder.
  final double? distanceKm;

  /// The store's own `stores` row, from `browsingStoresProvider`, or for a
  /// ranked store that list left out (it is capped at 200 rows) from
  /// `nearMeMissingStoreRowsProvider`, fetched by id. Null while that fetch is
  /// in flight or after it failed. The ranking rows carry no `opening_hours`,
  /// so a ranked store borrows its hours from here, matched by id.
  final StoreModel? source;

  const NearMeStore({
    required this.id,
    required this.profileId,
    required this.name,
    required this.photoUrl,
    required this.category,
    required this.city,
    required this.address,
    required this.workingHours,
    required this.latitude,
    required this.longitude,
    required this.distanceKm,
    this.source,
  });

  /// Structured weekly hours (feature 11), or null: no row, a database
  /// without the column, or hours never set. Null never claims open or
  /// closed.
  OpeningHours? get openingHours => source?.openingHours;

  /// True when this store can be put on the map at all. (0, 0) is the value
  /// the column carries when nobody set it, not a location in the Gulf of
  /// Guinea, so it counts as absent.
  bool get hasPosition {
    final lat = latitude;
    final lng = longitude;
    if (lat == null || lng == null) return false;
    return !(lat.abs() < 0.000001 && lng.abs() < 0.000001);
  }

  /// The store's own opening-hours string, or null when it is blank.
  ///
  /// Verbatim, deliberately. `working_hours` is free text validated only for
  /// length, so nothing here may parse it into an opening state. Only
  /// emptiness is judged; the non-empty string is returned untouched. An
  /// opening state comes only from the structured [openingHours] (feature 11).
  String? get hoursLabel =>
      workingHours.trim().isEmpty ? null : workingHours;

  /// Every category the store lists. The column is comma-separated; "All" is
  /// a filter value, not a category, and is dropped.
  List<String> get categories => (category ?? '')
      .split(',')
      .map((part) => part.trim())
      .where((part) => part.isNotEmpty && part != 'All')
      .toList(growable: false);

  /// The first category the store lists, or ''.
  String get primaryCategory {
    final all = categories;
    return all.isEmpty ? '' : all.first;
  }

  /// The street address, trimmed, or ''.
  String get streetAddress => (address ?? '').trim();

  /// The place a store is in, preferring the city over the street address.
  String get place {
    final town = (city ?? '').trim();
    if (town.isNotEmpty) return town;
    return streetAddress;
  }
}

double? _distanceKm(
  double? storeLat,
  double? storeLng,
  DeliveryFeeNotifier delivery,
) {
  if (storeLat == null || storeLng == null) return null;
  if (storeLat.abs() < 0.000001 && storeLng.abs() < 0.000001) return null;

  final customerLat = delivery.customerLat;
  final customerLng = delivery.customerLng;
  if (customerLat == 0 && customerLng == 0) return null;

  return calculateDistanceKm(storeLat, storeLng, customerLat, customerLng);
}

NearMeStore _fromRanked(
  RankedStoreWithMovement store,
  DeliveryFeeNotifier d,
  StoreModel? source,
) {
  return NearMeStore(
    source: source,
    id: store.id,
    profileId: store.profileId,
    name: store.name,
    photoUrl: store.photoUrl,
    category: store.category,
    city: store.city,
    address: store.address,
    workingHours: store.workingHours ?? '',
    latitude: store.latitude,
    longitude: store.longitude,
    distanceKm: _distanceKm(store.latitude, store.longitude, d),
  );
}

NearMeStore _fromStore(StoreModel store, DeliveryFeeNotifier d) {
  return NearMeStore(
    source: store,
    id: store.id,
    profileId: store.ownerId,
    name: store.businessName,
    photoUrl: store.photoUrl,
    category: store.categories,
    city: store.city,
    address: store.address,
    workingHours: store.workingHours,
    latitude: store.latitude,
    longitude: store.longitude,
    distanceKm: _distanceKm(store.latitude, store.longitude, d),
  );
}

/// Nearest first. Stores with no distance (no coordinates, or no location
/// signal) follow, by name — they are listed, never dropped, and never given
/// a place in the order they have not earned. The incoming index breaks ties
/// so the order is stable between rebuilds.
List<NearMeStore> sortNearMeByDistance(List<NearMeStore> stores) {
  final indexed = <(int, NearMeStore)>[
    for (var i = 0; i < stores.length; i++) (i, stores[i]),
  ];
  indexed.sort((a, b) {
    final left = a.$2.distanceKm;
    final right = b.$2.distanceKm;
    if (left != null && right != null) {
      final cmp = left.compareTo(right);
      if (cmp != 0) return cmp;
    } else if (left != null) {
      return -1;
    } else if (right != null) {
      return 1;
    } else {
      final cmp = a.$2.name.toLowerCase().compareTo(b.$2.name.toLowerCase());
      if (cmp != 0) return cmp;
    }
    return a.$1.compareTo(b.$1);
  });
  return <NearMeStore>[for (final entry in indexed) entry.$2];
}

/// Every store, closest first once there is a location signal.
///
/// The two sources are merged rather than chosen between, and either one
/// failing still leaves a usable screen. The screen only reports an error
/// when it has nothing at all.
final nearMeStoresProvider =
    Provider.autoDispose.family<AsyncValue<List<NearMeStore>>, String>(
        (ref, category) {
  final delivery = ref.watch(deliveryFeeNotifierProvider);
  final rankedAsync = ref.watch(rankingStreamProvider(category));
  final storesAsync = ref.watch(browsingStoresProvider(category));

  final ranked = rankedAsync.value;
  final browsing = storesAsync.value;

  // Ranked stores the 200-row browsing list did not include carry no
  // `opening_hours` of their own, so their rows are fetched by id. Only once
  // the browsing list has settled (data or error): computed earlier, the
  // missing set would shrink when it lands and fetch a second time.
  final extraRows = ranked != null && !storesAsync.isLoading
      ? ref
          .watch(nearMeMissingStoreRowsProvider(
            _missingRowsKey(ranked, browsing),
          ))
          .valueOrNull
      : null;

  if (ranked == null && browsing == null) {
    final error = rankedAsync.error ?? storesAsync.error;
    if (error != null) {
      return AsyncValue<List<NearMeStore>>.error(
        error,
        rankedAsync.stackTrace ?? storesAsync.stackTrace ?? StackTrace.current,
      );
    }
    return const AsyncValue<List<NearMeStore>>.loading();
  }

  // The browsing rows first, by id: a ranked store takes its `stores` row
  // (and so its structured opening hours) from here. `_browsingRow` is
  // `StoreModel.toMap`, which keeps `opening_hours` when the store has them.
  final models = <String, StoreModel>{};
  for (final map in browsing ?? const <Map<String, dynamic>>[]) {
    final store = StoreModel.fromMap(map);
    if (store.id.isEmpty) continue;
    models.putIfAbsent(store.id, () => store);
  }

  final byId = <String, NearMeStore>{};
  for (final store in ranked ?? const <RankedStoreWithMovement>[]) {
    if (store.id.isEmpty) continue;
    byId[store.id] = _fromRanked(
      store,
      delivery,
      models[store.id] ?? extraRows?[store.id],
    );
  }
  for (final store in models.values) {
    if (byId.containsKey(store.id)) continue;
    byId[store.id] = _fromStore(store, delivery);
  }

  return AsyncValue<List<NearMeStore>>.data(
    sortNearMeByDistance(byId.values.toList()),
  );
});

/// The ids of the ranked stores [browsing] does not include, sorted and
/// joined with commas: the key of [nearMeMissingStoreRowsProvider]. Sorted, so
/// a ranking emission that only re-orders or re-scores the same stores gives
/// the same key and fetches nothing. Empty when nothing is missing.
String _missingRowsKey(
  List<RankedStoreWithMovement> ranked,
  List<Map<String, dynamic>>? browsing,
) {
  final have = <String>{
    for (final map in browsing ?? const <Map<String, dynamic>>[])
      if ((map['id']?.toString() ?? '').isNotEmpty) map['id'].toString(),
  };
  final missing = <String>{
    for (final store in ranked)
      if (store.id.isNotEmpty && !have.contains(store.id)) store.id,
  }.toList()
    ..sort();
  return missing.join(',');
}

/// Ids per request in [nearMeMissingStoreRowsProvider], which keeps the
/// `id=in.(...)` URL short (100 UUIDs is about 3.7 KB).
const int _missingRowsChunk = 100;

/// The `stores` rows of ranked stores that `browsingStoresProvider` (capped
/// at 200 rows) left out, by id, so their structured opening hours reach Near
/// me. [idsKey] is [_missingRowsKey]: one fetch per set of missing stores,
/// not one per ranking emission or rebuild. Chunks of 100 ids, in parallel.
///
/// A failure is logged and read as "no rows": those stores then show no
/// structured hours, which claims nothing (never "closed"), and the rest of
/// the screen is untouched.
final nearMeMissingStoreRowsProvider = FutureProvider.autoDispose
    .family<Map<String, StoreModel>, String>((ref, idsKey) async {
  if (idsKey.isEmpty) return const <String, StoreModel>{};
  final ids = idsKey.split(',');
  final repository = ref.watch(storeRepositoryProvider);
  try {
    final chunks = await Future.wait(<Future<List<StoreModel>>>[
      for (var i = 0; i < ids.length; i += _missingRowsChunk)
        repository.getStoresByIds(
          ids.sublist(
            i,
            i + _missingRowsChunk > ids.length
                ? ids.length
                : i + _missingRowsChunk,
          ),
        ),
    ]);
    return <String, StoreModel>{
      for (final chunk in chunks)
        for (final store in chunk)
          if (store.id.isNotEmpty) store.id: store,
    };
  } catch (error, stack) {
    AppLogger.warning(
        'Near me: ranked store rows by id failed; hours unknown', error, stack);
    return const <String, StoreModel>{};
  }
});

// ── Open now (feature 11) ───────────────────────────────────────────────────

/// True only when the store's structured hours say it is open at [now]
/// (Cairo time). False for a store without structured hours, and for an
/// instant outside the known Cairo offset window: those are never claimed
/// open.
bool nearMeIsOpenAt(NearMeStore store, DateTime now) =>
    store.openingHours?.statusAt(now)?.isOpen == true;

/// [stores] as they are when [openNow] is off; otherwise only the stores
/// [nearMeIsOpenAt] says are open.
List<NearMeStore> filterNearMeOpenNow(
  List<NearMeStore> stores, {
  required bool openNow,
  required DateTime now,
}) {
  if (!openNow) return stores;
  return stores
      .where((store) => nearMeIsOpenAt(store, now))
      .toList(growable: false);
}

/// The ids of the stores open at [now], for telling whether a minute tick
/// changed what the Open now chip lists.
Set<String> nearMeOpenIds(List<NearMeStore> stores, DateTime now) => <String>{
      for (final store in stores)
        if (nearMeIsOpenAt(store, now)) store.id,
    };

/// True when any store has structured hours, so the Open now chip can say
/// something. On a database without the column this is always false.
bool nearMeAnyStructuredHours(List<NearMeStore> stores) =>
    stores.any((store) => store.openingHours != null);

/// The stores whose name contains [query] (spec 9b: the header search looks
/// for a shop by name within the nearby list, not the whole catalogue).
///
/// Matching is folded (`search_text.dart`): an Arabic query finds a name
/// written with a different alef, ta marbuta or ya, with or without short
/// vowels. `toLowerCase().contains` found none of those, which is how the
/// founder saw Arabic search on this screen fail.
List<NearMeStore> filterNearMeStores(List<NearMeStore> stores, String query) {
  if (foldForSearch(query).isEmpty) return stores;
  return stores
      .where((store) => searchMatches(store.name, query))
      .toList(growable: false);
}

/// The key two category spellings are the same chip under: aliases folded as
/// the Ranked board folds them ("Beauty & Spas" is "Beauty & Spa"), then case.
///
/// Only case used to be folded, so alias spellings made two chips with one
/// localised label, each listing only the shops that used its spelling.
String nearMeCategoryKey(String value) =>
    normalizeDiscoverCategory(value).toLowerCase();

/// The stores listing [category], or all of them for null ("Nearest").
List<NearMeStore> filterNearMeByCategory(
  List<NearMeStore> stores,
  String? category,
) {
  if (category == null) return stores;
  final wanted = nearMeCategoryKey(category);
  return stores
      .where((store) =>
          store.categories.any((value) => nearMeCategoryKey(value) == wanted))
      .toList(growable: false);
}

/// The categories the shops in [stores] actually list, in the order they
/// first appear (so the nearest shop's category leads), de-duplicated by
/// [nearMeCategoryKey]. Spec 9b: chips are "built from the shops actually
/// present".
List<String> nearMeCategoriesPresent(List<NearMeStore> stores) {
  final seen = <String>{};
  final out = <String>[];
  for (final store in stores) {
    for (final value in store.categories) {
      if (seen.add(nearMeCategoryKey(value))) out.add(value);
    }
  }
  return out;
}

/// The closest mapped store, or null without a location signal.
NearMeStore? nearMeNearest(List<NearMeStore> stores) {
  NearMeStore? nearest;
  for (final store in stores) {
    final distance = store.distanceKm;
    if (distance == null || !store.hasPosition) continue;
    if (nearest == null || distance < nearest.distanceKm!) nearest = store;
  }
  return nearest;
}

/// A Google Maps directions link to the store's own recorded coordinates, or
/// null when it has none. No origin is sent: Google resolves "from here" on
/// the shopper's side, so this screen never claims to know where they are.
Uri? nearMeDirectionsUri(NearMeStore store) {
  if (!store.hasPosition) return null;
  return Uri.https('www.google.com', '/maps/dir/', <String, String>{
    'api': '1',
    'destination': '${store.latitude},${store.longitude}',
  });
}

/// A distance as the spec writes it: under 1000 m in whole metres, otherwise
/// kilometres to one decimal. No "approx.", no rounding to a friendlier
/// number. Western digits in both languages (they render in
/// `AgoraTokens.numerals`).
class NearMeDistanceParts {
  final String number;
  final String unit;

  /// The distance with its unit spelled out, for screen readers.
  final String spoken;

  const NearMeDistanceParts(this.number, this.unit, this.spoken);

  factory NearMeDistanceParts.of(AppLocalizations l10n, double km) {
    final metres = (km * 1000).round();
    if (metres < 1000) {
      final number = '$metres';
      return NearMeDistanceParts(
        number,
        l10n.nearMeV2UnitMetres,
        l10n.nearMeV2MetresSpoken(number),
      );
    }
    final number = km.toStringAsFixed(1);
    return NearMeDistanceParts(
      number,
      l10n.nearMeV2UnitKilometres,
      l10n.nearMeV2KilometresSpoken(number),
    );
  }
}

/// "{category} · {street address}", with absent parts simply missing.
///
/// The category is localised for display only; [NearMeStore.primaryCategory]
/// keeps the stored spelling that the category filter compares against.
String nearMeRowMeta(AppLocalizations l10n, NearMeStore store) => <String>[
      if (store.primaryCategory.isNotEmpty)
        localizedCategoryTitle(l10n, store.primaryCategory),
      if (store.streetAddress.isNotEmpty) store.streetAddress,
    ].join(' · ');

/// "Hours as written: {working_hours}" with the owner's string untouched, or
/// "No hours given".
String nearMeHoursLine(AppLocalizations l10n, NearMeStore store) {
  final hours = store.hoursLabel;
  return hours == null
      ? l10n.nearMeV2NoHours
      : l10n.nearMeV2HoursAsWritten(hours);
}

/// Where the shopper's location resolved to, for the header — or null.
///
/// `DeliveryFeeNotifier` already reverse-geocodes a device fix through
/// `address_geocoder.dart` and keeps the line (a typed address keeps the
/// shopper's own words). It is null whenever the lookup failed, which on web
/// is always until the Geocoding API is enabled (CLAUDE.md) — and then the
/// header shows the count alone. Asking again from here would double the
/// request and could disagree with what checkout shows.
String? nearMeAreaLabel(DeliveryFeeNotifier delivery) {
  final line = delivery.customerAddressAr?.trim() ?? '';
  return line.isEmpty ? null : line;
}

/// Spec 9b's header count, "{n} shops". A count in prose follows the locale's
/// digits, as `nearMeStoreCount` always has.
String nearMeShopCount(BuildContext context, AppLocalizations l10n, int n) =>
    l10n.nearMeV2ShopCount(n, localeInt(context, n));
