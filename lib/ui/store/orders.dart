import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../Widgets/text-styles.dart';
import '../../helpers/streams_providers.dart';

class OrderPage extends StatelessWidget {
  const OrderPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("My Orders", style: appBarTitle),
        backgroundColor: appBarColor,
      ),
      body: Consumer(
        builder: (context, ref, child) {
          final orders = ref.watch(getUserOrders);
          return orders.when(
            data: (value) {
              if (value.docs.isEmpty) {
                return Center(
                  child: Text(
                    'No orders yet',
                    style: bodyLarge,
                  ),
                );
              }
              return ListView.builder(
                itemCount: value.docs.length,
                itemBuilder: (context, index) {
                  return Card(
                    margin: const EdgeInsets.all(8),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            value.docs[index]["productName"],
                            style: cardTitle,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Store: ${value.docs[index]["storeName"]}',
                            style: bodyMedium,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Price: ${value.docs[index]["price"]}',
                            style: bodyLarge.copyWith(
                              color: appBarColor,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Status: ${value.docs[index]["status"] ?? "Processing"}',
                            style: labelStyle,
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
}
