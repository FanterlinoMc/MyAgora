import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';
import '../../../../Widgets/card.dart';
import '../../../../Widgets/spacing.dart';

import 'dart:ui';
import '../../../../Widgets/text_styles.dart';
import '../../../../helpers/change_notifiiers.dart';
import '../../../../helpers/localization_helper.dart';
import '../../../../helpers/media_url_resolver.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../providers/order_cart_provider.dart';
import '../../../../providers/repository_providers.dart';
import '../../../../helpers/streams_providers.dart';
import '../../../../helpers/text_normalizer.dart';
import '../../../Notification/commerce_ui.dart';

class ProductGrid extends ConsumerWidget {
  final List<Map<String, dynamic>> products;
  final RangeValues? priceRange;
  final String? selectedLocation;
  final String? selectedSort;
  final String? selectedCategory;

  const ProductGrid({
    super.key,
    required this.products,
    this.priceRange,
    this.selectedLocation,
    this.selectedSort,
    this.selectedCategory,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final size = MediaQuery.of(context).size;

    // Filter out products with null or empty essential data and apply client-side filters
    final validProducts = products.where((data) {
      final productName = data['name']?.toString() ?? '';
      final storeName = data['storeName']?.toString() ?? '';
      final price = _convertToString(data['price']);
      final storeId = data['storeId']?.toString() ?? '';
      final productId = data['productId']?.toString() ?? '';
      final city = data['city']?.toString() ?? '';

      // Only include products with all essential data
      if (productName.isEmpty ||
          storeName.isEmpty ||
          price.isEmpty ||
          storeId.isEmpty ||
          productId.isEmpty) {
        return false;
      }

      // Apply price range filter (client-side)
      if (priceRange != null) {
        final productPrice = double.tryParse(price) ?? 0.0;
        if (productPrice < priceRange!.start ||
            productPrice > priceRange!.end) {
          return false;
        }
      }

      // Apply location filter (client-side) with normalized comparison
      if (selectedLocation != null && selectedLocation != 'All') {
        final citySource = city.isNotEmpty
            ? city
            : (data['storeCity']?.toString() ?? '');
        final normalizedCity = TextNormalizer.toTitleCase(citySource);
        if (normalizedCity != selectedLocation) {
          return false;
        }
      }

      // Apply category filter (client-side) with normalization
      if (selectedCategory != null && selectedCategory != 'All') {
        final productCat =
            TextNormalizer.toTitleCase(data['category']?.toString() ?? '');
        final storeCat =
            TextNormalizer.toTitleCase(data['storeCategory']?.toString() ?? '');
        if (productCat != selectedCategory && storeCat != selectedCategory) {
          return false;
        }
      }

      return true;
    }).toList();

    // Apply sorting - simplified approach
    final sortedProducts = _applySorting(validProducts, selectedSort);

    if (sortedProducts.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.search_off_rounded,
              size: AppIconSize.xxlarge,
              color: Theme.of(context).colorScheme.outline,
            ),
            const SizedBox(height: AppSpacing.base),
            Text(
              ref.l((localizations) =>
                  localizations.noProductsFound ?? 'No valid products found'),
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
            ),
          ],
        ),
      );
    }

    return Column(
      children: [
        // Cart summary and checkout button
        _buildCartSummary(context, ref),

        // Product grid
        Expanded(
          child: GridView.builder(
            padding: const EdgeInsets.all(5),
            shrinkWrap: false,
            physics: const AlwaysScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: _getMaxCrossAxisExtent(size.width),
              mainAxisSpacing: _getMainAxisSpacing(size.width),
              crossAxisSpacing: _getCrossAxisSpacing(size.width),
              childAspectRatio: _getChildAspectRatio(size.width),
            ),
            itemCount: sortedProducts.length,
            itemBuilder: (context, index) =>
                _buildProductCard(context, sortedProducts[index], ref),
          ),
        ),
      ],
    );
  }

  Widget _buildProductCard(
      BuildContext context, Map<String, dynamic> data, WidgetRef ref) {
    final size = MediaQuery.of(context).size;
    final photoUrl = _resolveProductPhotoUrl(data);
    final productName = data['name']?.toString() ?? '';
    final storeName = data['storeName']?.toString() ?? '';
    final price = _convertToString(data['price']);
    final storeId = data['storeId']?.toString() ?? '';
    final productId = data['productId']?.toString() ?? '';

    final uniqueHeroTag =
        '${photoUrl}_${productId}_${data['id'] ?? data['productId'] ?? ''}';

    final theme = Theme.of(context);
    final onSurface = theme.colorScheme.onSurface;
    final primary = theme.colorScheme.primary;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
      child: CloudCard(
        onTap: () {
          final router = ref.read(cacheState);
          router.chanageCollectionName(storeId);
          router.chanageDocId(productId);
          router.routeSates();
          if (context.mounted) {
            context.push('/DetailPage');
          }
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Image Section with Overlays
            Expanded(
              flex: 3,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  // Product Image
                  Hero(
                    tag: uniqueHeroTag,
                    child: ClipRRect(
                      borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(AppRadius.large)),
                      child: AdaptiveRemoteImage(
                        imageUrl: photoUrl,
                        fit: BoxFit.cover,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(AppRadius.large),
                        ),
                        placeholderIcon: Icons.photo_outlined,
                        errorIcon: Icons.broken_image_outlined,
                      ),
                    ),
                  ),

                  // Glassmorphism Offer Badge
                  if (data['hasOffer'] == true &&
                      (data['offerText']?.toString().isNotEmpty ?? false))
                    Positioned(
                      top: 8,
                      left: 8,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(AppRadius.small),
                        child: BackdropFilter(
                          filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.error.withOpacity(0.85),
                              borderRadius:
                                  BorderRadius.circular(AppRadius.small),
                              border: Border.all(
                                color: Colors.white.withOpacity(0.2),
                                width: 0.5,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.local_offer_rounded,
                                  color: Colors.white,
                                  size: 10,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  data['offerText']?.toString().toUpperCase() ??
                                      '',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 9,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),

                  // Favorite Button Overlay
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.2),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.favorite_border_rounded,
                        color: Colors.white,
                        size: 16,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Content Section
            Expanded(
              flex: 2,
              child: Padding(
                padding: const EdgeInsets.all(10.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Product Name and Store
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          productName,
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: onSurface,
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                            height: 1.2,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Icon(
                              Icons.store_rounded,
                              size: 12,
                              color: onSurface.withOpacity(0.4),
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                storeName,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: onSurface.withOpacity(0.5),
                                  fontSize: 10,
                                  fontWeight: FontWeight.w500,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),

                    // Price and Add Button
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Text(
                              price,
                              style: theme.textTheme.titleMedium?.copyWith(
                                color: primary,
                                fontWeight: FontWeight.w900,
                                fontSize: 15,
                              ),
                            ),
                            const SizedBox(width: 2),
                            Text(
                              ref.l((localizations) =>
                                  localizations.egp ?? 'EGP'),
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: primary.withOpacity(0.8),
                                fontWeight: FontWeight.bold,
                                fontSize: 9,
                              ),
                            ),
                          ],
                        ),

                        // Icon-style Add to Cart Button
                        GestureDetector(
                          onTap: () => _handleAddToCart(context, data, ref),
                          child: Container(
                            height: 34,
                            width: 34,
                            decoration: BoxDecoration(
                              color: primary,
                              borderRadius: BorderRadius.circular(12),
                              boxShadow: [
                                BoxShadow(
                                  color: primary.withOpacity(0.3),
                                  blurRadius: 8,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.add_rounded,
                              color: Colors.white,
                              size: 22,
                            ),
                          ),
                        ),
                      ],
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

// Helper method to safely convert any value to string
  String _convertToString(dynamic value) {
    if (value == null) return '';
    if (value is String) return value;
    if (value is int) return value.toString();
    if (value is double) return value.toString();
    return value.toString();
  }

  String _resolveProductPhotoUrl(Map<String, dynamic> data) {
    return resolveMediaUrl(
      data['photoUrl'] ??
          data['photo_url'] ??
          data['productPhotoUrl'] ??
          data['imageUrl'],
      bucketCandidates: productImageBuckets,
    );
  }

  Widget _buildCartSummary(BuildContext context, WidgetRef ref) {
    return Consumer(
      builder: (context, ref, child) {
        final cartNotifier = ref.watch(cartNotifer);

        // Check if cart has items by looking at the cart state
        final hasItems = cartNotifier.productName.isNotEmpty;

        if (!hasItems) {
          return const SizedBox.shrink();
        }

        final theme = Theme.of(context);
        return Container(
          margin: const EdgeInsets.all(16),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: theme.colorScheme.primary,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: theme.colorScheme.shadow.withOpacity(0.2),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              // Cart icon with count
              Stack(
                children: [
                  Icon(
                    Icons.shopping_cart_rounded,
                    color: theme.colorScheme.onSurface,
                    size: AppIconSize.medium,
                  ),
                  Positioned(
                    right: 0,
                    top: 0,
                    child: Container(
                      padding: const EdgeInsets.all(2),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.error,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      constraints: const BoxConstraints(
                        minWidth: 16,
                        minHeight: 16,
                      ),
                      child: Text(
                        '1',
                        style: TextStyle(
                          color: theme.colorScheme.onError,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 12),

              // Cart info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Item added to cart',
                      style: TextStyle(
                        color: theme.colorScheme.onSurface,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    Text(
                      cartNotifier.productName,
                      style: TextStyle(
                        color: theme.colorScheme.onSurface.withOpacity(0.8),
                        fontSize: 12,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),

              // Remove button
              IconButton(
                onPressed: () => _showClearCartDialog(context, ref),
                icon: Icon(
                  Icons.close_rounded,
                  color: theme.colorScheme.onSurface,
                  size: 20,
                ),
                style: IconButton.styleFrom(
                  backgroundColor: theme.colorScheme.error.withOpacity(0.1),
                  minimumSize: const Size(32, 32),
                ),
                tooltip: AppLocalizations.of(context)!.removeFromCart,
              ),

              const SizedBox(width: 8),

              // Checkout button
              ElevatedButton(
                onPressed: () {
                  if (context.mounted) {
                    context.push('/CartPage');
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: theme.colorScheme.surface,
                  foregroundColor: theme.colorScheme.primary,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  AppLocalizations.of(context)!.checkout,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showClearCartDialog(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: theme.colorScheme.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Row(
            children: [
              Icon(
                Icons.remove_shopping_cart_rounded,
                color: theme.colorScheme.error,
                size: AppIconSize.medium,
              ),
              const SizedBox(width: 8),
              Text(
                AppLocalizations.of(context)!.clearCartQuestion,
                style: TextStyle(
                  color: theme.colorScheme.onSurface,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          content: Text(
            AppLocalizations.of(context)!.clearCartConfirmationMessage,
            style: TextStyle(
              color: theme.colorScheme.onSurface,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: Text(
                AppLocalizations.of(context)!.cancel,
                style: TextStyle(
                  color: theme.colorScheme.outline,
                ),
              ),
            ),
            ElevatedButton(
              onPressed: () {
                // Clear the cart
                final cartNotifier = ref.read(cartNotifer);
                cartNotifier.clearCart();

                Navigator.of(context).pop();

                // Show confirmation message
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Row(
                      children: [
                        Icon(
                          Icons.check_circle,
                          color: theme.colorScheme.onPrimary,
                        ),
                        const SizedBox(width: 8),
                        Text(AppLocalizations.of(context)!.cartClearedSuccessfully),
                      ],
                    ),
                    backgroundColor: theme.colorScheme.primary,
                    duration: const Duration(seconds: 2),
                    behavior: SnackBarBehavior.floating,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: theme.colorScheme.error,
                foregroundColor: theme.colorScheme.onError,
              ),
              child: Text(AppLocalizations.of(context)!.clearCart),
            ),
          ],
        );
      },
    );
  }

  void _handleAddToCart(
      BuildContext context, Map<String, dynamic> doc, WidgetRef ref) {
    final authState = ref.read(authStateStraem);
    final addTOCart = ref.read(cartNotifer);
    authState.when(
      data: (user) async {
        if (user == null) {
          showDialog(
            context: context,
            builder: (context) => AnimatedPadding(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOut,
              padding: MediaQuery.of(context).viewInsets,
              child: AlertDialog(
                backgroundColor: Theme.of(context).colorScheme.surface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                title: Text(
                  AppLocalizations.of(context)!.loginRequired,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: Theme.of(context).colorScheme.onSurface,
                        fontWeight: FontWeight.bold,
                      ),
                ),
                content: Text(
                  AppLocalizations.of(context)!
                      .logInOrSignUpToContinueToCheckout,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                ),
                actions: [
                  TextButton(
                    onPressed: () {
                      Navigator.of(context).pop();
                    },
                    child: Text(
                      AppLocalizations.of(context)!.cancel,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.outline,
                      ),
                    ),
                  ),
                  ElevatedButton(
                    onPressed: () {
                      Navigator.of(context).pop();
                      if (context.mounted) {
                        context.go('/SignInPage');
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Theme.of(context).colorScheme.primary,
                      foregroundColor: Theme.of(context).colorScheme.onPrimary,
                    ),
                    child: Text(AppLocalizations.of(context)!.loginSignUp),
                  ),
                ],
              ),
            ),
          );
        } else {
          final productId = doc['productId'] ?? '';
          if (productId.toString().isEmpty) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  AppLocalizations.of(context)!.productMissingIdCannotBeAdded,
                ),
                backgroundColor: Theme.of(context).colorScheme.error,
                behavior: SnackBarBehavior.floating,
              ),
            );
            return;
          }

          final userId = user.uid;
          final cartRepository = ref.read(cartRepositoryProvider);
          final alreadyInCart = await cartRepository.isProductInCart(
            userId: userId,
            productId: productId,
          );
          if (alreadyInCart) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Row(
                  children: [
                    Icon(
                      Icons.info_outline,
                      color: Theme.of(context).colorScheme.onSecondaryContainer,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        AppLocalizations.of(context)!
                            .productAlreadyInCartMessage,
                        style: TextStyle(
                          color: Theme.of(context)
                              .colorScheme
                              .onSecondaryContainer,
                        ),
                      ),
                    ),
                  ],
                ),
                backgroundColor:
                    Theme.of(context).colorScheme.secondaryContainer,
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            );
            return;
          }

          // Add product to cart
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

          final quantity = (doc['quantity'] is num)
              ? (doc['quantity'] as num).toInt()
              : 1;

          try {
            await cartRepository.addToCart(
              cartId: const Uuid().v4(),
              userId: userId,
              productId: productId,
              quantity: quantity,
              price: price,
            );

            ref.invalidate(cartItemsProvider(userId));
            ref.invalidate(cartTotalProvider(userId));
            ref.invalidate(cartItemCountProvider(userId));

            // Keep the legacy local notifier in sync for the cart summary banner.
            addTOCart.chnageProductName(doc['name'] ?? '');
            addTOCart.chnageProductPrice(price.toString());
            addTOCart.chnageProductPhotoUrl(doc['photoUrl'] ?? '');
            addTOCart.chnageStoreName(doc['storeName'] ?? '');
            addTOCart.chnagestoreId(doc['storeId'] ?? '');
            addTOCart.chnageProductId(doc['productId'] ?? '');
            addTOCart.chnageProductType(doc['productType'] ?? '');
            addTOCart.changeCity(doc['city'] ?? 'Cairo');
            addTOCart.changeDescription(doc['description'] ?? '');
            addTOCart.changeQuantity(quantity.toDouble());
            addTOCart.changeStorephotoUrl(doc['storephotoUrl'] ?? '');
            addTOCart.changeCoordinates(lat, lng);
          } catch (error) {
            if (!context.mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  'Could not add this product to the cart right now.',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onError,
                  ),
                ),
                backgroundColor: Theme.of(context).colorScheme.error,
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            );
            return;
          }

          // Show success message
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  Icon(
                    Icons.check_circle,
                    color: Theme.of(context).colorScheme.onPrimary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${doc['name']} added to cart',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onPrimary,
                      ),
                    ),
                  ),
                ],
              ),
              backgroundColor: Theme.of(context).colorScheme.primary,
              duration: const Duration(seconds: 2),
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              action: SnackBarAction(
                label: 'View Cart',
                textColor: Theme.of(context).colorScheme.onPrimary,
                onPressed: () {
                  if (context.mounted) {
                    context.push('/CartPage');
                  }
                },
              ),
            ),
          );
        }
      },
      loading: () {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Theme.of(context).colorScheme.onPrimary,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  'Loading...',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onPrimary,
                  ),
                ),
              ],
            ),
            backgroundColor: Theme.of(context).colorScheme.primary,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
      },
      error: (e, s) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                Icon(
                  Icons.error_outline,
                  color: Theme.of(context).colorScheme.onError,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Error: ${e.toString()}',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onError,
                    ),
                  ),
                ),
              ],
            ),
            backgroundColor: Theme.of(context).colorScheme.error,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
      },
    );
  }

// Helper methods for responsive grid configuration
  double _getMaxCrossAxisExtent(double screenWidth) {
    if (screenWidth < 400) {
      return 245; // Very small screens
    } else if (screenWidth < 600) {
      return 250; // Medium phones
    } else if (screenWidth < 900) {
      return 250; // Large phones/small tablets
    } else if (screenWidth < 1200) {
      return 250; // Tablets
    } else {
      return 250; // Desktop
    }
  }

  double _getMainAxisSpacing(double screenWidth) {
    if (screenWidth < 400) {
      return 20.0; // Increased spacing for better visual separation
    } else if (screenWidth < 600) {
      return 20.0;
    } else if (screenWidth < 900) {
      return 20.0;
    } else {
      return 20.0;
    }
  }

  double _getCrossAxisSpacing(double screenWidth) {
    if (screenWidth < 400) {
      return 5.0; // Increased spacing for better card separation
    } else if (screenWidth < 600) {
      return 5.0;
    } else if (screenWidth < 900) {
      return 5.0;
    } else {
      return 5.0;
    }
  }

  double _getChildAspectRatio(double screenWidth) {
    if (screenWidth < 300) {
      return 0.60; // More vertical space for tiny screens
    } else if (screenWidth < 400) {
      return 0.65; // Taller cards for very small screens
    } else if (screenWidth < 600) {
      return 0.65;
    } else if (screenWidth < 900) {
      return 0.92;
    } else if (screenWidth < 1200) {
      return 0.92;
    } else {
      return 0.92;
    }
  }

// Helper methods for responsive typography and sizing
  double _getProductNameFontSize(double screenWidth) {
    if (screenWidth < 400) {
      return 16.0;
    } else if (screenWidth < 600) {
      return 16.0;
    } else if (screenWidth < 900) {
      return 16.0;
    } else {
      return 16.0;
    }
  }

  double _getStoreNameFontSize(double screenWidth) {
    if (screenWidth < 400) {
      return 14.0;
    } else if (screenWidth < 600) {
      return 14.0;
    } else if (screenWidth < 900) {
      return 14.0;
    } else {
      return 16.0;
    }
  }

  double _getPriceFontSize(double screenWidth) {
    if (screenWidth < 400) {
      return 16.0;
    } else if (screenWidth < 600) {
      return 16.0;
    } else if (screenWidth < 900) {
      return 16.0;
    } else {
      return 16.0;
    }
  }

  double _getButtonFontSize(double screenWidth) {
    if (screenWidth < 400) {
      return 12.0;
    } else if (screenWidth < 600) {
      return 12.0;
    } else if (screenWidth < 900) {
      return 13.0;
    } else {
      return 15.0;
    }
  }

  double _getVerticalSpacing(double screenWidth) {
    if (screenWidth < 400) {
      return 8.0;
    } else if (screenWidth < 600) {
      return 8.0;
    } else if (screenWidth < 900) {
      return 8.0;
    } else {
      return 8.0;
    }
  }

  double _getIconSize(double screenWidth) {
    if (screenWidth < 400) {
      return 18.0;
    } else if (screenWidth < 600) {
      return 22.0;
    } else {
      return 22.0;
    }
  }

  double _getButtonHeight(double screenWidth) {
    if (screenWidth < 400) {
      return 12.0;
    } else if (screenWidth < 600) {
      return 16.0;
    } else if (screenWidth < 900) {
      return 16.0;
    } else {
      return 16.0;
    }
  }

  double _getButtonHorizontalPadding(double screenWidth) {
    if (screenWidth < 400) {
      return 5.0;
    } else if (screenWidth < 600) {
      return 6.0;
    } else {
      return 8.0;
    }
  }

  double _getOfferFontSize(double screenWidth) {
    if (screenWidth < 400) {
      return 8.0;
    } else if (screenWidth < 600) {
      return 9.0;
    } else if (screenWidth < 900) {
      return 10.0;
    } else {
      return 11.0;
    }
  }

  double _getOfferIconSize(double screenWidth) {
    if (screenWidth < 400) {
      return 10.0;
    } else if (screenWidth < 600) {
      return 11.0;
    } else if (screenWidth < 900) {
      return 12.0;
    } else {
      return 13.0;
    }
  }

// Helper methods for flex values
  int _getImageFlex(double screenWidth) {
    if (screenWidth < 400) {
      return 8; // Improved image-to-content ratio
    } else if (screenWidth < 600) {
      return 8;
    } else if (screenWidth < 900) {
      return 9;
    } else {
      return 9; // Consistent image space
    }
  }

  int _getContentFlex(double screenWidth) {
    if (screenWidth < 400) {
      return 4; // More space for content on small screens
    } else if (screenWidth < 600) {
      return 4;
    } else if (screenWidth < 900) {
      return 4;
    } else {
      return 4; // Better content distribution
    }
  }

// Old sorting method removed due to type casting issues

// Simplified sorting method
  List<Map<String, dynamic>> _applySorting(
      List<Map<String, dynamic>> products, String? sortOption) {
    if (products.isEmpty || sortOption == null) return products;

    switch (sortOption) {
      case 'newest':
        return products
          ..sort((a, b) {
            final aTime = _parseDateTime(a['onCreated'] ?? a['created_at']);
            final bTime = _parseDateTime(b['onCreated'] ?? b['created_at']);
            if (aTime == null || bTime == null) return 0;
            return bTime.compareTo(aTime);
          });
      case 'oldest':
        return products
          ..sort((a, b) {
            final aTime = _parseDateTime(a['onCreated'] ?? a['created_at']);
            final bTime = _parseDateTime(b['onCreated'] ?? b['created_at']);
            if (aTime == null || bTime == null) return 0;
            return aTime.compareTo(bTime);
          });
      case 'price_low_high':
        return products
          ..sort((a, b) {
            final aPrice =
                double.tryParse(_convertToString(a['price'])) ?? 0.0;
            final bPrice =
                double.tryParse(_convertToString(b['price'])) ?? 0.0;
            return aPrice.compareTo(bPrice);
          });
      case 'price_high_low':
        return products
          ..sort((a, b) {
            final aPrice =
                double.tryParse(_convertToString(a['price'])) ?? 0.0;
            final bPrice =
                double.tryParse(_convertToString(b['price'])) ?? 0.0;
            return bPrice.compareTo(aPrice);
          });
      case 'name_a_z':
        return products
          ..sort((a, b) {
            final aName = a['name']?.toString() ?? '';
            final bName = b['name']?.toString() ?? '';
            return aName.compareTo(bName);
          });
      case 'name_z_a':
        return products
          ..sort((a, b) {
            final aName = a['name']?.toString() ?? '';
            final bName = b['name']?.toString() ?? '';
            return bName.compareTo(aName);
          });
      default:
        return products;
    }
  }

  DateTime? _parseDateTime(dynamic value) {
    if (value == null) return null;
    if (value is DateTime) return value;
    if (value is String && value.isNotEmpty) {
      return DateTime.tryParse(value);
    }
    return null;
  }
}
