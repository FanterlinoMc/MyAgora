import '../../../compat/firestore_adapter.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../services/supabase/supabase_client.dart';
import '../../../providers/direct_checkout_provider.dart';
import '../../../providers/repository_providers.dart';

// import '../../../Data/fire_store_streams.dart';
// import '../../../Data/firestore_service.dart';
import '../../../Widgets/adaptive_appbar.dart';
import '../../../Widgets/button.dart';
import '../../../Widgets/card.dart';
import '../../../Widgets/text_styles.dart';
import '../../../Widgets/state_builders.dart';
import '../../../Widgets/empty_states.dart';
import '../../../helpers/localization_helper.dart';
import '../../../helpers/streams_providers.dart';
import '../../../helpers/error_mapper.dart';
import '../../../helpers/error_action_mapper.dart';
import '../../../helpers/snackbar_helper.dart';
import '../../../Widgets/spacing.dart';
import '../../../ui/checkout/checkout.dart';

class CartPage extends ConsumerWidget {
  const CartPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final size = MediaQuery.of(context).size;
    final cartState = ref.watch(getCart);

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: AsyncValueBuilder<QuerySnapshot>(
        value: cartState,
        isEmpty: (snapshot) => snapshot.docs.isEmpty,
        empty: () =>
            EmptyStates.emptyCart(context, isAuthenticated: ref.read(supabaseProvider).userId != null),
        data: (snapshot) {
          final docs = snapshot.docs.map((d) => d.data() as Map<String, dynamic>).toList();
          return CustomScrollView(
            slivers: [
              AdaptiveSliverAppBar(
                automaticallyImplyLeading: false,
                backgroundColor: Theme.of(context).colorScheme.surface,
                title: Text(
                  ref.l((localizations) => localizations.cart ?? 'My Cart'),
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: Theme.of(context).colorScheme.onSurface,
                        fontWeight: FontWeight.bold,
                      ),
                ),
              ),
              SliverPadding(
                padding: EdgeInsets.all(AppSpacing.base),
                sliver: SliverGrid(
                  gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: size.width < 400 ? 250 : 280,
                    mainAxisSpacing: size.width < 400 ? 15 : 12.0,
                    crossAxisSpacing: size.width < 400 ? 14 : 11.0,
                    childAspectRatio: size.width < 400 ? 0.50 : 0.62,
                  ),
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final data = docs[index];
                        final docId = snapshot.docs[index].id;
                        return _buildCartItem(context, data, docId, ref);
                      },
                      childCount: docs.length,
                    ),
                ),
              ),
              // Cart summary section
              SliverToBoxAdapter(
                child: _buildCartSummary(context, docs, ref),
              ),
            ],
          );
        },
        error: (err, stack) => ActionableErrorWidget(
          error: err,
          onRetry: () => ref.refresh(getCart),
        ),
      ),
    );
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
              child: ClipRRect(
                borderRadius: BorderRadius.vertical(
                    top: Radius.circular(AppRadius.medium)),
                child: CachedNetworkImage(
                  imageUrl: data['productPhotoUrl'] ?? data['photoUrl'] ?? '',
                  fit: BoxFit.cover,
                  width: double.infinity,
                  placeholder: (context, url) => Container(
                    color: Theme.of(context).colorScheme.surfaceVariant,
                    alignment: Alignment.center,
                    child: const CircularProgressIndicator(strokeWidth: 2),
                  ),
                  errorWidget: (context, url, error) => Container(
                    color: Theme.of(context).colorScheme.surfaceVariant,
                    alignment: Alignment.center,
                    child: Icon(
                      Icons.image_not_supported_outlined,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
            ),
          ),

          // Product Details - Wrapped with Expanded
          Expanded(
            flex: 2,
            child: Padding(
              padding: EdgeInsets.all(AppSpacing.small),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Product Name and Type
                  Column(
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
                  const SizedBox(height: 8),

                  // Store Name
                  Row(
                    children: [
                      Icon(
                        Icons.store_rounded,
                        size: 14,
                        color: Theme.of(context).colorScheme.secondary,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          data['storeName'] ?? '',
                          style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(
                                    color:
                                        Theme.of(context).colorScheme.secondary,
                                    fontWeight: FontWeight.w500,
                                  ) ??
                              bodySmall.copyWith(
                                color: Theme.of(context).colorScheme.secondary,
                              ),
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
                                    color:
                                        Theme.of(context).colorScheme.primary,
                                  ) ??
                              headingSmall.copyWith(
                                fontWeight: FontWeight.bold,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                          onPressed: () {
                            _removeFromCart(context, docId, ref);
                          },
                          icon: Icon(Icons.delete,
                              color: Theme.of(context).colorScheme.error)),
                      // CloudButton(
                      //   height: 20,
                      //   width: 20,
                      //   name: ref.l((localizations) =>
                      //       localizations.remove ?? 'Delete'),
                      //   isPrimary: true,
                      //   onPressed: () {
                      //     _removeFromCart(context, docId, ref);
                      //   },
                      // ),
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
      BuildContext context, List<Map<String, dynamic>> docs, WidgetRef ref) {
    double totalPrice = 0;
    int totalItems = 0;
    for (var data in docs) {
      final price = double.tryParse(data['productPrice']?.toString() ??
              data['price']?.toString() ??
              '0') ??
          0;
      final quantity =
          int.tryParse(data['quantity']?.toString() ?? '1') ?? 1;
      totalItems += quantity;
      totalPrice += price * quantity;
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
                    '$totalItems',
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
                    Icons.shopping_cart_checkout_rounded,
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
    final userId = ref.read(supabaseProvider).userId;

    if (userId == null || userId.isEmpty) {
      SnackBarHelper.error(
        context,
        ref.l((localizations) =>
            localizations.userNotAuthenticated ?? 'User not authenticated'),
      );
      return;
    }

    try {
      final cartRepo = ref.read(cartRepositoryProvider);
      await cartRepo.removeFromCart(docId);

      if (context.mounted) {
        SnackBarHelper.success(
          context,
          ref.l((localizations) =>
              localizations.itemRemovedFromCart ?? 'Item removed from cart'),
        );
      }
    } catch (e) {
      SnackBarHelper.error(
        context,
        '${ref.l((localizations) => localizations.error ?? 'Error')}: ${e.toString()}',
      );
    }
  }

  void _proceedToCheckout(
      BuildContext context, List<Map<String, dynamic>> docs, WidgetRef ref) {
    if (docs.isEmpty) {
      SnackBarHelper.error(
        context,
        ref.l((localizations) => localizations.cartEmpty ?? 'Cart is empty'),
      );
      return;
    }

    final blockedItem = docs.cast<Map<String, dynamic>?>().firstWhere(
          (item) => item?['isCheckoutBlocked'] == true,
          orElse: () => null,
        );
    if (blockedItem != null) {
      final reason = blockedItem['availabilityReason']?.toString();
      SnackBarHelper.error(
        context,
        reason?.isNotEmpty == true
            ? reason!
            : 'One or more cart items cannot be checked out right now.',
      );
      return;
    }

    // Set cart items in the provider
    ref.read(cartCheckoutProvider.notifier).setCartItems(docs);
    ref.read(directCheckoutProvider.notifier).clear();

    // Navigate to checkout page
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => const CheckOut(),
      ),
    );
  }
}
