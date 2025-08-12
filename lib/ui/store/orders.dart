import 'package:clowdstores/Widgets/adaptive_appbar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../Widgets/card.dart';
import '../../Widgets/text_styles.dart';
import '../../helpers/localization_helper.dart';
import '../../helpers/streams_providers.dart';

class OrderPage extends ConsumerWidget {
  const OrderPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AdaptiveAppBar(
        title: Text(
            ref.l((localizations) => localizations.myOrders ?? 'My Orders'),
            style: appBarTitle),
      ),
      body: Consumer(
        builder: (context, ref, child) {
          final orders = ref.watch(getStoreOrders);
          return orders.when(
            data: (value) {
              if (value.docs.isEmpty) {
                return Center(
                  child: Text(
                    ref.l((localizations) =>
                        localizations.noOrdersYet ?? 'No orders yet'),
                    style: bodyLarge,
                  ),
                );
              }
              return ListView.builder(
                itemCount: value.docs.length,
                itemBuilder: (context, index) {
                  final order = value.docs[index];
                  final orderStatus = order['orderStatus'] ?? 'Processing';
                  final screenWidth = MediaQuery.of(context).size.width;
                  final isMobile = screenWidth < 600;
                  // final orderDate =
                  // order['orderDate']?.toDate() ?? DateTime.now().toString();

                  return Center(
                    child: CloudCard(
                      // height: double.infinity,
                      // width: isMobile ? double.infinity : 600,
                      // margin:
                      //  const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Order header with status
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Theme.of(context)
                                  .primaryColor
                                  .withValues(alpha: 0.1),
                              borderRadius: const BorderRadius.only(
                                topLeft: Radius.circular(4),
                                topRight: Radius.circular(4),
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  '${ref.l((localizations) => localizations.order ?? 'Order')} #${order['orderNumber'] ?? 'N/A'}',
                                  style: bodyMedium.copyWith(
                                      fontWeight: FontWeight.bold),
                                ),
                                _buildStatusChip(orderStatus),
                              ],
                            ),
                          ),

                          // Order details
                          Padding(
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Product info
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    if (order['photoUrl'] != null)
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(8),
                                        child: Image.network(
                                          order['photoUrl'],
                                          width: 80,
                                          height: 80,
                                          fit: BoxFit.cover,
                                          errorBuilder: (_, __, ___) =>
                                              Container(
                                            width: 80,
                                            height: 80,
                                            color: Colors.grey[200],
                                            child: const Icon(
                                                Icons.image_not_supported),
                                          ),
                                        ),
                                      ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(order['name'], style: cardTitle),
                                          const SizedBox(height: 4),
                                          Text(
                                            '${ref.l((localizations) => localizations.from ?? 'From')}: ${order['store']}',
                                            style: bodyMedium,
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            '${order['price']} EGP',
                                            style: headingMedium.copyWith(
                                              color: Theme.of(context)
                                                  .primaryColor,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const Divider(height: 24),

                                // Delivery info
                                _buildInfoRow(
                                  '${ref.l((localizations) => localizations.deliveryTo ?? 'Delivery To')}:',
                                  '${order['userName']}\n${order['userPhone']}\n${order['useraddress']}',
                                ),
                                const SizedBox(height: 12),
                                // _buildInfoRow(
                                // 'Order Date:',
                                // _formatDate(orderDate),
                                //),
                              ],
                            ),
                          ),

                          // Action buttons
                          Padding(
                            padding: const EdgeInsets.all(12),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                TextButton.icon(
                                  onPressed: () {
                                    // TODO: Implement order tracking
                                  },
                                  icon: const Icon(Icons.location_on_outlined),
                                  label: Text(ref.l((localizations) =>
                                      localizations.trackOrder ??
                                      'Track Order')),
                                ),
                                const SizedBox(width: 8),
                                TextButton.icon(
                                  onPressed: () {
                                    // TODO: Implement order details
                                  },
                                  icon: const Icon(Icons.receipt_long),
                                  label: Text(ref.l((localizations) =>
                                      localizations.details ?? 'Details')),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, __) => Center(
              child: Text(
                'Error loading orders',
                style: bodyLarge.copyWith(color: Colors.red),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildStatusChip(String status) {
    Color chipColor;
    IconData iconData;

    switch (status.toLowerCase()) {
      case 'pending':
        chipColor = Colors.orange;
        iconData = Icons.pending_outlined;
        break;
      case 'confirmed':
        chipColor = Colors.blue;
        iconData = Icons.check_circle_outline;
        break;
      case 'delivered':
        chipColor = Colors.green;
        iconData = Icons.done_all;
        break;
      case 'cancelled':
        chipColor = Colors.red;
        iconData = Icons.cancel_outlined;
        break;
      default:
        chipColor = Colors.grey;
        iconData = Icons.info_outline;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: chipColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: chipColor),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(iconData, size: 16, color: chipColor),
          const SizedBox(width: 4),
          Text(
            status,
            style: bodyMedium.copyWith(color: chipColor),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: bodyMedium.copyWith(color: Colors.grey[600])),
        const SizedBox(height: 4),
        Text(value, style: bodyLarge),
      ],
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year} at ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
  }
}
