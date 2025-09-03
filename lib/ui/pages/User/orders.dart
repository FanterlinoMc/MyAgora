import 'package:clowdstores/Widgets/adaptive_appbar.dart';
import 'package:clowdstores/helpers/streams_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../Widgets/text_styles.dart';
import '../../../helpers/localization_helper.dart';

class UserOrders extends ConsumerWidget {
  const UserOrders({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AdaptiveAppBar(
        title: Text(
            ref.l((localizations) => localizations.myOrders ?? 'My Orders'),
            style: appBarTitle.copyWith(
                color: Theme.of(context).colorScheme.onSurface)),
      ),
      body: Consumer(
        builder: (context, ref, child) {
          final orders = ref.watch(getUserOrders);
          return orders.when(
            data: (value) {
              if (value.docs.isEmpty) {
                return Center(
                  child: Text(
                    ref.l((localizations) =>
                        localizations.noOrdersYet ?? 'No orders yet'),
                    style: bodyLarge.copyWith(
                        color: Theme.of(context).colorScheme.onSurface),
                  ),
                );
              }
              return ListView.builder(
                itemCount: value.docs.length,
                itemBuilder: (context, index) {
                  final order = value.docs[index];
                  final orderData = (order.data() as Map<String, dynamic>?) ??
                      <String, dynamic>{};
                  final orderStatus = orderData['orderStatus'] ?? 'Processing';
                  // final orderDate =
                  // order['orderDate']?.toDate() ?? DateTime.now().toString();

                  return Card(
                    elevation: 3,
                    margin:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Order header with status
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Theme.of(context)
                                .colorScheme
                                .primary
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
                                '${ref.l((localizations) => localizations.order ?? 'Order')} #${orderData['orderNumber'] ?? 'N/A'}',
                                style: bodyMedium.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurface),
                              ),
                              _buildStatusChip(orderStatus, context),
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
                                  if (orderData['photoUrl'] != null)
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(8),
                                      child: Image.network(
                                        orderData['photoUrl'] ?? '',
                                        width: 80,
                                        height: 80,
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, __, ___) => Container(
                                          width: 80,
                                          height: 80,
                                          color: Theme.of(context)
                                              .colorScheme
                                              .onSurface
                                              .withValues(alpha: 0.1),
                                          child: Icon(Icons.image_not_supported,
                                              color: Theme.of(context)
                                                  .colorScheme
                                                  .onSurface),
                                        ),
                                      ),
                                    ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                            orderData['name'] ??
                                                'Unknown Product',
                                            style: cardTitle.copyWith(
                                                color: Theme.of(context)
                                                    .colorScheme
                                                    .onSurface)),
                                        const SizedBox(height: 4),
                                        Text(
                                          '${ref.l((localizations) => localizations.from ?? 'From')}: ${orderData['store'] ?? 'Unknown Store'}',
                                          style: bodyMedium.copyWith(
                                              color: Theme.of(context)
                                                  .colorScheme
                                                  .onSurface),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          '${orderData['price'] ?? '0'} EGP',
                                          style: headingMedium.copyWith(
                                            color: Theme.of(context)
                                                .colorScheme
                                                .primary,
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
                                ref.l((localizations) =>
                                    localizations.deliveryTo ?? 'Delivery To'),
                                '${orderData['userName'] ?? 'Unknown'}\n${orderData['userPhone'] ?? 'No phone'}\n${orderData['userAddress'] ?? orderData['address'] ?? 'No address provided'}',
                                context,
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
                                  // Navigate to order tracking placeholder
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                        content: Text(
                                            'Order tracking coming soon',
                                            style: bodySmall.copyWith(
                                                color: Theme.of(context)
                                                    .colorScheme
                                                    .onSurface))),
                                  );
                                },
                                icon: const Icon(Icons.location_on_outlined),
                                label: Text(ref.l((localizations) =>
                                    localizations.trackOrder ?? 'Track Order')),
                              ),
                              const SizedBox(width: 8),
                              TextButton.icon(
                                onPressed: () {
                                  // Navigate to order details placeholder
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                        content: Text(
                                            'Order details coming soon',
                                            style: bodySmall.copyWith(
                                                color: Theme.of(context)
                                                    .colorScheme
                                                    .onSurface))),
                                  );
                                },
                                icon: const Icon(Icons.receipt_long),
                                label: Text(
                                  ref.l(
                                    (localizations) =>
                                        localizations.details ?? 'Details',
                                  ),
                                  style: bodySmall.copyWith(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurface),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              );
            },
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, __) => Center(
              child: Text(
                'Error loading orders',
                style: bodyLarge.copyWith(
                    color: Theme.of(context).colorScheme.onSurface),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildStatusChip(String status, BuildContext context) {
    Color chipColor;
    IconData iconData;

    switch (status.toLowerCase()) {
      case 'pending':
        chipColor = Theme.of(context).colorScheme.primary;
        iconData = Icons.pending_outlined;
        break;
      case 'confirmed':
        chipColor = Theme.of(context).colorScheme.primary;
        iconData = Icons.check_circle_outline;
        break;
      case 'delivered':
        chipColor = Theme.of(context).colorScheme.primary;
        iconData = Icons.done_all;
        break;
      case 'cancelled':
        chipColor = Theme.of(context).colorScheme.error;
        iconData = Icons.cancel_outlined;
        break;
      default:
        chipColor = Theme.of(context).colorScheme.onSurface;
        iconData = Icons.info_outline;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: chipColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: chipColor.withValues(alpha: 0.5)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(iconData, size: 16, color: chipColor.withValues(alpha: 0.5)),
          const SizedBox(width: 4),
          Text(
            status,
            style: bodyMedium.copyWith(
                color: Theme.of(context).colorScheme.onSurface),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value, BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: bodyMedium.copyWith(
                color: Theme.of(context).colorScheme.onSurface)),
        const SizedBox(height: 4),
        Text(value,
            style: bodyLarge.copyWith(
                color: Theme.of(context).colorScheme.onSurface)),
      ],
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year} at ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
  }
}
