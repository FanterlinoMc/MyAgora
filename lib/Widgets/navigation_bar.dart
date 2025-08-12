import 'package:bottom_navy_bar/bottom_navy_bar.dart';
import 'package:clowdstores/ui/pages/shopping_feed.dart';
import 'package:flutter/material.dart';

import '../providers/deep_link.dart';
import '../ui/pages/discovery/discovery_page.dart';
import '../ui/pages/more.dart';
import '../ui/pages/near_me_page.dart';
import '../ui/pages/search_page.dart';
import 'text_styles.dart';
import 'users.dart';

class NaviBar extends StatefulWidget {
  const NaviBar({
    super.key,
  });

  @override
  _NaviBarState createState() => _NaviBarState();
}

class _NaviBarState extends State<NaviBar> with AutomaticKeepAliveClientMixin {
  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: _selectedPage);
    ClowdLink().initalDynamic(context);
  }

  int _selectedPage = 2;
  late PageController _pageController;

  // Cache the pages to improve performance
  final List<Widget> _pageView = const [
    UserState(),
    DiscoveryPage(),
    ShoppingFeed(),
    NearMe(),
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

    return Scaffold(
      body: PageView(
        controller: _pageController,
        onPageChanged: _onPageChanged,
        physics: const NeverScrollableScrollPhysics(),
        children: _pageView,
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.1),
              blurRadius: 10,
              offset: const Offset(0, -5),
            ),
          ],
        ),
        child: SafeArea(
          child: BottomNavyBar(
            backgroundColor: primaryColor,
            curve: Curves.easeInOut,
            animationDuration: const Duration(milliseconds: 200),
            selectedIndex: _selectedPage,
            onItemSelected: _onItemSelected,
            items: [
              _buildNavItem(Icons.account_circle_outlined, 'Me'),
              _buildNavItem(Icons.search_outlined, 'Search'),
              _buildNavItem(Icons.home_outlined, 'Shopping'),
              _buildNavItem(Icons.near_me_outlined, 'Near Me'),
              _buildNavItem(Icons.menu_outlined, 'More'),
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
        color: Colors.white,
      ),
      title: Text(
        title,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
      ),
      activeColor: Colors.white,
      textAlign: TextAlign.center,
    );
  }
}







