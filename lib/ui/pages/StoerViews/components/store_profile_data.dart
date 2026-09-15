// Derivations behind screen 2b — the store profile.
//
// Same rule as `explore/components/ranked_formatting.dart`: nothing in this
// file invents a number. Where a value cannot be sourced it returns null or an
// empty string and the caller renders an honest absence — a missing tile, not
// a placeholder inside one.

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../Models/store.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../providers/delivery_fee.dart';
import '../../../../providers/realtime_ranking_providers.dart';
import '../../../../providers/repository_providers.dart';
import '../../../../providers/review_providers.dart';
import '../../../../providers/supabase_auth_providers.dart';
import '../../explore/category_theme.dart' show localizedCategoryTitle;

/// Where a store sits on a ranking board, and which board that is.
class StoreRankStanding {
  final int rank;

  /// The category board this rank belongs to, or null when the store is only
  /// on the global board. "#3" means nothing without this: a global third and
  /// a third-in-Fashion are different claims.
  final String? category;

  const StoreRankStanding({required this.rank, this.category});
}

/// The store's live position, category board first.
///
/// Rank is derived client-side by ordering `ranking_score`, exactly as
/// `StoreRankChip` and `capture_monthly_ranking_snapshot()` do — `top_ranks.rank`
/// is only written by a dev-only, web-skipped writer and is stale in production.
///
/// `AsyncValue.data(null)` is the *unranked* answer and gets no tile at all.
/// Loading is kept distinct so the tile can hold its place for one beat rather
/// than appearing late and re-flowing the row it sits in.
final storeRankStandingProvider = Provider.autoDispose
    .family<AsyncValue<StoreRankStanding?>, ({String storeId, String category})>(
        (ref, arg) {
  if (arg.storeId.isEmpty) {
    return const AsyncValue<StoreRankStanding?>.data(null);
  }

  StoreRankStanding? findIn(
    List<RankedStoreWithMovement> stores,
    String? category,
  ) {
    for (final store in stores) {
      if (store.id == arg.storeId) {
        return StoreRankStanding(rank: store.currentRank, category: category);
      }
    }
    return null;
  }

  final category = arg.category.trim();
  if (category.isNotEmpty) {
    final board = ref.watch(rankingStreamProvider(category));
    final stores = board.valueOrNull;
    if (stores != null) {
      final standing = findIn(stores, category);
      if (standing != null) {
        return AsyncValue<StoreRankStanding?>.data(standing);
      }
    } else if (board.isLoading) {
      return const AsyncValue.loading();
    }
    // Not on its category board (or that board failed): fall through to the
    // global one rather than declaring the store unranked.
  }

  // 'All' is matched by identity inside `rankingStreamProvider`, so the
  // capitalisation here is load-bearing.
  final overall = ref.watch(rankingStreamProvider('All'));
  final stores = overall.valueOrNull;
  if (stores != null) {
    return AsyncValue<StoreRankStanding?>.data(findIn(stores, null));
  }
  if (overall.isLoading) return const AsyncValue.loading();
  return const AsyncValue<StoreRankStanding?>.data(null);
});

/// How far down the movers list to look before giving up on this store.
///
/// `get_monthly_movers` is ordered by |delta| and defaults to the top ten,
/// which answers "who moved most", not "did *this* store move". A profile asks
/// the second question, so it raises the limit until the answer is complete
/// for any realistic board.
const int _moversLookupLimit = 500;

/// This store's month-over-month rank change: positive climbed, negative fell,
/// zero held.
///
/// Deliberately not `rankingStreamProvider`'s `rankDelta`. That delta is
/// measured against the previous emission of the same autoDispose stream, so
/// on a page the user opens fresh and leaves inside a minute it is almost
/// always zero — an arrow that never renders. `get_monthly_movers` compares
/// against a captured snapshot from a previous calendar month, which is a real
/// claim about a real interval.
final storeMonthlyMovementProvider = FutureProvider.autoDispose
    .family<int, ({String storeId, String category})>((ref, arg) async {
  if (arg.storeId.isEmpty) return 0;

  final repository = ref.watch(rankingRepositoryProvider);
  final category = arg.category.trim().isEmpty ? 'All' : arg.category.trim();

  final rows = await repository.getMonthlyMovers(
    category: category,
    limit: _moversLookupLimit,
  );

  for (final row in rows) {
    if (row['store_id']?.toString() == arg.storeId) {
      final delta = row['delta'];
      return delta is int ? delta : int.tryParse(delta?.toString() ?? '') ?? 0;
    }
  }

  // Absent from the movers list means the store held its position, the
  // category has no baseline month yet, or it holds too few stores for
  // movement to mean anything. All three read as "no movement to report".
  return 0;
});

/// A store's rating as the reviews themselves say it is.
class StoreReviewSummary {
  final double average;
  final int count;

  const StoreReviewSummary({required this.average, required this.count});

  bool get hasRating => count > 0 && average > 0;
}

/// The score tile's source.
///
/// Computed from `storeReviewsProvider` — the same stream and the same plain
/// mean that `StoreReviewsOverview` uses on screen 2c — rather than from
/// `stores.rating`. That column is a denormalised mirror and can lag the rows
/// it summarises; two screens quoting different scores for one store is worse
/// than one of them waiting a beat for the stream.
final storeReviewSummaryProvider = Provider.autoDispose
    .family<AsyncValue<StoreReviewSummary>, String>((ref, storeId) {
  if (storeId.isEmpty) {
    return const AsyncValue.data(StoreReviewSummary(average: 0, count: 0));
  }

  return ref.watch(storeReviewsProvider(storeId)).whenData((reviews) {
    if (reviews.isEmpty) {
      return const StoreReviewSummary(average: 0, count: 0);
    }
    final total = reviews.fold<int>(0, (sum, review) => sum + review.rating);
    return StoreReviewSummary(
      average: total / reviews.length,
      count: reviews.length,
    );
  });
});

/// Straight-line distance to the shopper, or null.
///
/// Null is the ordinary case — no location signal, or a store that never
/// recorded coordinates — and it removes the distance tile rather than filling
/// it with a dash.
double? storeProfileDistanceKm(StoreModel store, DeliveryFeeNotifier delivery) {
  if (store.latitude == 0 && store.longitude == 0) return null;

  final customerLat = delivery.customerLat;
  final customerLng = delivery.customerLng;
  if (customerLat == 0 && customerLng == 0) return null;

  return calculateDistanceKm(
    store.latitude,
    store.longitude,
    customerLat,
    customerLng,
  );
}

/// True when the store has usable coordinates to open a map at.
/// True when the reader is the owner of [store].
///
/// The storefront is now a business owner's own profile destination, so the
/// controls that only make sense for a visitor — Follow, and Chat with the
/// store — have to disappear on your own shop. Following your own store does
/// nothing, and chatting with it opens a room with yourself.
///
/// FAILS OPEN, deliberately. `stores.owner_id` is TEXT and may hold a legacy
/// Firebase UID while the signed-in id is a Supabase UUID, so this comparison
/// can legitimately miss on an older store — the same caveat screen 2c states
/// over `reviews_reject_self`. Missing means an owner sees a Follow button that
/// does nothing useful; the opposite failure would hide Chat from a real
/// shopper, which costs the store a sale. Of the two, the harmless one is this
/// way round.
bool viewerOwnsStore(WidgetRef ref, StoreModel store) {
  final viewerId = ref.watch(currentUserIdProvider)?.trim();
  if (viewerId == null || viewerId.isEmpty) return false;
  final ownerId = store.ownerId.trim();
  return ownerId.isNotEmpty && ownerId == viewerId;
}

bool storeHasLocation(StoreModel store) {
  if (store.latitude == 0 && store.longitude == 0) return false;
  if (store.latitude < -90 || store.latitude > 90) return false;
  if (store.longitude < -180 || store.longitude > 180) return false;
  return true;
}

/// The store's own category label, trimmed to a single word-group.
///
/// `stores.category` holds a comma-separated list, so only the first segment
/// can be relied on. 'All' is a filter value, not a category, and is dropped.
String storePrimaryCategory(StoreModel store) {
  final raw = store.categories.trim();
  if (raw.isEmpty) return '';
  final first = raw.split(',').first.trim();
  return first == 'All' ? '' : first;
}

/// The place a store is in, preferring the city over the street address.
String storePlace(StoreModel store) {
  final city = store.city.trim();
  return city.isNotEmpty ? city : store.address.trim();
}

/// "Fashion · Zamalek · Sat–Thu 9:00–22:00", with every absent part missing.
///
/// The hours segment is the store's own string, verbatim. `working_hours` is
/// free text — its only validation is a minimum length — so the spec's "open
/// until 22:00" cannot be derived from it without asserting an opening state
/// the data does not support. Showing what the owner wrote is the honest form
/// of the same information.
///
/// The category is localised here, for display only: [storePrimaryCategory]
/// keeps the stored spelling because rank and theme lookups key on it.
///
/// [includeHours] false leaves the free-text hours out: 2b and 4b pass it when
/// the store has structured `opening_hours`, which they show as a status line
/// and a weekly table instead (feature 11). The default keeps the old line.
String storeMetaLine(
  AppLocalizations l10n,
  StoreModel store, {
  bool includeHours = true,
}) {
  final category = storePrimaryCategory(store);
  final parts = <String>[
    if (category.isNotEmpty) localizedCategoryTitle(l10n, category),
    if (storePlace(store).isNotEmpty) storePlace(store),
    if (includeHours && store.workingHours.trim().isNotEmpty)
      store.workingHours.trim(),
  ];
  return parts.join(' · ');
}

/// What the store does with an order, from `stores.product_type`.
String storeServiceLabel(AppLocalizations l10n, StoreModel store) {
  return store.productType.trim().toUpperCase() == 'IN_STORE'
      ? l10n.storeServiceInStore
      : l10n.storeServiceDelivery;
}

/// The monogram standing in for a logo.
///
/// `stores` carries one image column, which the cover already spends. Rather
/// than print the same photograph twice at two sizes, the logo tile carries
/// the store's initial — derived from its name, not invented.
String storeMonogram(StoreModel store) {
  final name = store.businessName.trim();
  if (name.isEmpty) return '';
  return String.fromCharCode(name.runes.first).toUpperCase();
}

final Map<String, NumberFormat> _intFormats = <String, NumberFormat>{};

NumberFormat _intFormatFor(String languageCode) => _intFormats.putIfAbsent(
    languageCode, () => NumberFormat.decimalPattern(languageCode));

/// Western digits, always — rank plates and scores do not localise.
String latinInt(int value) => _intFormatFor('en').format(value);

/// A 0–5 rating as the spec writes it: one decimal, Western digits.
String latinScore(double value) => value.toStringAsFixed(1);

/// Counts that read as prose follow the locale's digits.
String localeInt(BuildContext context, int value) =>
    _intFormatFor(Localizations.localeOf(context).languageCode).format(value);

/// One decimal in the locale's digits — used for "2.1 km".
String localeDistance(BuildContext context, double km) {
  final languageCode = Localizations.localeOf(context).languageCode;
  return NumberFormat('0.0', languageCode).format(km);
}

/// A price in Western digits, dropping ".00" on whole numbers.
///
/// Matches `DiscoveryProductCard.formatPrice`: Egyptian storefronts price in
/// Western numerals regardless of UI language, and the spec keeps prices in
/// Roboto 900 in both.
String latinPrice(double value) {
  if (value == value.roundToDouble()) {
    return _intFormatFor('en').format(value.round());
  }
  return NumberFormat('#,##0.00', 'en').format(value);
}
