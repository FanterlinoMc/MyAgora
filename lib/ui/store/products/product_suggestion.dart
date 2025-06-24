import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:extended_image/extended_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import 'package:go_router/go_router.dart';

import '../../../Widgets/grid_delegate.dart';
import '../../../Widgets/productdropdown.dart';
import '../../../Widgets/shimmer_loading.dart';
import '../../../helpers/change_notifiiers.dart';
import '../../../helpers/streams_providers.dart';

const double kFixedCardWidth = 170.0;
const double kFixedCardHeight = 90.0;
const double kSpacing = 10.0;
const double kBorderRadius = 12.0;
const double kCardElevation = 3.0;

class ProductSuggestion extends StatelessWidget {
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
  Widget build(BuildContext context) {
    return Consumer(
      builder: (context, ref, _) {
        final products = ref.watch(getRandomProduct);
        return products.when(
          data: (snapshot) => _ProductList(
            snapshot: snapshot,
            scrollDirection: scrollDirection ?? Axis.vertical,
            giredCount: girdCount,
            aspectRatio: aspectRatio,
          ),
          loading: () => ShimmerProductGrid(
            scrollDirection: scrollDirection ?? Axis.vertical,
            width: scrollDirection == Axis.horizontal ? 160 : kFixedCardWidth,
            height: scrollDirection == Axis.horizontal ? 180 : kFixedCardHeight,
          ),
          error: (_, __) => const Center(child: Text("No data")),
        );
      },
    );
  }
}

class _ProductList extends StatelessWidget {
  final QuerySnapshot snapshot;
  final Axis scrollDirection;
  final int? giredCount;
  final double? aspectRatio;

  const _ProductList({
    required this.snapshot,
    required this.scrollDirection,
    this.giredCount,
    this.aspectRatio,
  });

  @override
  Widget build(BuildContext context) {
    if (snapshot.docs.isEmpty) {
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
              height: 220, // Fixed height for horizontal scroll
              child: _buildGridView(context),
            )
          else
            Flexible(
              child: SizedBox(
                height: size.height * 0.7,
                width: size.width,
                child: _buildGridView(context),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildGridView(BuildContext context) {
    final isHorizontal = scrollDirection == Axis.horizontal;
    final size = MediaQuery.of(context).size;

    return GridView.builder(
      padding: const EdgeInsets.all(12),
      gridDelegate: ResponsiveGridConfiguration.forScreen(
        context: context,
        type: GridType.compact,
        crossAxisCount: giredCount ??
            (size.width < 600
                ? 2
                : size.width < 1000
                    ? 3
                    :3),
        childAspectRatio: isHorizontal ? 01.5 : 0.66,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
      ),
      scrollDirection: scrollDirection,
      physics: const BouncingScrollPhysics(),
      itemCount: snapshot.docs.length,
      itemBuilder: (context, index) => _ProductCard(
        document: snapshot.docs[index],
        index: index,
        width: isHorizontal ? 160 : kFixedCardWidth,
        height: isHorizontal ? 180 : kFixedCardHeight,
      ),
    );
  }

  Widget buildEmptyState(Size size) {
    return Align(
      alignment: Alignment.topCenter,
      child: Padding(
        padding: EdgeInsets.all(size.width * 0.01),
        child: SizedBox(
          width: size.width,
          height: size.height * 0.07,
          child: const ProductSuggestonPro(),
        ),
      ),
    );
  }

  Widget buildHeader(Size size) {
    return Padding(
      padding: EdgeInsets.all(size.width * 0.01),
      child: Align(
        alignment: Alignment.topCenter,
        child: SizedBox(
          width: size.width,
          height: size.height * 0.07,
          child: const ProductSuggestonPro(),
        ),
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
          padding: const EdgeInsets.all(kSpacing / 2),
          child: InkWell(
            onTap: () => handleProductTap(context, ref),
            borderRadius: BorderRadius.circular(kBorderRadius),
            child: AnimationConfiguration.staggeredList(
              position: index,
              duration: const Duration(milliseconds: 375),
              child: SlideAnimation(
                horizontalOffset: 50.0,
                child: FadeInAnimation(
                  child: Container(
                    width: width,
                    height: height,
                    constraints: BoxConstraints(
                      maxWidth: constraints.maxWidth,
                      maxHeight: constraints.maxHeight,
                    ),
                    decoration: BoxDecoration(
                      color: theme.cardColor,
                      borderRadius: BorderRadius.circular(kBorderRadius),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        Expanded(
                          flex: 1,
                          child: buildProductImage(),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(10),
                          child: buildProductInfo(context, isSmall),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget buildProductImage() {
    return Container(
      height: 100,
      width: 170,
      decoration: BoxDecoration(
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(kBorderRadius),
        ),
        image: DecorationImage(
          image: ExtendedNetworkImageProvider(
            document["photoUrl"] ?? "No Info",
            cache: true,
          ),
          fit: BoxFit.cover,
        ),
      ),
    );
  }

  Widget buildProductInfo(BuildContext context, bool isSmall) {
    final theme = Theme.of(context);
    final titleSize = isSmall ? 12.0 : 14.0;
    final priceSize = isSmall ? 13.0 : 15.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          document["name"],
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.titleSmall?.copyWith(
            fontSize: titleSize,
            fontWeight: FontWeight.w500,
          ),
        ),
        Text(
          '${document["price"]} EGP',
          style: theme.textTheme.titleMedium?.copyWith(
            fontSize: priceSize,
            color: theme.primaryColor,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  void handleProductTap(BuildContext context, WidgetRef ref) {
    final router = ref.read(cacheState);
    router.chanageCollectionName(document["storeId"]);
    router.chanageDocId(document["productId"]);
    router.routeSates();
    context.push('/DetaliPage');
  }
}
