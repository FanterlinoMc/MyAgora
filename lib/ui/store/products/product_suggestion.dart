// import 'package:cloud_firestore/cloud_firestore.dart'; // DEPRECATED
import 'package:myagoraz/Widgets/card.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import 'package:go_router/go_router.dart';

import '../../../Widgets/grid_delegate.dart';
import '../../../Widgets/productdropdown.dart';
import '../../../Widgets/shimmer_loading.dart';
import '../../../Widgets/text_styles.dart';
import '../../../helpers/change_notifiiers.dart';
import '../../../helpers/localization_helper.dart';
import '../../../helpers/streams_providers.dart';

const double kFixedCardWidth = 120.0;
const double kFixedCardHeight = 180.0;
const double kSpacing = 10.0;
const double kBorderRadius = 12.0;
const double kCardElevation = 3.0;

class ProductSuggestion extends ConsumerWidget {
  final Axis? scrollDirection;
  final int? girdCount;
  final double? aspectRatio;
  const ProductSuggestion({
    super.key,
    this.scrollDirection,
    this.aspectRatio,
    this.girdCount,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final products = ref.watch(getRandomProduct);
    return products.when(
      data: (snapshot) => _ProductList(
        docs: snapshot.docs,
        scrollDirection: scrollDirection ?? Axis.vertical,
        giredCount: girdCount,
        aspectRatio: aspectRatio,
      ),
      loading: () => ShimmerProductGrid(
        scrollDirection: scrollDirection ?? Axis.vertical,
        cardWidth: scrollDirection == Axis.horizontal ? 120 : kFixedCardWidth,
        cardHeight: scrollDirection == Axis.horizontal ? 180 : kFixedCardHeight,
        isCompact: scrollDirection == Axis.horizontal,
      ),
      error: (_, __) => Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline,
              size: 48,
              color: Theme.of(context).colorScheme.error,
            ),
            const SizedBox(height: 16),
            Text(
              ref.l((localizations) => localizations.noData ?? 'No data'),
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProductList extends StatelessWidget {
  final List<QueryDocumentSnapshot> docs;
  final Axis scrollDirection;
  final int? giredCount;
  final double? aspectRatio;

  const _ProductList({
    required this.docs,
    required this.scrollDirection,
    this.giredCount,
    this.aspectRatio,
  });

  @override
  Widget build(BuildContext context) {
    if (docs.isEmpty) {
      return buildEmptyState(MediaQuery.of(context).size);
    }

    final size = MediaQuery.of(context).size;
    final isHorizontal = scrollDirection == Axis.horizontal;

    return AnimationLimiter(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          buildHeader(size),
          if (isHorizontal)
            SizedBox(
              width: size.width,
              height: 300, // Fixed height for horizontal scroll
              child: _buildGridView(context),
            )
          else
            Flexible(
              child: SizedBox(
                height: size.width,
                width: 400,
                child: _buildGridView(context),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildGridView(BuildContext context) {
    final isHorizontal = scrollDirection == Axis.horizontal;
    //  final size = MediaQuery.of(context).size;
    final size = MediaQuery.of(context).size.width < 400;

    return GridView.builder(
      padding: const EdgeInsets.all(12),
      gridDelegate: ResponsiveGridConfiguration.forScreen(
          context: context,
          type: GridType.compact,
          crossAxisCount: giredCount ?? (size ? 1 : 2),
          childAspectRatio: 0.30,
          mainAxisSpacing: 0,
          crossAxisSpacing: 0,
          mainAxisExtent: isHorizontal ? 200 : 250
          // ? 0.8 : 0.6,
          ),
      scrollDirection: scrollDirection,
      physics: const BouncingScrollPhysics(),
      itemCount: docs.length,
      itemBuilder: (context, index) => _ProductCard(
        document: docs[index],
        index: index,
        width: isHorizontal ? 120 : kFixedCardWidth,
        height: isHorizontal ? 220 : 220,
      ),
    );
  }

  Widget buildEmptyState(Size size) {
    return Align(
      alignment: Alignment.topCenter,
      child: SizedBox(
        width: size.width,
        height: size.height * 0.060,
        child: const ProductSuggestonPro(),
      ),
    );
  }

  Widget buildHeader(Size size) {
    return Align(
      alignment: Alignment.topCenter,
      child: SizedBox(
        width: size.width,
        height: size.height * 0.060,
        child: const ProductSuggestonPro(),
      ),
    );
  }
}

class _ProductCard extends ConsumerWidget {
  final DocumentSnapshot document;
  final int index;
  final double width;
  final double height;

  const _ProductCard({
    required this.document,
    required this.index,
    required this.width,
    required this.height,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isSmall = width <= kFixedCardHeight;

    return LayoutBuilder(
      builder: (context, constraints) {
        return Padding(
          padding: const EdgeInsets.all(12.0),
          child: CloudCard(
            child: AnimationConfiguration.staggeredList(
              position: index,
              duration: const Duration(milliseconds: 375),
              child: SlideAnimation(
                horizontalOffset: 50.0,
                child: FadeInAnimation(
                  child: Column(
                    children: [
                      Expanded(
                        flex: 3,
                        child: InkWell(
                            onTap: () {
                              if (context.mounted) {
                                final productId =
                                    document['productId']?.toString() ?? '';
                                final storeId =
                                    document['storeId']?.toString() ?? '';
                                context.push(
                                    '/product/$productId?storeId=$storeId');
                              }
                            },
                            child: buildProductImage(context, ref)),
                      ),
                      Expanded(
                        flex: 1,
                        child: Padding(
                          padding: const EdgeInsets.all(10),
                          child: buildProductInfo(context, isSmall, ref),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget buildProductImage(BuildContext context, WidgetRef ref) {
    return InkWell(
      child: Stack(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: CachedNetworkImage(
              imageUrl: document['photoUrl'] ?? '',
              width: 180,
              height: 300,
              fit: BoxFit.cover,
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
          ),
          // Offer Badge Overlay
          if (document['hasOffer'] == true &&
              (document['offerText']?.toString().isNotEmpty ?? false))
            Positioned(
              top: 6,
              left: 6,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.error,
                  borderRadius: BorderRadius.circular(8),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.3),
                      blurRadius: 3,
                      offset: const Offset(0, 1),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.local_offer,
                      color: Theme.of(context).colorScheme.onError,
                      size: 10,
                    ),
                    const SizedBox(width: 3),
                    Text(
                      document['offerText']?.toString() ?? '',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onError,
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget buildProductInfo(BuildContext context, bool isSmall, WidgetRef ref) {
    final theme = Theme.of(context);
    final titleSize = isSmall ? 12.0 : 14.0;
    final priceSize = isSmall ? 13.0 : 15.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.max,
      children: [
        Expanded(
          flex: 1,
          child: Align(
            alignment: Alignment.topLeft,
            child: Text(
              document['name'],
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: bodyMedium.copyWith(
                fontSize: titleSize,
                fontWeight: FontWeight.w500,
                color: theme.colorScheme.onSurface,
              ),
            ),
          ),
        ),
        Expanded(
          flex: 1,
          child: Align(
            alignment: Alignment.bottomLeft,
            child: Text(
              '${document['price']} ${ref.l((localizations) => localizations.egp ?? 'EGP')}',
              style: bodyMedium.copyWith(
                fontSize: priceSize,
                color: theme.colorScheme.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
