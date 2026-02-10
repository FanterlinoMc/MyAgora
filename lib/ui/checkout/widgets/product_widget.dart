import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:extended_image/extended_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' as intl;

import '../../../Widgets/text_styles.dart';
import '../../../helpers/streams_providers.dart';

class ProductWidget extends StatelessWidget {
  const ProductWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer(
      builder: (context, ref, child) {
        final checkOut = ref.watch(getCheckOut);
        return checkOut.when(
          data: (QuerySnapshot value) {
            // Safely extract and convert price (handles both int and double from Firestore)
            final priceValue =
                value.docs.isNotEmpty ? value.docs[0]['price'] : 0;
            final productPrice = priceValue is int
                ? priceValue.toDouble()
                : (priceValue is double ? priceValue : 0.0);
            final formattedPrice =
                intl.NumberFormat.currency(symbol: 'EGP ', decimalDigits: 2)
                    .format(productPrice);

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: SizedBox(
                              width: 180,
                              height: 180,
                              child: ExtendedImage.network(
                                value.docs[0]['photoUrl'],
                                fit: BoxFit.cover,
                                loadStateChanged: (state) {
                                  if (state.extendedImageLoadState ==
                                      LoadState.loading) {
                                    return const Center(
                                      child: CircularProgressIndicator(),
                                    );
                                  }
                                  return null;
                                },
                              ),
                            ),
                          ),
                          const SizedBox(width: 15),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.spaceAround,
                              children: [
                                const SizedBox(height: 80),
                                Text(
                                  value.docs[0]['name'],
                                  style: headingMedium.copyWith(fontSize: 20),
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  value.docs[0]['description'] ??
                                      'No description available',
                                  style: bodySmall.copyWith(fontSize: 14),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  formattedPrice,
                                  style: bodyLarge.copyWith(
                                    fontSize: 20,
                                    color: Theme.of(context).primaryColor,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
          error: (error, stackTrace) => Text('Error: $error'),
          loading: () => const Center(child: CircularProgressIndicator()),
        );
      },

      // isActive: _currentStep == 0,
    );
  }
}
