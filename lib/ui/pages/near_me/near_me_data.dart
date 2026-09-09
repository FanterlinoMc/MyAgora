import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../Models/store.dart';
import '../../../helpers/change_notifiiers.dart';
import '../../../providers/delivery_fee.dart';
import '../../../providers/realtime_ranking_providers.dart';
import '../explore/discover_providers.dart';

/// The row model behind screen 1e — one store as the map and the sheet both
/// need it.
///
/// Neither of the two sources the screen draws on is sufficient alone.
/// `rankingStreamProvider` knows a store's standing but only covers stores
/// that have a ranking row; `browsingStoresProvider` covers every store but
/// knows nothing about rank. This joins them, and [rank] is nullable because
/// "this store has no rank" is a fact the screen has to be able to state.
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
  final double averageRating;
  final int reviewCount;

  /// The store's position on the live board, or null when it has no ranking
  /// row. Null means the row and the pin both drop their rank element
  /// entirely — there is no "#—".
  final int? rank;
  final int rankDelta;

  /// Straight-line distance from the shopper, or null.
  ///
  /// Null is the ordinary case, not an error: it means the shopper has given
  /// no location signal, or this store never recorded coordinates. Callers
  /// drop the distance rather than printing a placeholder.
  final double? distanceKm;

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
    required this.averageRating,
    required this.reviewCount,
    required this.rank,
    required this.rankDelta,
    required this.distanceKm,
  });

  /// True when this store can be put on the map at all. (0, 0) is the value
  /// the column carries when nobody set it, not a location in the Gulf of
  /// Guinea, so it counts as absent.
  bool get hasPosition {
    final lat = latitude;
    final lng = longitude;
    if (lat == null || lng == null) return false;
    return !(lat.abs() < 0.000001 && lng.abs() < 0.000001);
  }

  /// True when the rating is something the store earned rather than a zero
  /// standing in for "nobody has said anything yet".
  bool get hasRating => reviewCount > 0 && averageRating > 0;

  /// The store's own opening-hours string, or null when it is blank.
  ///
  /// Verbatim, deliberately. `working_hours` is free text validated only for a
  /// minimum length, so the spec's "open until 23:00" cannot be derived from
  /// it without asserting an opening state the data does not support. Screen
  /// 2b made the same call for the same reason.
  String? get hoursLabel {
    final hours = workingHours.trim();
    return hours.isEmpty ? null : hours;
  }

  /// The store's own category label, trimmed to a single word-group. The
  /// column is a comma-separated list, so only the first segment is reliable.
  String get primaryCategory {
    final raw = (category ?? '').trim();
    if (raw.isEmpty) return '';
    final first = raw.split(',').first.trim();
    return first == 'All' ? '' : first;
  }

  /// The place a store is in, preferring the city over the street address.
  String get place {
    final town = (city ?? '').trim();
    if (town.isNotEmpty) return town;
    return (address ?? '').trim();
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

NearMeStore _fromRanked(RankedStoreWithMovement store, DeliveryFeeNotifier d) {
  return NearMeStore(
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
    averageRating: store.averageRating,
    reviewCount: store.reviewCount,
    rank: store.currentRank,
    rankDelta: store.rankDelta,
    distanceKm: _distanceKm(store.latitude, store.longitude, d),
  );
}

NearMeStore _fromStore(StoreModel store, DeliveryFeeNotifier d) {
  return NearMeStore(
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
    averageRating: store.rating,
    reviewCount: store.reviewCount,
    // No ranking row reached this store, so it has no rank. Not zero, not
    // "last" — absent.
    rank: null,
    rankDelta: 0,
    distanceKm: _distanceKm(store.latitude, store.longitude, d),
  );
}

/// Ranked stores in rank order, then everyone else.
///
/// The spec's sheet "lists stores by rank", and the unranked tail is ordered
/// by distance where there is a location signal and by name where there is
/// not — never by a rank they do not have.
List<NearMeStore> _sorted(List<NearMeStore> stores) {
  final ranked = <NearMeStore>[];
  final unranked = <NearMeStore>[];
  for (final store in stores) {
    (store.rank == null ? unranked : ranked).add(store);
  }

  ranked.sort((a, b) => a.rank!.compareTo(b.rank!));
  unranked.sort((a, b) {
    final left = a.distanceKm;
    final right = b.distanceKm;
    if (left != null && right != null) return left.compareTo(right);
    if (left != null) return -1;
    if (right != null) return 1;
    return a.name.toLowerCase().compareTo(b.name.toLowerCase());
  });

  return <NearMeStore>[...ranked, ...unranked];
}

/// Every store in the selected category, carrying its rank where it has one.
///
/// The two sources are merged rather than chosen between, and either one
/// failing still leaves a usable screen: with no ranking the sheet is an
/// honest unranked list, and with no store table it is the board's stores.
/// The screen only reports an error when it has nothing at all.
final nearMeStoresProvider =
    Provider.autoDispose.family<AsyncValue<List<NearMeStore>>, String>(
        (ref, category) {
  final delivery = ref.watch(deliveryFeeNotifierProvider);
  final rankedAsync = ref.watch(rankingStreamProvider(category));
  final storesAsync = ref.watch(browsingStoresProvider(category));

  final ranked = rankedAsync.value;
  final browsing = storesAsync.value;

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

  final byId = <String, NearMeStore>{};
  for (final store in ranked ?? const <RankedStoreWithMovement>[]) {
    if (store.id.isEmpty) continue;
    byId[store.id] = _fromRanked(store, delivery);
  }
  for (final map in browsing ?? const <Map<String, dynamic>>[]) {
    final store = StoreModel.fromMap(map);
    // A store already carried by the board keeps the board's row: that is the
    // one that knows its rank.
    if (store.id.isEmpty || byId.containsKey(store.id)) continue;
    byId[store.id] = _fromStore(store, delivery);
  }

  return AsyncValue<List<NearMeStore>>.data(_sorted(byId.values.toList()));
});

/// The stores matching the sheet's search box.
///
/// Matches the fields a shopper can see on the row — name, category, place —
/// so a search that returns nothing is a search that genuinely found nothing.
List<NearMeStore> filterNearMeStores(List<NearMeStore> stores, String query) {
  final needle = query.trim().toLowerCase();
  if (needle.isEmpty) return stores;

  return stores.where((store) {
    return store.name.toLowerCase().contains(needle) ||
        (store.category ?? '').toLowerCase().contains(needle) ||
        (store.city ?? '').toLowerCase().contains(needle) ||
        (store.address ?? '').toLowerCase().contains(needle);
  }).toList(growable: false);
}

/// The store whose pin is drawn filled: the best-ranked store that can be put
/// on the map at all.
///
/// Null when nothing here is both ranked and mapped, in which case every pin
/// is an outline and the screen makes no claim about a leader.
NearMeStore? nearMeLeader(List<NearMeStore> stores) {
  NearMeStore? leader;
  for (final store in stores) {
    if (store.rank == null || !store.hasPosition) continue;
    if (leader == null || store.rank! < leader.rank!) leader = store;
  }
  return leader;
}
