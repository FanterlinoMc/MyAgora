import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../Widgets/adaptive_appbar.dart';
import '../l10n/app_localizations.dart';
import 'providers.dart';

class AnalyticsDashboard extends ConsumerWidget {
  final String storeId;

  const AnalyticsDashboard({
    super.key,
    required this.storeId,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l = AppLocalizations.of(context)!;
    final analyticsAsync = ref.watch(analyticsProvider(storeId));

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      appBar: AdaptiveAppBar(
        title: Text(l.analyticsDashboard),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: l.refresh,
            onPressed: () => ref.invalidate(analyticsProvider(storeId)),
          ),
        ],
      ),
      body: analyticsAsync.when(
        data: (analytics) {
          if (analytics.totalOrders == 0) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.analytics_outlined,
                    size: 64,
                    color: theme.colorScheme.onSurface.withOpacity(0.3),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    l.noDataAvailable,
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    l.completeSomeOrdersToSeeAnalytics,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurface.withOpacity(0.6),
                    ),
                  ),
                ],
              ),
            );
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Today's KPIs
                _buildTodayKPIs(context, theme, analytics),
                const SizedBox(height: 24),

                // Performance Metrics Cards
                _buildMetricsRow(context, theme, analytics),
                const SizedBox(height: 24),

                // Additional KPIs
                _buildAdditionalKPIs(context, theme, analytics),
                const SizedBox(height: 24),

                // Revenue Chart
                _buildRevenueChart(context, theme, analytics),
                const SizedBox(height: 24),

                // Most Ordered Items
                _buildMostOrderedItems(context, theme, analytics),
                const SizedBox(height: 24),

                // Orders Over Time Chart
                _buildOrdersOverTimeChart(context, theme, analytics),
              ],
            ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.error_outline,
                size: 64,
                color: theme.colorScheme.error,
              ),
              const SizedBox(height: 16),
              Text(
                l.errorLoadingAnalytics,
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Text(
                error.toString(),
                style: theme.textTheme.bodySmall,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTodayKPIs(
      BuildContext context, ThemeData theme, AnalyticsData analytics) {
    final l = AppLocalizations.of(context)!;
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l.todaysPerformance,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _buildMetricCard(
                    context,
                    theme,
                    l.todayRevenue,
                    l.amountWithCurrency(
                      analytics.todayRevenue.toStringAsFixed(2),
                    ),
                    Icons.today,
                    Colors.green,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildMetricCard(
                    context,
                    theme,
                    l.todayOrders,
                    analytics.todayOrders.toString(),
                    Icons.shopping_cart,
                    Colors.blue,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetricsRow(
      BuildContext context, ThemeData theme, AnalyticsData analytics) {
    final l = AppLocalizations.of(context)!;
    return Row(
      children: [
        Expanded(
          child: _buildMetricCard(
            context,
            theme,
            l.totalRevenueLabel,
            l.amountWithCurrency(
              analytics.totalRevenue.toStringAsFixed(2),
            ),
            Icons.attach_money,
            Colors.green,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildMetricCard(
            context,
            theme,
            l.totalOrdersLabel,
            analytics.totalOrders.toString(),
            Icons.receipt_long,
            Colors.blue,
          ),
        ),
      ],
    );
  }

  Widget _buildAdditionalKPIs(
      BuildContext context, ThemeData theme, AnalyticsData analytics) {
    final l = AppLocalizations.of(context)!;
    return Row(
      children: [
        Expanded(
          child: _buildMetricCard(
            context,
            theme,
            l.avgOrderValueLabel,
            l.amountWithCurrency(
              analytics.averageOrderValue.toStringAsFixed(2),
            ),
            Icons.trending_up,
            Colors.orange,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildMetricCard(
            context,
            theme,
            l.avgOrderTimeLabel,
            analytics.averageOrderTime > 0
                ? l.minutesValue(
                    analytics.averageOrderTime.toStringAsFixed(0),
                  )
                : l.notAvailableShort,
            Icons.access_time,
            Colors.purple,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildMetricCard(
            context,
            theme,
            l.peakHourLabel,
            analytics.peakHour != null
                ? l.peakHourValue(analytics.peakHour!)
                : l.notAvailableShort,
            Icons.schedule,
            Colors.red,
          ),
        ),
      ],
    );
  }

  Widget _buildMetricCard(
    BuildContext context,
    ThemeData theme,
    String label,
    String value,
    IconData icon,
    Color color,
  ) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Icon(icon, color: color, size: 24),
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurface.withOpacity(0.6),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              value,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRevenueChart(
      BuildContext context, ThemeData theme, AnalyticsData analytics) {
    final l = AppLocalizations.of(context)!;
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l.revenueOverview,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              l.averageOrderValueSummary(
                analytics.averageOrderValue.toStringAsFixed(2),
              ),
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurface.withOpacity(0.6),
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              height: 200,
              child: BarChart(
                BarChartData(
                  alignment: BarChartAlignment.spaceAround,
                  maxY: analytics.dailyRevenue.values.isEmpty
                      ? 100
                      : analytics.dailyRevenue.values
                              .reduce((a, b) => a > b ? a : b) *
                          1.2,
                  barTouchData: BarTouchData(enabled: false),
                  titlesData: FlTitlesData(
                    show: true,
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (value, meta) {
                          final dates = analytics.dailyRevenue.keys.toList()
                            ..sort();
                          if (value.toInt() < dates.length) {
                            final date = DateTime.parse(dates[value.toInt()]);
                            return Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Text(
                                DateFormat('MMM d').format(date),
                                style: theme.textTheme.labelSmall,
                              ),
                            );
                          }
                          return const Text('');
                        },
                      ),
                    ),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (value, meta) {
                          return Text(
                            l.amountWithCurrency(value.toInt().toString()),
                            style: theme.textTheme.labelSmall,
                          );
                        },
                      ),
                    ),
                    topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                  ),
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    getDrawingHorizontalLine: (value) {
                      return FlLine(
                        color: theme.colorScheme.surfaceVariant,
                        strokeWidth: 1,
                      );
                    },
                  ),
                  borderData: FlBorderData(show: false),
                  barGroups: analytics.dailyRevenue.entries
                      .toList()
                      .asMap()
                      .entries
                      .map((entry) {
                    final index = entry.key;
                    final revenue = entry.value.value;
                    return BarChartGroupData(
                      x: index,
                      barRods: [
                        BarChartRodData(
                          toY: revenue,
                          color: theme.colorScheme.primary,
                          width: 16,
                          borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(4)),
                        ),
                      ],
                    );
                  }).toList(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMostOrderedItems(
      BuildContext context, ThemeData theme, AnalyticsData analytics) {
    final l = AppLocalizations.of(context)!;
    final topItems = analytics.mostOrderedItems.take(10).toList();

    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l.mostOrderedItems,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            ...topItems.asMap().entries.map((entry) {
              final index = entry.key;
              final item = entry.value;
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primary.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Center(
                        child: Text(
                          '${index + 1}',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: theme.colorScheme.primary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.name,
                            style: theme.textTheme.bodyLarge?.copyWith(
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          Text(
                            l.ordersCountSummary(item.totalQuantity),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color:
                                  theme.colorScheme.onSurface.withOpacity(0.6),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primary.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        l.amountWithCurrency(
                          item.totalRevenue.toStringAsFixed(2),
                        ),
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildOrdersOverTimeChart(
      BuildContext context, ThemeData theme, AnalyticsData analytics) {
    final l = AppLocalizations.of(context)!;
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l.ordersOverTime,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              height: 200,
              child: LineChart(
                LineChartData(
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    getDrawingHorizontalLine: (value) {
                      return FlLine(
                        color: theme.colorScheme.surfaceVariant,
                        strokeWidth: 1,
                      );
                    },
                  ),
                  titlesData: FlTitlesData(
                    show: true,
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (value, meta) {
                          final dates = analytics.dailyOrders.keys.toList()
                            ..sort();
                          if (value.toInt() < dates.length) {
                            final date = DateTime.parse(dates[value.toInt()]);
                            return Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Text(
                                DateFormat('MMM d').format(date),
                                style: theme.textTheme.labelSmall,
                              ),
                            );
                          }
                          return const Text('');
                        },
                      ),
                    ),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (value, meta) {
                          return Text(
                            value.toInt().toString(),
                            style: theme.textTheme.labelSmall,
                          );
                        },
                      ),
                    ),
                    topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                  ),
                  borderData: FlBorderData(show: false),
                  lineBarsData: [
                    LineChartBarData(
                      spots: analytics.dailyOrders.entries
                          .toList()
                          .asMap()
                          .entries
                          .map((entry) {
                        return FlSpot(
                            entry.key.toDouble(), entry.value.value.toDouble());
                      }).toList(),
                      isCurved: true,
                      color: theme.colorScheme.primary,
                      barWidth: 3,
                      dotData: const FlDotData(show: false),
                      belowBarData: BarAreaData(
                        show: true,
                        color: theme.colorScheme.primary.withOpacity(0.1),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Analytics Data Model
class AnalyticsData {
  final double totalRevenue;
  final int totalOrders;
  final double averageOrderValue;
  final Map<String, double> dailyRevenue; // date -> revenue
  final Map<String, int> dailyOrders; // date -> order count
  final List<OrderedItemStats> mostOrderedItems;
  final double todayRevenue;
  final int todayOrders;
  final int? peakHour; // Peak hour (0-23)
  final double averageOrderTime; // Average order completion time in minutes

  AnalyticsData({
    required this.totalRevenue,
    required this.totalOrders,
    required this.averageOrderValue,
    required this.dailyRevenue,
    required this.dailyOrders,
    required this.mostOrderedItems,
    required this.todayRevenue,
    required this.todayOrders,
    this.peakHour,
    required this.averageOrderTime,
  });
}

class OrderedItemStats {
  final String name;
  final String menuItemId;
  final int totalQuantity;
  final double totalRevenue;

  OrderedItemStats({
    required this.name,
    required this.menuItemId,
    required this.totalQuantity,
    required this.totalRevenue,
  });
}
