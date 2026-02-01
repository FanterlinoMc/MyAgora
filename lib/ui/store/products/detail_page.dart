import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:Myagoraz/helpers/seo_meta.dart';
import 'package:extended_image/extended_image.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../Data/firestore_service.dart';
import '../../../Models/favorite_model.dart';
import '../../../Widgets/button.dart';
import '../../../Widgets/card.dart';
import '../../../Widgets/shimmer_loading.dart';
import '../../../Widgets/text_styles.dart';
import '../../../core/deep_links/application/providers/deep_link_service.dart';
// import '../../../helpers/cache_helper.dart'; // File doesn't exist
import '../../../helpers/change_notifiiers.dart';
import '../../../helpers/localization_helper.dart';
import '../../../helpers/streams_providers.dart';

class DetailPage extends ConsumerWidget {
  final String? productId;
  final String? storeId;

  const DetailPage({super.key, this.productId, this.storeId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final size = MediaQuery.of(context).size;
    final isSmallScreen = size.width < 600;

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: Consumer(
        builder: (context, ref, _) {
          // final cart = ref.read(cartNotifer);
          // Use parameterized provider if productId is provided, otherwise fall back to cache-based provider
          final productDetail = (productId != null && productId!.isNotEmpty)
              ? ref.watch(getProductDetailById(ProductDetailParams(
                  productId: productId!,
                  storeId: storeId,
                )))
              : ref.watch(getProductDetail);
          final router = ref.read(cacheState);

          return productDetail.when(
            data: (QuerySnapshot value) {
              if (value.docs.isEmpty) {
                return _buildErrorState(context, ref);
              }
              final doc = value.docs.first;
              // Enrich SEO for product detail
              final name = (doc['name'] ?? 'منتج').toString();
              final description = (doc['description'] ?? '').toString();
              final image = (doc['photoUrl'] ?? '').toString();
              final price = (doc['price'] is num)
                  ? (doc['price'] as num).toString()
                  : (doc['price'] ?? '').toString();
              final uri = Uri.base;
              SeoMetaHelper.setTitle('$name – Agora');
              SeoMetaHelper.setMeta(name: 'description', content: description);
              SeoMetaHelper.setProperty(property: 'og:title', content: name);
              SeoMetaHelper.setProperty(
                  property: 'og:description', content: description);
              if (image.isNotEmpty) {
                SeoMetaHelper.setProperty(property: 'og:image', content: image);
              }
              SeoMetaHelper.setProperty(
                  property: 'og:url', content: uri.toString());
              SeoMetaHelper.setCanonical(uri.toString());
              SeoMetaHelper.setJsonLd('product-${doc['productId'] ?? ''}', {
                '@context': 'https://schema.org',
                '@type': 'Product',
                'name': name,
                'description': description,
                'image': [if (image.isNotEmpty) image],
                'brand': {
                  '@type': 'Brand',
                  'name': (doc['storeName'] ?? '').toString()
                },
                'offers': {
                  '@type': 'Offer',
                  'priceCurrency': 'EGP',
                  'price': price,
                  'url': uri.toString(),
                  'availability': 'https://schema.org/InStock'
                }
              });
              return Center(
                child: SizedBox(
                  width: isSmallScreen ? double.infinity : 600,
                  child: CustomScrollView(
                    slivers: [
                      SliverAppBar(
                        automaticallyImplyLeading: false,
                        pinned: true,
                        expandedHeight:
                            MediaQuery.of(context).size.height * 0.52,
                        flexibleSpace: FlexibleSpaceBar(
                          background: Padding(
                            padding: const EdgeInsets.all(8.0),
                            child: _buildHeroImageWithOverlay(
                                context, doc, isSmallScreen, ref),
                          ),
                        ),
                        actions: [
                          _buildFavoriteButton(context, doc, ref),
                        ],
                      ),
                      SliverToBoxAdapter(
                        // padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 16),
                            _buildProductInfoCard(
                                doc, isSmallScreen, context, ref),
                            const SizedBox(height: 16),
                            _buildStoreInfoCard(
                                router, context, doc, isSmallScreen, ref),
                            const SizedBox(height: 25),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 0),
                              child: _buildActionButtons(context, doc, ref),
                            ),
                            const SizedBox(height: 50),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
            loading: () => _buildLoadingState(context, isSmallScreen),
            error: (error, stack) => _buildErrorState(context, ref),
          );
        },
      ),
    );
  }

  // --- HERO IMAGE WITH OVERLAY BUTTONS ---
  Widget _buildHeroImageWithOverlay(BuildContext context, DocumentSnapshot doc,
      bool isSmallScreen, WidgetRef ref) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: isSmallScreen ? 0 : 24),
      child: Stack(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: Material(
              elevation: 4,
              child: Hero(
                tag: doc['photoUrl'],
                child: ExtendedImage.network(
                  doc['photoUrl'],
                  width: double.infinity,
                  height: MediaQuery.of(context).size.height * 0.55,
                  fit: BoxFit.fitHeight,
                  cache: true,
                  loadStateChanged: (state) {
                    if (state.extendedImageLoadState == LoadState.failed) {
                      return Container(
                        color: Theme.of(context).colorScheme.surfaceVariant,
                        alignment: Alignment.center,
                        child: Icon(
                          Icons.image_not_supported_outlined,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                          size: 48,
                        ),
                      );
                    }
                    return null;
                  },
                ),
              ),
            ),
          ),
          Align(
              alignment: Alignment.bottomRight,
              child: _buildShareButton(context, doc, ref)),
          // Offer overlay on hero image
          if (doc['hasOffer'] == true &&
              (doc['offerText']?.toString().isNotEmpty ?? false))
            Positioned(
              top: 16,
              left: 16,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Theme.of(context).colorScheme.error,
                      Theme.of(context).colorScheme.error.withOpacity(0.8),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.local_offer,
                      color: Theme.of(context).colorScheme.onError,
                      size: 18,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      doc['offerText']?.toString() ?? '',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onError,
                        fontSize: 14,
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

  // --- PRODUCT INFO CARD ---
  Widget _buildProductInfoCard(DocumentSnapshot doc, bool isSmallScreen,
      BuildContext context, WidgetRef ref) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: isSmallScreen ? 16 : 24),
      child: CloudCard(
        //  height: 180, width: double.infinity,
        // elevation: 2,
        // shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: EdgeInsets.all(isSmallScreen ? 16 : 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                doc['name'],
                style: bodySmall.copyWith(
                    color: Theme.of(context).colorScheme.onSurface,
                    fontSize: isSmallScreen ? 16 : 18,
                    fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Text(
                    '${ref.l((localizations) => localizations.price)}: ',
                    style: bodyLarge.copyWith(
                        fontSize: isSmallScreen ? 14 : 16,
                        color: Theme.of(context).colorScheme.onSurface),
                  ),
                  Text(
                    '${doc['price']} ${ref.l((localizations) => localizations.egp)}',
                    style: headingSmall.copyWith(
                      color: Theme.of(context).colorScheme.onSurface,
                      fontSize: isSmallScreen ? 14 : 16,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                doc['description'],
                style: bodyLarge.copyWith(
                  color:
                      Theme.of(context).colorScheme.onSurface.withOpacity(0.7),
                  fontSize: isSmallScreen ? 13 : 15,
                ),
              ),
              if (doc['productType'] != null &&
                  doc['productType'].toString().isNotEmpty) ...[
                const SizedBox(height: 12),
                Chip(
                  label: Text(doc['productType'] ?? ''),
                  backgroundColor:
                      Theme.of(context).primaryColor.withValues(alpha: 0.1),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  // --- STORE INFO CARD ---
  Widget _buildStoreInfoCard(dynamic router, BuildContext context,
      DocumentSnapshot doc, bool isSmallScreen, WidgetRef ref) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: isSmallScreen ? 16 : 24),
      child: CloudCard(
        // height: 90,
        // width: double.infinity,
        // elevation: 1,
        // shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => _handleStoreTap(router, doc, context),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundImage: ExtendedNetworkImageProvider(
                    doc['storephotoUrl'],
                    cache: true,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        doc['storeName'],
                        style: bodyLarge.copyWith(
                            fontWeight: FontWeight.bold,
                            color: Theme.of(context).colorScheme.primary),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        ref.l((localizations) => localizations.visitStore),
                        style: bodyMedium.copyWith(
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right,
                    color: Theme.of(context).colorScheme.primary),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // --- ACTION BUTTONS ---
  Widget _buildActionButtons(
      BuildContext context, DocumentSnapshot doc, WidgetRef ref) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: CloudButton(
                isPrimary: true,
                name: ref.l((localizations) => localizations.addToCart),
                onPressed: () => _handleAddToCart(context, doc, ref),
                height: 48,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: CloudButton(
                isPrimary: false,
                name: ref.l((localizations) => localizations.checkout),
                onPressed: () => _handleCheckout(context, doc, ref),
                height: 48,
              ),
            ),
          ],
        ),
      ],
    );
  }

  // --- BACK BU
  // Widget _bui
  // return Mate
  // color: Colo
  // shape: cons
  // child: Icon
  // icon: const Icon(Icons.arrow_back, color: Colors.white),
  // onPressed: () => Navigator.of(context).maybePop(),
  // ),
  // );
  // }

  // --- FAVORITE BUTTON ---
  Widget _buildFavoriteButton(
      BuildContext context, DocumentSnapshot doc, WidgetRef ref) {
    return Material(
      color: Colors.black.withValues(alpha: 0.3),
      shape: const CircleBorder(),
      child: IconButton(
        icon: Builder(builder: (_) {
          final user = FirebaseAuth.instance.currentUser;
          final productId = (doc['productId'] ?? '') as String;
          bool isAdded = false;
          if (user != null) {
            final favs = ref.watch(getFavorites);
            favs.when(
              data: (snapshot) {
                isAdded = snapshot.docs
                    .any((d) => (d.data()['productId'] ?? d.id) == productId);
              },
              loading: () {},
              error: (e, s) {},
            );
          }
          return Icon(
            isAdded ? Icons.favorite : Icons.favorite_border,
            color: isAdded
                ? Theme.of(context).colorScheme.onSurface
                : Theme.of(context).colorScheme.onSurfaceVariant,
          );
        }),
        onPressed: () async {
          final messenger = ScaffoldMessenger.of(context);
          final user = FirebaseAuth.instance.currentUser;
          if (user == null) {
            messenger.showSnackBar(
              const SnackBar(content: Text('Please sign in to favorite')),
            );
            return;
          }
          try {
            final productId = (doc['productId'] ?? '').toString();
            final name = (doc['name'] ?? '').toString();
            final price = (doc['price'] is num)
                ? (doc['price'] as num)
                : num.tryParse(doc['price']?.toString() ?? '0') ?? 0;
            final photoUrl = (doc['photoUrl'] ?? '').toString();
            final storeId = (doc['storeId'] ?? '').toString();

            // Optimistic UI by toggling locally through provider if available
            // Persist via service
            await FirestoreService().toggleFavorite(
              userId: user.uid,
              favorite: FavoriteModel(
                favoriteId: productId,
                productId: productId,
                userId: user.uid,
                name: name,
                price: price,
                photoUrl: photoUrl,
                storeId: storeId,
                createdAt: Timestamp.now(),
              ),
            );
          } catch (_) {
            messenger.showSnackBar(
              const SnackBar(content: Text('Failed to update favorites')),
            );
          }
        },
      ),
    );
  }

  // --- SHARE BUTTON ---
  Widget _buildShareButton(
      BuildContext context, DocumentSnapshot doc, WidgetRef ref) {
    return Material(
      color: Colors.black.withValues(alpha: 0.3),
      shape: const CircleBorder(),
      child: IconButton(
        icon: Icon(
          Icons.share,
          color: Theme.of(context).colorScheme.onSurface,
        ),
        onPressed: () => _handleShare(context, doc, ref),
      ),
    );
  }

  Future<void> _handleShare(
      BuildContext context, DocumentSnapshot doc, WidgetRef ref) async {
    // Compact and safe share implementation: generate a short product link
    // then attempt to open the native share sheet. On failure (or on web)
    // copy the link to clipboard and notify the user.
    final productId = (doc['productId'] ?? '').toString();
    final storeId = (doc['storeId'] ?? '').toString();
    final title = (doc['name'] ?? '').toString();
    final description = (doc['description'] ?? '').toString();
    final image = (doc['photoUrl'] ?? '').toString();

    try {
      final service = ref.read(deepLinkServiceProvider.notifier);
      final link = await service.generateProductLink(
        productId: productId,
        storeId: storeId,
        title: title.isNotEmpty ? title : null,
        description: description.isNotEmpty ? description : null,
        imageUrl: image.isNotEmpty ? image : null,
      );

      // Attempt to show native share; if it fails or isn't available,
      // copy to clipboard and show a snackbar confirmation.
      await Clipboard.setData(ClipboardData(text: link));
      if (context.mounted) {
        //  await Share.share(link, subject: title.isNotEmpty ? title : null);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Link copied to clipboard')),
        );
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(ref.l((l) => l.error))),
        );
      }
    }
  }

  // --- LOADING STATE ---
  Widget _buildLoadingState(BuildContext context, bool isSmallScreen) {
    final size = MediaQuery.of(context).size;
    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(horizontal: isSmallScreen ? 16 : 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Hero image shimmer
          ThemedShimmer(
            child: Container(
              height: size.height * 0.4,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceVariant,
                borderRadius: BorderRadius.circular(24),
              ),
            ),
          ),
          const SizedBox(height: 16),
          // Product info card shimmer
          ThemedShimmer(
            child: Container(
              height: 180,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceVariant,
                borderRadius: BorderRadius.circular(16),
              ),
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    height: 20,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surface,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    height: 16,
                    width: 120,
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surface,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    height: 14,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surface,
                      borderRadius: BorderRadius.circular(7),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    height: 14,
                    width: 200,
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surface,
                      borderRadius: BorderRadius.circular(7),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          // Store info card shimmer
          ThemedShimmer(
            child: Container(
              height: 100,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceVariant,
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
          const SizedBox(height: 32),
          // Action buttons shimmer
          ThemedShimmer(
            child: Container(
              height: 48,
              width: double.infinity,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceVariant,
                borderRadius: BorderRadius.circular(24),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // --- ERROR STATE ---
  Widget _buildErrorState(BuildContext context, WidgetRef ref) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.error_outline,
            color: Theme.of(context).colorScheme.error,
            size: 48,
          ),
          const SizedBox(height: 16),
          Text(
            ref.l((localizations) => localizations.error),
            style: headingMedium.copyWith(
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 8),
          ElevatedButton(
            onPressed: () => Navigator.of(context).maybePop(),
            child: Text(ref.l((localizations) => localizations.back)),
          ),
        ],
      ),
    );
  }

  // Widget _buildProductImage(BuildContext context, DocumentSnapshot doc) {
  // return Hero(
  // tag: doc['photoUrl'],
  // child: ExtendedImage.network(
  // doc['photoUrl'],
  // width: double.infinity,
  // height: MediaQuery.of(context).size.height * 0.1,
  // fit: BoxFit.cover,
  // cache: true,
  // ),
  // );
  // }

  // Widget _buildStoreInfo(CacheProvider router, BuildContext context,
  // DocumentSnapshot doc, bool isSmallScreen) {
  // final localizations = AppLocalizations('');
  // return CloudCard(
  // outlined: true,
  // height: 80,
  // margin: EdgeInsets.symmetric(horizontal: isSmallScreen ? 16 : 24),
  // shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
  //  // child: InkWell(
  // onTap: () => _handleStoreTap(router, doc, context),
  // child: Padding(
  // padding: const EdgeInsets.all(16.0),
  // child: Row(
  // children: [
  // CircleAvatar(
  // radius: 30,
  // backgroundImage: ExtendedNetworkImageProvider(
  // doc['storephotoUrl'],
  // cache: true,
  // ),
  // ),
  // const SizedBox(width: 16),
  // Expanded(
  // child: Column(
  // crossAxisAlignment: CrossAxisAlignment.start,
  // children: [
  // Text(
  // doc['storeName'],
  // style: bodyLarge,
  // ),
  // const SizedBox(height: 4),
  // Text(
  // localizations.visitStore,
  // style: bodyMedium.copyWith(
  // color: Theme.of(context).primaryColor,
  // ),
  // ),
  // ],
  // ),
  // ),
  // if (!kIsWeb)
  // IconButton(icon: const Icon(Icons.share), onPressed: () {}),
  // ],
  // ),
  // ),
  // ),
  // );
  // }
//
  // Widget _buildProductInfo(DocumentSnapshot doc, bool isSmallScreen,
  // BuildContext context, AppLocalizations localizations) {
  // return CloudCard(
  // height: 240, // Remove fixed height to prevent overflow
  // width: double.infinity,
  // margin: EdgeInsets.symmetric(horizontal: isSmallScreen ? 16 : 24),
  // padding: EdgeInsets.all(isSmallScreen ? 16 : 24),
  // child: Column(
  // crossAxisAlignment: CrossAxisAlignment.start,
  // children: [
  // Text(
  // doc['name'],
  // style: headingMedium.copyWith(
  // fontSize: isSmallScreen ? 17 : 19,
  // ),
  // ),
  // const SizedBox(height: 16),
  // Text(
  // doc['description'],
  // style: bodyLarge.copyWith(
  // color: Colors.grey[600],
  // fontSize: isSmallScreen ? 16 : 18,
  // ),
  // ),
  // const SizedBox(height: 16),
  // Row(
  // children: [
  // Text(
  // '${localizations.price}: ',
  // style: bodyLarge.copyWith(
  // fontSize: isSmallScreen ? 15 : 18,
  // ),
  // ),
  // Text(
  // '${doc['price']} EGP',
  // style: headingSmall.copyWith(
  // color: Theme.of(context).primaryColor,
  // fontSize: isSmallScreen ? 17 : 19,
  // ),
  // ),
  // ],
  // ),
  // ],
  // ),
  // );
  // }
//
  void _handleStoreTap(
      dynamic router, DocumentSnapshot doc, BuildContext context) {
    router.chanageRandomString(
      doc['storeId'],
    );
    router.routeSates();
    if (context.mounted) {
      context.push('/ProfileView');
    }
  }

  // void _handleShare(DocumentSnapshot doc) {
  // clowdlink.changeDescription(doc['description']);
  // clowdlink.changeImage(doc['photoUrl']);
  // }
//
  void _handleAddToCart(
      BuildContext context, DocumentSnapshot doc, WidgetRef ref) {
    final authState = ref.read(authStateStraem);
    final addTOCart = ref.read(cartNotifer);
    authState.when(
      data: (user) async {
        if (user == null) {
          showModalBottomSheet(
            isScrollControlled: true,
            context: context,
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            ),
            builder: (context) => Container(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Handle bar
                  Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 24),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.outline,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  // Icon
                  Container(
                    width: 64,
                    height: 64,
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.primaryContainer,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.login,
                      size: 32,
                      color: Theme.of(context).colorScheme.onPrimaryContainer,
                    ),
                  ),
                  // Title
                  Text(
                    'Authentication Required',
                    style: headingLarge.copyWith(
                      color: Theme.of(context).colorScheme.onSurface,
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  // Content
                  Text(
                    ref.l((localizations) =>
                        localizations.authenticationRequired),
                    style: bodyLarge.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 32),
                  // Actions
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () {
                            Navigator.of(context).pop();
                          },
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: Text(
                            ref.l((localizations) => localizations.dismiss),
                            style: bodyMedium.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 2,
                        child: ElevatedButton(
                          onPressed: () {
                            Navigator.of(context).pop();
                            if (context.mounted) {
                              context.push('/SignInPage');
                            }
                          },
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: Text(
                            ref.l((localizations) => localizations.signIn),
                            style: bodyMedium.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  // Bottom padding for safe area
                  SizedBox(height: MediaQuery.of(context).padding.bottom + 16),
                ],
              ),
            ),
          );
        } else {
          final productId = doc['productId'] ?? '';
          final userId = user.uid; // Use authenticated user ID
          final firestoreService = FirestoreService();
          final alreadyInCart = await firestoreService.cartContainsProduct(
            userId: userId,
            productId: productId,
          );
          if (alreadyInCart) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                    ref.l(
                        (localizations) => localizations.productAlreadyInCart),
                    style: bodySmall.copyWith(
                        color: Theme.of(context).colorScheme.onSurface)),
                backgroundColor: Theme.of(context).colorScheme.secondary,
              ),
            );
            return;
          }

          // Convert price to double
          double price = 0.0;
          if (doc['price'] != null) {
            if (doc['price'] is String) {
              price = double.tryParse(doc['price']) ?? 0.0;
            } else if (doc['price'] is num) {
              price = (doc['price'] as num).toDouble();
            }
          }

          // Convert coordinates
          double lat = (doc['latitude'] is num)
              ? (doc['latitude'] as num).toDouble()
              : 0.0;
          double lng = (doc['longitude'] is num)
              ? (doc['longitude'] as num).toDouble()
              : 0.0;

          // Update cart with proper type handling
          addTOCart.chnageProductName(doc['name'] ?? '');
          addTOCart.chnageProductPrice(price.toString());
          addTOCart.chnageProductPhotoUrl(doc['photoUrl'] ?? '');
          addTOCart.chnageStoreName(doc['storeName'] ?? '');
          addTOCart.chnagestoreId(doc['storeId'] ?? '');
          addTOCart.chnageProductId(doc['productId'] ?? '');
          addTOCart.chnageProductType(doc['productType'] ?? '');
          addTOCart.changeCity(doc['city'] ??
              ref.l((localizations) => localizations.defaultCity));
          addTOCart.changeDescription(doc['description'] ?? '');
          addTOCart.changeQuantity((doc['quantity'] is num)
              ? (doc['quantity'] as num).toDouble()
              : 1.0);
          addTOCart.changeStorephotoUrl(doc['storephotoUrl'] ?? '');
          addTOCart.changeCoordinates(lat, lng);
          addTOCart.saveCart();

          // final router = ref.read(cacheState);
          // router.chanageCollectionName(doc['storeId']);
          // router.chanageDocId(doc['productId']);
          // router.routeSates();
          if (context.mounted) {
            context.push('/CartPage');
          }
        }
      },
      loading: () {},
      error: (e, s) {},
    );
  }
}

void _handleCheckout(
    BuildContext context, DocumentSnapshot doc, WidgetRef ref) {
  final authState = ref.read(authStateStraem);
  authState.when(
    data: (user) {
      if (user == null) {
        showModalBottomSheet(
          isScrollControlled: true,
          context: context,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          builder: (context) => Container(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Handle bar
                Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 24),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.outline,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                // Icon
                Container(
                  width: 64,
                  height: 64,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.secondaryContainer,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.shopping_cart_checkout,
                    size: 32,
                    color: Theme.of(context).colorScheme.onSecondaryContainer,
                  ),
                ),
                // Title
                Text(
                  'Authentication Required',
                  style: headingLarge.copyWith(
                    color: Theme.of(context).colorScheme.onSurface,
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                // Content
                Text(
                  ref.l((l) => l.authenticationRequired),
                  style: bodyLarge.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 32),
                // Actions
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () {
                          Navigator.of(context).pop();
                        },
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: Text(
                          ref.l((l) => l.dismiss),
                          style: bodyMedium.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: ElevatedButton(
                        onPressed: () {
                          Navigator.of(context).pop();
                          if (context.mounted) {
                            context.push('/SignInPage');
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: Text(
                          ref.l((l) => l.signIn),
                          style: bodyMedium.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                // Bottom padding for safe area
                SizedBox(height: MediaQuery.of(context).padding.bottom + 16),
              ],
            ),
          ),
        );
      } else {
        final router = ref.read(cacheState);
        router.chanageCollectionName(doc['storeId']);
        router.chanageDocId(doc['productId']);
        router.routeSates();
        if (context.mounted) {
          context.push('/CheckOut');
        }
      }
    },
    loading: () {},
    error: (e, s) {},
  );
}
