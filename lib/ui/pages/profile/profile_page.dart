import 'package:myagoraz/compat/firestore_adapter.dart';
import 'package:cached_network_image/cached_network_image.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../Widgets/Froms/add_business_from.dart';
import '../../../helpers/change_notifiiers.dart';
import '../../../helpers/firestore_utils.dart';
import '../../../helpers/streams_providers.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/onboarding_providers.dart';

import '../../../Models/store.dart';
import 'product_row.dart';
import 'profile_feed.dart';
import 'profile_radio.dart';
import 'profile_textrow.dart';
import '../../../Widgets/state_builders.dart';
import '../../../Widgets/empty_states.dart';
import '../../../helpers/error_mapper.dart';
import '../../../helpers/localization_helper.dart';
import '../../../providers/notification_provider.dart';

class StoreProfile extends StatelessWidget {
//  f//inal String? storeIdSto;

  const StoreProfile({
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Consumer(builder: (context, ref, child) {
      final storeDocAsync = ref.watch(appStoreStreamProvider);

      return Scaffold(
        backgroundColor: Theme.of(context).colorScheme.surface,
        body: AsyncValueBuilder<DocumentSnapshot<Map<String, dynamic>>?>(
          value: storeDocAsync,
          data: (doc) {
            if (doc == null || !doc.exists) {
              return const AddBusiness();
            }
            return _ProfileContent(
              storeData: doc,
              clowdlink: ref.read(clowdLink),
            );
          },
          loading: () => const Center(
            child: CircularProgressIndicator(),
          ),
          error: (error, stack) => ErrorRetryWidget(
            message: error.toString(),
            onRetry: () => ref.invalidate(appStoreStreamProvider),
          ),
        ),
      );
    });
  }
}

class _ProfileContent extends ConsumerStatefulWidget {
  final DocumentSnapshot storeData;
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

    // Add null safety check for store data (web-friendly)
    if (!widget.storeData.exists) {
      return const AddBusiness();
    }

    final storeMap = widget.storeData.data() as Map<String, dynamic>? ?? {};
    if (widget.storeData.id.isNotEmpty) {
      storeMap['id'] = widget.storeData.id;
    }
    final store = StoreModel.fromMap(storeMap);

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
                actions: [
                  IconButton(
                    onPressed: () {
                      context.push('/NotificationsPage');
                    },
                    icon: Consumer(
                      builder: (context, ref, child) {
                        final unreadCountAsync =
                            ref.watch(unreadNotificationsCountProvider);
                        return unreadCountAsync.when(
                          data: (count) => count > 0
                              ? Badge(
                                  label: Text(count.toString()),
                                  child: const Icon(Icons.notifications),
                                )
                              : const Icon(Icons.notifications),
                          loading: () => const Icon(Icons.notifications),
                          error: (_, __) => const Icon(Icons.notifications),
                        );
                      },
                    ),
                  ),
                ],
                leading: const SizedBox.shrink(),
                pinned: true,
                expandedHeight:
                    isSmallScreen ? size.height / 2.4 : size.height * 0.55,
                flexibleSpace: FlexibleSpaceBar(
                  background: Column(
                    children: [
                      Expanded(
                        flex: 4,
                        child: _buildHeroImage(size, isSmallScreen, store),
                      ),
                      Expanded(
                        flex: 1,
                        child: TextProRow(searchInfo: store),
                      ),
                    ],
                  ),
                ),
                title: Text(
                  store.businessName.isNotEmpty ? store.businessName : 'Store',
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
                ProductRow(storeData: store), // <-- Pass the store data!
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeroImage(
      Size size, bool isSmallScreen, StoreModel store) {
    // Add null safety check for store data and photoUrl
    if (!widget.storeData.exists) {
      return Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.onSurface,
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

    final photoUrl = store.photoUrl;
    if (photoUrl.isEmpty) {
      return Container(
        width: double.infinity,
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
      child: CachedNetworkImage(
        imageUrl: photoUrl,
        fit: BoxFit.cover,
        width: double.infinity,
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
        // A photo that will not load lands on the same mark as a store that
        // never had one. A broken-image glyph would tell the visitor the app
        // is broken; the store mark just says there is no picture, which from
        // the visitor's side is the same thing and the only thing that is
        // true from here.
        errorWidget: (context, url, error) => Container(
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceVariant,
            borderRadius: BorderRadius.vertical(
              bottom: Radius.circular(isSmallScreen ? 5 : 20),
            ),
          ),
          alignment: Alignment.center,
          child: Icon(
            Icons.store_outlined,
            size: 64,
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
