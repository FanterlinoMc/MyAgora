import 'package:bottom_navy_bar/bottom_navy_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:myagoraz/ui/pages/shopping_feed.dart';
import '../providers/onboarding_providers.dart';
import '../ui/WebUI/web_profile.dart';
import '../ui/pages/product discovery/discovery_page.dart';
import '../ui/pages/more.dart';
import '../ui/pages/near_me_page.dart';

class NaviBar extends ConsumerStatefulWidget {
  const NaviBar({
    super.key,
  });

  @override
  ConsumerState<NaviBar> createState() => _NaviBarState();
}

class _NaviBarState extends ConsumerState<NaviBar>
    with AutomaticKeepAliveClientMixin {
  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: _selectedPage);
  }

  int _selectedPage = 2;
  late PageController _pageController;

  // Cache the pages to improve performance
  final List<Widget> _pageView = const [
    WebProfile(),
    DiscoveryPage(),
    ShoppingFeed(),
    NearMePage(),
    More(),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  bool get wantKeepAlive => true;

  void _onPageChanged(int index) {
    setState(() => _selectedPage = index);
  }

  void _onItemSelected(int index) {
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final theme = Theme.of(context);
    final onboardingState = ref.watch(onboardingStateProvider);
    final isStoreOwner =
        onboardingState == AppOnboardingStep.completedStoreOwner;

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: PageView(
        controller: _pageController,
        onPageChanged: _onPageChanged,
        // physics: const NeverScrollableScrollPhysics(),
        children: _pageView,
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          boxShadow: [
            BoxShadow(
              color: theme.shadowColor.withOpacity(0.08),
              blurRadius: 10,
              offset: const Offset(0, -5),
            ),
          ],
        ),
        child: SafeArea(
          child: BottomNavyBar(
            backgroundColor: theme.colorScheme.surface,
            curve: Curves.easeInOut,
            animationDuration: const Duration(milliseconds: 200),
            selectedIndex: _selectedPage,
            onItemSelected: _onItemSelected,
            items: [
              _buildNavItem(
                  isStoreOwner
                      ? Icons.store_rounded
                      : Icons.account_circle_rounded,
                  isStoreOwner ? 'Hub' : 'Me'),
              _buildNavItem(Icons.search_rounded, 'Search'),
              _buildNavItem(Icons.home_rounded, 'Shopping'),
              _buildNavItem(Icons.near_me_rounded, 'Near Me'),
              _buildNavItem(Icons.menu_rounded, 'More'),
            ],
          ),
        ),
      ),
    );
  }

  BottomNavyBarItem _buildNavItem(IconData icon, String title) {
    return BottomNavyBarItem(
      icon: Icon(
        icon,
        size: 24,
        color: Theme.of(context).colorScheme.primary,
      ),
      title: Text(
        title,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: Theme.of(context).colorScheme.onSurface,
        ),
      ),
      activeColor: Theme.of(context).colorScheme.primary,
      textAlign: TextAlign.center,
    );
  }
}
