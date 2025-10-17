import 'package:clowdstores/Widgets/text_styles.dart';
import 'package:clowdstores/helpers/streams_providers.dart';
import 'package:clowdstores/providers/delivery_fee.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../helpers/app_logger.dart';
import '../../../helpers/localization_helper.dart';

class ShowOrderSummary extends ConsumerWidget {
  const ShowOrderSummary({super.key});

  Widget _buildSummaryRow(BuildContext context, String label, String value,
      {bool isTotal = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: isTotal
                  ? headingMedium.copyWith(
                      color: Theme.of(context).colorScheme.onSurface)
                  : bodyMedium.copyWith(
                      color: Theme.of(context).colorScheme.onSurface)),
          Text(
            value,
            style: isTotal
                ? headingMedium.copyWith(
                    color: Theme.of(context).colorScheme.onSurface)
                : bodyLarge.copyWith(
                    color: Theme.of(context).colorScheme.onSurface),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final deliveryNotifier = ref.watch(deliveryFeeProvider);
    final checkoutData = ref.watch(getCheckOut);
    final cartItems = ref.watch(cartCheckoutProvider);

    return DraggableScrollableSheet(
      initialChildSize: 0.6,
      minChildSize: 0.4,
      maxChildSize: 0.9,
      expand: false,
      builder: (context, scrollController) => SingleChildScrollView(
        controller: scrollController,
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Center(
                child: SizedBox(
                  width: 40,
                  child: Divider(thickness: 3),
                ),
              ),
              const SizedBox(height: 16),
              Text(ref.l((localizations) => localizations.orderSummary),
                  style: headingMedium.copyWith(
                      color: Theme.of(context).colorScheme.onSurface)),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildOrderSummary(context, ref, deliveryNotifier,
                          checkoutData, cartItems),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () {
                  // Implement order confirmation logic here
                  AppLogger.debug('Proceeding to Confirm/Place Order');
                },
                child: Text(
                    ref.l((localizations) => localizations.proceedToConfirm),
                    style: bodyMedium.copyWith(
                        color: Theme.of(context).colorScheme.onSurface)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOrderSummary(
      BuildContext context,
      WidgetRef ref,
      DeliveryFeeNotifier deliveryNotifier,
      AsyncValue checkoutData,
      List<Map<String, dynamic>> cartItems) {
    // Calculate total amount based on whether we have cart items or single product
    double subtotal = 0.0;
    int itemCount = 0;

    if (cartItems.isNotEmpty) {
      // Multiple items in cart
      for (var item in cartItems) {
        final price = double.tryParse(item['productPrice']?.toString() ??
                item['price']?.toString() ??
                '0') ??
            0.0;
        subtotal += price;
        itemCount++;
      }
    } else {
      // Single product checkout
      return checkoutData.when(
        data: (value) {
          if (value.docs.isEmpty) {
            return Text(
              ref.l((localizations) => localizations.noProductsFound),
              style: bodyMedium.copyWith(
                color: Theme.of(context).colorScheme.onSurface,
              ),
            );
          }

          final productPrice = value.docs[0]['price'] as num? ?? 0.0;
          subtotal = productPrice.toDouble();
          itemCount = 1;
          final totalAmount = subtotal + deliveryNotifier.deliveryFee;

          return Column(
            children: [
              _buildSummaryRow(
                context,
                ref.l((localizations) => localizations.productPriceLabel),
                '${subtotal.toStringAsFixed(2)} EGP',
              ),
              _buildSummaryRow(
                context,
                ref.l((localizations) => localizations.deliveryFee),
                deliveryNotifier.formattedDeliveryFee,
              ),
              Divider(color: Theme.of(context).colorScheme.onSurface),
              _buildSummaryRow(
                context,
                ref.l((localizations) => localizations.totalAmount),
                '${totalAmount.toStringAsFixed(2)} EGP',
                isTotal: true,
              ),
            ],
          );
        },
        loading: () => CircularProgressIndicator(
          color: Theme.of(context).colorScheme.onSurface,
        ),
        error: (_, __) => Text(
          ref.l((localizations) => localizations.errorLoadingProductPrice),
          style: bodyMedium.copyWith(
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
      );
    }

    // Multiple items summary
    final totalAmount = subtotal + deliveryNotifier.deliveryFee;

    return Column(
      children: [
        _buildSummaryRow(
          context,
          'Subtotal',
          '${subtotal.toStringAsFixed(2)} EGP',
        ),
        _buildSummaryRow(
          context,
          'Items',
          '$itemCount ${itemCount == 1 ? 'item' : 'items'}',
        ),
        _buildSummaryRow(
          context,
          ref.l((localizations) => localizations.deliveryFee),
          deliveryNotifier.formattedDeliveryFee,
        ),
        Divider(color: Theme.of(context).colorScheme.onSurface),
        _buildSummaryRow(
          context,
          ref.l((localizations) => localizations.totalAmount),
          '${totalAmount.toStringAsFixed(2)} EGP',
          isTotal: true,
        ),
      ],
    );
  }
}
