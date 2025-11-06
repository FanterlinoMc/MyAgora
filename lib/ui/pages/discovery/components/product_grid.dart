import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:extended_image/extended_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../Data/fire_store_streams.dart';
import '../../../../Data/firestore_service.dart';
import '../../../../Widgets/text_styles.dart';
import '../../../../helpers/change_notifiiers.dart';
import '../../../../helpers/localization_helper.dart';
import '../../../../helpers/streams_providers.dart';

class ResponsiveCard extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;

  const ResponsiveCard({super.key, required this.child, this.onTap});

  @override
  State<ResponsiveCard> createState() => _ResponsiveCardState();
}

class _ResponsiveCardState extends State<ResponsiveCard> {
  bool _hovering = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return MouseRegion(
      onEnter: (_) {
        if (mounted) {
          setState(() => _hovering = true);
        }
      },
      onExit: (_) {
        if (mounted) {
          setState(() => _hovering = false);
        }
      },
      child: Container(
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color:
                  theme.colorScheme.shadow.withOpacity(_hovering ? 0.15 : 0.08),
              blurRadius: _hovering ? 20 : 10,
              offset: const Offset(0, 4),
            ),
            if (_hovering)
              BoxShadow(
                color: theme.colorScheme.primary.withOpacity(0.1),
                blurRadius: 15,
                offset: const Offset(0, 2),
              ),
          ],
          border: Border.all(
            color: _hovering
                ? theme.colorScheme.primary.withOpacity(0.4)
                : theme.colorScheme.outline.withOpacity(0.08),
            width: _hovering ? 2 : 1,
          ),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            splashColor: theme.colorScheme.primary.withOpacity(0.15),
            highlightColor: theme.colorScheme.primary.withOpacity(0.05),
            onTap: widget.onTap,
            child: Padding(
              padding: const EdgeInsets.all(5.0),
              child: widget.child,
            ),
          ),
        ),
      ),
    );
  }
}

class ProductGrid extends ConsumerWidget {
  final List<DocumentSnapshot> products;
  final WidgetRef ref;
  final RangeValues? priceRange;
  final String? selectedLocation;
  final String? selectedSort;

  const ProductGrid({
    super.key,
    required this.products,
    required this.ref,
    this.priceRange,
    this.selectedLocation,
    this.selectedSort,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final size = MediaQuery.of(context).size;

    // Filter out products with null or empty essential data and apply client-side filters
    final validProducts = products.where((doc) {
      final data = doc.data() as Map<String, dynamic>;
      final photoUrl = data['photoUrl']?.toString() ?? '';
      final productName = data['name']?.toString() ?? '';
      final storeName = data['storeName']?.toString() ?? '';
      final price = _convertToString(data['price']);
      final storeId = data['storeId']?.toString() ?? '';
      final productId = data['productId']?.toString() ?? '';
      final city = data['city']?.toString() ?? '';

      // Only include products with all essential data
      if (photoUrl.isEmpty ||
          productName.isEmpty ||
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
        final normalizedCity = _toTitleCase(city);
        if (normalizedCity != selectedLocation) {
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
              Icons.search_off_outlined,
              size: 64,
              color: Theme.of(context).colorScheme.outline,
            ),
            const SizedBox(height: 16),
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
      BuildContext context, DocumentSnapshot doc, WidgetRef ref) {
    final data = doc.data() as Map<String, dynamic>;
    final size = MediaQuery.of(context).size;
    // Handle type conversion safely for different data types
    final photoUrl = data['photoUrl']?.toString() ?? '';
    final productName = data['name']?.toString() ?? '';
    final storeName = data['storeName']?.toString() ?? '';
    final price = _convertToString(data['price']);
    final storeId = data['storeId']?.toString() ?? '';
    final productId = data['productId']?.toString() ?? '';

    // Create unique hero tag by combining photoUrl and productId
    final uniqueHeroTag = '${photoUrl}_${productId}_${doc.id}';

    final theme = Theme.of(context);
    final onSurface = theme.colorScheme.onSurface;
    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: ResponsiveCard(
        onTap: () {
          final router = ref.read(cacheState);
          router.chanageCollectionName(storeId);
          router.chanageDocId(productId);
          router.routeSates();
          if (context.mounted) {
            context.push('/DetaliPage');
          }
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            // Product Image with Offer Badge Overlay
            Expanded(
              flex: _getImageFlex(size.width),
              child: Stack(
                children: [
                  // Product Image
                  Hero(
                    tag: uniqueHeroTag,
                    child: Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(12)),
                        image: DecorationImage(
                          image: ExtendedNetworkImageProvider(
                            photoUrl,
                            cache: true,
                          ),
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                  ),
                  // Enhanced Offer Badge Overlay
                  if (data['hasOffer'] == true &&
                      (data['offerText']?.toString().isNotEmpty ?? false))
                    Positioned(
                      top: 5,
                      left: 5,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 3),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              theme.colorScheme.error,
                              theme.colorScheme.error.withOpacity(0.8),
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(8),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.2),
                              blurRadius: 6,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.local_offer,
                              color: theme.colorScheme.onError,
                              size: _getOfferIconSize(size.width),
                            ),
                            const SizedBox(width: 2),
                            Text(
                              data['offerText']?.toString() ?? '',
                              style: TextStyle(
                                color: theme.colorScheme.onError,
                                fontSize: _getOfferFontSize(size.width),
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
            // const Spacer(),
            // Product Details
            Expanded(
              flex: _getContentFlex(size.width),
              child: Padding(
                padding: const EdgeInsets.all(8.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Product Name - Fixed height
                    SizedBox(
                      height: 20,
                      child: Align(
                        alignment: Alignment.topLeft,
                        child: Text(
                          productName,
                          style: cardTitle.copyWith(
                            color: onSurface,
                            fontSize: _getProductNameFontSize(size.width),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),

                    const SizedBox(height: 4),

                    // Store Name - Fixed height
                    SizedBox(
                      height: 18,
                      child: Row(
                        children: [
                          Icon(
                            Icons.store_outlined,
                            size: _getIconSize(size.width),
                            color: theme.colorScheme.secondary,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              textAlign: TextAlign.left,
                              storeName,
                              style: Theme.of(context)
                                      .textTheme
                                      .bodyMedium
                                      ?.copyWith(
                                        color: theme.colorScheme.secondary,
                                        fontWeight: FontWeight.w500,
                                        fontSize:
                                            _getStoreNameFontSize(size.width),
                                      ) ??
                                  bodySmall.copyWith(
                                    color: theme.colorScheme.secondary,
                                    fontSize: _getStoreNameFontSize(size.width),
                                  ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 8),

                    // Price and Add to Cart - Fixed layout
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: Text(
                            '$price ${ref.l((localizations) => localizations.egp ?? 'EGP')}',
                            style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: theme.colorScheme.primary,
                                      fontSize: _getPriceFontSize(size.width),
                                    ) ??
                                bodyMedium.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: theme.colorScheme.primary,
                                  fontSize: _getPriceFontSize(size.width),
                                ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        SizedBox(
                          height: _getButtonHeight(size.width),
                          child: ElevatedButton(
                            onPressed: () {
                              _handleAddToCart(context, doc, ref);
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: theme.colorScheme.primary,
                              foregroundColor: theme.colorScheme.onPrimary,
                              padding: EdgeInsets.symmetric(
                                horizontal:
                                    _getButtonHorizontalPadding(size.width),
                                vertical: 4,
                              ),
                              minimumSize: Size.zero,
                              elevation: 2,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(6),
                              ),
                            ),
                            child: Text(
                              ref.l((localizations) =>
                                  localizations.addToCart ?? 'Add'),
                              style: Theme.of(context)
                                  .textTheme
                                  .labelSmall
                                  ?.copyWith(
                                    fontWeight: FontWeight.w600,
                                    color: theme.colorScheme.onPrimary,
                                    fontSize: _getButtonFontSize(size.width),
                                  ),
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
                    Icons.shopping_cart,
                    color: theme.colorScheme.onPrimary,
                    size: 24,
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
                        color: theme.colorScheme.onPrimary,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    Text(
                      cartNotifier.productName,
                      style: TextStyle(
                        color: theme.colorScheme.onPrimary.withOpacity(0.8),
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
                  Icons.close,
                  color: theme.colorScheme.onPrimary,
                  size: 20,
                ),
                style: IconButton.styleFrom(
                  backgroundColor: theme.colorScheme.error.withOpacity(0.1),
                  minimumSize: const Size(32, 32),
                ),
                tooltip: 'Remove from cart',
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
                child: const Text(
                  'Checkout',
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
                Icons.remove_shopping_cart,
                color: theme.colorScheme.error,
                size: 24,
              ),
              const SizedBox(width: 8),
              Text(
                'Clear Cart?',
                style: TextStyle(
                  color: theme.colorScheme.onSurface,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          content: Text(
            'Are you sure you want to remove the item from your cart? You can start over and add new items.',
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
                'Cancel',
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
                        const Text('Cart cleared successfully'),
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
              child: const Text('Clear Cart'),
            ),
          ],
        );
      },
    );
  }

  void _handleAddToCart(
      BuildContext context, DocumentSnapshot doc, WidgetRef ref) {
    final authState = ref.read(authStateStraem);
    final addTOCart = ref.read(cartNotifer);
    authState.when(
      data: (user) async {
        if (user == null) {
          showDialog(
            context: context,
            builder: (context) => AlertDialog(
              backgroundColor: Theme.of(context).colorScheme.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: Text(
                'Login Required',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: Theme.of(context).colorScheme.onSurface,
                      fontWeight: FontWeight.bold,
                    ),
              ),
              content: Text(
                'You need to log in or sign up to continue to checkout.',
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
                    'Cancel',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.outline,
                    ),
                  ),
                ),
                ElevatedButton(
                  onPressed: () {
                    Navigator.of(context).pop();
                    if (context.mounted) {
                      context.push('/SignInPage');
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Theme.of(context).colorScheme.primary,
                    foregroundColor: Theme.of(context).colorScheme.onPrimary,
                  ),
                  child: const Text('Login / Sign Up'),
                ),
              ],
            ),
          );
        } else {
          final productId = doc['productId'] ?? '';
          final userId = uid ?? '';
          final firestoreService = FirestoreService();
          final alreadyInCart = await firestoreService.cartContainsProduct(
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
                        'This product is already in your cart.',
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

          // Update cart with proper type handling
          addTOCart.chnageProductName(doc['name'] ?? '');
          addTOCart.chnageProductPrice(price.toString());
          addTOCart.chnageProductPhotoUrl(doc['photoUrl'] ?? '');
          addTOCart.chnageStoreName(doc['storeName'] ?? '');
          addTOCart.chnagestoreId(doc['storeId'] ?? '');
          addTOCart.chnageProductId(doc['productId'] ?? '');
          addTOCart.chnageProductType(doc['productType'] ?? '');
          addTOCart.changeCity(doc['city'] ?? 'Cairo');
          addTOCart.changeDescription(doc['description'] ?? '');
          addTOCart.changeQuantity((doc['quantity'] is num)
              ? (doc['quantity'] as num).toDouble()
              : 1.0);
          addTOCart.changeStorephotoUrl(doc['storephotoUrl'] ?? '');
          addTOCart.changeCoordinates(lat, lng);
          addTOCart.saveCart();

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
      return 260; // Very small screens
    } else if (screenWidth < 600) {
      return 255; // Medium phones
    } else if (screenWidth < 900) {
      return 255; // Large phones/small tablets
    } else if (screenWidth < 1200) {
      return 255; // Tablets
    } else {
      return 255; // Desktop
    }
  }

  double _getMainAxisSpacing(double screenWidth) {
    if (screenWidth < 400) {
      return 3.0;
    } else if (screenWidth < 600) {
      return 3.0;
    } else if (screenWidth < 900) {
      return 3.0;
    } else {
      return 3.0;
    }
  }

  double _getCrossAxisSpacing(double screenWidth) {
    if (screenWidth < 400) {
      return 1.0;
    } else if (screenWidth < 600) {
      return 1.0;
    } else if (screenWidth < 900) {
      return 1.0;
    } else {
      return 1.0;
    }
  }

  double _getChildAspectRatio(double screenWidth) {
    if (screenWidth < 400) {
      return 0.52; // Improved aspect ratio for small screens
    } else if (screenWidth < 600) {
      return 0.62; // Better proportions for medium phones
    } else if (screenWidth < 900) {
      return 0.65; // Enhanced for large phones/small tablets
    } else if (screenWidth < 1200) {
      return 0.65; // Consistent for tablets
    } else {
      return 0.65; // Optimized for desktop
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
      return 1.0;
    } else if (screenWidth < 600) {
      return 2.0;
    } else if (screenWidth < 900) {
      return 2.0;
    } else {
      return 2.0;
    }
  }

  double _getIconSize(double screenWidth) {
    if (screenWidth < 400) {
      return 15.0;
    } else if (screenWidth < 600) {
      return 15.0;
    } else {
      return 15.0;
    }
  }

  double _getButtonHeight(double screenWidth) {
    if (screenWidth < 400) {
      return 22.0;
    } else if (screenWidth < 600) {
      return 26.0;
    } else if (screenWidth < 900) {
      return 26.0;
    } else {
      return 26.0;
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
      return 5; // Improved image-to-content ratio
    } else if (screenWidth < 600) {
      return 6;
    } else if (screenWidth < 900) {
      return 8;
    } else {
      return 7; // Consistent image space
    }
  }

  int _getContentFlex(double screenWidth) {
    if (screenWidth < 400) {
      return 3; // More space for content on small screens
    } else if (screenWidth < 600) {
      return 3;
    } else if (screenWidth < 900) {
      return 4;
    } else {
      return 4; // Better content distribution
    }
  }

// Old sorting method removed due to type casting issues

// Simplified sorting method
  List<DocumentSnapshot> _applySorting(
      List<DocumentSnapshot> products, String? sortOption) {
    if (products.isEmpty || sortOption == null) return products;

    switch (sortOption) {
      case 'newest':
        return products
          ..sort((a, b) {
            final aData = a.data() as Map<String, dynamic>?;
            final bData = b.data() as Map<String, dynamic>?;
            final aTime = aData?['onCreated'] as Timestamp?;
            final bTime = bData?['onCreated'] as Timestamp?;
            if (aTime == null || bTime == null) return 0;
            return bTime.compareTo(aTime);
          });
      case 'oldest':
        return products
          ..sort((a, b) {
            final aData = a.data() as Map<String, dynamic>?;
            final bData = b.data() as Map<String, dynamic>?;
            final aTime = aData?['onCreated'] as Timestamp?;
            final bTime = bData?['onCreated'] as Timestamp?;
            if (aTime == null || bTime == null) return 0;
            return aTime.compareTo(bTime);
          });
      case 'price_low_high':
        return products
          ..sort((a, b) {
            final aData = a.data() as Map<String, dynamic>?;
            final bData = b.data() as Map<String, dynamic>?;
            final aPrice =
                double.tryParse(_convertToString(aData?['price'])) ?? 0.0;
            final bPrice =
                double.tryParse(_convertToString(bData?['price'])) ?? 0.0;
            return aPrice.compareTo(bPrice);
          });
      case 'price_high_low':
        return products
          ..sort((a, b) {
            final aData = a.data() as Map<String, dynamic>?;
            final bData = b.data() as Map<String, dynamic>?;
            final aPrice =
                double.tryParse(_convertToString(aData?['price'])) ?? 0.0;
            final bPrice =
                double.tryParse(_convertToString(bData?['price'])) ?? 0.0;
            return bPrice.compareTo(aPrice);
          });
      case 'name_a_z':
        return products
          ..sort((a, b) {
            final aData = a.data() as Map<String, dynamic>?;
            final bData = b.data() as Map<String, dynamic>?;
            final aName = aData?['name']?.toString() ?? '';
            final bName = bData?['name']?.toString() ?? '';
            return aName.compareTo(bName);
          });
      case 'name_z_a':
        return products
          ..sort((a, b) {
            final aData = a.data() as Map<String, dynamic>?;
            final bData = b.data() as Map<String, dynamic>?;
            final aName = aData?['name']?.toString() ?? '';
            final bName = bData?['name']?.toString() ?? '';
            return bName.compareTo(aName);
          });
      default:
        return products;
    }
  }

// Helper method to convert text to title case
  String _toTitleCase(String text) {
    if (text.isEmpty) return text;

    // Split by spaces and capitalize each word
    final words = text.toLowerCase().split(' ');
    final titleCaseWords = words.map((word) {
      if (word.isEmpty) return word;
      return word[0].toUpperCase() + word.substring(1);
    }).toList();

    return titleCaseWords.join(' ');
  }
}
