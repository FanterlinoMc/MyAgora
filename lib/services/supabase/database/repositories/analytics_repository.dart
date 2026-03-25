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
        final revenue = (order['total_price'] as num).toDouble();
        final createdAt = DateTime.parse(order['created_at']);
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
        final items = order['items'] as List? ?? [];
        for (final item in items) {
          final itemName = item['name'] ?? 'Unknown';
          final itemId = item['product_id'] ?? item['menu_item_id'] ?? 'unknown';
          final qty = (item['quantity'] as num? ?? 1).toInt();
          final price = (item['price'] as num? ?? 0).toDouble();

          itemCounts[itemId] = (itemCounts[itemId] ?? 0) + qty;
          itemRevenue[itemId] = (itemRevenue[itemId] ?? 0) + (price * qty);
          itemNames[itemId] = itemName;
        }
      }

      // 3. Peak Hour (simple calculation)
      Map<int, int> hourCounts = {};
      for (final order in orders) {
        final createdAt = DateTime.parse(order['created_at']);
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
}
