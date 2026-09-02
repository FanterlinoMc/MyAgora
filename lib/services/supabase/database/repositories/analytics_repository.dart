import '../../../../helpers/app_logger.dart';
import '../../../../systems/analytics_dashboard.dart';
import '../db_service.dart';

/// Repository for store analytics and dashboard metrics
class AnalyticsRepository {
  final SupabaseDBService _dbService = SupabaseDBService();

  static const String _ordersTable = 'orders';

  /// Fetch dashboard data for a store
  Future<AnalyticsData> getStoreAnalytics(String storeId) async {
    try {
      AppLogger.debug('Fetching analytics for store: $storeId');

      // 1. Fetch all orders for this store
      final orders = await _dbService.select(
        table: _ordersTable,
        filters: {'store_id': storeId},
      );

      if (orders.isEmpty) {
        return AnalyticsData(
          totalRevenue: 0.0,
          totalOrders: 0,
          averageOrderValue: 0.0,
          dailyRevenue: {},
          dailyOrders: {},
          mostOrderedItems: [],
          todayRevenue: 0.0,
          todayOrders: 0,
          averageOrderTime: 0.0,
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
        orderItemsByOrderId.putIfAbsent(orderId, () => <Map<String, dynamic>>[]).add(item);
      }

      // 2. Calculate metrics
      double totalRevenue = 0.0;
      int totalOrders = orders.length;
      Map<String, double> dailyRevenue = {};
      Map<String, int> dailyOrders = {};
      Map<String, int> itemCounts = {};
      Map<String, double> itemRevenue = {};
      Map<String, String> itemNames = {};

      double todayRevenue = 0.0;
      int todayOrders = 0;
      final now = DateTime.now();
      final todayStr = _formatDate(now);

      for (final order in orders) {
        final orderId = order['id']?.toString() ?? '';
        final orderItems = orderItemsByOrderId[orderId] ??
            _listOfMaps(order['items_detail']).ifEmpty(_listOfMaps(order['items']));
        final revenue = _doubleValue(
          order['total_price'],
          fallback: orderItems.fold<double>(
            0.0,
            (sum, item) => sum + _doubleValue(item['subtotal']),
          ),
        );
        final createdAt = DateTime.tryParse(order['created_at']?.toString() ?? '') ??
            DateTime.now();
        final dateStr = _formatDate(createdAt);

        totalRevenue += revenue;

        // Daily stats
        dailyRevenue[dateStr] = (dailyRevenue[dateStr] ?? 0) + revenue;
        dailyOrders[dateStr] = (dailyOrders[dateStr] ?? 0) + 1;

        // Today stats
        if (dateStr == todayStr) {
          todayRevenue += revenue;
          todayOrders++;
        }

        // Item stats
        for (final item in orderItems) {
          final itemName = item['product_name']?.toString() ??
              item['name']?.toString() ??
              'Unknown';
          final itemId = item['product_id']?.toString() ??
              item['menu_item_id']?.toString() ??
              item['id']?.toString() ??
              'unknown';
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
          itemNames[itemId] = itemName;
        }
      }

      // 3. Peak Hour (simple calculation)
      Map<int, int> hourCounts = {};
      for (final order in orders) {
        final createdAt = DateTime.tryParse(order['created_at']?.toString() ?? '') ??
            DateTime.now();
        final hour = createdAt.hour;
        hourCounts[hour] = (hourCounts[hour] ?? 0) + 1;
      }
      int? peakHour;
      int maxOrdersInHour = 0;
      hourCounts.forEach((hour, count) {
        if (count > maxOrdersInHour) {
          maxOrdersInHour = count;
          peakHour = hour;
        }
      });

      // 4. Most Ordered Items
      final mostOrderedItems = itemCounts.entries.map((e) {
        return OrderedItemStats(
          name: itemNames[e.key] ?? 'Unknown',
          menuItemId: e.key,
          totalQuantity: e.value,
          totalRevenue: itemRevenue[e.key] ?? 0.0,
        );
      }).toList();
      mostOrderedItems.sort((a, b) => b.totalQuantity.compareTo(a.totalQuantity));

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
        averageOrderTime: 0.0, // This would require order completion timestamps
      );
    } catch (e) {
      AppLogger.error('Failed to get store analytics: $e');
      rethrow;
    }
  }

  String _formatDate(DateTime dt) {
    return '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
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
