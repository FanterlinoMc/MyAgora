import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../ui/WebUI/shopping_feed_web.dart';
import '../ui/pages/product discovery/discovery_page.dart';
import '../ui/pages/more.dart';
import '../ui/pages/near_me_page.dart';
import 'users.dart';

class MyTab extends StatefulWidget {
  const MyTab({super.key});

  @override
  _MyTabState createState() => _MyTabState();
}

class _MyTabState extends State<MyTab> with SingleTickerProviderStateMixin {
  late TabController tabController;
  final List<TabItem> _tabs = [
    const TabItem(icon: Icons.person_outline, label: 'Me'),
    const TabItem(icon: Icons.search, label: 'Search'),
    const TabItem(icon: Icons.home_outlined, label: 'Feed'),
    const TabItem(icon: Icons.location_on_outlined, label: 'Near Me'),
    const TabItem(icon: Icons.menu, label: 'More'),
  ];

  @override
  void initState() {
    tabController =
        TabController(length: _tabs.length, vsync: this, initialIndex: 2);
    super.initState();
  }

  @override
  void dispose() {
    tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final size = MediaQuery.of(context).size;
    final isDesktop = size.width > 1200;

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,









      body: Column(
        children: [
          Container(
            height: 70,
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              boxShadow: [
                BoxShadow(
                  color: theme.shadowColor.withValues(alpha: 0.08),
                  blurRadius: 10,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: TabBar(
              unselectedLabelColor:
                  theme.colorScheme.onSurface.withValues(alpha: 0.6),
              labelColor: theme.colorScheme.primary,
              indicatorColor: theme.colorScheme.primary,
              indicatorWeight: 3,
              indicatorSize: TabBarIndicatorSize.label,
              labelPadding: const EdgeInsets.symmetric(horizontal: 4),
              controller: tabController,
              tabs: _tabs.map((tab) => _buildTab(tab, isDesktop)).toList(),
            ),
          ),
          Expanded(
            child: TabBarView(
              physics: const NeverScrollableScrollPhysics(),
              controller: tabController,
              children: const [
                UserState(),
                DiscoveryPage(),
                ShoppingFeedWeb(),
                NearMePage(),
                More(),
              ],
            ),
          )
        ],
      ),
    );
  }

  Widget _buildTab(TabItem tab, bool isDesktop) {
    return Tab(
      height: 70,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            tab.icon,
            size: isDesktop ? 24 : 20,
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(height: 4),
          Text(
            tab.label,
            style: TextStyle(
              fontSize: isDesktop ? 14 : 12,
              fontWeight: FontWeight.w500,
              letterSpacing: 0.3,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}

class TabItem {
  final IconData icon;
  final String label;

  const TabItem({
    required this.icon,
    required this.label,
  });
}
