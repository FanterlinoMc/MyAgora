// Where every figure on the analytics screen comes from.
//
// This reads `orders` filtered on `store_id` alone — the same rows screens 2f,
// 2h and 3c read — so for a coffee-shop store it necessarily blends counter
// orders with marketplace delivery orders. That mix is counted here
// (`inStoreOrders`) rather than hidden, so the screen can say so.
//
// FIXED HERE, 2026-09-12 — three arithmetic bugs, each of which had been
// quietly producing a wrong number:
//
//  1. Cancelled orders counted as revenue. There was no status filter at all,
//     so a refunded order raised total revenue, the daily bar and the item
//     board. Voided orders are now excluded from every money and item figure
//     and counted separately, because "you took no orders" and "every order
//     you took was cancelled" are different truths and the screen says which.
//  2. `created_at` is a TIMESTAMPTZ and parses as UTC, but "today" was built
//     from a *local* `DateTime.now()`. In Cairo (UTC+3) every order placed
//     between midnight and 03:00 local landed in the previous day's bucket and
//     fell out of "today". `dashboard_data.dart` documents this bug as the
//     reason 2h derives its own today-count; bucketing now happens after
//     `.toLocal()`, so that workaround and this agree.
//  3. `peakHour` was the UTC hour — three hours off in Cairo — and ties broke
//     by map iteration order, so two equally busy hours gave a different
//     answer on each load. It is local now, and a tie goes to the earlier
//     hour.
//
// NOT FIXED, because nothing writes the data:
//  · `averageOrderTime` is still 0. It needs a completion timestamp, and the
//    only column for one (`deliveries.actual_time`) is written by nothing in
//    `lib/`. The field is kept so existing call sites compile; the screen does
//    not draw it.
//
// KNOWN CEILING: PostgREST caps a select, so this asks for one row more than
// [maxOrderRows] and reports `truncated` when it gets it. Beyond that the
// figures cover the most recent [maxOrderRows] orders, not all time, and the
// screen says so instead of printing an all-time total that is not one.

import '../../../../helpers/app_logger.dart';
import '../../../../systems/analytics_dashboard.dart';
import '../db_service.dart';

/// Repository for store analytics and dashboard metrics
class AnalyticsRepository {
  final SupabaseDBService _dbService = SupabaseDBService();

  static const String _ordersTable = 'orders';

  /// The most orders a single read will account for — declared on
  /// [AnalyticsData], because the screen prints it and two copies would drift.
  /// Asking for one more than the cap is how a truncated answer is told apart
  /// from a complete one.
  static const int maxOrderRows = AnalyticsData.maxOrderRows;

  /// Statuses that mean the order earned nothing.
  ///
  /// An exclusion rather than an allow-list of paying states, for the reason
  /// `dashboard_data.dart` sets out at `_settledOrderStatuses`: `orders.status`
  /// is free TEXT and at least three files write vocabularies into it, so an
  /// allow-list would silently drop revenue it had not been told about. This
  /// set is deliberately *not* that one — 2h asks "is this order still open",
  /// which is a different question: `delivered` and `completed` are settled but
  /// they are also paid, and belong in revenue.
  ///
  /// `dashboard_data.dart` holds the near-twin of this set. They answer
  /// different questions and are both private, but the pair is worth sharing
  /// the day a third screen needs either.
  static const Set<String> voidStatuses = <String>{
    'cancelled',
    'canceled',
    'refunded',
    'returned',
    'rejected',
    'failed',
    'void',
  };

  /// Fetch dashboard data for a store
  Future<AnalyticsData> getStoreAnalytics(String storeId) async {
    try {
      AppLogger.debug('Fetching analytics for store: $storeId');

      // Newest first, so a truncated read keeps the recent days the screen
      // draws rather than the oldest ones nobody is looking at.
      final fetched = await _dbService.select(
        table: _ordersTable,
        filters: {'store_id': storeId},
        ordering: [OrderOption(column: 'created_at', ascending: false)],
        limit: maxOrderRows + 1,
      );

      final truncated = fetched.length > maxOrderRows;
      final orders = truncated ? fetched.sublist(0, maxOrderRows) : fetched;

      if (orders.isEmpty) {
        return AnalyticsData(
          totalRevenue: 0.0,
          totalOrders: 0,
          averageOrderValue: 0.0,
          dailyRevenue: const {},
          dailyOrders: const {},
          mostOrderedItems: const [],
          todayRevenue: 0.0,
          todayOrders: 0,
        );
      }

      final orderIds = orders
          .map((order) => order['id']?.toString() ?? '')
          .where((id) => id.isNotEmpty)
          .toList();
      final persistedOrderItems = orderIds.isEmpty
          ? const <Map<String, dynamic>>[]
          : List<Map<String, dynamic>>.from(
              await _dbService.client
                  .from('order_items')
                  .select()
                  .inFilter('order_id', orderIds),
            );
      final orderItemsByOrderId = <String, List<Map<String, dynamic>>>{};
      for (final item in persistedOrderItems) {
        final orderId = item['order_id']?.toString() ?? '';
        if (orderId.isEmpty) {
          continue;
        }
        orderItemsByOrderId
            .putIfAbsent(orderId, () => <Map<String, dynamic>>[])
            .add(item);
      }

      double totalRevenue = 0.0;
      int totalOrders = 0;
      int cancelledOrders = 0;
      int inStoreOrders = 0;
      int itemisedOrders = 0;
      final Map<String, double> dailyRevenue = {};
      final Map<String, int> dailyOrders = {};
      final Map<String, int> itemCounts = {};
      final Map<String, double> itemRevenue = {};
      final Map<String, String> itemNames = {};
      final Map<int, int> hourCounts = {};

      double todayRevenue = 0.0;
      int todayOrders = 0;
      DateTime? firstOrderAt;
      DateTime? lastOrderAt;

      final now = DateTime.now();
      final todayStr = _formatDate(now);

      for (final order in orders) {
        // A row whose timestamp cannot be read is not silently stamped with
        // "now" — that invented a bar on today's column for every unparseable
        // row. It is counted, and left out of every dated figure.
        final createdAt =
            DateTime.tryParse(order['created_at']?.toString() ?? '')?.toLocal();

        if (_isVoid(order)) {
          cancelledOrders++;
          continue;
        }

        totalOrders++;
        if (_isInStore(order)) inStoreOrders++;

        final orderId = order['id']?.toString() ?? '';
        final orderItems = orderItemsByOrderId[orderId] ??
            _listOfMaps(order['items_detail'])
                .ifEmpty(_listOfMaps(order['items']));
        if (orderItems.isNotEmpty) itemisedOrders++;

        // `total_price` is the goods subtotal: `marketplace_checkout` writes
        // SUM(price × quantity) and `orders.delivery_fee` does not exist until
        // `20260912_add_order_delivery_fee.sql` is applied. Every money figure
        // built from it is labelled "goods only" on the screen, as 3c labels
        // the same column.
        final revenue = _doubleValue(
          order['total_price'],
          fallback: orderItems.fold<double>(
            0.0,
            (sum, item) => sum + _doubleValue(item['subtotal']),
          ),
        );

        totalRevenue += revenue;

        if (createdAt != null) {
          if (firstOrderAt == null || createdAt.isBefore(firstOrderAt)) {
            firstOrderAt = createdAt;
          }
          if (lastOrderAt == null || createdAt.isAfter(lastOrderAt)) {
            lastOrderAt = createdAt;
          }

          final dateStr = _formatDate(createdAt);
          dailyRevenue[dateStr] = (dailyRevenue[dateStr] ?? 0) + revenue;
          dailyOrders[dateStr] = (dailyOrders[dateStr] ?? 0) + 1;

          if (dateStr == todayStr) {
            todayRevenue += revenue;
            todayOrders++;
          }

          hourCounts[createdAt.hour] = (hourCounts[createdAt.hour] ?? 0) + 1;
        }

        for (final item in orderItems) {
          final itemName = item['product_name']?.toString() ??
              item['name']?.toString() ??
              '';
          final itemId = item['product_id']?.toString() ??
              item['menu_item_id']?.toString() ??
              item['id']?.toString() ??
              // Falls back to the name so two unidentified lines for different
              // products do not merge into one board row. Was 'unknown', which
              // merged every one of them.
              itemName;
          if (itemId.isEmpty) continue;

          final qty = _intValue(item['quantity'], fallback: 1);
          final itemTotal = _doubleValue(
            item['subtotal'],
            fallback: _doubleValue(
                  item['unit_price'],
                  fallback: _doubleValue(item['price']),
                ) *
                qty,
          );

          itemCounts[itemId] = (itemCounts[itemId] ?? 0) + qty;
          itemRevenue[itemId] = (itemRevenue[itemId] ?? 0) + itemTotal;
          // An empty name is left empty rather than filled with an English
          // 'Unknown' the Arabic screen would also print; the screen renders
          // the gap itself.
          itemNames[itemId] = itemName;
        }
      }

      // Ties go to the earlier hour, so two equally busy hours give the same
      // answer on every load. Was decided by map iteration order.
      int? peakHour;
      int peakHourOrders = 0;
      final hours = hourCounts.keys.toList()..sort();
      for (final hour in hours) {
        final count = hourCounts[hour] ?? 0;
        if (count > peakHourOrders) {
          peakHourOrders = count;
          peakHour = hour;
        }
      }

      final mostOrderedItems = itemCounts.entries.map((e) {
        return OrderedItemStats(
          name: itemNames[e.key] ?? '',
          menuItemId: e.key,
          totalQuantity: e.value,
          totalRevenue: itemRevenue[e.key] ?? 0.0,
        );
      }).toList();
      mostOrderedItems
          .sort((a, b) => b.totalQuantity.compareTo(a.totalQuantity));

      return AnalyticsData(
        totalRevenue: totalRevenue,
        totalOrders: totalOrders,
        averageOrderValue: totalOrders > 0 ? totalRevenue / totalOrders : 0.0,
        dailyRevenue: dailyRevenue,
        dailyOrders: dailyOrders,
        mostOrderedItems: mostOrderedItems,
        todayRevenue: todayRevenue,
        todayOrders: todayOrders,
        peakHour: peakHour,
        peakHourOrders: peakHourOrders,
        cancelledOrders: cancelledOrders,
        inStoreOrders: inStoreOrders,
        itemisedOrders: itemisedOrders,
        firstOrderAt: firstOrderAt,
        lastOrderAt: lastOrderAt,
        truncated: truncated,
      );
    } catch (e) {
      AppLogger.error('Failed to get store analytics: $e');
      rethrow;
    }
  }

  /// Local date, `YYYY-MM-DD`. The caller has already converted the instant.
  String _formatDate(DateTime dt) {
    return '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
  }

  bool _isVoid(Map<String, dynamic> row) {
    final status = (row['status'] ?? row['orderStatus'] ?? '')
        .toString()
        .trim()
        .toLowerCase();
    return voidStatuses.contains(status);
  }

  /// The same three tells `servicescoffee_shop_service._isInStoreRow` uses.
  bool _isInStore(Map<String, dynamic> row) {
    final orderType = row['order_type']?.toString().trim().toLowerCase() ?? '';
    if (orderType == 'in_store') return true;
    final metadata = _metadata(row);
    if (metadata['source']?.toString() == 'pos_in_store') return true;
    return metadata['table_id'] != null ||
        metadata['tableId'] != null ||
        row['table_id'] != null ||
        row['tableId'] != null;
  }

  Map<String, dynamic> _metadata(Map<String, dynamic> row) {
    final value = row['metadata'];
    if (value is Map<String, dynamic>) return value;
    if (value is Map) {
      return value.map((key, item) => MapEntry(key.toString(), item));
    }
    return <String, dynamic>{};
  }

  List<Map<String, dynamic>> _listOfMaps(dynamic value) {
    if (value is! List) {
      return const <Map<String, dynamic>>[];
    }

    return value
        .whereType<Map>()
        .map((row) => Map<String, dynamic>.from(row))
        .toList();
  }

  double _doubleValue(dynamic value, {double fallback = 0.0}) {
    if (value is num) {
      return value.toDouble();
    }
    return double.tryParse(value?.toString() ?? '') ?? fallback;
  }

  int _intValue(dynamic value, {int fallback = 0}) {
    if (value is num) {
      return value.toInt();
    }
    return int.tryParse(value?.toString() ?? '') ?? fallback;
  }
}

extension on List<Map<String, dynamic>> {
  List<Map<String, dynamic>> ifEmpty(List<Map<String, dynamic>> fallback) {
    return isEmpty ? fallback : this;
  }
}
