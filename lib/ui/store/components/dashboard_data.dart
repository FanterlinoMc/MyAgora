// Derivations behind screen 2h — the business dashboard.
//
// Same rule as `explore/components/ranked_formatting.dart` and
// `StoerViews/components/store_profile_data.dart`: nothing here invents a
// number. Where a value cannot be sourced it comes back null or absent and the
// caller renders an honest gap — a missing tile, not a placeholder inside one.
//
// The one thing this file is careful about above all others: every term of the
// climb panel is computed with the *same* arithmetic the server scores with.
// Scores and ranks are written server-side by `public.ranking_score`
// (`20260916_live_ranking_trigger.sql`: review triggers, plus the 15-minute
// `refresh_top_ranks` job), and the board reads those `top_ranks` rows without
// recomputing them. `RealtimeRankingService.calculateExplainability` is the
// same formula in Dart, used only to take a score apart for a breakdown, so an
// owner reading "+0.11 of 0.30" here is reading a real component of the score
// behind the rank shown above it — not a parallel invention that happens to
// look similar. Freshness counts `created_at`, as the server does.

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../Models/review.dart';
import '../../../Models/store.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/repository_providers.dart';
import '../../../providers/review_providers.dart';
import '../../reviews/realtime_ranking_service.dart';

/// The signed-in owner's own store, or null.
///
/// Sourced from `appStoreStreamProvider`, which streams `stores` filtered by
/// `owner_id = current user`. Deliberately **not** `resolvedProfileStoreProvider`
/// — that one prefers `cacheState.randomString`, the id of the last store the
/// user *looked at*, so an owner who browsed a rival and then opened the
/// dashboard would be shown the rival's store and the rival's orders.
final dashboardStoreProvider =
    Provider.autoDispose<AsyncValue<StoreModel?>>((ref) {
  return ref.watch(appStoreStreamProvider).whenData((doc) {
    if (doc == null || !doc.exists) return null;
    final data = doc.data();
    if (data.isEmpty) return null;
    final store = StoreModel.fromMap(Map<String, dynamic>.from(data));
    return store.id.isEmpty ? null : store;
  });
});

/// Every order row belonging to [storeId], newest first.
///
/// Keyed on the store id rather than resolved inside, for the reason above.
/// Raw rows rather than `Order` models: `Order` is the in-store/POS shape and
/// filtering through it would drop the delivery orders a non-café owner lives
/// on.
final dashboardOrdersProvider = StreamProvider.autoDispose
    .family<List<Map<String, dynamic>>, String>((ref, storeId) {
  if (storeId.isEmpty) {
    return Stream<List<Map<String, dynamic>>>.value(
      const <Map<String, dynamic>>[],
    );
  }
  return ref.watch(orderRepositoryProvider).observeStoreOrders(storeId);
});

/// Orders placed since local midnight.
///
/// `created_at` is a `TIMESTAMPTZ`, so it parses as UTC; `.toLocal()` before
/// comparing is what makes "today" mean the owner's today. Without it the day
/// boundary sits at 02:00 or 03:00 Cairo time — the bug
/// `analytics_repository._formatDate` still has, which is why this count is
/// derived here rather than read from `AnalyticsData.todayOrders`.
///
/// The comparison mixes a converted-local instant against a naive-local
/// midnight on purpose, and it is correct: `isBefore` compares
/// `microsecondsSinceEpoch`, and `.toLocal()` has already put the parsed row on
/// the same timeline the naive `DateTime(y, m, d)` sits on. Dropping the
/// `.toLocal()` is precisely the bug being avoided.
int dashboardOrdersToday(List<Map<String, dynamic>> rows) {
  final now = DateTime.now();
  final midnight = DateTime(now.year, now.month, now.day);
  var count = 0;
  for (final row in rows) {
    final createdAt = DateTime.tryParse(row['created_at']?.toString() ?? '');
    if (createdAt == null) continue;
    if (!createdAt.toLocal().isBefore(midnight)) count++;
  }
  return count;
}

/// Order statuses that mean the order is over, one way or the other.
///
/// The same set screen 2g uses for the shopper's side of the identical
/// question (`you_data.dart`'s `_settledOrderStatuses`), mirrored rather than
/// shared because that one is private — the two screens must agree on what an
/// open order is, since they can be counting the same row.
///
/// Deliberately an exclusion rather than an allow-list of open states. There
/// is no single vocabulary to allow-list: `orders.status` is free TEXT whose
/// schema comment names `pending · confirmed · preparing · out_for_delivery ·
/// delivered · cancelled`, while `servicescoffee_shop_service._normalizeStatus`
/// also writes `ready` and `completed`, and `orders.dart` falls back to
/// `processing`. An allow-list would silently drop whichever of those it had
/// not been told about, and the badge would just never appear. Excluding the
/// terminal states instead fails the other way, and matches the shape of
/// `_activeStatus`, which is that file's own answer to this question.
///
/// An unreadable status therefore counts as open, which is the honest default
/// and what `_normalizeStatus` already assumes: an order whose state we cannot
/// read has not been shown to have finished.
const Set<String> _settledOrderStatuses = <String>{
  'delivered',
  'completed',
  'cancelled',
  'canceled',
  'refunded',
  'returned',
};

/// How many orders are still open.
int dashboardOpenOrders(List<Map<String, dynamic>> rows) {
  var count = 0;
  for (final row in rows) {
    final status = (row['status'] ?? row['orderStatus'] ?? '')
        .toString()
        .trim()
        .toLowerCase();
    if (!_settledOrderStatuses.contains(status)) count++;
  }
  return count;
}

/// How far back "What is selling" looks, in days. The section's note says the
/// same number, so the window is never implied.
const int dashboardSellingDays = 30;

/// How many products "What is selling" lists.
const int dashboardSellingLimit = 5;

/// Order statuses whose goods never changed hands. Deliberately NOT
/// [_settledOrderStatuses]: that set also holds `delivered` and `completed`,
/// which are exactly the sales this section counts.
const Set<String> _voidOrderStatuses = <String>{
  'cancelled',
  'canceled',
  'refunded',
  'returned',
};

/// The English placeholders `_enrichOrders` writes for an item it could not
/// name. A real name seen on another line of the same product replaces them.
const Set<String> _itemNamePlaceholders = <String>{
  '',
  'Product',
  'Product not available',
};

/// One product's line in "What is selling".
class DashboardSeller {
  /// The product's name as the order line recorded it. Display it through
  /// `orderProductNameLabel`, which turns a placeholder into the reader's
  /// language.
  final String rawName;

  /// Units ordered: the sum of the lines' `quantity`.
  final int units;

  /// The lines' recorded `subtotal`s summed: goods only, no delivery fee.
  final double revenue;

  const DashboardSeller({
    required this.rawName,
    required this.units,
    required this.revenue,
  });
}

/// What the store's own order rows say about the last [dashboardSellingDays].
class DashboardSellingSummary {
  /// Orders placed in the window, cancelled, refunded and returned excluded.
  final int ordersInWindow;

  /// Of those, how many carried a line breakdown (`order_items`, or the
  /// `items` JSON on the order). Zero with orders in the window means the
  /// breakdown was not recorded, which is not the same as "nothing sold".
  final int ordersWithItems;

  /// Most units first, at most [dashboardSellingLimit].
  final List<DashboardSeller> top;

  const DashboardSellingSummary({
    required this.ordersInWindow,
    required this.ordersWithItems,
    required this.top,
  });
}

/// Top products by units ordered over the last [dashboardSellingDays].
///
/// Built from the rows `dashboardOrdersProvider` already streams: each one
/// enriched by `OrderRepository._enrichOrders` with `items_detail`, the
/// store's `order_items` lines (readable by the owner under
/// `order_items_access`), or the order's own `items` JSON when there are none.
/// No new query, column or RPC, so it works on an unmigrated database.
///
/// `created_at` goes through `.toLocal()` for the reason
/// [dashboardOrdersToday] gives. A row with no readable timestamp cannot be
/// placed in the window and is left out. Lines group by `product_id`, falling
/// back to the name when an old line has no id. Revenue is the recorded
/// `subtotal` (`order_items.subtotal` is `NOT NULL`, written at checkout), so
/// it is what the shopper was charged for the goods, not today's price.
DashboardSellingSummary dashboardSellingFrom(
  List<Map<String, dynamic>> rows,
  DateTime now,
) {
  final cutoff = now.subtract(const Duration(days: dashboardSellingDays));
  var ordersInWindow = 0;
  var ordersWithItems = 0;
  final names = <String, String>{};
  final units = <String, int>{};
  final revenue = <String, double>{};

  for (final row in rows) {
    final createdAt = DateTime.tryParse(row['created_at']?.toString() ?? '');
    if (createdAt == null || createdAt.toLocal().isBefore(cutoff)) continue;
    final status = (row['status'] ?? row['orderStatus'] ?? '')
        .toString()
        .trim()
        .toLowerCase();
    if (_voidOrderStatuses.contains(status)) continue;
    ordersInWindow++;

    final items = row['items_detail'];
    if (items is! List || items.isEmpty) continue;
    var counted = false;
    for (final raw in items) {
      if (raw is! Map) continue;
      final quantity = _sellingInt(raw['quantity']);
      if (quantity <= 0) continue;
      final productId = raw['product_id']?.toString().trim() ?? '';
      final name = (raw['product_name'] ?? raw['name'] ?? '').toString().trim();
      final key = productId.isNotEmpty
          ? productId
          : (name.isEmpty ? '' : 'name:${name.toLowerCase()}');
      if (key.isEmpty) continue;
      counted = true;
      final known = names[key];
      if (known == null ||
          (_itemNamePlaceholders.contains(known) &&
              !_itemNamePlaceholders.contains(name))) {
        names[key] = name;
      }
      units[key] = (units[key] ?? 0) + quantity;
      revenue[key] = (revenue[key] ?? 0) + _sellingDouble(raw['subtotal']);
    }
    if (counted) ordersWithItems++;
  }

  final sellers = <DashboardSeller>[
    for (final key in units.keys)
      DashboardSeller(
        rawName: names[key] ?? '',
        units: units[key] ?? 0,
        revenue: revenue[key] ?? 0,
      ),
  ]..sort((a, b) {
      final byUnits = b.units.compareTo(a.units);
      if (byUnits != 0) return byUnits;
      final byRevenue = b.revenue.compareTo(a.revenue);
      if (byRevenue != 0) return byRevenue;
      return a.rawName.compareTo(b.rawName);
    });

  return DashboardSellingSummary(
    ordersInWindow: ordersInWindow,
    ordersWithItems: ordersWithItems,
    top: sellers.length > dashboardSellingLimit
        ? sellers.sublist(0, dashboardSellingLimit)
        : sellers,
  );
}

int _sellingInt(dynamic value) {
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? 0;
}

double _sellingDouble(dynamic value) {
  if (value is num) return value.toDouble();
  return double.tryParse(value?.toString() ?? '') ?? 0;
}

/// The three terms of the ranking score, each beside the ceiling it is
/// climbing toward.
///
/// `ratingWeight` is the multiplier the rating carries, not the rating: the
/// formula is `averageRating * confidence`, and `confidence` is
/// `min(1, log10(reviews + 1))`. It reaches 1 at nine reviews, which is the
/// single most actionable fact an owner can be told — below nine, more reviews
/// raise the score by themselves; at nine and above they do not.
class DashboardStanding {
  final double averageRating;
  final int reviewCount;
  final int helpfulCount;
  final int reviewsLast30Days;

  /// `min(1, log10(reviewCount + 1))` — 0 to 1.
  final double confidence;

  /// `averageRating * confidence` — 0 to 5.
  final double weightedRating;

  /// `min(0.3, helpfulCount / max(1, reviewCount))`.
  final double helpfulnessBoost;

  /// `min(0.2, reviewsLast30Days / max(1, reviewCount))`.
  final double freshnessBoost;

  /// The sum, clamped to 0–5. The same number `rankingStreamProvider` orders
  /// the board by.
  final double rankingScore;

  const DashboardStanding({
    required this.averageRating,
    required this.reviewCount,
    required this.helpfulCount,
    required this.reviewsLast30Days,
    required this.confidence,
    required this.weightedRating,
    required this.helpfulnessBoost,
    required this.freshnessBoost,
    required this.rankingScore,
  });

  /// Ceilings from `RealtimeRankingService`. Named here so the panel's "of
  /// 0.30" is the cap the maths actually applies rather than a caption.
  static const double helpfulnessCap = 0.3;
  static const double freshnessCap = 0.2;
  static const double ratingCap = 5;

  /// True once the rating carries its full weight in the ranking (9+ reviews).
  /// Compared against 0.999 rather than 1 because log10(10) lands a float
  /// epsilon short of one — the same guard `ranked_formatting.dart` uses.
  bool get ratingAtFullStrength => confidence >= 0.999;

  /// How many more reviews it would take to get there, or 0 when already
  /// there. log10(x + 1) >= 1 at x = 9.
  int get reviewsToFullStrength =>
      ratingAtFullStrength ? 0 : (9 - reviewCount).clamp(0, 9);

  /// There is nothing to explain to a store nobody has reviewed: every term is
  /// zero, and three empty bars would say "you are failing" when the true
  /// message is "you have not started".
  bool get hasReviews => reviewCount > 0;

  double get helpfulnessHeadroom =>
      (helpfulnessCap - helpfulnessBoost).clamp(0, helpfulnessCap);
  double get freshnessHeadroom =>
      (freshnessCap - freshnessBoost).clamp(0, freshnessCap);
}

/// The store's standing, built from its own review rows.
///
/// Uses `storeReviewsProvider` — the live stream screen 2c and 2b's score tile
/// already read — so the dashboard cannot disagree with the store's own public
/// profile about how many reviews it has.
///
/// Freshness counts a review from `createdAt`, as the server's
/// `public.ranking_score` counts `created_at`. Editing an old review does not
/// make it fresh again.
final dashboardStandingProvider = Provider.autoDispose
    .family<AsyncValue<DashboardStanding>, String>((ref, storeId) {
  if (storeId.isEmpty) {
    return const AsyncValue<DashboardStanding>.data(_emptyStanding);
  }

  return ref.watch(storeReviewsProvider(storeId)).whenData(
        (reviews) => dashboardStandingFrom(reviews, DateTime.now()),
      );
});

const DashboardStanding _emptyStanding = DashboardStanding(
  averageRating: 0,
  reviewCount: 0,
  helpfulCount: 0,
  reviewsLast30Days: 0,
  confidence: 0,
  weightedRating: 0,
  helpfulnessBoost: 0,
  freshnessBoost: 0,
  rankingScore: 0,
);

/// Pure, so the arithmetic can be exercised without a provider container.
/// [now] is a parameter for the same reason.
DashboardStanding dashboardStandingFrom(List<Review> reviews, DateTime now) {
  if (reviews.isEmpty) return _emptyStanding;

  final cutoff = now.subtract(const Duration(days: 30));
  var totalRating = 0;
  var helpfulCount = 0;
  var reviewsLast30Days = 0;

  for (final review in reviews) {
    totalRating += review.rating;
    helpfulCount += review.helpfulCount;
    final stamp = review.createdAt;
    if (stamp.isAfter(cutoff)) reviewsLast30Days++;
  }

  final averageRating = totalRating / reviews.length;

  // Delegated rather than re-derived: one formula, one owner. The map's keys
  // are the field names `RealtimeRankingService` documents.
  final terms = RealtimeRankingService.calculateExplainability(
    averageRating: averageRating,
    reviewCount: reviews.length,
    helpfulCount: helpfulCount,
    reviewsLast30Days: reviewsLast30Days,
  );

  double term(String key) => (terms[key] as num?)?.toDouble() ?? 0;

  return DashboardStanding(
    averageRating: term('baseRating'),
    reviewCount: reviews.length,
    helpfulCount: helpfulCount,
    reviewsLast30Days: reviewsLast30Days,
    confidence: term('confidence'),
    weightedRating: term('weightedRating'),
    helpfulnessBoost: term('helpfulnessBoost'),
    freshnessBoost: term('freshnessBoost'),
    rankingScore: term('rankingScore'),
  );
}

/// True when this store runs the in-store/POS surfaces — tables, and the
/// kitchen behind them.
///
/// Matched against the whole `stores.category` string rather than
/// `storePrimaryCategory`, which returns only the first comma segment: a store
/// listed as "Fashion, Coffee Shops" runs tables, and slicing to the first
/// segment would hide the POS from an owner who has one.
bool dashboardHasInStoreService(StoreModel store) {
  return store.categories
      .split(',')
      .map((segment) => segment.trim().toLowerCase())
      .contains('coffee shops');
}

/// A bonus as the panel writes it: two decimals, Western digits, signed.
///
/// Two decimals because the caps are 0.30 and 0.20 — one decimal would round a
/// real +0.11 to +0.1 and make two different standings look identical.
String dashboardBonus(double value) => '+${value.toStringAsFixed(2)}';

/// A ceiling as the panel writes it: "0.30", no sign.
String dashboardCap(double value) => value.toStringAsFixed(2);

/// How full a bar is, 0–1, guarding the divide.
double dashboardBarFill(double value, double cap) {
  if (cap <= 0) return 0;
  return (value / cap).clamp(0.0, 1.0);
}

/// Which term has the most room left, or null when nothing does.
///
/// This is what the panel's closing sentence is about, and it is chosen by
/// arithmetic rather than written once and left to go stale: below nine
/// reviews the rating's own weight is worth more than either bonus put
/// together, so that is the advice; above it, the larger headroom wins.
DashboardGain? dashboardBiggestGain(DashboardStanding standing) {
  if (!standing.hasReviews) return null;

  if (!standing.ratingAtFullStrength) {
    // Reaching full weight multiplies the whole rating, so its value is
    // `averageRating * (1 - confidence)` — routinely above 1.0, against
    // headroom measured in hundredths.
    return DashboardGain.ratingWeight;
  }

  if (standing.helpfulnessHeadroom <= 0 && standing.freshnessHeadroom <= 0) {
    return null;
  }

  return standing.helpfulnessHeadroom >= standing.freshnessHeadroom
      ? DashboardGain.helpfulness
      : DashboardGain.freshness;
}

/// The three things an owner can actually move.
enum DashboardGain { ratingWeight, helpfulness, freshness }

/// Western digits, always — rank plates, scores and bonuses do not localise.
/// The spec keeps every numeral in Roboto 900 Latin in both languages.
String dashboardScore(double value) => value.toStringAsFixed(1);

/// A count for a numeral plate. Deliberately not `NumberFormat`: these are
/// small integers on a 24/900 plate and a thousands separator would never
/// appear, while the locale's digits are the one thing they must not take.
String dashboardCount(int value) => value.toString();

/// The store's monogram, for the header tile when there is no photograph.
/// Derived from the name, never invented.
String dashboardMonogram(StoreModel store) {
  final name = store.businessName.trim();
  if (name.isEmpty) return '';
  return String.fromCharCode(name.runes.first).toUpperCase();
}
