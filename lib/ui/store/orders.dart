import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:myagoraz/helpers/snackbar_helper.dart';
import 'package:myagoraz/helpers/streams_providers.dart';
import 'package:myagoraz/ui/Notification/commerce_ui.dart';

import '../../Widgets/design_tokens.dart';
import '../../Widgets/state_builders.dart';
import '../../helpers/localization_helper.dart';
import '../../helpers/media_url_resolver.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/supabase_auth_providers.dart'
    show currentUserIdProvider;
import '../pages/User/orders_data.dart'
    show ShopperOrder, orderPlacedLabel, orderPriceNumerals;
import '../pages/User/orders_sections.dart'
    show OrderMoney, OrderStatusPill, orderProductNameLabel, orderStatusLabel;
import 'components/order_fulfilment.dart';

/// The widest the desktop column grows — the shopper order page's 760. Past
/// it a card's two halves (photo and facts, and its two buttons) drift apart.
const double _desktopMaxWidth = 760;

/// Air between two order cards (2f's list rhythm).
const double _cardGap = AgoraTokens.s16;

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

  /// Orders with a status write in flight. [_advance] refuses a second write
  /// for one of them (a double tap), and the card is built with no primary
  /// action while its order is in here ([_advanceFromCard] rebuilds the list
  /// when a write starts and ends).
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

  /// The card's primary action: [_advance], unchanged, with a rebuild on
  /// either side so the card drops its primary button while the write is in
  /// flight. [_advance] adds the id to [_busyOrderIds] before its first
  /// `await`, so the rebuild right after the call already sees it.
  Future<void> _advanceFromCard(StoreOrderTarget target, String status) async {
    final write = _advance(target, status);
    if (mounted) setState(() {});
    await write;
    if (mounted) setState(() {});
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

    // The frame (redesign, 2026-11-30): the shopper order page's shape — a
    // back control and the title at the head of the body, then ONE list.
    // `AdaptiveAppBar` drew the title with no way back (it does not imply a
    // leading button), on a page every owner reaches by a push. Phone: 2f's
    // 424 frame. Desktop (>= 900): one centred column, as `/UserOrders/:id`;
    // the list stays one list, never a grid, so the order a store reads its
    // queue in does not change with the window. Chosen from the viewport,
    // which is this full-width route's width, so no `LayoutBuilder` and no
    // `ref` call during layout.
    final bool desktop = AgoraTokens.isWeb(context);
    final double inset =
        desktop ? AgoraTokens.webContentInset : AgoraTokens.mobilePageInset;
    final EdgeInsetsGeometry listPadding = EdgeInsetsDirectional.fromSTEB(
      inset,
      desktop ? AgoraTokens.s22 : AgoraTokens.s16,
      inset,
      AgoraTokens.s26 + MediaQuery.paddingOf(context).bottom,
    );

    final Widget list = AsyncValueBuilder<QuerySnapshot<Map<String, dynamic>>>(
        value: orders,
        isEmpty: (value) => value.docs.isEmpty,
        empty: () => EmptyStateWidget(
          icon: Icons.inventory_2_outlined,
          title: ref.l((localizations) => localizations.noOrdersYet),
          message: ref.l((localizations) => localizations.storeNoOrdersHint),
        ),
        loading: () => Padding(
          padding: listPadding,
          child: const LoadingSkeleton.list(itemCount: 4),
        ),
        data: (value) {
          return ListView.separated(
            padding: listPadding,
            itemCount: value.docs.length,
            separatorBuilder: (_, __) => const SizedBox(height: _cardGap),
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
              final isWriting = _busyOrderIds.contains(target.orderId);

              return OrderCard(
                orderNumber: _resolveOrderNumber(orderData),
                status: _resolveStatus(l10n, orderData),
                // The shopper side's own pill (orders_sections.dart): the
                // words of `orderStatusLabel` and its three looks (in flight,
                // settled, closed), so this list and 2f/4f cannot disagree.
                statusPill: OrderStatusPill(
                  order: ShopperOrder.fromRow(orderData),
                ),
                productName: _resolveProductName(l10n, orderData),
                storeName: _resolveStoreName(l10n, orderData),
                priceLabel: _resolvePriceLabel(l10n, orderData),
                address: _resolveAddress(l10n, orderData),
                imageUrl: _resolveImageUrl(orderData),
                // The next rung, or no primary at all: with no step to take
                // (a finished or cancelled order, or an account that does not
                // own the store) the card shows only Details, across the row.
                // While this order's write is in flight the callback is null,
                // so the card draws no primary until the write settles.
                primaryActionLabel: nextStatus != null
                    ? storeOrderActionLabel(l10n, nextStatus, target.type)
                    : null,
                onPrimaryAction: nextStatus != null && !isWriting
                    ? () => _advanceFromCard(target, nextStatus)
                    : null,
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
      );

    final Widget page = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Padding(
          padding: EdgeInsetsDirectional.fromSTEB(
            inset,
            desktop ? AgoraTokens.webContentInset : AgoraTokens.s10,
            inset,
            0,
          ),
          child: _OrdersHeader(desktop: desktop),
        ),
        Expanded(child: list),
      ],
    );

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: SafeArea(
        bottom: false,
        child: desktop
            ? Align(
                alignment: AlignmentDirectional.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: _desktopMaxWidth),
                  child: page,
                ),
              )
            // min(424, viewport): a clamp on a wide phone, a no-op at 360.
            : Center(
                child: SizedBox(
                  width: AgoraTokens.mobileFrame.width,
                  child: page,
                ),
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

  /// The reference the shopper's card prints (`ShopperOrder.shortReference`:
  /// a short `order_number` as is, a long one by its last six characters), so
  /// the owner reads out the same `#…` the shopper is looking at. A row with
  /// no `order_number` falls back as before.
  String _resolveOrderNumber(Map<String, dynamic> orderData) {
    final shortReference = ShopperOrder.fromRow(orderData).shortReference;
    if (shortReference != null) return shortReference;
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
    // Read only by the card's built-in pill, which `statusPill` replaces;
    // given in the reader's words all the same.
    return orderStatusLabel(l10n, raw);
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

/// Back, then "Store orders": the shopper order page's header (`_Header` in
/// `order_page.dart`), here with a 44 tap area round the 34 box.
class _OrdersHeader extends ConsumerWidget {
  final bool desktop;

  const _OrdersHeader({required this.desktop});

  /// Back to wherever the owner came from (their page, the side nav, the
  /// dashboard); on a cold link, with nothing to pop, to the app's start.
  void _goBack(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;

    return Row(
      children: <Widget>[
        Semantics(
          button: true,
          label: l10n.back,
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () => _goBack(context),
              borderRadius: BorderRadius.circular(AgoraTokens.r10),
              child: SizedBox(
                width: AgoraTokens.minTarget,
                height: AgoraTokens.minTarget,
                child: Center(
                  child: Container(
                    width: AgoraTokens.iconButton34,
                    height: AgoraTokens.iconButton34,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(AgoraTokens.r10),
                      border: Border.all(
                        color: AgoraTokens.hairlineOn(context),
                        width: AgoraTokens.hairlineWidth,
                      ),
                    ),
                    // Declares `matchTextDirection`, so it mirrors in RTL.
                    child: Icon(
                      Icons.chevron_left_rounded,
                      size: AgoraTokens.icon19,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: AgoraTokens.s10),
        Expanded(
          child: Text(
            l10n.fixBStoreOrdersTitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: ref
                .localizedStyle(
                  desktop
                      ? AgoraTokens.displayWeb28
                      : AgoraTokens.displayMobile22,
                )
                .copyWith(color: theme.colorScheme.onSurface),
          ),
        ),
      ],
    );
  }
}
