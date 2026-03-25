import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' as intl;

import '../../../Widgets/text_styles.dart';
import '../../../providers/direct_checkout_provider.dart';
import '../../Notification/commerce_ui.dart';

class ProductWidget extends StatelessWidget {
  const ProductWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer(
      builder: (context, ref, child) {
        final product = ref.watch(directCheckoutProvider);
        if (product == null) {
          return const EmptyStateWidget(
            icon: Icons.shopping_bag_outlined,
            title: 'Checkout is empty',
            message: 'Choose a product to start a direct checkout.',
          );
        }

        final priceValue = product['productPrice'] ?? product['price'] ?? 0.0;
        final productPrice = priceValue is int
            ? priceValue.toDouble()
            : (priceValue is double
                ? priceValue
                : double.tryParse(priceValue.toString()) ?? 0.0);
        final formattedPrice =
            intl.NumberFormat.currency(symbol: 'EGP ', decimalDigits: 2)
                .format(productPrice);
        final colorScheme = Theme.of(context).colorScheme;
        final isMobile = MediaQuery.of(context).size.width < 600;

        return Padding(
          padding: EdgeInsets.fromLTRB(
            isMobile ? 4 : 8,
            isMobile ? 8 : 12,
            isMobile ? 4 : 8,
            isMobile ? 4 : 8,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(
                  width: double.infinity,
                  height: isMobile ? 210 : 240,
                  child: CachedNetworkImage(
                    imageUrl:
                        product['productPhotoUrl'] ?? product['photoUrl'] ?? '',
                    fit: BoxFit.cover,
                    placeholder: (context, url) => const Center(
                      child: CircularProgressIndicator(),
                    ),
                    errorWidget: (context, url, error) => const Center(
                      child: Icon(Icons.error_outline),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                CommerceFallbacks.productName(
                  product['productName']?.toString() ??
                      product['name']?.toString(),
                ),
                style: headingMedium.copyWith(
                  fontSize: isMobile ? 18 : 22,
                  color: colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                CommerceFallbacks.subtitle(
                  product['description']?.toString(),
                  fallback: 'No description available',
                ),
                style: bodySmall.copyWith(
                  fontSize: 14,
                  color: colorScheme.onSurface.withOpacity(0.72),
                ),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 12),
              Text(
                formattedPrice,
                style: bodyLarge.copyWith(
                  fontSize: isMobile ? 20 : 22,
                  color: colorScheme.primary,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        );
      },

      // isActive: _currentStep == 0,
    );
  }
}
