import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:extended_image/extended_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../Data/fire_store_streams.dart';
import '../../../../Data/firestore_service.dart';
import '../../../../Widgets/card.dart';
import '../../../../Widgets/text_styles.dart';
import '../../../../helpers/change_notifiiers.dart';
import '../../../../helpers/localization_helper.dart';
import '../../../../helpers/streams_providers.dart';

class ProductGrid extends ConsumerWidget {
  final List<DocumentSnapshot> products;
  final WidgetRef ref;

  const ProductGrid({
    super.key,
    required this.products,
    required this.ref,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final size = MediaQuery.of(context).size;

    // Filter out products with null or empty essential data
    final validProducts = products.where((doc) {
      final data = doc.data() as Map<String, dynamic>;
      final photoUrl = data['photoUrl']?.toString() ?? '';
      final productName = data['name']?.toString() ?? '';
      final storeName = data['storeName']?.toString() ?? '';
      final price = _convertToString(data['price']);
      final storeId = data['storeId']?.toString() ?? '';
      final productId = data['productId']?.toString() ?? '';

      // Only include products with all essential data
      return photoUrl.isNotEmpty &&
          productName.isNotEmpty &&
          storeName.isNotEmpty &&
          price.isNotEmpty &&
          storeId.isNotEmpty &&
          productId.isNotEmpty;
    }).toList();

    if (validProducts.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.search_off_outlined, size: 48, color: Colors.grey),
            const SizedBox(height: 16),
            Text(
              ref.l((localizations) =>
                  localizations.noProductsFound ?? 'No valid products found'),
              style: const TextStyle(fontSize: 16, color: Colors.grey),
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
            padding: const EdgeInsets.all(16),
            shrinkWrap: false,
            physics: const AlwaysScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: size.width < 400 ? 250 : 220,
              mainAxisSpacing: size.width < 400 ? 15 : 12.0,
              crossAxisSpacing: size.width < 400 ? 15 : 12.0,
              childAspectRatio: size.width < 400 ? 0.51 : 0.70,
            ),
            itemCount: validProducts.length,
            itemBuilder: (context, index) =>
                _buildProductCard(context, validProducts[index], ref),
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

    return CloudCard(
      child: InkWell(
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
          children: [
            // Product Image
            Expanded(
              flex: size.width < 400 ? 6 : 8,
              child: Hero(
                tag: uniqueHeroTag,
                child: Container(
                  height: 200,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    borderRadius:
                        const BorderRadius.vertical(top: Radius.circular(12)),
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
            ),
            // const Spacer(),
            // Product Details
            Expanded(
              flex: 3,
              child: Padding(
                padding: const EdgeInsets.all(8.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Product Name
                    Text(
                      productName,
                      style: cardTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 8),

                    // Store Name
                    Row(
                      children: [
                        const Icon(
                          Icons.store_outlined,
                          size: 12,
                          color: Colors.blue,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          flex: 2,
                          child: Text(
                            storeName,
                            style: bodySmall.copyWith(color: Colors.blue),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),

                    //    const Spacer(),

                    // Price and Add to Cart
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          flex: 2,
                          child: Text(
                            '$price EGP',
                            style: bodyMedium.copyWith(
                              fontWeight: FontWeight.bold,
                              color: appBarColor,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 4),
                        ElevatedButton(
                          onPressed: () {
                            _handleAddToCart(context, doc, ref);
                            // Add to cart functionality
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: appBarColor,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 4),
                            minimumSize: const Size(0, 28),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(6),
                            ),
                          ),
                          child: const Text(
                            'Add to Cart',
                            style: TextStyle(fontSize: 10),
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

        return Container(
          margin: const EdgeInsets.all(16),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: appBarColor,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.1),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            children: [
              // Cart icon with count
              Stack(
                children: [
                  const Icon(
                    Icons.shopping_cart,
                    color: Colors.white,
                    size: 24,
                  ),
                  Positioned(
                    right: 0,
                    top: 0,
                    child: Container(
                      padding: const EdgeInsets.all(2),
                      decoration: BoxDecoration(
                        color: Colors.red,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      constraints: const BoxConstraints(
                        minWidth: 16,
                        minHeight: 16,
                      ),
                      child: const Text(
                        '1',
                        style: TextStyle(
                          color: Colors.white,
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
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    Text(
                      cartNotifier.productName,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),

              // Checkout button
              ElevatedButton(
                onPressed: () {
                  if (context.mounted) {
                    context.push('/CartPage');
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: appBarColor,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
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
            title: const Text('Login Required'),
            content: const Text(
                'You need to log in or sign up to continue to checkout.'),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.of(context).pop();
                },
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () {
                  Navigator.of(context).pop();
                  if (context.mounted) {
                    context.push('/SignInPage');
                  }
                },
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
            const SnackBar(
              content: Text('This product is already in your cart.'),
              backgroundColor: Colors.orange,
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
        double lat = (doc['lattitude'] is num)
            ? (doc['lattitude'] as num).toDouble()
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
                const Icon(Icons.check_circle, color: Colors.white),
                const SizedBox(width: 8),
                Expanded(
                  child: Text('${doc['name']} added to cart'),
                ),
              ],
            ),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 2),
            action: SnackBarAction(
              label: 'View Cart',
              textColor: Colors.white,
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
        const SnackBar(
          content: Text('Loading...'),
          backgroundColor: Colors.blue,
        ),
      );
    },
    error: (e, s) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    },
  );
}
