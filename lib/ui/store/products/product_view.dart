import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:extended_image/extended_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import 'package:go_router/go_router.dart';
import 'package:responsive_framework/responsive_framework.dart';

import '../../../Widgets/coming_soon.dart' show ClowdSliverAppBar;
import '../../../Widgets/sizeBox.dart';
import '../../../Widgets/text-styles.dart';
import '../../../helpers/change_notifiiers.dart';
import '../../../helpers/streams_providers.dart';

class ProductView extends StatelessWidget {
  const ProductView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Consumer(
        builder: (context, ref, _) => _ProductConsumer(),
      ),
    );
  }
}

class _ProductConsumer extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final products = ref.watch(getProduct);

    return products.when(
      data: (snapshot) => _ProductGrid(snapshot: snapshot),
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (_, __) => _ErrorWidget(ref: ref),
    );
  }
}

class _ProductGrid extends StatelessWidget {
  final QuerySnapshot snapshot;

  const _ProductGrid({required this.snapshot});

  @override
  Widget build(BuildContext context) {
    if (snapshot.docs.isEmpty) {
      return const Center(child: Text("No Products Added"));
    }

    return AnimationLimiter(
      child: CustomScrollView(
        slivers: [
          ClowdSliverAppBar(
            title: const Text("Products"),
          ),
          _buildProductGrid(context),
        ],
      ),
    );
  }

  Widget _buildProductGrid(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return SliverGrid(
      gridDelegate: _buildGridDelegate(context, size),
      delegate: SliverChildBuilderDelegate(
        (context, index) => _ProductCard(
          document: snapshot.docs[index],
          index: index,
          totalCount: snapshot.docs.length,
        ),
        childCount: snapshot.docs.length,
      ),
    );
  }

  SliverGridDelegate _buildGridDelegate(BuildContext context, Size size) {
    return ResponsiveGridDelegate(
      crossAxisExtent: ResponsiveValue(
        context,
        defaultValue: size.width / 8,
        conditionalValues: [
          Condition.smallerThan(
            name: TABLET,
            value: size.width / 2,
          ),
        ],
      ).value,
      childAspectRatio: ResponsiveValue(
        context,
        defaultValue: size.aspectRatio / 3,
        conditionalValues: [
          Condition.smallerThan(
            name: TABLET,
            value: size.aspectRatio / 0.7,
          ),
        ],
      ).value,
      crossAxisSpacing: 0,
    );
  }
}

class _ProductCard extends ConsumerWidget {
  final DocumentSnapshot document;
  final int index;
  final int totalCount;

  const _ProductCard({
    required this.document,
    required this.index,
    required this.totalCount,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AnimationConfiguration.staggeredGrid(
      position: index,
      columnCount: totalCount,
      child: ScaleAnimation(
        delay: const Duration(milliseconds: 200),
        child: FadeInAnimation(
          delay: const Duration(milliseconds: 100),
          child: _buildCard(context, ref),
        ),
      ),
    );
  }

  Widget _buildCard(BuildContext context, WidgetRef ref) {
    return InkWell(
      onLongPress: () => _handleLongPress(context),
      onTap: () => _handleTap(context, ref),
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Card(
          shadowColor: Colors.blueGrey,
          elevation: 2,
          child: Column(
            children: [
              _buildImage(),
              _buildProductInfo(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildImage() {
    return WebImageBox(
      child: ExtendedImage.network(
        document["photoUrl"] ?? "No Info",
        shape: BoxShape.rectangle,
        fit: BoxFit.cover,
        borderRadius: BorderRadius.circular(10),
        cache: true,
        loadStateChanged: (state) {
          if (state.extendedImageLoadState == LoadState.loading) {
            return const Center(child: CircularProgressIndicator());
          }
          return null;
        },
      ),
    );
  }

  Widget _buildProductInfo() {
    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: Wrap(
        alignment: WrapAlignment.center,
        children: [
          Text(
            document["name"],
            maxLines: 2,
            style: textStyle,
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                '${document["price"]}EGP',
                style: textStyle,
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _handleLongPress(BuildContext context) {
    context.push('/EditProduct', extra: document);
  }

  void _handleTap(BuildContext context, WidgetRef ref) {
    final router = ref.read(cacheState);
    router.chanageCollectionName(document["storeId"]);
    router.chanageDocId(document["productId"]);
    router.routeSates();

    ref.refresh(getProductDetail);
    context.push('/DetaliPage');
  }
}

class _ErrorWidget extends StatelessWidget {
  final WidgetRef ref;

  const _ErrorWidget({required this.ref});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: TextButton(
        onPressed: () => ref.refresh(getProduct),
        child: const Text("Refresh"),
      ),
    );
  }
}
