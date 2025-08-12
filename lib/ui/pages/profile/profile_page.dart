import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:extended_image/extended_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../helpers/localization_helper.dart';
import 'product_row.dart';
import 'profile_feed.dart';
import 'profile_radio.dart';
import 'profile_textrow.dart';

class ProfilePage extends ConsumerStatefulWidget {
  final QuerySnapshot<Map<String, dynamic>> storeData;

  const ProfilePage({
    super.key,
    required this.storeData,
  });

  @override
  ConsumerState<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends ConsumerState<ProfilePage>
    with TickerProviderStateMixin {
  late TabController _tabController;
  late ScrollController _scrollController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _scrollController = ScrollController();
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

    if (widget.storeData.docs.isEmpty) {
      return Center(
          child: Text(ref.l((localizations) =>
              localizations.noStoreDataAvailable ??
              'No store data available')));
    }

    final store = widget.storeData.docs[0].data();

    return Scaffold(
      floatingActionButton: const ProfileRadio(),
      body: Center(
        child: SizedBox(
          height: double.infinity,
          width: isDesktop ? 500 : double.infinity,
          child: NestedScrollView(
            controller: _scrollController,
            physics: const BouncingScrollPhysics(),
            headerSliverBuilder: (context, innerBoxIsScrolled) => [
              SliverAppBar(
                actions: [
                  IconButton(
                    onPressed: () {
                      if (context.mounted) {
                        context.push('/Notifications');
                      }
                    },
                    icon: const Icon(Icons.notifications, size: 30),
                  ),
                ],
                pinned: true,
                expandedHeight:
                    isSmallScreen ? size.height / 2.3 : size.height * 0.58,
                flexibleSpace: FlexibleSpaceBar(
                  background: Column(
                    children: [
                      _buildHeroImage(size, isSmallScreen),
                      Expanded(child: TextProRow(searchInfo: store)),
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
                    tabs: [
                      Tab(text: ref.l((localizations) => localizations.feed)),
                      Tab(
                          text:
                              ref.l((localizations) => localizations.products)),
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
    return Hero(
      tag: 'store-${widget.storeData.docs[0]['photoUrl']}',
      child: ExtendedImage.network(
        widget.storeData.docs[0]['photoUrl'],
        fit: BoxFit.cover,
        width: double.infinity,
        height: isSmallScreen ? size.height / 2.3 : size.height * 0.58,
        loadStateChanged: (state) {
          if (state.extendedImageLoadState == LoadState.loading) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }
          if (state.extendedImageLoadState == LoadState.failed) {
            return const Center(
              child: Icon(Icons.error),
            );
          }
          return null;
        },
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
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return Container(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: _tabBar,
    );
  }

  @override
  bool shouldRebuild(covariant SliverPersistentHeaderDelegate oldDelegate) {
    return false;
  }
}
