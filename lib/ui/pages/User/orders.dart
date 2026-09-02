import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:myagoraz/Widgets/adaptive_appbar.dart';
import 'package:myagoraz/helpers/snackbar_helper.dart';
import 'package:myagoraz/helpers/streams_providers.dart';
import 'package:myagoraz/ui/Notification/commerce_ui.dart';

import '../../../Widgets/state_builders.dart';
import '../../../Widgets/text_styles.dart';
import '../../../helpers/localization_helper.dart';
import '../../../helpers/media_url_resolver.dart';
import '../../../l10n/app_localizations.dart';

class UserOrders extends ConsumerStatefulWidget {
  const UserOrders({super.key});

  @override
  ConsumerState<UserOrders> createState() => _UserOrdersState();
}

class _UserOrdersState extends ConsumerState<UserOrders> {
  int? _lastOrderCount;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    ref.listen<AsyncValue<QuerySnapshot<Map<String, dynamic>>>>(
      getUserOrders,
      (previous, next) {
        next.whenData((snapshot) {
          final count = snapshot.docs.length;
          if (_lastOrderCount != null && _lastOrderCount != count && mounted) {
            SnackBarHelper.info(context, l.updatedSuccessfully);
          }
          _lastOrderCount = count;
        });
      },
    );

    final ordersState = ref.watch(getUserOrders);

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AdaptiveAppBar(
        automaticallyImplyLeading: false,
        title: Text(
          ref.l((localizations) => localizations.myOrders),
          style: appBarTitle.copyWith(
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
      ),
      body: AsyncValueBuilder<QuerySnapshot<Map<String, dynamic>>>(
        value: ordersState,
        isEmpty: (value) => value.docs.isEmpty,
        empty: () => EmptyStateWidget(
          icon: Icons.receipt_long_outlined,
          title: ref.l((localizations) => localizations.noOrdersYet),
          message: ref.l(
            (localizations) => localizations.customerOrderHistoryHint,
          ),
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

              return OrderCard(
                orderNumber: _resolveOrderNumber(orderData),
                status: _resolveStatus(orderData),
                productName: _resolveProductName(orderData),
                storeName: _resolveStoreName(orderData),
                priceLabel: _resolvePriceLabel(orderData),
                address: _resolveAddress(orderData),
                imageUrl: _resolveImageUrl(orderData),
                primaryActionLabel: ref.l(
                  (localizations) => localizations.trackOrder,
                ),
                onPrimaryAction: () {
                  SnackBarHelper.info(context, l.orderTrackingComingSoon);
                },
                secondaryActionLabel: ref.l(
                  (localizations) => localizations.details,
                ),
                onSecondaryAction: () {
                  SnackBarHelper.info(context, l.orderDetailsComingSoon);
                },
              );
            },
          );
        },
        error: (err, stack) => EmptyStateWidget(
          icon: Icons.error_outline_rounded,
          title: l.unableToLoadOrders,
          message: err.toString(),
          actionLabel: ref.l((localizations) => localizations.tryAgain),
          onAction: () => ref.refresh(getUserOrders),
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
        'processing';
  }

  String _resolveProductName(Map<String, dynamic> orderData) {
    final l = AppLocalizations.of(context)!;
    final firstItem = _firstOrderItem(orderData);
    final productName = CommerceFallbacks.productName(
      orderData['name']?.toString() ??
          orderData['product_name']?.toString() ??
          firstItem?['product_name']?.toString() ??
          firstItem?['name']?.toString(),
      localizations: l,
    );
    final totalQuantity = _resolveQuantity(orderData);
    final itemCount = (orderData['item_count'] as num?)?.toInt() ??
        ((orderData['items_detail'] as List?)?.length ?? 0);
    final suffix = <String>[
      if (itemCount > 1) l.plusMoreItems(itemCount - 1),
      if (totalQuantity > 0) l.qtyShort(totalQuantity),
    ].join(' • ');
    return suffix.isEmpty ? productName : '$productName • $suffix';
  }

  String _resolveStoreName(Map<String, dynamic> orderData) {
    final l = AppLocalizations.of(context)!;
    final firstItem = _firstOrderItem(orderData);
    final storeName = CommerceFallbacks.storeName(
      orderData['store_name']?.toString() ??
          orderData['storeName']?.toString() ??
          orderData['store']?.toString() ??
          firstItem?['store_name']?.toString(),
      localizations: l,
    );
    final orderType = _resolveOrderType(orderData);
    return '$storeName • ${orderType == 'delivery' ? l.delivery : l.pickup}';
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
    final l = AppLocalizations.of(context)!;
    final rawValue = orderData['total_price'] ?? orderData['price'] ?? 0;
    final price = rawValue is num
        ? rawValue.toDouble()
        : double.tryParse(rawValue.toString()) ?? 0.0;
    return '${price.toStringAsFixed(2)} ${l.egp}';
  }

  String _resolveAddress(Map<String, dynamic> orderData) {
    final l = AppLocalizations.of(context)!;
    final address = CommerceFallbacks.address(
      orderData['delivery_address']?.toString() ??
          orderData['userAddress']?.toString() ??
          orderData['useraddress']?.toString() ??
          orderData['address']?.toString(),
      localizations: l,
    );
    final paymentMethod =
        _paymentMethodLabel(orderData['payment_method']?.toString());
    final createdAt = _resolveCreatedAt(orderData);
    final meta = [
      paymentMethod,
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

  String _paymentMethodLabel(String? rawValue) {
    final l = AppLocalizations.of(context)!;
    switch (rawValue?.trim().toLowerCase()) {
      case 'card':
        return l.card;
      case 'online':
        return l.online;
      case 'wallet':
        return l.wallet;
      case 'cash':
      case null:
      case '':
        return l.cash;
      default:
        return rawValue!;
    }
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
