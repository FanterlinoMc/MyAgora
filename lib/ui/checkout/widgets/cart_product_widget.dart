import 'package:extended_image/extended_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' as intl;

import '../../../Widgets/text_styles.dart';
import '../../../helpers/streams_providers.dart';

class CartProductWidget extends StatelessWidget {
  const CartProductWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer(
      builder: (context, ref, child) {
        final cartItems = ref.watch(cartCheckoutProvider);

        if (cartItems.isEmpty) {
          return const Center(
            child: Text('No items in cart'),
          );
        }

        double totalPrice = 0;
        for (var item in cartItems) {
          final price = double.tryParse(item['productPrice']?.toString() ??
                  item['price']?.toString() ??
                  '0') ??
              0.0;
          totalPrice += price;
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Cart items list
                  ...cartItems.map((item) => _buildCartItem(context, item)),

                  const SizedBox(height: 20),

                  // Total price
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: appBarColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Total (${cartItems.length} items):',
                          style: headingSmall.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          '${totalPrice.toStringAsFixed(2)} EGP',
                          style: headingSmall.copyWith(
                            fontWeight: FontWeight.bold,
                            color: appBarColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildCartItem(BuildContext context, Map<String, dynamic> item) {
    final price = double.tryParse(item['productPrice']?.toString() ??
            item['price']?.toString() ??
            '0') ??
        0.0;
    final formattedPrice =
        intl.NumberFormat.currency(symbol: 'EGP', decimalDigits: 2)
            .format(price);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Product Image
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(
              width: 80,
              height: 80,
              child: ExtendedImage.network(
                item['productPhotoUrl'] ?? item['photoUrl'] ?? '',
                fit: BoxFit.cover,
                loadStateChanged: (state) {
                  if (state.extendedImageLoadState == LoadState.loading) {
                    return const Center(
                      child: CircularProgressIndicator(),
                    );
                  }
                  return null;
                },
              ),
            ),
          ),
          const SizedBox(width: 12),

          // Product Details
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item['productName'] ?? item['name'] ?? 'No Name',
                  style: cardTitle.copyWith(fontSize: 16),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                if (item['storeName'] != null)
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
                          item['storeName'],
                          style: bodySmall.copyWith(color: Colors.blue),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                const SizedBox(height: 8),
                Text(
                  formattedPrice,
                  style: bodyLarge.copyWith(
                    fontSize: 16,
                    color: appBarColor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}







