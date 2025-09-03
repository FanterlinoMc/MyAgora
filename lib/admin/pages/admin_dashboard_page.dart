import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/order_stats_provider.dart';
import '../providers/user_stats_provider.dart';
import '../widgets/bar_chart_widget.dart';
import '../widgets/export_buttons.dart';
import '../widgets/kpi_card.dart';
import '../widgets/time_filter_bar.dart';

class AdminDashboardPage extends ConsumerStatefulWidget {
  const AdminDashboardPage({super.key});

  @override
  ConsumerState<AdminDashboardPage> createState() => _AdminDashboardPageState();
}

class _AdminDashboardPageState extends ConsumerState<AdminDashboardPage> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        title: const Text('CloudeStores Admin Analytics'),
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
      ),
      body: Row(
        children: [
          NavigationRail(
            selectedIndex: _index,
            onDestinationSelected: (i) => setState(() => _index = i),
            labelType: NavigationRailLabelType.all,
            destinations: const [
              NavigationRailDestination(
                  icon: Icon(Icons.dashboard_outlined),
                  selectedIcon: Icon(Icons.dashboard),
                  label: Text('Overview')),
              NavigationRailDestination(
                  icon: Icon(Icons.storefront_outlined),
                  selectedIcon: Icon(Icons.storefront),
                  label: Text('Stores')),
              NavigationRailDestination(
                  icon: Icon(Icons.person_outline),
                  selectedIcon: Icon(Icons.person),
                  label: Text('Users')),
              NavigationRailDestination(
                  icon: Icon(Icons.shopping_cart_outlined),
                  selectedIcon: Icon(Icons.shopping_cart),
                  label: Text('Orders')),
              NavigationRailDestination(
                  icon: Icon(Icons.inventory_2_outlined),
                  selectedIcon: Icon(Icons.inventory_2),
                  label: Text('Products')),
              NavigationRailDestination(
                  icon: Icon(Icons.forum_outlined),
                  selectedIcon: Icon(Icons.forum),
                  label: Text('Engagement')),
              NavigationRailDestination(
                  icon: Icon(Icons.settings_suggest_outlined),
                  selectedIcon: Icon(Icons.settings_suggest),
                  label: Text('System')),
            ],
          ),
          const VerticalDivider(width: 1),
          Expanded(child: _buildPage(_index)),
        ],
      ),
    );
  }

  Widget _buildPage(int index) {
    switch (index) {
      case 0:
        return _OverviewTab();
      case 3:
        return _OrdersTab();
      case 2:
        return _UsersTab();
      default:
        return const Center(child: Text('Section in progress…'));
    }
  }
}

class _OverviewTab extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orders = ref.watch(totalOrdersProvider);
    final users = ref.watch(totalUsersProvider);
    final revenue = ref.watch(revenueForFilterProvider);
    final aov = ref.watch(aovForFilterProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const TimeFilterBar(),
        const SizedBox(height: 12),
        LayoutBuilder(builder: (context, c) {
          return Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              KpiCard(
                  title: 'Total Orders',
                  value: orders.asData?.value.toString() ?? '…',
                  icon: Icons.shopping_cart,
                  color: Colors.teal),
              KpiCard(
                  title: 'Total Users',
                  value: users.asData?.value.toString() ?? '…',
                  icon: Icons.people,
                  color: Colors.indigo),
              KpiCard(
                  title: 'Revenue',
                  value: _fmtCurrency(revenue.asData?.value ?? 0),
                  icon: Icons.payments,
                  color: Colors.green),
              KpiCard(
                  title: 'Avg Order Value',
                  value: _fmtCurrency(aov.asData?.value ?? 0),
                  icon: Icons.bar_chart,
                  color: Colors.orange),
            ],
          );
        }),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Orders by City',
                  style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              Consumer(builder: (_, r, __) {
                final m = r.watch(ordersByCityProvider);
                return m.when(
                  data: (d) => SimpleBarChart(data: d),
                  loading: () => const SizedBox(
                      height: 220,
                      child: Center(child: CircularProgressIndicator())),
                  error: (_, __) => const Text('Error'),
                );
              }),
            ]),
          ),
        ),
      ]),
    );
  }

  String _fmtCurrency(double v) => '\$${v.toStringAsFixed(2)}';
}

class _OrdersTab extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = ref.watch(ordersTodayProvider);
    final week = ref.watch(ordersThisWeekProvider);
    final month = ref.watch(ordersThisMonthProvider);
    final byStatus = ref.watch(ordersByStatusProvider);

    final rows = <List<dynamic>>[];
    byStatus.whenData((d) => d.forEach((k, v) => rows.add([k, v])));

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: const [Expanded(child: TimeFilterBar())]),
        const SizedBox(height: 12),
        Wrap(spacing: 12, runSpacing: 12, children: [
          KpiCard(
              title: 'Today',
              value: today.asData?.value.toString() ?? '…',
              icon: Icons.today),
          KpiCard(
              title: 'This Week',
              value: week.asData?.value.toString() ?? '…',
              icon: Icons.date_range),
          KpiCard(
              title: 'This Month',
              value: month.asData?.value.toString() ?? '…',
              icon: Icons.calendar_month),
        ]),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Orders by Status',
                  style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              byStatus.when(
                data: (d) =>
                    SimpleBarChart(data: d.map((k, v) => MapEntry(k, v))),
                loading: () => const SizedBox(
                    height: 220,
                    child: Center(child: CircularProgressIndicator())),
                error: (_, __) => const Text('Error'),
              ),
              const SizedBox(height: 8),
              ExportButtons(
                  headers: const ['Status', 'Count'],
                  rows: rows,
                  fileBaseName: 'orders_by_status'),
            ]),
          ),
        ),
      ]),
    );
  }
}

class _UsersTab extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final total = ref.watch(totalUsersProvider);
    final today = ref.watch(activeUsersTodayProvider);
    final week = ref.watch(activeUsersThisWeekProvider);
    final month = ref.watch(activeUsersThisMonthProvider);
    final split = ref.watch(userSplitProvider);

    final rows = <List<dynamic>>[];
    split.whenData((m) => rows.addAll(m.entries.map((e) => [e.key, e.value])));

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const TimeFilterBar(),
        const SizedBox(height: 12),
        Wrap(spacing: 12, runSpacing: 12, children: [
          KpiCard(
              title: 'Total Users',
              value: total.asData?.value.toString() ?? '…',
              icon: Icons.people),
          KpiCard(
              title: 'Active Today',
              value: today.asData?.value.toString() ?? '…',
              icon: Icons.flash_on),
          KpiCard(
              title: 'Active Week',
              value: week.asData?.value.toString() ?? '…',
              icon: Icons.trending_up),
          KpiCard(
              title: 'Active Month',
              value: month.asData?.value.toString() ?? '…',
              icon: Icons.timeline),
        ]),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('User Split',
                  style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              split.when(
                data: (m) =>
                    SimpleBarChart(data: m.map((k, v) => MapEntry(k, v))),
                loading: () => const SizedBox(
                    height: 220,
                    child: Center(child: CircularProgressIndicator())),
                error: (_, __) => const Text('Error'),
              ),
              const SizedBox(height: 8),
              ExportButtons(
                  headers: const ['Type', 'Count'],
                  rows: rows,
                  fileBaseName: 'user_split'),
            ]),
          ),
        ),
      ]),
    );
  }
}
