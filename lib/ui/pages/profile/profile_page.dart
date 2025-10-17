import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:extended_image/extended_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../Widgets/Froms/add_business_from.dart';
import '../../../helpers/change_notifiiers.dart';
import '../../../helpers/streams_providers.dart';
import 'product_row.dart';
import 'profile_feed.dart';
import 'profile_radio.dart';
import 'profile_textrow.dart';

class StoreProfile extends StatelessWidget {
//  f//inal String? storeIdSto;

  const StoreProfile({
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Consumer(builder: (context, ref, child) {
      final store = ref.watch(getStore);
      final clowdlink = ref.read(clowdLink);

      return store.when(
        data: (value) => _ProfileContent(
          storeData: value,
          clowdlink: clowdlink,
        ),
        loading: () => _LoadingProfile(),
        error: (_, __) => _ErrorProfile(),
      );
    });
  }
}

class _ProfileContent extends StatefulWidget {
  final QuerySnapshot storeData;
  final dynamic clowdlink;

  const _ProfileContent({
    required this.storeData,
    required this.clowdlink,
  });

  @override
  State<_ProfileContent> createState() => _ProfileContentState();
}

class _ProfileContentState extends State<_ProfileContent>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this); // Feed, Products
  }

  @override
  void dispose() {
    _tabController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isSmallScreen = size.width <= 600;
    final isDesktop = size.width > 1200;

    // Add null safety check for store data
    if (widget.storeData.docs.isEmpty) {
      return AddBusiness();
      
      
      
      
      
      
      
      
      
      
      
      
      
      
      
      
      
      
      
      
      
      
      
      
      
      
      
    }

    final store = widget.storeData.docs[0].data() as Map<String, dynamic>;
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      //  floatingActionButtonLocation: FloatingActionButtonLocation.,
      floatingActionButton: ProfileRadio(),
      body: Center(
        child: SizedBox(
          height: double.infinity,
          width: isDesktop ? 500 : double.infinity,
          // floatingActionButton: FloatingActionButton(
          // heroTag: 'scrollToTop',
          // onPressed: () {
          // _scrollController.animateTo(
          // 0,
          // duration: const Duration(milliseconds: 500),
          // curve: Curves.easeInOut,
          // );
          // },
          // tooltip: 'Scroll to top',
          // child: const Icon(Icons.arrow_upward),
          // ),
          child: NestedScrollView(
            controller: _scrollController,
            physics: const BouncingScrollPhysics(),
            headerSliverBuilder: (context, innerBoxIsScrolled) => [
              SliverAppBar(
                leading: const SizedBox.shrink(),
                pinned: true,
                expandedHeight:
                    isSmallScreen ? size.height / 2.4 : size.height * 0.55,
                flexibleSpace: FlexibleSpaceBar(
                  background: Column(
                    //  alignment: WrapAlignment.spaceBetween,
                    children: [
                      _buildHeroImage(size, isSmallScreen),
                      Expanded(child: TextProRow(searchInfo: store)),
                    ],
                  ),
                ),
                title: Text(
                  store['businessName']?.toString() ?? 'Store',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: Theme.of(context).colorScheme.onSurface,
                        fontWeight: FontWeight.bold,
                      ),
                ),
                centerTitle: true,
                forceElevated: innerBoxIsScrolled,
                backgroundColor: Theme.of(context).colorScheme.surface,
                foregroundColor: Theme.of(context).colorScheme.onSurface,
              ),
              SliverPersistentHeader(
                pinned: true,
                delegate: _TabBarDelegate(
                  TabBar(
                    controller: _tabController,
                    tabs: [
                      Tab(
                        child: Text(
                          'Feed',
                          style:
                              Theme.of(context).textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                        ),
                      ),
                      Tab(
                        child: Text(
                          'Products',
                          style:
                              Theme.of(context).textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                        ),
                      ),
                    ],
                    labelColor: Theme.of(context).colorScheme.primary,
                    unselectedLabelColor: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withOpacity(0.6),
                    indicatorColor: Theme.of(context).colorScheme.primary,
                    indicatorWeight: 3,
                    indicatorSize: TabBarIndicatorSize.tab,
                    dividerColor:
                        Theme.of(context).colorScheme.outline.withOpacity(0.2),
                    overlayColor: WidgetStateProperty.all(
                      Theme.of(context).colorScheme.primary.withOpacity(0.1),
                    ),
                  ),
                ),
              ),
            ],
            body: TabBarView(
              controller: _tabController,
              children: [
                // Feed tab
                const CustomScrollView(
                  physics: BouncingScrollPhysics(),
                  slivers: [
                    // Padding(
                    // padding: EdgeInsets.all(isSmallScreen ? 10 : 15),
                    // child: TextProRowView(searchInfo: store),
                    // ),
                    ProfileFeed(),
                  ],
                ),
                // Products tab
                ProductRow(), // <-- This is all you need!
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeroImage(Size size, bool isSmallScreen) {
    // Add null safety check for store data and photoUrl
    if (widget.storeData.docs.isEmpty) {
      return Container(
        height: isSmallScreen ? size.height / 2.8 : size.height * 0.5,
        width: isSmallScreen ? size.width / 1 : size.width,
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceVariant,
          borderRadius: BorderRadius.vertical(
            bottom: Radius.circular(isSmallScreen ? 5 : 20),
          ),
        ),
        child: Icon(
          Icons.store_outlined,
          size: 64,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      );
    }

    final photoUrl = widget.storeData.docs[0]['photoUrl'] as String?;
    if (photoUrl == null || photoUrl.isEmpty) {
      return Container(
        height: isSmallScreen ? size.height / 2.8 : size.height * 0.5,
        width: isSmallScreen ? size.width / 1 : size.width,
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceVariant,
          borderRadius: BorderRadius.vertical(
            bottom: Radius.circular(isSmallScreen ? 5 : 20),
          ),
        ),
        child: Icon(
          Icons.store_outlined,
          size: 64,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      );
    }

    return Hero(
      tag: 'store-$photoUrl',
      child: ExtendedImage.network(
        photoUrl,
        fit: BoxFit.cover,
        cache: true,
        shape: BoxShape.rectangle,
        height: isSmallScreen ? size.height / 2.8 : size.height * 0.5,
        width: isSmallScreen ? size.width / 1 : size.width,
        borderRadius: BorderRadius.vertical(
          bottom: Radius.circular(isSmallScreen ? 5 : 20),
        ),
      ),
    );
  }
}

class _TabBarDelegate extends SliverPersistentHeaderDelegate {
  final TabBar _tabBar;
  _TabBarDelegate(this._tabBar);

  @override
  double get minExtent => _tabBar.preferredSize.height;
  @override
  double get maxExtent => _tabBar.preferredSize.height;

  @override
  Widget build(
      BuildContext context, double shrinkOffset, bool overlapsContent) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border(
          bottom: BorderSide(
            color: Theme.of(context).colorScheme.outline.withOpacity(0.2),
            width: 1,
          ),
        ),
      ),
      child: _tabBar,
    );
  }

  @override
  bool shouldRebuild(_TabBarDelegate oldDelegate) {
    return false;
  }
}

class _LoadingProfile extends StatelessWidget {
  const _LoadingProfile();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(height: 16),
            Text(
              'Loading profile...',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorProfile extends StatelessWidget {
  const _ErrorProfile();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline,
              size: 64,
              color: Theme.of(context).colorScheme.error,
            ),
            const SizedBox(height: 16),
            Text(
              'Error loading profile',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurface,
                    fontWeight: FontWeight.w600,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              'Please try again later',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withOpacity(0.7),
                  ),
            ),
          ],
        ),
      ),
    );
  }
}
