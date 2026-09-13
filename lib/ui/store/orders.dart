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
import '../../l10n/app_localizations.dart';
import '../../providers/supabase_auth_providers.dart'
    show currentUserIdProvider;
import 'components/order_fulfilment.dart';

class OrderPage extends ConsumerStatefulWidget {
  const OrderPage({super.key});

  @override
  ConsumerState<OrderPage> createState() => _OrderPageState();
}

class _OrderPageState extends ConsumerState<OrderPage> {
  int? _lastOrderCount;

  /// Orders with a status write in flight. [OrderCard]'s primary callback is
  /// non-nullable, so the button cannot be disabled while it writes; this
  /// guard is what stops a double tap writing twice.
  final Set<String> _busyOrderIds = <String>{};

  /// Advances one order a single rung, through the same writer 3c's queue and
  /// `/OrderDetail` use. `applyStoreOrderStatus` shows its own success and
  /// failure snackbars and invalidates `getStoreOrders`, so nothing is added
  /// here. It is handed the page's context, not the list item's, because the
  /// realtime stream can rebuild the row out from under an in-flight write.
  Future<void> _advance(StoreOrderTarget target, String status) async {
    if (_busyOrderIds.contains(target.orderId)) return;
    _busyOrderIds.add(target.orderId);
    try {
      await applyStoreOrderStatus(
        context: context,
        ref: ref,
        target: target,
        status: status,
      );
    } finally {
      _busyOrderIds.remove(target.orderId);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AsyncValue<QuerySnapshot<Map<String, dynamic>>>>(
      getStoreOrders,
      (previous, next) {
        next.whenData((snapshot) {
          final count = snapshot.docs.length;
          if (_lastOrderCount != null && _lastOrderCount != count && mounted) {
            SnackBarHelper.info(
              context,
              ref.l((localizations) => localizations.updatedSuccessfully),
            );
          }
          _lastOrderCount = count;
        });
      },
    );

    final orders = ref.watch(getStoreOrders);

    // The status control is the owner's, and only the owner's — the rule
    // `/OrderDetail` sets. `getStoreOrders` lists the store
    // `resolvedProfileStoreProvider` resolves, which can be a store this
    // account is merely viewing (a cached or selected id wins over the
    // signed-in user). So ownership is read off that same store — the source
    // the rows came from — rather than off a second store lookup that could
    // pick a different store for a multi-store owner.
    final listedStore = ref.watch(resolvedProfileStoreProvider).valueOrNull;
    final currentUserId = ref.watch(currentUserIdProvider);
    final manageableStoreId = (listedStore != null &&
            currentUserId != null &&
            currentUserId.isNotEmpty &&
            listedStore.ownerId == currentUserId)
        ? listedStore.id
        : null;

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AdaptiveAppBar(
        title: Text(
          ref.l((localizations) => localizations.fixBStoreOrdersTitle),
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
              final l10n = AppLocalizations.of(context)!;

              void openDetails() {
                if (orderId.isEmpty) {
                  SnackBarHelper.warning(
                    context,
                    ref.l(
                      (localizations) =>
                          localizations.orderInformationIsMissing,
                    ),
                  );
                  return;
                }

                context.push('/OrderDetail', extra: orderId);
              }

              // The primary button used to read "Track Order" and open a
              // "coming soon" snackbar; tracking is banned from copy (M-15).
              // It is now the order's next status rung from
              // `order_fulfilment.dart` — "Mark as confirmed", "Mark as
              // preparing", … — written through `applyStoreOrderStatus`.
              // Cancel is deliberately not offered on a list card; it lives on
              // `/OrderDetail` behind its confirmation dialog.
              final target = StoreOrderTarget.fromRow(orderData);
              final canManage = target.orderId.isNotEmpty &&
                  target.storeId.isNotEmpty &&
                  manageableStoreId != null &&
                  manageableStoreId == target.storeId;
              final nextStatus = canManage
                  ? storeOrderNextStatus(target.status, target.type)
                  : null;

              return OrderCard(
                orderNumber: _resolveOrderNumber(orderData),
                status: _resolveStatus(orderData),
                productName: _resolveProductName(l10n, orderData),
                storeName: _resolveStoreName(l10n, orderData),
                priceLabel: _resolvePriceLabel(l10n, orderData),
                address: _resolveAddress(l10n, orderData),
                imageUrl: _resolveImageUrl(orderData),
                // `OrderCard` requires a primary action. When there is no
                // step to take — a finished or cancelled order, or an account
                // that does not own the store — it opens the order instead of
                // rendering a control that does nothing.
                primaryActionLabel: nextStatus != null
                    ? storeOrderActionLabel(l10n, nextStatus, target.type)
                    : ref.l(
                        (localizations) => localizations.ordersDetailsTitle,
                      ),
                onPrimaryAction: nextStatus != null
                    ? () => _advance(target, nextStatus)
                    : openDetails,
                secondaryActionLabel: ref.l(
                  (localizations) => localizations.details,
                ),
                onSecondaryAction: openDetails,
              );
            },
          );
        },
        error: (err, stack) => EmptyStateWidget(
          icon: Icons.error_outline_rounded,
          title: ref.l((localizations) => localizations.unableToLoadOrders),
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

  String _resolveProductName(
    AppLocalizations l10n,
    Map<String, dynamic> orderData,
  ) {
    final firstItem = _firstOrderItem(orderData);
    final productName = CommerceFallbacks.productName(
      orderData['name']?.toString() ??
          orderData['product_name']?.toString() ??
          firstItem?['product_name']?.toString() ??
          firstItem?['name']?.toString(),
      localizations: l10n,
    );
    final totalQuantity = _resolveQuantity(orderData);
    final itemCount = (orderData['item_count'] as num?)?.toInt() ??
        ((orderData['items_detail'] as List?)?.length ?? 0);
    final suffix = <String>[
      if (itemCount > 1) l10n.plusMoreItems(itemCount - 1),
      if (totalQuantity > 0) l10n.qtyShort(totalQuantity),
    ].join(' • ');
    return suffix.isEmpty ? productName : '$productName • $suffix';
  }

  String _resolveStoreName(
    AppLocalizations l10n,
    Map<String, dynamic> orderData,
  ) {
    final customerName = orderData['customer_name']?.toString() ??
        orderData['userName']?.toString() ??
        l10n.customer;
    final orderType = _resolveOrderType(orderData);
    return '$customerName • ${orderType == 'delivery' ? l10n.delivery : l10n.pickup}';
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

  String _resolvePriceLabel(
    AppLocalizations l10n,
    Map<String, dynamic> orderData,
  ) {
    final rawValue = orderData['total_price'] ?? orderData['price'] ?? 0;
    final price = rawValue is num
        ? rawValue.toDouble()
        : double.tryParse(rawValue.toString()) ?? 0.0;
    return '${price.toStringAsFixed(2)} ${l10n.egp}';
  }

  String _resolveAddress(
    AppLocalizations l10n,
    Map<String, dynamic> orderData,
  ) {
    final address = CommerceFallbacks.address(
      orderData['delivery_address']?.toString() ??
          orderData['useraddress']?.toString() ??
          orderData['userAddress']?.toString() ??
          orderData['address']?.toString(),
      localizations: l10n,
    );
    final paymentMethod = orderData['payment_method']?.toString() ?? 'cash';
    final createdAt = _resolveCreatedAt(orderData);
    // The stored token is English ('cash', 'card'); print it in the reader's
    // language, and any other method as stored.
    final paymentLabel = switch (paymentMethod.toLowerCase()) {
      'cash' => l10n.cash,
      'card' => l10n.card,
      _ => paymentMethod.toUpperCase(),
    };
    final meta = [
      paymentLabel,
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
