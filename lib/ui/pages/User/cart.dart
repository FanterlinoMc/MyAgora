import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:extended_image/extended_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../Data/fire_store_streams.dart';
import '../../../Data/firestore_service.dart';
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
        backgroundColor: backgroundColor,
        body: getCartPro.when(
            data: (QuerySnapshot value) {
              if (value.docs.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.shopping_cart_outlined,
                          size: 64, color: Colors.grey[400]),
                      const SizedBox(height: 16),
                      Text(
                        ref.l((localizations) =>
                            localizations.cartEmpty ?? 'Your cart is empty'),
                        style: headingMedium.copyWith(color: Colors.grey[600]),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        ref.l((localizations) =>
                            localizations.addSomeProductsToGetStarted ??
                            'Add some products to get started'),
                        style: bodyMedium.copyWith(color: Colors.grey[500]),
                      ),
                    ],
                  ),
                );
              }

              return CustomScrollView(
                slivers: [
                  SliverAppBar(
                    expandedHeight: 120,
                    floating: false,
                    pinned: true,
                    backgroundColor: appBarColor,
                    foregroundColor: Colors.white,
                    flexibleSpace: FlexibleSpaceBar(
                      title: Text(
                        ref.l((localizations) =>
                            localizations.myCart ?? 'My Cart'),
                        style: headingMedium.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      background: Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              appBarColor,
                              appBarColor.withValues(alpha: 0.8),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.all(16),
                    sliver: SliverGrid(
                      gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                        maxCrossAxisExtent: size.width < 400 ? 300 : 320,
                        mainAxisSpacing: 16,
                        crossAxisSpacing: 16,
                        childAspectRatio: 0.57,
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
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (value, stack) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.error_outline, size: 64, color: Colors.red[300]),
                    const SizedBox(height: 16),
                    Text(
                      ref.l((localizations) => localizations.error ?? 'Error'),
                      style: headingMedium.copyWith(color: Colors.red[600]),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      ref.l((localizations) =>
                          localizations.somethingWentWrong ??
                          'Something went wrong'),
                      style: bodyMedium.copyWith(color: Colors.grey[600]),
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
          // Product Image
          Hero(
            tag: 'cart_${data['productId'] ?? docId}',
            child: Container(
              height: 160,
              width: double.infinity,
              decoration: BoxDecoration(
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(12)),
                image: DecorationImage(
                  image: ExtendedNetworkImageProvider(
                    data['productPhotoUrl'] ?? data['photoUrl'] ?? '',
                    cache: true,
                  ),
                  fit: BoxFit.cover,
                ),
              ),
            ),
          ),

          // Product Details
          Expanded(
            flex: 2,
            child: Padding(
              padding: const EdgeInsets.all(12.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Product Name
                  Text(
                    data['productName'] ??
                        data['name'] ??
                        ref.l((localizations) =>
                            localizations.noName ?? 'No Name'),
                    style: cardTitle,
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
                        color: appBarColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        data['productType'],
                        style: bodySmall.copyWith(
                          color: appBarColor,
                          fontWeight: FontWeight.w600,
                          fontSize: 10,
                        ),
                      ),
                    ),
                  const SizedBox(height: 4),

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
                        child: Text(
                          data['storeName'] ?? '',
                          style: bodySmall.copyWith(color: Colors.blue),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),

                  const Spacer(),

                  // Price and Remove Button
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          '${data['productPrice'] ?? data['price'] ?? '0'} ${ref.l((localizations) => localizations.egp ?? 'EGP')}',
                          style: bodyLarge.copyWith(
                            fontWeight: FontWeight.bold,
                            color: appBarColor,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        onPressed: () {
                          _removeFromCart(context, docId, ref);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 4),
                          minimumSize: const Size(0, 28),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
                        child: Text(
                          ref.l((localizations) =>
                              localizations.remove ?? 'Remove'),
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

    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: appBarColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: appBarColor.withValues(alpha: 0.3),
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
                      color: Colors.white70,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  Text(
                    '${docs.length}',
                    style: headingSmall.copyWith(
                      color: Colors.white,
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
                      color: Colors.white70,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  Text(
                    '${totalPrice.toStringAsFixed(2)} ${ref.l((localizations) => localizations.egp ?? 'EGP')}',
                    style: headingSmall.copyWith(
                      color: Colors.white,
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
                backgroundColor: Colors.white,
                foregroundColor: appBarColor,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.shopping_cart_checkout, size: 16),
                  const SizedBox(width: 6),
                  Text(
                    '${ref.l((localizations) => localizations.checkout ?? 'Checkout')} (${totalPrice.toStringAsFixed(2)} ${ref.l((localizations) => localizations.egp ?? 'EGP')})',
                    style: bodyMedium.copyWith(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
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
          backgroundColor: Colors.red,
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
                  child: Text(ref.l((localizations) =>
                      localizations.itemRemovedFromCart ??
                      'Item removed from cart')),
                ),
              ],
            ),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(ref.l((localizations) =>
                localizations.failedToRemoveItem ?? 'Failed to remove item')),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              '${ref.l((localizations) => localizations.error ?? 'Error')}: ${e.toString()}'),
          backgroundColor: Colors.red,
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
                child: Text(ref.l((localizations) =>
                    localizations.cartEmpty ?? 'Cart is empty')),
              ),
            ],
          ),
          backgroundColor: Colors.red,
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
