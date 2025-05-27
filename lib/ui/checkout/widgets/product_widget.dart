import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:extended_image/extended_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' as intl;

import '../../../Widgets/text-styles.dart';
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
            final productPrice =
                value.docs.isNotEmpty ? value.docs[0]['price'] : 0.0;
            final formattedPrice =
                intl.NumberFormat.currency(symbol: '\$', decimalDigits: 2)
                    .format(productPrice);

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Card(
                  elevation: 2,
                  child: Padding(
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
                                width: 100,
                                height: 100,
                                child: ExtendedImage.network(
                                  value.docs[0]["photoUrl"],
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
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    value.docs[0]['name'],
                                    style: headingMedium,
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    value.docs[0]['description'] ??
                                        'No description available',
                                    style: bodySmall,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    formattedPrice,
                                    style: bodyLarge.copyWith(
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
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('TOTAL', style: headingMedium),
                    Text(formattedPrice, style: headingMedium),
                  ],
                ),
              ],
            );
          },
          error: (error, stackTrace) => Text('Error: $error'),
          loading: () => const CircularProgressIndicator(),
        );
      },

      // isActive: _currentStep == 0,
    );
  }
}
