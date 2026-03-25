// import 'package:cloud_firestore/cloud_firestore.dart'; // DEPRECATED
import 'package:myagoraz/Widgets/card.dart';
import 'package:myagoraz/Widgets/grid_delegate.dart';
import 'package:myagoraz/Widgets/text_styles.dart';
import 'package:myagoraz/helpers/firestore_utils.dart';
import 'package:myagoraz/helpers/router.dart';
import 'package:myagoraz/helpers/streams_providers.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import 'package:go_router/go_router.dart';
import 'package:shimmer/shimmer.dart';

import '../../../Models/store.dart';
import '../../../Widgets/state_builders.dart';
import '../../../Widgets/empty_states.dart';
import '../../../helpers/error_mapper.dart';
import '../../../helpers/localization_helper.dart';

class StoresView extends ConsumerWidget {
  const StoresView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stores = ref.watch(getStores);

    return AsyncValueBuilder<List<StoreModel>>(
      value: stores,
      isEmpty: (value) => value.isEmpty,
      empty: () => EmptyStates.noStores(context),
      data: (storeList) {
        return _StoreGrid(stores: storeList);
      },
      error: (error, stack) => ErrorRetryWidget(
        message: ErrorMapper.mapFirebaseException(error),
        onRetry: () => ref.refresh(getStores),
      ),
    );
  }
}

class _StoreGrid extends StatelessWidget {
  final List<StoreModel> stores;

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
  final StoreModel store;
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
            child: InkWell(
              onTap: () => _handleStoreTap(context, ref),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Store Image - Wrapped with Expanded
                  Expanded(
                    flex: 3,
                    child: _StoreImage(
                      url: store.photoUrl,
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
                              store.businessName,
                              style: cardTitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),

                          // Categories
                          Expanded(
                            child: Text(
                              store.categories,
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
                                    store.address,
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
    if (context.mounted) {
      context.push(profileLocation(store.ownerId));
    }
    ref.refresh(getProductDetail);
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

    return CachedNetworkImage(
      imageUrl: url!,
      fit: BoxFit.cover,
      height: height,
      width: width,
      imageBuilder: (context, imageProvider) => Container(
        decoration: BoxDecoration(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
          image: DecorationImage(image: imageProvider, fit: BoxFit.cover),
        ),
      ),
      placeholder: (context, url) => Shimmer.fromColors(
        baseColor: Colors.grey[300]!,
        highlightColor: Colors.grey[100]!,
        child: Container(
          color: Colors.white,
          height: height,
          width: double.infinity,
        ),
      ),
      errorWidget: (context, url, error) => Container(
        height: height,
        width: width,
        decoration: BoxDecoration(
          color: Colors.grey[200],
          borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
        ),
        child: Icon(
          Icons.error_outline,
          size: height * 0.4,
          color: Colors.grey[400],
        ),
      ),
    );
  }
}
