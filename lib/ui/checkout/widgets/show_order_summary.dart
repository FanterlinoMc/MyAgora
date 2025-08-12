import 'package:clowdstores/Widgets/text_styles.dart';
import 'package:clowdstores/helpers/streams_providers.dart';
import 'package:clowdstores/providers/delivery_fee.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../helpers/app_logger.dart';

class ShowOrderSummary extends ConsumerWidget {
  const ShowOrderSummary({super.key});

  Widget _buildSummaryRow(String label, String value, {bool isTotal = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: isTotal ? headingMedium : bodyMedium),
          Text(
            value,
            style: isTotal ? headingMedium : bodyLarge,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final deliveryNotifier = ref.watch(deliveryFeeProvider);
    final checkoutData = ref.watch(getCheckOut);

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
              Text('Order Summary', style: headingMedium),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      checkoutData.when(
                        data: (value) {
                          final totalAmount = value.docs[0]['price'] +
                              deliveryNotifier.deliveryFee;
                          return Column(
                            children: [
                              _buildSummaryRow('Product Price',
                                  '${value.docs[0]['price'].toStringAsFixed(2)} EGP'),
                              _buildSummaryRow('Delivery Fee',
                                  deliveryNotifier.formattedDeliveryFee),
                              const Divider(),
                              _buildSummaryRow(
                                'Total Amount',
                                '${totalAmount.toStringAsFixed(2)} EGP',
                                isTotal: true,
                              ),
                            ],
                          );
                        },
                        loading: () => const CircularProgressIndicator(),
                        error: (_, __) =>
                            const Text('Error loading product price'),
                      ),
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
                child: const Text('PROCEED TO CONFIRM'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}


