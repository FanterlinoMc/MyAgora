import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:myagoraz/Widgets/adaptive_appbar.dart';
import 'package:myagoraz/helpers/snackbar_helper.dart';
import 'package:myagoraz/helpers/streams_providers.dart';
import 'package:myagoraz/ui/Notification/commerce_ui.dart';

import '../../Widgets/state_builders.dart';
import '../../Widgets/text_styles.dart';
import '../../helpers/localization_helper.dart';
import '../../helpers/media_url_resolver.dart';

class OrderPage extends ConsumerStatefulWidget {
  const OrderPage({super.key});

  @override
  ConsumerState<OrderPage> createState() => _OrderPageState();
}

class _OrderPageState extends ConsumerState<OrderPage> {
  int? _lastOrderCount;

  @override
  Widget build(BuildContext context) {
    ref.listen<AsyncValue<QuerySnapshot<Map<String, dynamic>>>>(
      getStoreOrders,
      (previous, next) {
        next.whenData((snapshot) {
          final count = snapshot.docs.length;
          if (_lastOrderCount != null && _lastOrderCount != count && mounted) {
            SnackBarHelper.info(context, 'Updated successfully');
          }
          _lastOrderCount = count;
        });
      },
    );

    final orders = ref.watch(getStoreOrders);

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AdaptiveAppBar(
        title: Text(
          ref.l((localizations) => localizations.myOrders ?? 'My Orders'),
          style: appBarTitle.copyWith(
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
      ),
      body: AsyncValueBuilder<QuerySnapshot<Map<String, dynamic>>>(
        value: orders,
        isEmpty: (value) => value.docs.isEmpty,
        empty: () => EmptyStateWidget(
          icon: Icons.inventory_2_outlined,
          title: ref.l((localizations) => localizations.noOrdersYet),
          message: ref.l((localizations) => localizations.storeNoOrdersHint),
        ),
        loading: () => const Padding(
          padding: EdgeInsets.all(16),
          child: LoadingSkeleton.list(itemCount: 4),
        ),
        data: (value) {
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: value.docs.length,
            separatorBuilder: (_, __) => const SizedBox(height: 16),
            itemBuilder: (context, index) {
              final orderData =
                  (value.docs[index].data() as Map<String, dynamic>?) ??
                      <String, dynamic>{};
              final orderId = orderData['id']?.toString() ?? '';

              return OrderCard(
                orderNumber: _resolveOrderNumber(orderData),
                status: _resolveStatus(orderData),
                productName: _resolveProductName(orderData),
                storeName: _resolveStoreName(orderData),
                priceLabel: _resolvePriceLabel(orderData),
                address: _resolveAddress(orderData),
                imageUrl: _resolveImageUrl(orderData),
                primaryActionLabel: ref.l(
                  (localizations) => localizations.trackOrder ?? 'Track Order',
                ),
                onPrimaryAction: () {
                  SnackBarHelper.info(context, 'Order tracking coming soon');
                },
                secondaryActionLabel: ref.l(
                  (localizations) => localizations.details ?? 'Details',
                ),
                onSecondaryAction: () {
                  if (orderId.isEmpty) {
                    SnackBarHelper.warning(
                      context,
                      'Order details are not available yet',
                    );
                    return;
                  }

                  context.push('/OrderDetail', extra: orderId);
                },
              );
            },
          );
        },
        error: (err, stack) => EmptyStateWidget(
          icon: Icons.error_outline_rounded,
          title: 'Unable to load orders',
          message: err.toString(),
          actionLabel: ref.l((localizations) => localizations.tryAgain),
          onAction: () => ref.refresh(getStoreOrders),
        ),
      ),
    );
  }

  Map<String, dynamic>? _firstOrderItem(Map<String, dynamic> orderData) {
    final rawItems = orderData['items_detail'] ?? orderData['items'];
    if (rawItems is List && rawItems.isNotEmpty && rawItems.first is Map) {
      return Map<String, dynamic>.from(rawItems.first as Map);
    }
    return null;
  }

  String _resolveOrderNumber(Map<String, dynamic> orderData) {
    return orderData['order_number']?.toString() ??
        orderData['orderNumber']?.toString() ??
        orderData['id']?.toString() ??
        '';
  }

  String _resolveStatus(Map<String, dynamic> orderData) {
    return orderData['status']?.toString() ??
        orderData['orderStatus']?.toString() ??
        'pending';
  }

  String _resolveProductName(Map<String, dynamic> orderData) {
    final firstItem = _firstOrderItem(orderData);
    final productName = CommerceFallbacks.productName(
      orderData['name']?.toString() ??
          orderData['product_name']?.toString() ??
          firstItem?['product_name']?.toString() ??
          firstItem?['name']?.toString(),
    );
    final totalQuantity = _resolveQuantity(orderData);
    final itemCount = (orderData['item_count'] as num?)?.toInt() ??
        ((orderData['items_detail'] as List?)?.length ?? 0);
    final suffix = <String>[
      if (itemCount > 1) '+${itemCount - 1} more',
      if (totalQuantity > 0) 'Qty $totalQuantity',
    ].join(' • ');
    return suffix.isEmpty ? productName : '$productName • $suffix';
  }

  String _resolveStoreName(Map<String, dynamic> orderData) {
    final customerName = orderData['customer_name']?.toString() ??
        orderData['userName']?.toString() ??
        'Customer';
    final orderType = _resolveOrderType(orderData);
    return '$customerName • ${orderType == 'delivery' ? 'Delivery' : 'Pickup'}';
  }

  String _resolveImageUrl(Map<String, dynamic> orderData) {
    final firstItem = _firstOrderItem(orderData);
    return resolveMediaUrl(
      orderData['photo_url']?.toString() ??
          orderData['photoUrl']?.toString() ??
          firstItem?['photo_url']?.toString() ??
          firstItem?['photoUrl']?.toString() ??
          '',
      bucketCandidates: productImageBuckets,
    );
  }

  String _resolvePriceLabel(Map<String, dynamic> orderData) {
    final rawValue = orderData['total_price'] ?? orderData['price'] ?? 0;
    final price = rawValue is num
        ? rawValue.toDouble()
        : double.tryParse(rawValue.toString()) ?? 0.0;
    return '${price.toStringAsFixed(2)} EGP';
  }

  String _resolveAddress(Map<String, dynamic> orderData) {
    final address = CommerceFallbacks.address(
      orderData['delivery_address']?.toString() ??
          orderData['useraddress']?.toString() ??
          orderData['userAddress']?.toString() ??
          orderData['address']?.toString(),
    );
    final paymentMethod = orderData['payment_method']?.toString() ?? 'cash';
    final createdAt = _resolveCreatedAt(orderData);
    final meta = [
      paymentMethod.toUpperCase(),
      if (createdAt != null) _formatOrderDate(createdAt),
    ].join(' • ');
    return meta.isEmpty ? address : '$address\n$meta';
  }

  int _resolveQuantity(Map<String, dynamic> orderData) {
    final totalQuantity = orderData['total_quantity'];
    if (totalQuantity is num) {
      return totalQuantity.toInt();
    }

    final firstItem = _firstOrderItem(orderData);
    return (firstItem?['quantity'] as num?)?.toInt() ?? 0;
  }

  String _resolveOrderType(Map<String, dynamic> orderData) {
    return orderData['order_type']?.toString().toLowerCase() ?? 'delivery';
  }

  DateTime? _resolveCreatedAt(Map<String, dynamic> orderData) {
    final raw = orderData['created_at']?.toString();
    return raw == null ? null : DateTime.tryParse(raw);
  }

  String _formatOrderDate(DateTime dateTime) {
    final local = dateTime.toLocal();
    return '${local.day}/${local.month}/${local.year} ${local.hour}:${local.minute.toString().padLeft(2, '0')}';
  }
}
