import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:myagoraz/Models/product.dart';
import 'package:myagoraz/Models/store.dart';
import 'package:myagoraz/helpers/seo_meta.dart';

import '../../../Widgets/button.dart';
import '../../../Widgets/card.dart';
import '../../../Widgets/shimmer_loading.dart';
import '../../../Widgets/text_styles.dart';
import '../../../core/utils/product_category_display.dart';
import '../../../core/deep_links/application/providers/deep_link_service.dart';
import '../../../helpers/change_notifiiers.dart';
import '../../../helpers/localization_helper.dart';
import '../../../helpers/router.dart';
import '../../../helpers/streams_providers.dart';
import '../../../providers/direct_checkout_provider.dart';
import '../../../providers/repository_providers.dart';
import '../../../providers/unified_favorites_provider.dart';
import '../../Notification/commerce_ui.dart';
import '../../Notification/favorite_heart_button.dart';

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
          final productDetail = (productId != null && productId!.isNotEmpty)
              ? ref.watch(getProductDetailById(ProductDetailParams(
                  productId: productId!,
                  storeId: storeId,
                )))
              : ref.watch(getProductDetail);
          final router = ref.read(cacheState);

          return productDetail.when(
            data: (products) {
              if (products.isEmpty) {
                return _buildErrorState(context, ref);
              }

              final product = products.first;
              final storeValue =
                  ref.watch(selectedStoreStream(product.storeId)).valueOrNull;
              final store = storeValue is StoreModel ? storeValue : null;

              _setSeoMeta(product);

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
                            padding: const EdgeInsets.all(8),
                            child: _buildHeroImageWithOverlay(
                              context,
                              product,
                              isSmallScreen,
                              ref,
                            ),
                          ),
                        ),
                        actions: [
                          _buildFavoriteButton(context, product, ref),
                        ],
                      ),
                      SliverToBoxAdapter(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 16),
                            _buildProductInfoCard(
                              product,
                              isSmallScreen,
                              context,
                              ref,
                            ),
                            const SizedBox(height: 16),
                            _buildStoreInfoCard(
                              router,
                              context,
                              product,
                              store,
                              isSmallScreen,
                              ref,
                            ),
                            const SizedBox(height: 25),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                              ),
                              child: _buildActionButtons(
                                context,
                                product,
                                ref,
                              ),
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

  void _setSeoMeta(ProductModel product) {
    final name = CommerceFallbacks.productName(product.name);
    final description = CommerceFallbacks.subtitle(
      product.description,
      fallback: 'Product details will be available soon.',
    );
    final image = product.photoUrl ?? '';
    final price = product.price.toStringAsFixed(2);
    final uri = Uri.base;

    SeoMetaHelper.setTitle('$name – Agora');
    SeoMetaHelper.setMeta(name: 'description', content: description);
    SeoMetaHelper.setProperty(property: 'og:title', content: name);
    SeoMetaHelper.setProperty(property: 'og:description', content: description);
    if (image.isNotEmpty) {
      SeoMetaHelper.setProperty(property: 'og:image', content: image);
    }
    SeoMetaHelper.setProperty(property: 'og:url', content: uri.toString());
    SeoMetaHelper.setCanonical(uri.toString());
    SeoMetaHelper.setJsonLd('product-${product.id}', {
      '@context': 'https://schema.org',
      '@type': 'Product',
      'name': name,
      'description': description,
      'image': [if (image.isNotEmpty) image],
      'brand': {
        '@type': 'Brand',
        'name': product.storeName ?? '',
      },
      'offers': {
        '@type': 'Offer',
        'priceCurrency': 'EGP',
        'price': price,
        'url': uri.toString(),
        'availability': 'https://schema.org/InStock',
      },
    });
  }

  Widget _buildHeroImageWithOverlay(
    BuildContext context,
    ProductModel product,
    bool isSmallScreen,
    WidgetRef ref,
  ) {
    final imageUrl = product.photoUrl ?? '';
    final heroTag = imageUrl.isNotEmpty ? imageUrl : 'product-${product.id}';

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: isSmallScreen ? 0 : 24),
      child: Stack(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: Material(
              elevation: 4,
              child: Hero(
                tag: heroTag,
                child: imageUrl.isNotEmpty
                    ? CachedNetworkImage(
                        imageUrl: imageUrl,
                        width: double.infinity,
                        height: MediaQuery.of(context).size.height * 0.55,
                        fit: BoxFit.fitHeight,
                        placeholder: (context, url) => Container(
                          color: Theme.of(context).colorScheme.surfaceVariant,
                          alignment: Alignment.center,
                          child:
                              const CircularProgressIndicator(strokeWidth: 2),
                        ),
                        errorWidget: (context, url, error) =>
                            _buildImageFallback(context),
                      )
                    : _buildImageFallback(context),
              ),
            ),
          ),
          Align(
            alignment: Alignment.bottomRight,
            child: _buildShareButton(context, product, ref),
          ),
          if (product.hasOffer &&
              (product.offerText?.trim().isNotEmpty ?? false))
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
                      product.offerText?.trim() ?? '',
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

  Widget _buildImageFallback(BuildContext context) {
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

  Widget _buildProductInfoCard(
    ProductModel product,
    bool isSmallScreen,
    BuildContext context,
    WidgetRef ref,
  ) {
    final categoryLabel = _buildCategoryLabel(product);

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: isSmallScreen ? 16 : 24),
      child: CloudCard(
        child: Padding(
          padding: EdgeInsets.all(isSmallScreen ? 16 : 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                CommerceFallbacks.productName(product.name),
                style: bodySmall.copyWith(
                  color: Theme.of(context).colorScheme.onSurface,
                  fontSize: isSmallScreen ? 16 : 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Text(
                    '${ref.l((localizations) => localizations.price)}: ',
                    style: bodyLarge.copyWith(
                      fontSize: isSmallScreen ? 14 : 16,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  Flexible(
                    child: Text(
                      '${product.price.toStringAsFixed(2)} ${ref.l((localizations) => localizations.egp)}',
                      style: headingSmall.copyWith(
                        color: Theme.of(context).colorScheme.onSurface,
                        fontSize: isSmallScreen ? 14 : 16,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                CommerceFallbacks.subtitle(
                  product.description,
                  fallback: 'Product details will be available soon.',
                ),
                style: bodyLarge.copyWith(
                  color:
                      Theme.of(context).colorScheme.onSurface.withOpacity(0.7),
                  fontSize: isSmallScreen ? 13 : 15,
                ),
              ),
              if (categoryLabel.isNotEmpty) ...[
                const SizedBox(height: 16),
                Text(
                  'Category',
                  style: bodyMedium.copyWith(
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withOpacity(0.75),
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                Chip(
                  label: Text(categoryLabel),
                  backgroundColor:
                      Theme.of(context).colorScheme.primary.withOpacity(0.1),
                  side: BorderSide(
                    color:
                        Theme.of(context).colorScheme.primary.withOpacity(0.14),
                  ),
                  labelStyle: TextStyle(
                    color: Theme.of(context).colorScheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStoreInfoCard(
    dynamic router,
    BuildContext context,
    ProductModel product,
    StoreModel? store,
    bool isSmallScreen,
    WidgetRef ref,
  ) {
    final storeName = CommerceFallbacks.storeName(
      store?.businessName ?? product.storeName,
    );
    final storeImage = store?.photoUrl ?? product.storePhotoUrl ?? '';

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: isSmallScreen ? 16 : 24),
      child: CloudCard(
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => _handleStoreTap(router, product.storeId, context),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundColor: Theme.of(context).colorScheme.surfaceVariant,
                  backgroundImage: storeImage.isNotEmpty
                      ? CachedNetworkImageProvider(storeImage)
                      : null,
                  child: storeImage.isEmpty
                      ? Icon(
                          Icons.storefront_outlined,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        )
                      : null,
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        storeName,
                        style: bodyLarge.copyWith(
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).colorScheme.primary,
                        ),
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
                Icon(
                  Icons.chevron_right,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildActionButtons(
    BuildContext context,
    ProductModel product,
    WidgetRef ref,
  ) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: CloudButton(
                isPrimary: true,
                name: ref.l((localizations) => localizations.addToCart),
                onPressed: () => _handleAddToCart(context, product, ref),
                height: 48,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: CloudButton(
                isPrimary: false,
                name: ref.l((localizations) => localizations.checkout),
                onPressed: () => _handleCheckout(context, product, ref),
                height: 48,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildFavoriteButton(
    BuildContext context,
    ProductModel product,
    WidgetRef ref,
  ) {
    final isFavorited = product.id.isNotEmpty &&
        ref.watch(isProductFavoritedProvider(product.id));
    final isPending = product.id.isNotEmpty &&
        ref.watch(isProductFavoritePendingProvider(product.id));

    return Material(
      color: Colors.black.withOpacity(0.3),
      shape: const CircleBorder(),
      child: FavoriteHeartButton(
        isFavorited: isFavorited,
        isBusy: isPending,
        iconColor: Theme.of(context).colorScheme.onSurface,
        backgroundColor: Colors.transparent,
        tooltip: 'Favorite this product',
        onPressed: () async {
          final user = ref.read(supabaseProvider).user;
          if (user == null) {
            showFavoriteFeedback(
              context,
              message: 'Please sign in to favorite products.',
              isError: true,
            );
            return;
          }

          final result =
              await ref.read(unifiedFavoritesProvider.notifier).toggleProduct(
                    productId: product.id,
                    storeId: product.storeId,
                    productName: product.name,
                  );
          if (context.mounted) {
            showFavoriteFeedback(
              context,
              message: result.message,
              isError: !result.success,
            );
          }
        },
      ),
    );
  }

  Widget _buildShareButton(
    BuildContext context,
    ProductModel product,
    WidgetRef ref,
  ) {
    return Material(
      color: Colors.black.withOpacity(0.3),
      shape: const CircleBorder(),
      child: IconButton(
        icon: Icon(
          Icons.share,
          color: Theme.of(context).colorScheme.onSurface,
        ),
        onPressed: () => _handleShare(context, product, ref),
      ),
    );
  }

  Future<void> _handleShare(
    BuildContext context,
    ProductModel product,
    WidgetRef ref,
  ) async {
    try {
      final service = ref.read(deepLinkServiceProvider.notifier);
      final link = await service.generateProductLink(
        productId: product.id,
        storeId: product.storeId,
        title: product.name.isNotEmpty ? product.name : null,
        description:
            product.description.isNotEmpty ? product.description : null,
        imageUrl:
            (product.photoUrl?.isNotEmpty ?? false) ? product.photoUrl : null,
      );

      await Clipboard.setData(ClipboardData(text: link));
      if (context.mounted) {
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

  Widget _buildLoadingState(BuildContext context, bool isSmallScreen) {
    final size = MediaQuery.of(context).size;
    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(horizontal: isSmallScreen ? 16 : 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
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
          ThemedShimmer(
            child: Container(
              height: 220,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceVariant,
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
          const SizedBox(height: 16),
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

  String _buildCategoryLabel(ProductModel product) {
    final label = normalizeProductCategoryLabel(product.category);
    return isCustomerFacingProductCategory(label) ? label : '';
  }

  void _handleStoreTap(dynamic router, String storeId, BuildContext context) {
    if (storeId.isEmpty) {
      return;
    }

    router.chanageRandomString(storeId);
    router.routeSates();
    if (context.mounted) {
      context.push(profileLocation(storeId));
    }
  }

  void _handleAddToCart(
    BuildContext context,
    ProductModel product,
    WidgetRef ref,
  ) {
    final authState = ref.read(authStateStraem);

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
                  Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 24),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.outline,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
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
                  Text(
                    'Authentication Required',
                    style: headingLarge.copyWith(
                      color: Theme.of(context).colorScheme.onSurface,
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    ref.l((localizations) =>
                        localizations.authenticationRequired),
                    style: bodyLarge.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 32),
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
                        context.go('/SignInPage');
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
                  SizedBox(height: MediaQuery.of(context).padding.bottom + 16),
                ],
              ),
            ),
          );
          return;
        }

        final cartRepo = ref.read(cartRepositoryProvider);
        final alreadyInCart = await cartRepo.isProductInCart(
          userId: user.uid,
          productId: product.id,
        );

        if (alreadyInCart) {
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  ref.l(
                    (localizations) => localizations.productAlreadyInCart,
                  ),
                  style: bodySmall.copyWith(
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
                backgroundColor: Theme.of(context).colorScheme.secondary,
              ),
            );
          }
          return;
        }

        final result = await cartRepo.addToCartSafe(
          userId: user.uid,
          productId: product.id,
          quantity: 1,
        );

        if (!result.success) {
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  result.error?.message ??
                      ref.l((localizations) => localizations.error),
                ),
              ),
            );
          }
          return;
        }

        ref.read(directCheckoutProvider.notifier).clear();
        ref.read(cartCheckoutProvider.notifier).clearLocalState();

        if (context.mounted) {
          context.push('/CartPage');
        }
      },
      loading: () {},
      error: (e, s) {},
    );
  }
}

void _handleCheckout(
    BuildContext context, ProductModel product, WidgetRef ref) {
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
                Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 24),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.outline,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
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
                Text(
                  'Authentication Required',
                  style: headingLarge.copyWith(
                    color: Theme.of(context).colorScheme.onSurface,
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                Text(
                  ref.l((l) => l.authenticationRequired),
                  style: bodyLarge.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 32),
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
                        context.go('/SignInPage');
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
                SizedBox(height: MediaQuery.of(context).padding.bottom + 16),
              ],
            ),
          ),
        );
      } else {
        ref.read(cartCheckoutProvider.notifier).clearLocalState();
        ref.read(directCheckoutProvider.notifier).setProduct(product);
        if (context.mounted) {
          context.push('/CheckOut');
        }
      }
    },
    loading: () {},
    error: (e, s) {},
  );
}
