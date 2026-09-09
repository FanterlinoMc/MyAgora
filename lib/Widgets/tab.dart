import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../ui/pages/User/you_page.dart';
import '../ui/pages/explore/discover_page.dart';
import '../ui/pages/product discovery/discovery_page.dart';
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
              tabs: <Widget>[
                for (var i = 0; i < tabs.length; i++)
                  _buildTab(tabs[i], size, showsNotificationBadge: i == 0),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              // physics: const NeverScrollableScrollPhysics(),
              controller: tabController,
              // Order matches the `tabs` labels above.
              //
              // Agora Hub carries the account — screen 2g's YouPage, which is
              // what "Hub" has always meant here (the spec calls 2g "You —
              // replaces Agora Hub + Discover menu"). It previously showed
              // WebProfile.
              //
              // Agora Discover carries the live ranking board. It used to get
              // there via `More()`, but that widget became an alias for
              // YouPage when 2g landed, which silently put the account page on
              // this tab and left web with no ranking board at all. Pointing
              // at DiscoverPage directly removes the indirection that caused
              // it.
              children: const [
                YouPage(), // Agora Hub
                DiscoveryPage(), // Agora Explore
                ShoppingFeed(), // Agora Feed
                NearMePage(), // Agora Nearby
                DiscoverPage(), // Agora Discover
              ],
            ),
          )
        ],
      ),
    );
  }

  /// [showsNotificationBadge] marks the account tab.
  ///
  /// This used to be decided by comparing `tab.label` to the literal "Agora
  /// Hub", which silently failed for store owners — their tab is labelled
  /// "Business Hub", so they never saw an unread badge at all. Keyed on
  /// position now, since it is the first tab either way.
  Widget _buildTab(TabItem tab, Size size, {bool showsNotificationBadge = false}) {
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

                if (showsNotificationBadge) {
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
