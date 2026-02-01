import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:extended_image/extended_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../Widgets/adaptive_appbar.dart';
import '../../../Widgets/card.dart';
import '../../../Widgets/text_styles.dart';
import '../../../helpers/change_notifiiers.dart';
import '../../../helpers/localization_helper.dart';
import '../../../helpers/streams_providers.dart';

class ProductView extends ConsumerWidget {
  const ProductView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final products = ref.watch(getProducts);

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: CustomScrollView(
        slivers: [
          AdaptiveAppBar(
            automaticallyImplyLeading: false,
            isSliver: true,
            title: Text(ref
                .l((localizations) => localizations.shopSmart ?? 'Shop Smart')),
          ),
          products.when(
            data: (QuerySnapshot value) {
              if (value.docs.isEmpty) {
                return SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      const SizedBox(height: 250),
                      Text(ref.l((localizations) =>
                          localizations.noStores ?? 'No stores')),
                      // CloudButton(
                      // name: 'add Product',
                      // isPrimary: true,
                      // onPressed: () => context.push('/AddProduct'),
                      // ),
                    ],
                  ),
                );
              }

              return SliverGrid(
                gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent:
                      MediaQuery.of(context).size.width < 400 ? 180 : 330.0,
                  mainAxisSpacing:
                      MediaQuery.of(context).size.width < 400 ? 4 : 10.0,
                  crossAxisSpacing:
                      MediaQuery.of(context).size.width < 400 ? 4 : 10.0,
                  childAspectRatio:
                      MediaQuery.of(context).size.width < 400 ? 0.8 : 0.6,
                ),
                delegate: SliverChildBuilderDelegate(
                  (BuildContext context, int index) {
                    final doc = value.docs[index];
                    return _ProductCard(document: doc);
                  },
                  childCount: value.docs.length,
                ),
              );
            },
            loading: () => const SliverToBoxAdapter(
              child: Center(
                child: CircularProgressIndicator(),
              ),
            ),
            error: (error, stack) => SliverToBoxAdapter(
              child: Center(
                child: Text(
                  ref.l((localizations) => localizations.error ?? 'Error'),
                  style: headingMedium.copyWith(color: Colors.red),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProductCard extends ConsumerWidget {
  final DocumentSnapshot document;

  const _ProductCard({required this.document});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final size = MediaQuery.of(context).size;
    final isSmall = size.width < 400;
    final double cardWidth = isSmall ? size.width * 0.44 : 220;
    final double cardHeight = isSmall ? 180 : 250;
    return CloudCard(
      // width: cardWidth,
      // height: cardHeight,
      child: InkWell(
        onTap: () => _handleTap(context, ref),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              flex: 3,
              child: Stack(
                children: [
                  ClipRRect(
                    borderRadius:
                        const BorderRadius.vertical(top: Radius.circular(12)),
                    child: Hero(
                      tag: document['photoUrl'],
                      child: ExtendedImage.network(
                        document['photoUrl'],
                        fit: BoxFit.cover,
                        cache: true,
                        width: cardWidth,
                        height: cardHeight * 0.6,
                        loadStateChanged: (state) {
                          if (state.extendedImageLoadState ==
                              LoadState.failed) {
                            return Container(
                              color:
                                  Theme.of(context).colorScheme.surfaceVariant,
                              alignment: Alignment.center,
                              child: Icon(
                                Icons.image_not_supported_outlined,
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant,
                              ),
                            );
                          }
                          return null;
                        },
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
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 3),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.error,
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
                              color: theme.colorScheme.onError,
                              size: 10,
                            ),
                            const SizedBox(width: 3),
                            Text(
                              document['offerText']?.toString() ?? '',
                              style: TextStyle(
                                color: theme.colorScheme.onError,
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
            ),
            Expanded(
              flex: 1,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      document['name'],
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: cardTitle.copyWith(
                        fontWeight: FontWeight.w500,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${document['price']} ${ref.l((localizations) => localizations.egp ?? 'EGP')}',
                      overflow: TextOverflow.fade,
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
    );
  }

  void _handleTap(BuildContext context, WidgetRef ref) {
    final router = ref.read(cacheState.notifier);
    router.chanageCollectionName(document['storeId']);
    router.chanageDocId(document['productId']);
    router.routeSates();

    ref.invalidate(getProductDetail);
    if (context.mounted) {
      context.push('/DetaliPage');
    }
  }
}
