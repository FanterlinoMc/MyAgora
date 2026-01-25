import 'package:Myagoraz/Widgets/card.dart';
import 'package:Myagoraz/Widgets/grid_delegate.dart';
import 'package:Myagoraz/Widgets/text_styles.dart';
import 'package:Myagoraz/helpers/change_notifiiers.dart';
import 'package:Myagoraz/helpers/firestore_utils.dart';
import 'package:Myagoraz/helpers/streams_providers.dart';
import 'package:extended_image/extended_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import 'package:go_router/go_router.dart';
import 'package:shimmer/shimmer.dart';

class StoresView extends ConsumerWidget {
  const StoresView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stores = ref.watch(getStores);

    return stores.when(
      data: (value) {
        final storeList = snapshotToMapList(value);
        return storeList.isEmpty
            ? const _EmptyStores()
            : _StoreGrid(stores: storeList);
      },
      loading: () => const _LoadingStores(),
      error: (_, __) => _ErrorView(onRefresh: () => ref.refresh(getProducts)),
    );
  }
}

class _StoreGrid extends StatelessWidget {
  final List<Map<String, dynamic>> stores;

  const _StoreGrid({required this.stores});

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    return AnimationLimiter(
      child: CustomScrollView(
        slivers: <Widget>[
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 16),
            sliver: SliverGrid(
              gridDelegate: ResponsiveGridConfiguration.forScreen(
                context: context,
                type: GridType.compact,
                crossAxisCount: (size.width < 600
                    ? 2
                    : size.width < 1000
                        ? 2
                        : 3),
                // childAspectRatio: 0.55,
              ),
              delegate: SliverChildBuilderDelegate(
                (context, index) => _StoreCard(
                  store: stores[index],
                  index: index,
                  totalCount: stores.length,
                ),
                childCount: stores.length,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StoreCard extends ConsumerWidget {
  final Map<String, dynamic> store;
  final int index;
  final int totalCount;

  const _StoreCard({
    required this.store,
    required this.index,
    required this.totalCount,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final size = MediaQuery.of(context).size;
    final isSmallScreen = size.width <= 600;
    final double cardWidth = isSmallScreen ? size.width * 0.44 : 220;
    final double cardHeight = isSmallScreen ? 200 : 250;
    return AnimationConfiguration.staggeredGrid(
      position: index,
      columnCount: totalCount,
      child: ScaleAnimation(
        duration: const Duration(milliseconds: 300),
        child: FadeInAnimation(
          child: CloudCard(
            // width: cardWidth,
            // height: cardHeight,
            // clipBehavior: Clip.antiAlias,
            // elevation: 2,
            // shape: RoundedRectangleBorder(
            // borderRadius: BorderRadius.circular(12),
            // ),
            child: InkWell(
              onTap: () => _handleStoreTap(context, ref),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Store Image - Wrapped with Expanded
                  Expanded(
                    flex: 3,
                    child: _StoreImage(
                      url: store['photoUrl']?.toString(),
                      height: isSmallScreen ? 130 : 130,
                      width: isSmallScreen ? 130 : 160,
                    ),
                  ),

                  // Store Details - Wrapped with Expanded
                  Expanded(
                    flex: 2,
                    child: Padding(
                      padding: EdgeInsets.all(isSmallScreen ? 8 : 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          // Store Name
                          Expanded(
                            child: Text(
                              store['businessName']?.toString() ?? '',
                              style: cardTitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),

                          // Categories
                          Expanded(
                            child: Text(
                              store['categories']?.toString() ?? '',
                              style: bodyMedium.copyWith(
                                color: Colors.grey[600],
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),

                          // Address
                          Expanded(
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    store['businesaddress']?.toString() ?? '',
                                    style: bodySmall,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _handleStoreTap(BuildContext context, WidgetRef ref) {
    final router = ref.read(cacheState.notifier);
    router.chanageRandomString(store['userId']?.toString());
    router.routeSates();
    if (context.mounted) {
      context.push('/ProfileView');
    }
    ref.refresh(getProductDetail);
  }
}

class _EmptyStores extends StatelessWidget {
  const _EmptyStores();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.store_outlined,
            size: 64,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 16),
          Text(
            'No stores available in this category',
            style: headingMedium,
          ),
        ],
      ),
    );
  }
}

class _LoadingStores extends StatelessWidget {
  const _LoadingStores();

  @override
  Widget build(BuildContext context) {
    return const Center(child: CircularProgressIndicator());
  }
}

class _ErrorView extends StatelessWidget {
  final VoidCallback onRefresh;

  const _ErrorView({required this.onRefresh});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: TextButton(
        onPressed: onRefresh,
        child: const Text('Refresh'),
      ),
    );
  }
}

class _StoreImage extends StatelessWidget {
  final String? url;
  final double height;
  final double width;

  const _StoreImage({
    required this.url,
    required this.height,
    required this.width,
  });

  @override
  Widget build(BuildContext context) {
    if (url == null || url!.isEmpty) {
      return Container(
        height: height,
        width: width,
        decoration: BoxDecoration(
          color: Colors.grey[200],
          borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
        ),
        child: Icon(
          Icons.store,
          size: height * 0.4,
          color: Colors.grey[400],
        ),
      );
    }

    return ExtendedImage.network(
      url!,
      shape: BoxShape.rectangle,
      fit: BoxFit.cover,
      height: height,
      width: width,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
      loadStateChanged: (state) {
        if (state.extendedImageLoadState == LoadState.loading) {
          return Shimmer.fromColors(
            baseColor: Colors.grey[300]!,
            highlightColor: Colors.grey[100]!,
            child: Container(
              color: Colors.white,
              height: height,
              width: double.infinity,
            ),
          );
        }
        return null;
      },
    );
  }
}
