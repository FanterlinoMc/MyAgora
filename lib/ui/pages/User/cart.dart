import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:extended_image/extended_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../Data/fire_store_streams.dart';
import '../../../Data/firestore_service.dart';
import '../../../Widgets/adaptive_appbar.dart';
import '../../../Widgets/button.dart';
import '../../../Widgets/card.dart';
import '../../../Widgets/text_styles.dart';
import '../../../helpers/localization_helper.dart';
import '../../../helpers/streams_providers.dart';
import '../../../ui/checkout/checkout.dart';

class CartPage extends ConsumerWidget {
  const CartPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final size = MediaQuery.of(context).size;

    return Consumer(builder: (context, ref, child) {
      final getCartPro = ref.watch(getCart);
      return Scaffold(
        backgroundColor: Theme.of(context).colorScheme.surface,
        body: getCartPro.when(
            data: (QuerySnapshot value) {
              if (value.docs.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.shopping_cart_outlined,
                        size: 64,
                        color: Theme.of(context).colorScheme.outline,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        ref.l((localizations) =>
                            localizations.cartEmpty ?? 'Your cart is empty'),
                        style: headingMedium.copyWith(
                            color: Theme.of(context).colorScheme.onSurface),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        ref.l((localizations) =>
                            localizations.addSomeProductsToGetStarted ??
                            'Add some products to get started'),
                        style: bodyMedium.copyWith(
                            color: Theme.of(context).colorScheme.onSurface),
                      ),
                    ],
                  ),
                );
              }

              return CustomScrollView(
                slivers: [
                  AdaptiveSliverAppBar(
                    backgroundColor: Theme.of(context).colorScheme.surface,
                    title: Text(
                      'My Cart',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            color: Theme.of(context).colorScheme.onSurface,
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.all(16),
                    sliver: SliverGrid(
                      gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                        maxCrossAxisExtent: size.width < 400 ? 250 : 280,
                        mainAxisSpacing: size.width < 400 ? 15 : 12.0,
                        crossAxisSpacing: size.width < 400 ? 14 : 11.0,
                        childAspectRatio: size.width < 400 ? 0.50 : 0.65,
                      ),
                      delegate: SliverChildBuilderDelegate(
                        (context, index) {
                          final doc = value.docs[index];
                          final data = doc.data() as Map<String, dynamic>;
                          return _buildCartItem(context, data, doc.id, ref);
                        },
                        childCount: value.docs.length,
                      ),
                    ),
                  ),
                  // Cart summary section
                  SliverToBoxAdapter(
                    child: _buildCartSummary(context, value.docs, ref),
                  ),
                ],
              );
            },
            loading: () => Center(
                  child: CircularProgressIndicator(
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
            error: (value, stack) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.error_outline,
                      size: 64,
                      color: Theme.of(context).colorScheme.error,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      ref.l((localizations) => localizations.error ?? 'Error'),
                      style: headingMedium.copyWith(
                          color: Theme.of(context).colorScheme.onSurface),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      ref.l((localizations) =>
                          localizations.somethingWentWrong ??
                          'Something went wrong'),
                      style: bodyMedium.copyWith(
                          color: Theme.of(context).colorScheme.onSurface),
                    ),
                    const SizedBox(height: 16),
                    CloudButton(
                      isPrimary: false,
                      name: ref
                          .l((localizations) => localizations.retry ?? 'Retry'),
                      onPressed: () => ref.refresh(getCart),
                    ),
                  ],
                ),
              );
            }),
      );
    });
  }

  Widget _buildCartItem(BuildContext context, Map<String, dynamic> data,
      String docId, WidgetRef ref) {
    return CloudCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Product Image - Wrapped with Expanded
          Expanded(
            flex: 3,
            child: Hero(
              tag: 'cart_${data['productId'] ?? docId}',
              child: ExtendedImage.network(
                data['productPhotoUrl'] ?? data['photoUrl'] ?? '',
                cache: true,
                fit: BoxFit.cover,
                width: double.infinity,
              ),
            ),
          ),

          // Product Details - Wrapped with Expanded
          Expanded(
            flex: 2,
            child: Padding(
              padding: const EdgeInsets.all(12.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Product Name and Type - Wrapped with Expanded
                  Expanded(
                    flex: 2,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          data['productName'] ??
                              data['name'] ??
                              ref.l((localizations) =>
                                  localizations.noName ?? 'No Name'),
                          style: cardTitle.copyWith(
                              color: Theme.of(context).colorScheme.onSurface),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),

                        // Product Type
                        if (data['productType'] != null)
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: Theme.of(context).colorScheme.primary,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              data['productType'],
                              style: bodySmall.copyWith(
                                color: Theme.of(context).colorScheme.onPrimary,
                                fontWeight: FontWeight.w600,
                                fontSize: 10,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),

                  // Store Name - Wrapped with Expanded
                  Expanded(
                    flex: 1,
                    child: Row(
                      children: [
                        Icon(
                          Icons.store_outlined,
                          size: 14,
                          color: Theme.of(context).colorScheme.secondary,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            data['storeName'] ?? '',
                            style:
                                Theme.of(context).textTheme.bodySmall?.copyWith(
                                          color: Theme.of(context)
                                              .colorScheme
                                              .secondary,
                                          fontWeight: FontWeight.w500,
                                        ) ??
                                    bodySmall.copyWith(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .secondary,
                                    ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Price and Remove Button - Wrapped with Expanded
                  Expanded(
                    flex: 2,
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Expanded(
                            child: Text(
                              '${data['productPrice'] ?? data['price'] ?? '0'} ${ref.l((localizations) => localizations.egp ?? 'EGP')}',
                              style: Theme.of(context)
                                      .textTheme
                                      .titleMedium
                                      ?.copyWith(
                                        fontWeight: FontWeight.bold,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .primary,
                                      ) ??
                                  headingSmall.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color:
                                        Theme.of(context).colorScheme.primary,
                                  ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 8),
                          CloudButton(
                            name: ref.l((localizations) =>
                                localizations.remove ?? 'Delete'),
                            isPrimary: true,
                            onPressed: () {
                              _removeFromCart(context, docId, ref);
                            },
                            // color: Theme.of(context).colorScheme.error,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCartSummary(
      BuildContext context, List<QueryDocumentSnapshot> docs, WidgetRef ref) {
    double totalPrice = 0;
    for (var doc in docs) {
      final data = doc.data() as Map<String, dynamic>;
      final price = double.tryParse(data['productPrice']?.toString() ??
              data['price']?.toString() ??
              '0') ??
          0;
      totalPrice += price;
    }

    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: colorScheme.outline.withOpacity(0.2),
        ),
        boxShadow: [
          BoxShadow(
            color: colorScheme.shadow.withOpacity(0.1),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          // Summary info
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    ref.l((localizations) =>
                        localizations.totalItems ?? 'Total Items'),
                    style: bodyMedium.copyWith(
                      color: colorScheme.onSurface,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  Text(
                    '${docs.length}',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              color: colorScheme.primary,
                              fontWeight: FontWeight.bold,
                            ) ??
                        headingSmall.copyWith(
                          color: colorScheme.primary,
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    ref.l((localizations) =>
                        localizations.totalPrice ?? 'Total Price'),
                    style: bodyMedium.copyWith(
                      color: colorScheme.onSurface,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  Text(
                    '${totalPrice.toStringAsFixed(2)} ${ref.l((localizations) => localizations.egp ?? 'EGP')}',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              color: colorScheme.primary,
                              fontWeight: FontWeight.bold,
                            ) ??
                        headingSmall.copyWith(
                          color: colorScheme.primary,
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Checkout button - smaller and at bottom
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () {
                _proceedToCheckout(context, docs, ref);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: colorScheme.primary,
                foregroundColor: colorScheme.onPrimary,
                padding: const EdgeInsets.symmetric(vertical: 16),
                elevation: 2,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.shopping_cart_checkout,
                    size: 18,
                    color: colorScheme.onPrimary,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '${ref.l((localizations) => localizations.checkout ?? 'Checkout')} (${totalPrice.toStringAsFixed(2)} ${ref.l((localizations) => localizations.egp ?? 'EGP')})',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              color: colorScheme.onPrimary,
                            ) ??
                        bodyMedium.copyWith(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: colorScheme.onPrimary,
                        ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _removeFromCart(
      BuildContext context, String docId, WidgetRef ref) async {
    final container = ProviderScope.containerOf(context);
    final userId = uid;

    if (userId == null || userId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(ref.l((localizations) =>
              localizations.userNotAuthenticated ?? 'User not authenticated')),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
      return;
    }

    try {
      final firestoreService = FirestoreService();
      final success = await firestoreService.removeFromCart(
        userId: userId,
        cartDocId: docId,
      );

      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle, color: Colors.white),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    ref.l((localizations) =>
                        localizations.itemRemovedFromCart ??
                        'Item removed from cart'),
                    style: bodySmall.copyWith(
                        color: Theme.of(context).colorScheme.onSurface),
                  ),
                ),
              ],
            ),
            backgroundColor: Theme.of(context).colorScheme.primary,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              ref.l((localizations) =>
                  localizations.failedToRemoveItem ?? 'Failed to remove item'),
              style: bodySmall.copyWith(
                  color: Theme.of(context).colorScheme.onSurface),
            ),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${ref.l((localizations) => localizations.error ?? 'Error')}: ${e.toString()}',
            style: bodySmall.copyWith(
                color: Theme.of(context).colorScheme.onSurface),
          ),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    }
  }

  void _proceedToCheckout(
      BuildContext context, List<QueryDocumentSnapshot> docs, WidgetRef ref) {
    if (docs.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.error_outline, color: Colors.white),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  ref.l((localizations) =>
                      localizations.cartEmpty ?? 'Cart is empty'),
                  style: bodySmall.copyWith(
                      color: Theme.of(context).colorScheme.onSurface),
                ),
              ),
            ],
          ),
          backgroundColor: Theme.of(context).colorScheme.error,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        ),
      );
      return;
    }

    // Set cart items in the provider
    final container = ProviderScope.containerOf(context);
    container.read(cartCheckoutProvider.notifier).setCartItems(docs);

    // Navigate to checkout page
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => const CheckOut(),
      ),
    );
  }
}
