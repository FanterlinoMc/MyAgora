import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:extended_image/extended_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import 'package:go_router/go_router.dart';

import '../../../Widgets/coming_soon.dart' show ClowdSliverAppBar;
import '../../../Widgets/text-styles.dart';
import '../../../helpers/change_notifiiers.dart';
import '../../../helpers/streams_providers.dart';

class ProductView extends StatelessWidget {
  const ProductView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Consumer(
        builder: (context, ref, _) => SizedBox(child: _ProductConsumer()),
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

    final size = MediaQuery.of(context).size;
    final isTablet = size.width > 600;
    final isDesktop = size.width > 1000;

    return AnimationLimiter(
      child: CustomScrollView(
        slivers: [
          ClowdSliverAppBar(
            title: const Text("Products"),
          ),
          SliverPadding(
            padding: EdgeInsets.symmetric(
              horizontal: isDesktop
                  ? 48
                  : isTablet
                      ? 24
                      : 8,
              vertical: 16,
            ),
            sliver: _buildProductGrid(context),
          ),
        ],
      ),
    );
  }

  Widget _buildProductGrid(BuildContext context) {
    final size = MediaQuery.of(context).size;
    int crossAxisCount;
    double aspectRatio;

    if (size.width > 1200) {
      crossAxisCount = 10;
      aspectRatio = 0.7;
    } else if (size.width > 900) {
      crossAxisCount = 6;
      aspectRatio = 0.7;
    } else if (size.width > 600) {
      crossAxisCount = 3;
      aspectRatio = 0.7;
    } else {
      crossAxisCount = 2;
      aspectRatio = 0.7;
    }

    return SliverGrid(
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: crossAxisCount,
        childAspectRatio: aspectRatio,
        crossAxisSpacing: 10,
        mainAxisSpacing: 16,
      ),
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
    final theme = Theme.of(context);

    return AnimationConfiguration.staggeredGrid(
      position: index,
      columnCount: totalCount,
      child: ScaleAnimation(
        delay: const Duration(milliseconds: 200),
        child: FadeInAnimation(
          delay: const Duration(milliseconds: 100),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onLongPress: () => _handleLongPress(context),
            onTap: () => _handleTap(context, ref),
            child: Card(
              elevation: 3,
              shadowColor: Colors.blueGrey.withOpacity(0.15),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AspectRatio(
                    aspectRatio: 1.1,
                    child: ClipRRect(
                      borderRadius:
                          const BorderRadius.vertical(top: Radius.circular(16)),
                      child: ExtendedImage.network(
                        document["photoUrl"] ?? "No Info",
                        fit: BoxFit.cover,
                        cache: true,
                        loadStateChanged: (state) {
                          if (state.extendedImageLoadState ==
                              LoadState.loading) {
                            return const Center(
                                child: CircularProgressIndicator());
                          }
                          return null;
                        },
                      ),
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(12.0),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            document["name"],
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: cardTitle.copyWith(
                              fontWeight: FontWeight.w500,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '${document["price"]} EGP',
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: theme.primaryColor,
                              fontWeight: FontWeight.w600,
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
