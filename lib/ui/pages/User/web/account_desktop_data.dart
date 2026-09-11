// What the desktop account screen (spec 4f) reads that screens 2f and 2g do not
// already hand it.
//
// Almost nothing. The order split, the status vocabulary, the track, the
// money and the counts all come from `orders_data.dart` and `you_data.dart`
// unchanged, so the phone and the desktop cannot tell a shopper two different
// things about the same order. What is added here is small and read-only:
//
//   • per-item photographs — the desktop card lists every line with its own
//     54px thumbnail, and `ShopperOrderItem` does not carry one;
//   • the account's total order count, for the rail;
//   • the id of the store this account owns, if any, so "Write a review" is
//     not offered on the owner's own store (screen 2c's rule).

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../helpers/streams_providers.dart';
import '../../../../providers/auth_provider.dart';
import '../orders_data.dart';

/// One order as the desktop card draws it: 2f's [ShopperOrder], plus a photo
/// per line.
class AccountOrder {
  final ShopperOrder order;

  /// Aligned index-for-index with [ShopperOrder.items]. May be shorter than
  /// it (never longer); read it through [photoAt], which returns `''` — the
  /// glyph fallback — for any line it does not cover.
  final List<String> itemPhotos;

  const AccountOrder({required this.order, required this.itemPhotos});

  String photoAt(int index) =>
      index < itemPhotos.length ? itemPhotos[index] : '';

  factory AccountOrder.fromRow(Map<String, dynamic> row) {
    final photos = <String>[];
    final rawItems = row['items_detail'] ?? row['items'];
    if (rawItems is List) {
      for (final raw in rawItems) {
        // The same skip `ShopperOrder.fromRow` applies. The alignment between
        // this list and `order.items` depends on both parsers dropping exactly
        // the same entries, so if that rule ever changes, change it here too.
        if (raw is! Map) continue;
        final photo = (raw['photo_url'] ?? raw['photoUrl'])?.toString() ?? '';
        photos.add(photo.trim());
      }
    }
    return AccountOrder(order: ShopperOrder.fromRow(row), itemPhotos: photos);
  }
}

/// Both tabs of one snapshot — split by the very predicate 2f's tabs and 2g's
/// tile ask (`orderIsSettled`, via [ShopperOrder.settled]).
class AccountOrdersSplit {
  final List<AccountOrder> active;
  final List<AccountOrder> completed;

  const AccountOrdersSplit({required this.active, required this.completed});

  factory AccountOrdersSplit.of(Iterable<Map<String, dynamic>> rows) {
    final active = <AccountOrder>[];
    final completed = <AccountOrder>[];
    for (final row in rows) {
      final entry = AccountOrder.fromRow(row);
      (entry.order.settled ? completed : active).add(entry);
    }
    return AccountOrdersSplit(active: active, completed: completed);
  }

  List<AccountOrder> forTab(OrdersTab tab) =>
      tab == OrdersTab.active ? active : completed;

  int get total => active.length + completed.length;

  bool get isEmpty => active.isEmpty && completed.isEmpty;
}

/// Every order on the account, or `null` while the stream has not answered —
/// the rail's Orders count. Null is not zero: the rail drops the number
/// rather than claiming an empty history it has not read.
final accountOrderTotalProvider = Provider.autoDispose<int?>((ref) {
  final snapshot = ref.watch(getUserOrders).valueOrNull;
  return snapshot?.docs.length;
});

/// The id of the store this account owns, or `''` when it owns none (or the
/// row has not arrived). `appStoreStreamProvider` selects `stores` by
/// `owner_id = auth id`, so this is the one store the `reviews_reject_self`
/// trigger would refuse a review of.
final accountOwnStoreIdProvider = Provider.autoDispose<String>((ref) {
  final doc = ref.watch(appStoreStreamProvider).valueOrNull;
  if (doc == null || !doc.exists) return '';
  return doc.id.trim();
});

/// "6 Sep, 2:20 PM" — or with the year, for an order from another year.
///
/// Built from `MaterialLocalizations` rather than a `DateFormat` so the date
/// follows the active locale with no separate intl initialisation, the choice
/// screen 3c's masthead makes for the same reason. `null` when the row has no
/// `created_at`.
String? accountPlacedLabel(BuildContext context, DateTime? placedAt) {
  if (placedAt == null) return null;
  final local = placedAt.toLocal();
  final material = MaterialLocalizations.of(context);
  final day = local.year == DateTime.now().year
      ? material.formatShortMonthDay(local)
      : material.formatShortDate(local);
  final time = material.formatTimeOfDay(TimeOfDay.fromDateTime(local));
  return '$day, $time';
}
