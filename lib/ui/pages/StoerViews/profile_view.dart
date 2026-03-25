import 'package:cached_network_image/cached_network_image.dart';
// import 'package:cloud_firestore/cloud_firestore.dart'; // DEPRECATED
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../Models/store.dart';
import '../../../Widgets/state_builders.dart';
import '../../../Widgets/text_styles.dart';
import '../../../helpers/change_notifiiers.dart';
import '../../../helpers/error_mapper.dart';
import '../../../helpers/localization_helper.dart';
import '../../../helpers/streams_providers.dart';
import 'product_row_view.dart';
import 'product_text_view.dart' as text_view;
import 'profile_feed_view.dart';

class ProfileView extends StatelessWidget {
  const ProfileView({
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Consumer(builder: (context, ref, child) {
      final store = ref.watch(getStoreView);
      final clowdlink = ref.read(clowdLink);

      return AsyncValueBuilder<List<StoreModel>>(
        value: store,
        isEmpty: (snapshot) => snapshot.isEmpty,
        empty: () => Scaffold(
          body: Center(
            child: Text(
              ref.l((localizations) =>
                  localizations.noStoreDataAvailable ??
                  'No store data available'), // Fallback can stay, but l10n is preferred
              style: headingMedium,
            ),
          ),
        ),
        data: (value) => _ProfileContent(
          storeData: value,
          clowdlink: clowdlink,
        ),
        error: (error, stack) => Scaffold(
          body: ErrorRetryWidget(
            message: ErrorMapper.mapFirebaseException(error),
            onRetry: () => ref.refresh(getStoreView),
          ),
        ),
      );
    });
  }
}

class _ProfileContent extends ConsumerStatefulWidget {
  final List<StoreModel> storeData;
  final dynamic clowdlink;

  const _ProfileContent({
    required this.storeData,
    required this.clowdlink,
  });

  @override
  ConsumerState<_ProfileContent> createState() => _ProfileContentState();
}

class _ProfileContentState extends ConsumerState<_ProfileContent>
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
    final store = widget.storeData[0];
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: Center(
        child: SizedBox(
          height: MediaQuery.of(context).size.height,
          width: isDesktop ? 500 : MediaQuery.of(context).size.width,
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
                automaticallyImplyLeading: false,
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
                title: Text(
                  store.businessName,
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
                          ref.l((localizations) => localizations.feed),
                          style:
                              Theme.of(context).textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                        ),
                      ),
                      Tab(
                        child: Text(
                          ref.l((localizations) => localizations.products),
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
                    ProfileFeedSliver(),
                  ],
                ),
                // Products tab
                ProductRowView(storeData: store), // <-- Pass the store data!
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeroImage(Size size, bool isSmallScreen) {
    return Hero(
      tag: 'store-${widget.storeData[0].photoUrl}',
      child: CachedNetworkImage(
        imageUrl: widget.storeData[0].photoUrl ?? '',
        fit: BoxFit.cover,
        height: isSmallScreen ? size.height / 2.8 : size.height * 0.5,
        width: isSmallScreen ? size.width / 1 : size.width,
        imageBuilder: (context, imageProvider) => Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.vertical(
              bottom: Radius.circular(isSmallScreen ? 5 : 20),
            ),
            image: DecorationImage(image: imageProvider, fit: BoxFit.cover),
          ),
        ),
        placeholder: (context, url) => Container(
          color: Theme.of(context).colorScheme.surfaceVariant,
          alignment: Alignment.center,
          child: const CircularProgressIndicator(strokeWidth: 2),
        ),
        errorWidget: (context, url, error) => Container(
          color: Theme.of(context).colorScheme.surfaceVariant,
          alignment: Alignment.center,
          child: Icon(
            Icons.image_not_supported_outlined,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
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
