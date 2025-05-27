import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:extended_image/extended_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import 'package:go_router/go_router.dart';

import '../../../Widgets/productdropdown.dart';
import '../../../helpers/change_notifiiers.dart';
import '../../../helpers/streams_providers.dart';

const double kFixedCardWidth = 90.0;
const double kFixedCardHeight = 120.0;
const double kSpacing = 10.0;
const double kBorderRadius = 12.0;
const double kCardElevation = 3.0;

class ProductSuggestion extends StatelessWidget {
  final Axis? scrollDirection;
  final int? girdCount;
  final double? aspectRatio;
  const ProductSuggestion(
      {super.key, this.scrollDirection, this.aspectRatio, this.girdCount});

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Consumer(
      builder: (context, ref, _) {
        final products = ref.watch(getRandomProduct);
        return products.when(
          data: (snapshot) => _ProductList(
            snapshot: snapshot,
            scrollDirection: scrollDirection,
            giredCount: girdCount,
            aspectRatio: aspectRatio,
          ),
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, __) => const Center(child: Text("No data")),
        );
      },
    );
  }
}

class _ProductList extends StatelessWidget {
  final QuerySnapshot snapshot;
  final Axis? scrollDirection;
  final int? giredCount;
  final double? aspectRatio;

  const _ProductList({
    required this.snapshot,
    this.scrollDirection,
    this.giredCount,
    this.aspectRatio,
  });

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final padding = calculatePadding(size.width);
    double asPectratio;
    int cardCount;
    if (size.width > 1200) {
      asPectratio = 0.7;
      cardCount = 2;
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

    if (snapshot.docs.isEmpty) {
      return buildEmptyState(size);
    }

    return AnimationLimiter(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          buildHeader(size),
          SizedBox(
            // Only set height for vertical grid, for horizontal use width if needed
            height: size.height,
            // (scrollDirection ?? Axis.vertical) == Axis.vertical
            // ? ((kFixedCardHeight + kSpacing) *
            // ((snapshot.docs.length / (giredCount ?? 2)).ceil()))
            // : kFixedCardHeight + kSpacing * 2,
            child: LayoutBuilder(
              builder: (context, constraints) {
                return Flexible(
                  child: GridView.builder(
                    padding: EdgeInsets.all(padding),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: giredCount ?? cardCount,
                      //      crossAxisCount: crossAxisCount,
                      childAspectRatio: aspectRatio ?? asPectratio,
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 10,
                    ),
                    scrollDirection: scrollDirection ?? Axis.vertical,
                    physics: const BouncingScrollPhysics(),
                    itemCount: snapshot.docs.length,
                    itemBuilder: (context, index) => _ProductCard(
                      document: snapshot.docs[index],
                      index: index,
                      width: kFixedCardWidth,
                      height: kFixedCardHeight,
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  double calculatePadding(double screenWidth) {
    if (screenWidth > 1200) return 24;
    if (screenWidth > 600) return 16;
    return 12;
  }

  Widget buildEmptyState(Size size) {
    return Align(
      alignment: Alignment.topCenter,
      child: Padding(
        padding: EdgeInsets.all(size.width * 0.02),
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
      padding: EdgeInsets.all(size.width * 0.02),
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
                width: 120,
                height: 120,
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
                    buildProductImage(),
                    Padding(
                      padding: const EdgeInsets.all(20),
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
  }

  Widget buildProductImage() {
    return Hero(
      tag: document["productId"],
      child: Container(
        height: 150,
        width: 150,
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
