import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:clowdstores/ui/pages/profile/profile_radio.dart';
import 'package:extended_image/extended_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../Widgets/Froms/add_business_from.dart';
import '../../../helpers/change_notifiiers.dart';
import '../../../helpers/streams_providers.dart';
import 'product_row.dart';
import 'profile_feed.dart';
import 'profile_textrow.dart';

class StoreProfile extends StatelessWidget {
  final String? storeIdProfile;

  const StoreProfile({super.key, this.storeIdProfile});

  @override
  Widget build(BuildContext context) {
    return Consumer(builder: (context, ref, child) {
      final store = ref.watch(getStore);
      final clowdlink = ref.read(clowdLink);

      return store.when(
        data: (value) {
          if (value.docs.isEmpty) {
            return const AddBusiness(); // Replace with your actual AddBusiness widget
          }
          return _ProfileContent(
            storeData: value,
            clowdlink: clowdlink,
          );
        },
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
    if (widget.storeData.docs.isEmpty) {
      return const Center(child: Text('No store data available.'));
    }
    final store = widget.storeData.docs[0].data() as Map<String, dynamic>;
    return Scaffold(
      floatingActionButton: const ProfileRadio(),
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
                pinned: true,
                expandedHeight:
                    isSmallScreen ? size.height / 2.4 : size.height * 0.58,
                flexibleSpace: FlexibleSpaceBar(
                  background: Column(
                    //  alignment: WrapAlignment.spaceBetween,
                    children: [
                      _buildHeroImage(size, isSmallScreen),
                      Expanded(child: TextProRow(searchInfo: store)),
                    ],
                  ),
                ),
                title: Text(store["businessName"]),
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
      tag: 'store-${widget.storeData.docs[0]["photoUrl"]}',
      child: ExtendedImage.network(
        widget.storeData.docs[0]["photoUrl"],
        fit: BoxFit.cover,
        cache: true,
        shape: BoxShape.rectangle,
        height: isSmallScreen ? size.height / 2.8 : size.height * 0.5,
        width: isSmallScreen ? size.width / 1 : size.width,
        borderRadius: BorderRadius.vertical(
          bottom: Radius.circular(isSmallScreen ? 10 : 32),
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
    return const Center(child: Text("Error loading profile"));
  }
}
