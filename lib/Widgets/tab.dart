import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../ui/WebUI/web_profile.dart';
import '../ui/pages/product discovery/discovery_page.dart';
import '../ui/pages/more.dart';
import '../ui/pages/near_me_page.dart';
import '../ui/pages/shopping_feed.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/notification_provider.dart';
import '../providers/onboarding_providers.dart';

class MyTab extends ConsumerStatefulWidget {
  const MyTab({super.key});

  @override
  ConsumerState<MyTab> createState() => _MyTabState();
}

class _MyTabState extends ConsumerState<MyTab>
    with SingleTickerProviderStateMixin {
  late TabController tabController;
  @override
  void initState() {
    tabController = TabController(length: 5, vsync: this, initialIndex: 2);
    super.initState();
  }

  @override
  void dispose() {
    tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final onboardingState = ref.watch(onboardingStateProvider);
    final isStoreOwner = onboardingState == AppOnboardingStep.completedStoreOwner;
    
    final List<TabItem> tabs = [
      TabItem(
        icon: isStoreOwner ? Icons.store_rounded : Icons.person_outline, 
        label: isStoreOwner ? 'Business Hub' : 'Agora Hub'
      ),
      const TabItem(icon: Icons.search, label: 'Agora Explore'),
      const TabItem(icon: Icons.home_outlined, label: 'Agora Feed'),
      const TabItem(icon: Icons.location_on_outlined, label: 'Agora Nearby'),
      const TabItem(icon: Icons.menu, label: 'Agora Discover'),
    ];

    final theme = Theme.of(context);
    final size = MediaQuery.of(context).size;
    final isDesktop = size.width > 1200;

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: Column(
        children: [
          Container(
            height: size.width < 600 ? 56 : 64,
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              boxShadow: [
                BoxShadow(
                  color: theme.shadowColor.withOpacity(0.08),
                  blurRadius: 10,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: TabBar(
              unselectedLabelColor:
                  theme.colorScheme.onSurface.withOpacity(0.6),
              labelColor: theme.colorScheme.primary,
              indicatorColor: theme.colorScheme.primary,
              indicatorWeight: 3,
              indicatorSize: TabBarIndicatorSize.label,
              labelPadding: EdgeInsets.symmetric(
                horizontal: size.width < 600 ? 2 : 4,
              ),
              padding: EdgeInsets.zero,
              controller: tabController,
              tabs: tabs.map((tab) => _buildTab(tab, size)).toList(),
            ),
          ),
          Expanded(
            child: TabBarView(
              // physics: const NeverScrollableScrollPhysics(),
              controller: tabController,
              children: const [
                WebProfile(),
                DiscoveryPage(),
                ShoppingFeed(),
                NearMePage(),
                More(),
              ],
            ),
          )
        ],
      ),
    );
  }

  Widget _buildTab(TabItem tab, Size size) {
    final isSmallScreen = size.width < 600;
    final isMediumScreen = size.width >= 600 && size.width < 900;
    final isDesktop = size.width >= 1200;

    return Tab(
      height: isSmallScreen ? 56 : 64,
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: isSmallScreen ? 2 : 4,
          vertical: isSmallScreen ? 4 : 6,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Consumer(
              builder: (context, ref, child) {
                final unreadCountAsync =
                    ref.watch(unreadNotificationsCountProvider);
                final icon = Icon(
                  tab.icon,
                  size: isSmallScreen ? 18 : (isMediumScreen ? 20 : 24),
                  color: Theme.of(context).colorScheme.primary,
                );

                if (tab.label == 'Agora Hub') {
                  return unreadCountAsync.when(
                    data: (count) => count > 0
                        ? Badge(
                            label: Text(count.toString()),
                            child: icon,
                          )
                        : icon,
                    loading: () => icon,
                    error: (_, __) => icon,
                  );
                }
                return icon;
              },
            ),
            SizedBox(height: isSmallScreen ? 2 : 4),
            Flexible(
              child: Text(
                tab.label,
                style: TextStyle(
                  fontSize: isSmallScreen ? 9 : (isMediumScreen ? 11 : 13),
                  fontWeight: FontWeight.w500,
                  letterSpacing: 0.2,
                  color: Theme.of(context).colorScheme.onSurface,
                  height: 1.1,
                ),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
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
