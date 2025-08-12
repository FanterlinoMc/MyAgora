import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:extended_image/extended_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../helpers/change_notifiiers.dart';
import '../../../helpers/streams_providers.dart';
import 'product_row_view.dart';
import 'product_text_view.dart' as text_view;
import 'profile_feed_view.dart';

class ProfileView extends StatelessWidget {
  final String? storeIdProfile;

  const ProfileView({super.key, this.storeIdProfile});

  @override
  Widget build(BuildContext context) {
    return Consumer(builder: (context, ref, child) {
      final store = ref.watch(getStoreView);
      final clowdlink = ref.read(clowdLink);

      return store.when(
        data: (value) => _ProfileContent(
          storeData: value,
          clowdlink: clowdlink,
        ),
        loading: () => const _LoadingProfile(),
        error: (_, __) => const _ErrorProfile(),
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
    final store = widget.storeData.docs[0].data() as Map<String, dynamic>;
    return Scaffold(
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
                leading: SizedBox.shrink(),
                pinned: true,
                expandedHeight:
                    isSmallScreen ? size.height / 2.4 : size.height * 0.55,
                flexibleSpace: FlexibleSpaceBar(
                  background: Column(
                    //  alignment: WrapAlignment.spaceBetween,
                    children: [
                      _buildHeroImage(size, isSmallScreen),
                      Expanded(
                          child: text_view.ProductTextView(searchInfo: store)),
                    ],
                  ),
                ),
                title: Text(store['businessName']),
                centerTitle: true,
                forceElevated: innerBoxIsScrolled,
                backgroundColor: Theme.of(context).scaffoldBackgroundColor,
              ),
              SliverPersistentHeader(
                pinned: true,
                delegate: _TabBarDelegate(
                  TabBar(
                    controller: _tabController,
                    tabs: const [
                      Tab(text: 'Feed'),
                      Tab(text: 'Products'),
                    ],
                    labelColor: Theme.of(context).primaryColor,
                    unselectedLabelColor: Colors.grey,
                    indicatorColor: Theme.of(context).primaryColor,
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
                    ProfileFeedSliver(),
                  ],
                ),
                // Products tab
                ProductRowView(), // <-- This is all you need!
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeroImage(Size size, bool isSmallScreen) {
    return Hero(
      tag: 'store-${widget.storeData.docs[0]['photoUrl']}',
      child: ExtendedImage.network(
        widget.storeData.docs[0]['photoUrl'],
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
      color: Theme.of(context).scaffoldBackgroundColor,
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
    return const Center(child: CircularProgressIndicator());
  }
}

class _ErrorProfile extends StatelessWidget {
  const _ErrorProfile();

  @override
  Widget build(BuildContext context) {
    return const Center(child: Text('Error loading profile'));
  }
}
