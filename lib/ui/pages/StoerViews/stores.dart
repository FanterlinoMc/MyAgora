import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:clowdstores/helpers/change_notifiiers.dart';
import 'package:clowdstores/helpers/streams_providers.dart';
import 'package:extended_image/extended_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import 'package:go_router/go_router.dart';
import 'package:shimmer/shimmer.dart';

class Stores extends ConsumerWidget {
  const Stores({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stores = ref.watch(getStores);

    return stores.when(
      data: (value) =>
          value.docs.isEmpty ? const _EmptyStores() : _StoreGrid(stores: value),
      loading: () => const _LoadingStores(),
      error: (_, __) => _ErrorView(onRefresh: () => ref.refresh(getProduct)),
    );
  }
}

class ResponsiveGridDelegate extends SliverGridDelegateWithFixedCrossAxisCount {
  final double crossAxisExtent;
  @override
  final double childAspectRatio;
  @override
  final double mainAxisSpacing;
  @override
  final double crossAxisSpacing;

  const ResponsiveGridDelegate({
    required this.crossAxisExtent,
    required this.childAspectRatio,
    this.mainAxisSpacing = 2,
    this.crossAxisSpacing = 0,
  }) : super(
          crossAxisCount: 1,
          childAspectRatio: childAspectRatio,
          mainAxisSpacing: mainAxisSpacing,
          crossAxisSpacing: crossAxisSpacing,
        );

  @override
  SliverGridDelegate withMaxCrossAxisExtent({
    double maxCrossAxisExtent = double.infinity,
    double? childAspectRatio,
  }) {
    final crossAxisCount = _calculateCrossAxisCount(maxCrossAxisExtent);

    return SliverGridDelegateWithFixedCrossAxisCount(
      crossAxisCount: crossAxisCount,
      childAspectRatio: childAspectRatio ?? this.childAspectRatio,
      mainAxisSpacing: mainAxisSpacing,
      crossAxisSpacing: crossAxisSpacing,
    );
  }

  int _calculateCrossAxisCount(double maxWidth) {
    if (maxWidth <= 600) {
      return 2; // Mobile phones
    } else if (maxWidth <= 900) {
      return 3; // Tablets
    } else if (maxWidth <= 1200) {
      return 4; // Small desktops
    } else if (maxWidth <= 1800) {
      return 5; // Large desktops
    } else {
      return 6; // Extra large screens
    }
  }
}

class _StoreGrid extends StatelessWidget {
  final QuerySnapshot stores;

  const _StoreGrid({required this.stores});

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    // final padding = _calculatePadding(size.width);
    double asPectratio;
    int cardCount;
    if (size.width > 1200) {
      asPectratio = 0.7;
      cardCount = 3;
    } else if (size.width > 900) {
      asPectratio = 0.6;
      cardCount = 2;
    } else if (size.width > 600) {
      asPectratio = 0.7;
      cardCount = 2;
    } else {
      asPectratio = 0.7;
      cardCount = 2;
    }

    return AnimationLimiter(
      child: CustomScrollView(
        slivers: <Widget>[
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 16),
            sliver: SliverGrid(
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: cardCount, //
                  childAspectRatio:
                      asPectratio, // Adjusted for better card proportions
                  mainAxisSpacing: 20,
                  // mainAxisExtent: 200,
                  crossAxisSpacing: 20),
              delegate: SliverChildBuilderDelegate(
                (context, index) => _StoreCard(
                  store: stores.docs[index],
                  index: index,
                  totalCount: stores.docs.length,
                ),
                childCount: stores.docs.length,
              ),
            ),
          ),
        ],
      ),
    );
  }

  double _calculatePadding(double screenWidth) {
    if (screenWidth <= 600) {
      return 8;
    } else if (screenWidth <= 900) {
      return 16;
    } else {
      return 24;
    }
  }
}

class _StoreCard extends ConsumerWidget {
  final DocumentSnapshot store;
  final int index;
  final int totalCount;

  const _StoreCard({
    required this.store,
    required this.index,
    required this.totalCount,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final size = MediaQuery.of(context).size;
    final isSmallScreen = size.width <= 600;

    return AnimationConfiguration.staggeredGrid(
      position: index,
      columnCount: totalCount,
      child: ScaleAnimation(
        duration: const Duration(milliseconds: 300),
        child: FadeInAnimation(
          child: Card(
            margin: const EdgeInsets.all(8),
            clipBehavior: Clip.antiAlias,
            elevation: 2,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            child: InkWell(
              onTap: () => _handleStoreTap(context, ref),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _StoreImage(
                    url: store["photoUrl"],
                    height: isSmallScreen ? 120 : 130,
                    width: isSmallScreen ? 120 : 150,
                  ),
                  Padding(
                    padding: EdgeInsets.all(isSmallScreen ? 8 : 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          store["businessName"],
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            fontSize: isSmallScreen ? 14 : 16,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        SizedBox(height: isSmallScreen ? 2 : 4),
                        Text(
                          store["categories"],
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: Colors.grey[600],
                            fontSize: isSmallScreen ? 12 : 14,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        SizedBox(height: isSmallScreen ? 2 : 4),
                        Row(
                          children: [
                            Icon(
                              Icons.location_on_outlined,
                              size: isSmallScreen ? 14 : 16,
                              color: theme.primaryColor,
                            ),
                            SizedBox(width: isSmallScreen ? 2 : 4),
                            Text(
                              store["businesaddress"],
                              style: theme.textTheme.bodySmall?.copyWith(
                                fontSize: isSmallScreen ? 11 : 13,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ],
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
    router.chanageRandomString(store["userId"]);
    router.routeSates();
    context.push('/ProfileView');
    ref.refresh(getProductDetail);
  }
}

class _EmptyStores extends StatelessWidget {
  const _EmptyStores();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Text("No Stores"),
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
        child: const Text("Refresh"),
      ),
    );
  }
}

class _StoreImage extends StatelessWidget {
  final String url;
  final double height;
  final double width;

  const _StoreImage({
    required this.url,
    required this.height,
    required this.width,
  });

  @override
  Widget build(BuildContext context) {
    return ExtendedImage.network(
      url,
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
