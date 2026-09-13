// Derivations behind screen 3c — the business dashboard on desktop.
//
// Everything the mobile dashboard already sources is reused from
// `components/dashboard_data.dart` rather than recomputed; this file holds only
// what the desktop composition adds — the board size under the rank, the
// orders queue, and the newest review. Same rule as that file: nothing here
// invents a number, and a value that cannot be sourced comes back null.

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../Models/review.dart';
import '../../../l10n/app_localizations.dart';
import '../../../providers/realtime_ranking_providers.dart';
import '../../pages/StoerViews/components/store_profile_data.dart';
import '../../pages/User/orders_data.dart';
import '../../pages/explore/category_theme.dart' show localizedCategoryTitle;
import '../components/dashboard_data.dart';
import '../components/order_fulfilment.dart';

/// How many stores sit on the board a rank was read from, or null while that
/// board has not answered.
///
/// Keyed on the board the rank *came from* — `StoreRankStanding.category`,
/// null meaning the global board — never on the store's own category.
/// `storeRankStandingProvider` falls back to the global board when a store is
/// missing from its category board, and sizing that rank against the category
/// would print "#9 of 4 stores in Fashion". The same reasoning `dash_bord.dart`
/// applies to the movement provider.
final dashboardBoardSizeProvider =
    Provider.autoDispose.family<int?, String?>((ref, category) {
  // 'All' is matched by identity inside `rankingStreamProvider`, so the
  // capitalisation here is load-bearing.
  final board = ref.watch(rankingStreamProvider(category ?? 'All'));
  return board.valueOrNull?.length;
});

/// "of 42 stores in Fashion", "of 42 stores overall", or the plain board name
/// when the size is unknown or the board holds only this store — "of 1 stores"
/// is the kind of sentence the redesign exists to stop shipping.
String dashboardBoardCaption(
  BuildContext context,
  AppLocalizations l10n,
  StoreRankStanding standing,
  int? boardSize,
) {
  // The board's name as a reader sees it. `standing.category` keeps the
  // database's spelling for the provider key (dashboardBoardSizeProvider).
  final category = standing.category == null
      ? null
      : localizedCategoryTitle(l10n, standing.category);
  if (boardSize == null || boardSize < 2) {
    return category == null
        ? l10n.dashboardRankedOverall
        : l10n.dashboardRankedIn(category);
  }
  final count = localeInt(context, boardSize);
  return category == null
      ? l10n.dashboardOfStoresOverall(count)
      : l10n.dashboardOfStoresIn(count, category);
}

/// The tier a rank earns, by the rule screen 3a's board already applies:
/// first wears gold, the rest of the podium silver, and below third there is
/// no tier to claim. The spec's drawing puts GOLD beside a #3; the board does
/// not, and the owner's dashboard cannot award a tier the public board denies.
String? dashboardTierLabel(AppLocalizations l10n, int rank) {
  if (rank == 1) return l10n.rankedGoldTier;
  if (rank == 2 || rank == 3) return l10n.rankedSilverTier;
  return null;
}

/// One row of the orders queue.
///
/// Read through `ShopperOrder.fromRow` so the reference, item count and goods
/// total are parsed exactly the way screen 2f parses the same row for the
/// shopper — the two sides of one order must not disagree about it.
class DashboardQueueOrder {
  final ShopperOrder order;

  /// Read here rather than from `ShopperOrder.isPickup`, which tests
  /// `order_type == 'pickup'` — a value nothing writes. Checkout writes
  /// `'delivery'` or `'in_store'`, so the only reliable question is whether
  /// the order is a delivery; anything else is collected in store. The same
  /// test the store's own `orders.dart` makes.
  ///
  /// This is the *label's* question, and it treats an unrecorded `order_type`
  /// as a delivery because that is what the row's `delivery_address` implies
  /// and what this queue has always said. The fulfilment *ladder* asks a
  /// stricter question — [StoreOrderTarget.type] — which has a third answer
  /// for an unrecorded type, so no order is ever offered "out for delivery"
  /// without positive evidence that it is one.
  final bool isDelivery;

  /// Everything the fulfilment ladder needs, read off the same row.
  final StoreOrderTarget target;

  const DashboardQueueOrder({
    required this.order,
    required this.isDelivery,
    required this.target,
  });

  factory DashboardQueueOrder.fromRow(Map<String, dynamic> row) {
    final type = (row['order_type'] ?? '').toString().trim().toLowerCase();
    return DashboardQueueOrder(
      order: ShopperOrder.fromRow(row),
      isDelivery: type.isEmpty || type == 'delivery',
      target: StoreOrderTarget.fromRow(row),
    );
  }

  /// The carriage this row records, or null when it records none — delegated
  /// to `ShopperOrder` rather than re-derived, so the figure the store reads
  /// and the figure the shopper reads come out of one parser.
  double? get deliveryFee => order.deliveryFee;

  /// What the shopper actually pays. Equal to the goods when no fee was
  /// recorded, which is why the caption under the figure has to say which.
  double get grandTotal => order.grandTotal;

  /// True when this order is waiting on the store to accept it.
  ///
  /// Only a stored `'pending'`. Both checkout RPCs insert `'pending'` and move
  /// the row to `'confirmed'` inside the same transaction, so a marketplace
  /// order almost never sits here — and the Accept button is therefore almost
  /// never drawn. That is the honest outcome: the button appears exactly when
  /// there is something to accept (legacy rows, direct inserts, the column
  /// default), and nowhere else.
  bool get awaitsAcceptance => order.status == 'pending';
}

/// The status an accepted order moves to. `confirmed` is the next step in the
/// schema's own vocabulary (`pending · confirmed · preparing · …`) and the
/// state the checkout RPCs themselves set on a placed order.
const String dashboardAcceptedStatus = 'confirmed';

/// Orders still open, newest first, as queue rows.
///
/// "Open" is the same predicate the mobile dashboard's Orders badge uses
/// (`dashboardOpenOrders`), so the desktop queue and the count beside it
/// cannot disagree. The stream is already ordered by `created_at` descending.
List<DashboardQueueOrder> dashboardQueue(List<Map<String, dynamic>> rows) {
  return <DashboardQueueOrder>[
    for (final row in rows)
      if (!orderIsSettled(row)) DashboardQueueOrder.fromRow(row),
  ];
}

/// The most recent review, or null when there are none.
///
/// Picked by the latest `createdAt` rather than `.first`: the review stream
/// is not guaranteed to arrive sorted, which is why screen 2c sorts it
/// client-side before listing it.
Review? dashboardNewestReview(List<Review> reviews) {
  Review? newest;
  for (final review in reviews) {
    if (newest == null || review.createdAt.isAfter(newest.createdAt)) {
      newest = review;
    }
  }
  return newest;
}

/// The closing sentence under the score breakdown, chosen by arithmetic.
///
/// The same decision screen 2h's climb panel makes (`_ClosingNote` there is
/// private), over the same `dashboardBiggestGain`, so the two dashboards give
/// one owner one piece of advice. Empty when there is nothing to say.
String dashboardClosingNote(
  BuildContext context,
  AppLocalizations l10n,
  DashboardStanding standing,
) {
  if (!standing.hasReviews) return '';

  switch (dashboardBiggestGain(standing)) {
    case DashboardGain.ratingWeight:
      return l10n.dashboardGainRatingWeight(
        localeInt(context, standing.reviewsToFullStrength),
      );
    case DashboardGain.helpfulness:
      return l10n.dashboardGainHelpfulness(
        localeInt(context, standing.reviewCount),
      );
    case DashboardGain.freshness:
      return l10n.dashboardGainFreshness(
        localeInt(context, standing.reviewCount),
      );
    case null:
      return l10n.dashboardGainNone;
  }
}
