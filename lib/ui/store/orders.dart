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
import '../pages/User/orders_data.dart'
    show ShopperOrder, orderPlacedLabel, orderPriceNumerals;
import '../pages/User/orders_sections.dart'
    show OrderMoney, orderProductNameLabel, orderStatusLabel;
import 'components/order_fulfilment.dart';

/// The status tokens `OrderCard` (commerce_ui.dart) already renders in the
/// reader's language, each with its own colour and icon. Those are passed to
/// it raw so the pill keeps them. Anything else — `refunded`, `returned`, a
/// token nobody documented — would reach the card's `default` branch and be
/// printed as the English token, so it is handed over already worded by
/// `orderStatusLabel`, the vocabulary 2f and `/OrderDetail` use.
const Set<String> _orderCardStatuses = <String>{
  'pending',
  'processing',
  'confirmed',
  'preparing',
  'ready',
  'out_for_delivery',
  'shipped',
  'delivered',
  'completed',
  'cancelled',
  'canceled',
};

/// The first value that is not blank, trimmed, or `''`.
///
/// `_enrichOrders` writes `''` for a name it could not resolve, and `??` does
/// not step past an empty string, so the chains below cannot use it.
String _firstFilled(List<Object?> values) {
  for (final value in values) {
    final text = value?.toString().trim() ?? '';
    if (text.isNotEmpty) return text;
  }
  return '';
}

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
                status: _resolveStatus(l10n, orderData),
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

  String _resolveStatus(
    AppLocalizations l10n,
    Map<String, dynamic> orderData,
  ) {
    final raw = (orderData['status'] ?? orderData['orderStatus'] ?? '')
        .toString()
        .trim()
        .toLowerCase();
    if (raw.isEmpty) return 'pending';
    return _orderCardStatuses.contains(raw)
        ? raw
        : orderStatusLabel(l10n, raw);
  }

  String _resolveProductName(
    AppLocalizations l10n,
    Map<String, dynamic> orderData,
  ) {
    final firstItem = _firstOrderItem(orderData);
    // Through 2f's mapper, so an item-level placeholder ('Product') and an
    // unresolved order ('') both read as the localised "Product unavailable".
    final productName = CommerceFallbacks.productName(
      orderProductNameLabel(
        l10n,
        _firstFilled(<Object?>[
          orderData['name'],
          orderData['product_name'],
          firstItem?['product_name'],
          firstItem?['name'],
        ]),
      ),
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
    final resolvedCustomer = _firstFilled(<Object?>[
      orderData['customer_name'],
      orderData['userName'],
    ]);
    final customerName =
        resolvedCustomer.isNotEmpty ? resolvedCustomer : l10n.customer;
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

  /// The one figure the card has room for, under 2f's money rule.
  ///
  /// `total_price` is the goods alone. With a delivery fee recorded the figure
  /// is goods + fee; without one it is the goods, captioned "goods only" —
  /// except on a pickup order, where the goods are what was paid. `OrderMoney`
  /// decides all three, so this card, 2f, 4f and `/OrderDetail` cannot print
  /// different totals for one order. Western digits, as everywhere else.
  String _resolvePriceLabel(
    AppLocalizations l10n,
    Map<String, dynamic> orderData,
  ) {
    final money = OrderMoney.of(ShopperOrder.fromRow(orderData));
    final amount = '${orderPriceNumerals(money.headline)} ${l10n.egp}';
    return money.isGoodsOnly ? '$amount · ${l10n.dashboardGoodsOnly}' : amount;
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
    // The same label `/OrderDetail` and 2f print: month name and AM/PM in the
    // reader's language, digits Western.
    final placedLabel = orderPlacedLabel(
      Localizations.localeOf(context).languageCode,
      _resolveCreatedAt(orderData),
    );
    // The stored token is English ('cash', 'card'); print it in the reader's
    // language, and any other method as stored.
    final paymentLabel = switch (paymentMethod.toLowerCase()) {
      'cash' => l10n.cash,
      'card' => l10n.card,
      _ => paymentMethod.toUpperCase(),
    };
    final meta = [
      paymentLabel,
      if (placedLabel != null) placedLabel,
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
}
