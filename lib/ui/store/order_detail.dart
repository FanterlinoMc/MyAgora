import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../Widgets/adaptive_appbar.dart';
import '../../Widgets/card.dart';
import '../../Widgets/text_styles.dart';

class OrderDetailPage extends ConsumerWidget {
  final String? orderId;
  const OrderDetailPage({super.key, this.orderId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AdaptiveAppBar(title: Text('Order #${orderId ?? ''}')),
      body: orderId == null || orderId!.isEmpty
          ? const Center(child: Text('Invalid order'))
          : StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collectionGroup('StoreOrders')
                  .where(FieldPath.documentId, isEqualTo: orderId)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return const Center(child: Text('Order not found'));
                }
                final doc = snapshot.data!.docs.first;
                final data = doc.data() as Map<String, dynamic>;
                final items = (data['items'] as List?) ?? [];
                return SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: CloudCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Order Number: ${data['orderNumber'] ?? orderId}',
                            style: headingMedium.copyWith(
                                color: Theme.of(context).colorScheme.onSurface)),
                        const SizedBox(height: 8),
                        Text('Status: ${data['orderStatus'] ?? 'Processing'}',
                            style: bodyLarge.copyWith(
                                color: Theme.of(context).colorScheme.onSurface)),
                        const Divider(height: 24),
                        Text('Items', style: headingSmall.copyWith(
                                color: Theme.of(context).colorScheme.onSurface)),
                        const SizedBox(height: 8),
                        for (final item in items)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            child: Row(
                              children: [
                                Expanded(child: Text('${item['name'] ?? ''}')),
                                Text('${item['price'] ?? ''} EGP'),
                              ],
                            ),
                          ),
                        const Divider(height: 24),
                        Text('Customer', style: headingSmall.copyWith(
                                color: Theme.of(context).colorScheme.onSurface)),
                        const SizedBox(height: 8),
                        Text('${data['userName'] ?? ''}'),
                        Text('${data['userPhone'] ?? ''}'),
                        Text('${data['useraddress'] ?? ''}'),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}
