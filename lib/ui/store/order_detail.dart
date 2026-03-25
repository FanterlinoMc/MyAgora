// import 'package:cloud_firestore/cloud_firestore.dart'; // DEPRECATED
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../Models/delivery_model.dart';
import '../../Widgets/adaptive_appbar.dart';
import '../../Widgets/card.dart';
import '../../Widgets/text_styles.dart';
import '../../helpers/streams_providers.dart';

class OrderDetailPage extends ConsumerWidget {
  final String? orderId;
  const OrderDetailPage({super.key, this.orderId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (orderId == null || orderId!.isEmpty) {
      return Scaffold(
        backgroundColor: Theme.of(context).colorScheme.surface,
        appBar: AdaptiveAppBar(
          title: Text(
            'Order Details',
            style: appBarTitle,
          ),
        ),
        body: _buildErrorState(context, 'Invalid order ID'),
      );
    }

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AdaptiveAppBar(
        title: Text(
          'Order #$orderId',
          style: appBarTitle,
        ),
      ),
      body: _buildOrderDetails(context, ref),
    );
  }

  Widget _buildErrorState(BuildContext context, String message) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.error_outline,
            size: 64,
            color: Theme.of(context).colorScheme.error,
          ),
          const SizedBox(height: 16),
          Text(
            message,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurface,
                ),
          ),
        ],
      ),
    );
  }

  Widget _buildOrderDetails(BuildContext context, WidgetRef ref) {
    final orderDetailAsync = ref.watch(orderDetailProvider(orderId!));

    return orderDetailAsync.when(
      data: (snapshot) {
        if (snapshot.isEmpty) {
          return _buildErrorState(context, 'No orders found');
        }

        final orderData =
            (snapshot.first as Map<String, dynamic>?) ?? <String, dynamic>{};

        // Parse the order data into DeliveryModel for type safety
        DeliveryModel? deliveryModel;
        try {
          deliveryModel =
              DeliveryModel.fromMap(_toLegacyDeliveryMap(orderData));
        } catch (e) {
          return _buildErrorState(context, 'Failed to parse order data: $e');
        }

        return SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildOrderHeader(context, deliveryModel),
              const SizedBox(height: 16),
              _buildOrderStatus(context, deliveryModel),
              const SizedBox(height: 16),
              _buildOrderItems(context, deliveryModel),
              const SizedBox(height: 16),
              _buildDeliveryInfo(context, deliveryModel),
              const SizedBox(height: 16),
              _buildOrderSummary(context, deliveryModel),

              // Debug section - remove in production
              // if (true) ...[
              // const SizedBox(height: 16),
              // _buildDebugInfo(context, deliveryModel),
              // ],
            ],
          ),
        );
      },
      loading: () => Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(height: 16),
            Text(
              'Loading order details...',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
            ),
          ],
        ),
      ),
      error: (error, stackTrace) => _buildErrorState(
        context,
        'Error loading order: $error',
      ),
    );
  }

  Map<String, dynamic> _toLegacyDeliveryMap(Map<String, dynamic> orderData) {
    final items = (orderData['items_detail'] as List? ?? const [])
        .whereType<Map>()
        .map((rawItem) {
      final item = Map<String, dynamic>.from(rawItem);
      return {
        'productId': item['product_id']?.toString() ?? '',
        'productName': item['product_name']?.toString() ??
            item['name']?.toString() ??
            'Product',
        'description': item['description']?.toString() ?? '',
        'price': (item['subtotal'] as num?)?.toDouble() ??
            (item['unit_price'] as num?)?.toDouble() ??
            0.0,
        'photoUrl': item['photo_url']?.toString() ?? '',
        'productType': item['product_type']?.toString() ?? '',
        'storeId': item['store_id']?.toString() ??
            orderData['store_id']?.toString() ??
            '',
        'storeName': item['store_name']?.toString() ??
            orderData['store_name']?.toString() ??
            'Store',
        'storephotoUrl': item['store_photo_url']?.toString() ??
            orderData['store_photo_url']?.toString() ??
            '',
        'storeLat': 0.0,
        'storeLng': 0.0,
      };
    }).toList();

    final firstItem =
        items.isNotEmpty ? items.first : const <String, dynamic>{};

    return {
      'name': orderData['product_name']?.toString() ??
          firstItem['productName']?.toString() ??
          'Product',
      'city': orderData['city']?.toString() ?? '',
      'store': orderData['store_name']?.toString() ??
          firstItem['storeName']?.toString() ??
          'Store',
      'description': orderData['notes']?.toString() ??
          firstItem['description']?.toString() ??
          '',
      'price': (orderData['total_price'] as num?)?.toDouble() ?? 0.0,
      'photoUrl': orderData['photo_url']?.toString() ??
          firstItem['photoUrl']?.toString() ??
          '',
      'storephotoUrl': orderData['store_photo_url']?.toString() ??
          firstItem['storephotoUrl']?.toString() ??
          '',
      'productType': firstItem['productType']?.toString() ??
          orderData['order_type']?.toString() ??
          '',
      'storeId': orderData['store_id']?.toString() ??
          firstItem['storeId']?.toString() ??
          '',
      'productId': firstItem['productId']?.toString() ?? '',
      'storeLat': 0.0,
      'storeLng': 0.0,
      'userName': orderData['customer_name']?.toString() ?? 'Customer',
      'userPhone': orderData['customer_phone']?.toString() ?? '',
      'useraddress': orderData['delivery_address']?.toString() ?? '',
      'userLat': 0.0,
      'userLgn': 0.0,
      'pickUp':
          (orderData['order_type']?.toString() ?? 'delivery') != 'delivery',
      'dropOff':
          (orderData['order_type']?.toString() ?? 'delivery') == 'delivery',
      'orderStatus': orderData['status']?.toString() ?? 'pending',
      'orderDate': orderData['created_at']?.toString() ??
          DateTime.now().toIso8601String(),
      'orderNumber': orderData['order_number']?.toString() ?? orderId ?? '',
      'isOrderPlaced': true,
      'items': items,
    };
  }

  Widget _buildOrderHeader(BuildContext context, DeliveryModel deliveryModel) {
    final orderNumber = deliveryModel.orderNumber;
    final orderDate = deliveryModel.orderDate;
    final formattedDate =
        '${orderDate.day}/${orderDate.month}/${orderDate.year} at ${orderDate.hour}:${orderDate.minute.toString().padLeft(2, '0')}';

    return CloudCard(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.receipt_long,
                  color: Theme.of(context).colorScheme.primary,
                  size: 24,
                ),
                const SizedBox(width: 8),
                Text(
                  'Order Details',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _buildInfoRow(context, 'Order Number', orderNumber),
            _buildInfoRow(context, 'Order Date', formattedDate),
          ],
        ),
      ),
    );
  }

  Widget _buildOrderStatus(BuildContext context, DeliveryModel deliveryModel) {
    final status = deliveryModel.orderStatus;
    final statusColor = _getStatusColor(context, status);

    return CloudCard(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: statusColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: statusColor, width: 1),
              ),
              child: Text(
                status.toUpperCase(),
                style: TextStyle(
                  color: statusColor,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Icon(
              _getStatusIcon(status),
              color: statusColor,
              size: 20,
            ),
            const SizedBox(width: 8),
            Text(
              _getStatusMessage(status),
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOrderItems(BuildContext context, DeliveryModel deliveryModel) {
    final items = deliveryModel.items ?? [];

    // Debug information

    if (items.isEmpty) {
      // Single product order - create a mock OrderItem from deliveryModel
      final singleItem = OrderItem(
        productId: deliveryModel.productId,
        productName: deliveryModel.name,
        description: deliveryModel.description,
        price: deliveryModel.price,
        photoUrl: deliveryModel.photoUrl,
        productType: deliveryModel.productType,
        storeId: deliveryModel.storeId,
        storeName: deliveryModel.store,
        storephotoUrl: deliveryModel.storephotoUrl,
        storeLat: deliveryModel.storeLat,
        storeLng: deliveryModel.storeLng,
      );

      return CloudCard(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.shopping_bag,
                    color: Theme.of(context).colorScheme.primary,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Product Details',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _buildProductItem(context, singleItem, 1),
            ],
          ),
        ),
      );
    } else {
      // Multiple items order - display all items
      return CloudCard(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.shopping_bag,
                    color: Theme.of(context).colorScheme.primary,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'All Products (${items.length} items)',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Display all items with enhanced information
              ...items.asMap().entries.map((entry) {
                final index = entry.key;
                final item = entry.value;
                return _buildProductItem(context, item, index + 1);
              }),

              const SizedBox(height: 12),
              _buildItemsSummary(context, items),
            ],
          ),
        ),
      );
    }
  }

  Widget _buildProductItem(
      BuildContext context, OrderItem item, int itemNumber) {
    final name = item.productName;
    final price = item.price;
    final photoUrl = item.photoUrl;
    final storeName = item.storeName;
    final productType = item.productType;
    final description = item.description;

    // Debug information for each item

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: Theme.of(context).colorScheme.outline.withOpacity(0.2),
        ),
      ),
      child: Row(
        children: [
          // Item number badge
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primary,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                '$itemNumber',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onPrimary,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          // Product image
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Container(
              width: 60,
              height: 60,
              color: Theme.of(context).colorScheme.outline.withOpacity(0.1),
              child: photoUrl.isNotEmpty
                  ? Image.network(
                      photoUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => Icon(
                        Icons.image_not_supported,
                        color: Theme.of(context).colorScheme.outline,
                      ),
                    )
                  : Icon(
                      Icons.shopping_bag,
                      color: Theme.of(context).colorScheme.outline,
                    ),
            ),
          ),
          const SizedBox(width: 12),
          // Product details
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(
                      Icons.store,
                      size: 14,
                      color: Theme.of(context).colorScheme.secondary,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        storeName,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: Theme.of(context).colorScheme.secondary,
                            ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                if (productType.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Icon(
                        Icons.category,
                        size: 12,
                        color: Theme.of(context).colorScheme.secondary,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        productType,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: Theme.of(context).colorScheme.secondary,
                              fontSize: 11,
                            ),
                      ),
                    ],
                  ),
                ],
                if (description.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    description,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.secondary,
                          fontSize: 11,
                        ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${price.toStringAsFixed(2)} EGP',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: Theme.of(context)
                            .colorScheme
                            .primary
                            .withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        'Qty: 1',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: Theme.of(context).colorScheme.primary,
                              fontWeight: FontWeight.w500,
                            ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDeliveryInfo(BuildContext context, DeliveryModel deliveryModel) {
    final userName = deliveryModel.userName;
    final userPhone = deliveryModel.userPhone;
    final userAddress = deliveryModel.useraddress;

    return CloudCard(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.local_shipping,
                  color: Theme.of(context).colorScheme.primary,
                  size: 24,
                ),
                const SizedBox(width: 8),
                Text(
                  'Delivery Information',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _buildInfoRow(context, 'Customer Name', userName),
            _buildInfoRow(context, 'Phone Number', userPhone),
            _buildInfoRow(context, 'Delivery Address', userAddress),
          ],
        ),
      ),
    );
  }

  Widget _buildItemsSummary(BuildContext context, List<OrderItem> items) {
    final subtotal = items.fold<double>(0.0, (sum, item) => sum + item.price);
    final itemCount = items.length;

    // Group items by store for better organization
    final storeGroups = <String, List<OrderItem>>{};
    for (final item in items) {
      storeGroups.putIfAbsent(item.storeName, () => []).add(item);
    }

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.primary.withOpacity(0.05),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: Theme.of(context).colorScheme.primary.withOpacity(0.2),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Items Summary ($itemCount items)',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
              ),
              Text(
                '${subtotal.toStringAsFixed(2)} EGP',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.primary,
                    ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Show breakdown by store if multiple stores
          if (storeGroups.length > 1) ...[
            Text(
              'From ${storeGroups.length} stores:',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.secondary,
                    fontWeight: FontWeight.w500,
                  ),
            ),
            const SizedBox(height: 4),
            ...storeGroups.entries.map((entry) {
              final storeName = entry.key;
              final storeItems = entry.value;
              final storeTotal =
                  storeItems.fold<double>(0.0, (sum, item) => sum + item.price);

              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '• $storeName (${storeItems.length} items)',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Theme.of(context).colorScheme.onSurface,
                          ),
                    ),
                    Text(
                      '${storeTotal.toStringAsFixed(2)} EGP',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Theme.of(context).colorScheme.primary,
                            fontWeight: FontWeight.w500,
                          ),
                    ),
                  ],
                ),
              );
            }),
          ] else ...[
            // Single store
            Text(
              'All items from ${storeGroups.keys.first}',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.secondary,
                  ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildOrderSummary(BuildContext context, DeliveryModel deliveryModel) {
    final items = deliveryModel.items ?? [];
    final subtotal = items.isEmpty
        ? deliveryModel.price
        : items.fold<double>(0.0, (sum, item) => sum + item.price);

    // Calculate delivery fee (you can modify this logic based on your requirements)
    final deliveryFee = 0.0; // For now, no delivery fee
    final totalPrice = subtotal + deliveryFee;

    return CloudCard(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.receipt,
                  color: Theme.of(context).colorScheme.primary,
                  size: 24,
                ),
                const SizedBox(width: 8),
                Text(
                  'Order Summary',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Subtotal
            _buildSummaryRow(
              context,
              items.isEmpty
                  ? 'Product Price'
                  : 'Subtotal (${items.length} items)',
              subtotal,
            ),
            const SizedBox(height: 8),

            // Delivery Fee
            if (deliveryFee > 0) ...[
              _buildSummaryRow(context, 'Delivery Fee', deliveryFee,
                  isSecondary: true),
              const SizedBox(height: 8),
            ],

            // Divider
            const Divider(),
            const SizedBox(height: 8),

            // Total Amount
            _buildSummaryRow(
              context,
              'Total Amount',
              totalPrice,
              isTotal: true,
            ),

            // Additional info for multiple items
            if (items.isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.info_outline,
                      size: 16,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'This order contains ${items.length} different products',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: Theme.of(context).colorScheme.primary,
                              fontWeight: FontWeight.w500,
                            ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryRow(BuildContext context, String label, double amount,
      {bool isSecondary = false, bool isTotal = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontWeight: isTotal ? FontWeight.bold : FontWeight.w500,
                color: isSecondary
                    ? Theme.of(context).colorScheme.secondary
                    : Theme.of(context).colorScheme.onSurface,
              ),
        ),
        Text(
          '${amount.toStringAsFixed(2)} EGP',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontWeight: isTotal ? FontWeight.bold : FontWeight.w600,
                color: isTotal
                    ? Theme.of(context).colorScheme.primary
                    : Theme.of(context).colorScheme.onSurface,
              ),
        ),
      ],
    );
  }

  Widget _buildDebugInfo(BuildContext context, DeliveryModel deliveryModel) {
    return CloudCard(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.bug_report,
                  color: Theme.of(context).colorScheme.error,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Text(
                  'Debug Information',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).colorScheme.error,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _buildInfoRow(context, 'Order Number', deliveryModel.orderNumber),
            _buildInfoRow(context, 'Is Multi Product',
                deliveryModel.isMultiProduct.toString()),
            _buildInfoRow(
                context, 'Items Count', '${deliveryModel.items?.length ?? 0}'),
            _buildInfoRow(context, 'Total Price', '${deliveryModel.price}'),
            _buildInfoRow(
                context, 'Store IDs', deliveryModel.storeIds.join(', ')),
            if (deliveryModel.items != null &&
                deliveryModel.items!.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                'Items Details:',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
              ),
              const SizedBox(height: 4),
              ...deliveryModel.items!.asMap().entries.map((entry) {
                final index = entry.key;
                final item = entry.value;
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Text(
                    '${index + 1}. ${item.productName} - ${item.price} EGP (${item.storeName})',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                  ),
                );
              }),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(BuildContext context, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              '$label:',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w500,
                    color: Theme.of(context).colorScheme.secondary,
                  ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
            ),
          ),
        ],
      ),
    );
  }

  Color _getStatusColor(BuildContext context, String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return Colors.orange;
      case 'confirmed':
        return Colors.blue;
      case 'shipped':
        return Colors.purple;
      case 'delivered':
        return Colors.green;
      case 'cancelled':
        return Colors.red;
      default:
        return Theme.of(context).colorScheme.secondary;
    }
  }

  IconData _getStatusIcon(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return Icons.schedule;
      case 'confirmed':
        return Icons.check_circle_outline;
      case 'shipped':
        return Icons.local_shipping;
      case 'delivered':
        return Icons.done_all;
      case 'cancelled':
        return Icons.cancel;
      default:
        return Icons.help_outline;
    }
  }

  String _getStatusMessage(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return 'Your order is being processed';
      case 'confirmed':
        return 'Your order has been confirmed';
      case 'shipped':
        return 'Your order is on the way';
      case 'delivered':
        return 'Your order has been delivered';
      case 'cancelled':
        return 'Your order has been cancelled';
      default:
        return 'Order status unknown';
    }
  }
}
