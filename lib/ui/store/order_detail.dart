// The store-facing order page — `/OrderDetail`.
//
// Opened from screen 3c's queue, from the store's own order list
// (`ui/store/orders.dart`) and from the order-status notification. It is not
// one of the 26 redesign screens; this pass gave it the three things it was
// missing rather than redrawing it.
//
// WHAT CHANGED AND WHY:
//   · It was English-only while every other screen was bilingual. Every string
//     now comes from `AppLocalizations`, and the money and the reference stay
//     in Western digits through `orderPriceNumerals`, as they do on 2f and 3c.
//   · It printed the goods subtotal under the label "Total Amount" and added a
//     hard-coded `deliveryFee = 0.0` above it. This page now reads
//     `orders.delivery_fee`, shows the fee when one was recorded, and labels
//     the figure "goods subtotal" — with a line saying so — when none was. A
//     fee of zero is never invented. A recorded zero is read as "no fee
//     recorded" too: the column is `NOT NULL DEFAULT 0`, so 0 cannot be told
//     from never-priced, and `ShopperOrder.fromRow` (`_recordedAmount`) turns
//     it into null. Same rule as `CheckoutMoney.deliveryFee` on screen 2e.
//   · An order could never be fulfilled. The status ladder is here now, shared
//     with 3c's queue through `components/order_fulfilment.dart`.
//
// HONESTY:
//   · The ladder is drawn only for the account that owns the order's store.
//     `orders_user_access` is `FOR ALL USING (auth.uid() = user_id OR <store
//     owner>)`, so a *shopper* reaching this page — which the status
//     notification deep-links them to — could otherwise mark their own order
//     delivered. A non-owner sees the same page, read-only.
//   · Item lines are read straight from `items_detail`. Quantity is printed
//     only when the row carries one; the page used to print "Qty: 1" on every
//     line regardless, which was a number nobody recorded. Where a name or a
//     photograph is missing the line simply does without it rather than
//     substituting an English "Product".
//   · There is one subtotal, and it is `orders.total_price` — the figure the
//     store is paid on. The page no longer also sums the item lines; two
//     subtotals that disagree by a rounding are worse than one.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../Widgets/adaptive_appbar.dart';
import '../../Widgets/design_tokens.dart';
import '../../helpers/localization_helper.dart';
import '../../helpers/streams_providers.dart';
import '../../l10n/app_localizations.dart';
import '../pages/StoerViews/components/store_profile_data.dart' show localeInt;
import '../pages/User/orders_data.dart'
    show ShopperOrder, orderPlacedLabel, orderPriceNumerals;
import 'components/dashboard_data.dart' show dashboardStoreProvider;
import 'components/order_fulfilment.dart';

class OrderDetailPage extends ConsumerWidget {
  final String? orderId;
  const OrderDetailPage({super.key, this.orderId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      appBar: AdaptiveAppBar(
        // The page is always pushed — from 3c's queue, the store's order list,
        // or the status notification — and had no way back.
        automaticallyImplyLeading: true,
        title: Text(
          l10n.ordersDetailsTitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: ref
              .localizedStyle(AgoraTokens.title17)
              .copyWith(color: theme.colorScheme.onSurface),
        ),
      ),
      body: (orderId == null || orderId!.isEmpty)
          ? _MessageState(message: l10n.orderInformationIsMissing)
          : _OrderDetailBody(orderId: orderId!),
    );
  }
}

/// An error, an empty result or a loading spinner, all on the same frame.
class _MessageState extends ConsumerWidget {
  final String message;
  final bool loading;

  const _MessageState({required this.message, this.loading = false});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    return Center(
      child: Padding(
        padding: const EdgeInsetsDirectional.all(AgoraTokens.s26),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            if (loading)
              const SizedBox.square(
                dimension: AgoraTokens.icon24,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            else
              Icon(
                Icons.error_outline_rounded,
                size: AgoraTokens.iconBox44,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            const SizedBox(height: AgoraTokens.s14),
            Text(
              message,
              textAlign: TextAlign.center,
              style: ref
                  .localizedStyle(AgoraTokens.body135)
                  .copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}

class _OrderDetailBody extends ConsumerWidget {
  final String orderId;

  const _OrderDetailBody({required this.orderId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final orderAsync = ref.watch(orderDetailProvider(orderId));

    // The ladder is the owner's, and only the owner's. `dashboardStoreProvider`
    // streams the store owned by the signed-in account, so a shopper arriving
    // from the status notification — which deep-links them to this page —
    // resolves to null here and reads the page without any control on it.
    // Watched in the build method itself rather than inside `when`'s callback,
    // the rule `dash_bord.dart` sets out.
    final ownStoreId = ref.watch(dashboardStoreProvider).valueOrNull?.id;

    return orderAsync.when(
      loading: () => _MessageState(message: l10n.loading, loading: true),
      error: (_, __) => _MessageState(message: l10n.couldNotLoadThisOrder),
      data: (snapshot) {
        if (snapshot.isEmpty) {
          return _MessageState(message: l10n.thisOrderIsNoLongerAvailable);
        }

        final row = Map<String, dynamic>.from(snapshot.first);
        final target = StoreOrderTarget.fromRow(row);

        final canManage = target.storeId.isNotEmpty &&
            ownStoreId != null &&
            ownStoreId == target.storeId;

        return Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AgoraTokens.webReadingColumnMax,
            ),
            child: ListView(
              padding: EdgeInsetsDirectional.fromSTEB(
                AgoraTokens.s16,
                AgoraTokens.s16,
                AgoraTokens.s16,
                AgoraTokens.s26 + MediaQuery.paddingOf(context).bottom,
              ),
              children: <Widget>[
                _HeaderCard(row: row, orderId: orderId),
                const SizedBox(height: AgoraTokens.s14),
                _Card(
                  child: StoreOrderLadder(
                    target: target,
                    canManage: canManage,
                  ),
                ),
                const SizedBox(height: AgoraTokens.s14),
                _ItemsCard(row: row),
                const SizedBox(height: AgoraTokens.s14),
                _CustomerCard(row: row, type: target.type),
                const SizedBox(height: AgoraTokens.s14),
                _SummaryCard(row: row),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// The page's one card shell: the redesign's flat card — the `--surface`
/// role, a 1px `--line` border, r16, no shadow and no hover scale (the
/// shared `CloudCard` it replaces carried both, and none of these cards is
/// tappable).
class _Card extends StatelessWidget {
  final Widget child;

  const _Card({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsetsDirectional.all(AgoraTokens.s16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AgoraTokens.r16),
        border: Border.all(
          color: AgoraTokens.hairlineOn(context),
          width: AgoraTokens.hairlineWidth,
        ),
      ),
      child: child,
    );
  }
}

/// An eyebrow over a value, stacked rather than in two columns.
///
/// Stacked on purpose: at 320 with Arabic at a raised text scale a 120-wide
/// label column and its value cannot both fit on one line, and the page used
/// to have exactly that. Stacking cannot overflow in any language at any
/// scale.
class _Field extends ConsumerWidget {
  final String label;
  final String value;

  /// True for a reference or a date — Western digits, pinned LTR, the way 2f
  /// and 3c print the same fields.
  final bool numeric;

  const _Field({
    required this.label,
    required this.value,
    this.numeric = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    final valueText = Text(
      value,
      style: numeric
          ? AgoraTokens.numerals(AgoraTokens.body135)
              .copyWith(color: theme.colorScheme.onSurface)
          : ref
              .localizedStyle(AgoraTokens.body135)
              .copyWith(color: theme.colorScheme.onSurface),
    );

    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: AgoraTokens.s10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            ref.eyebrow(label),
            style: ref
                .localizedStyle(AgoraTokens.eyebrow10)
                .copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: 3),
          if (numeric)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: Directionality(
                textDirection: TextDirection.ltr,
                child: valueText,
              ),
            )
          else
            valueText,
        ],
      ),
    );
  }
}

/// The reference and when it was placed.
class _HeaderCard extends ConsumerWidget {
  final Map<String, dynamic> row;
  final String orderId;

  const _HeaderCard({required this.row, required this.orderId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;

    // `order_number` verbatim when the row has one — it is the string the
    // shopper would read back over the phone. Legacy rows carry `''`, and the
    // row id is then the only handle that exists.
    final reference = (row['order_number'] ?? '').toString().trim();
    final placedAt = DateTime.tryParse((row['created_at'] ?? '').toString());
    final placedLabel = orderPlacedLabel(
      Localizations.localeOf(context).languageCode,
      placedAt,
    );

    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          _Field(
            label: l10n.ordersReferenceLabel,
            value: reference.isNotEmpty ? reference : orderId,
            numeric: true,
          ),
          if (placedLabel != null)
            _Field(
              label: l10n.ordersStagePlaced,
              value: placedLabel,
              numeric: true,
            ),
        ],
      ),
    );
  }
}

/// One line of `items_detail`, as this page reads it.
class _DetailItem {
  final String name;
  final String description;
  final String photoUrl;
  final String productType;

  /// Null when the row carries no quantity. The badge is then not drawn, in
  /// place of the "Qty: 1" this page used to print on every line.
  final int? quantity;

  final double subtotal;

  const _DetailItem({
    required this.name,
    required this.description,
    required this.photoUrl,
    required this.productType,
    required this.quantity,
    required this.subtotal,
  });
}

String _text(dynamic value) => value?.toString().trim() ?? '';

double _money(dynamic value) {
  if (value is num) return value.toDouble();
  return double.tryParse(_text(value)) ?? 0;
}

List<_DetailItem> _itemsOf(Map<String, dynamic> row) {
  final raw = row['items_detail'] ?? row['items'];
  final items = <_DetailItem>[];

  if (raw is List) {
    for (final entry in raw) {
      if (entry is! Map) continue;
      final item = Map<String, dynamic>.from(entry);
      final quantityRaw = item['quantity'];
      final quantity = quantityRaw is num
          ? quantityRaw.toInt()
          : int.tryParse(_text(quantityRaw));
      items.add(_DetailItem(
        name: _text(item['product_name']).isNotEmpty
            ? _text(item['product_name'])
            : _text(item['name']),
        description: _text(item['description']),
        photoUrl: _text(item['photo_url']),
        productType: _text(item['product_type']),
        quantity: quantity,
        subtotal: item['subtotal'] != null
            ? _money(item['subtotal'])
            : _money(item['unit_price']) * (quantity ?? 1),
      ));
    }
  }

  if (items.isEmpty) {
    // A single-product order, as `createOrder` writes one: the fields live on
    // the order row itself rather than in `items_detail`.
    final name = _text(row['product_name']);
    if (name.isNotEmpty) {
      items.add(_DetailItem(
        name: name,
        description: _text(row['notes']),
        photoUrl: _text(row['photo_url']),
        productType: _text(row['order_type']),
        quantity: row['total_quantity'] is num
            ? (row['total_quantity'] as num).toInt()
            : null,
        subtotal: ShopperOrder.fromRow(row).totalPrice,
      ));
    }
  }

  return items;
}

class _ItemsCard extends ConsumerWidget {
  final Map<String, dynamic> row;

  const _ItemsCard({required this.row});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final items = _itemsOf(row);

    if (items.isEmpty) return const SizedBox.shrink();

    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            ref.eyebrow(
              l10n.ordersItemsCount(
                items.length,
                localeInt(context, items.length),
              ),
            ),
            style: ref
                .localizedStyle(AgoraTokens.eyebrow10)
                .copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: AgoraTokens.s10),
          for (var i = 0; i < items.length; i++) ...<Widget>[
            if (i > 0)
              Divider(
                height: AgoraTokens.s16,
                thickness: AgoraTokens.hairlineWidth,
                color: AgoraTokens.hairlineOn(context),
              ),
            _ItemRow(item: items[i]),
          ],
        ],
      ),
    );
  }
}

class _ItemRow extends ConsumerWidget {
  final _DetailItem item;

  const _ItemRow({required this.item});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        ClipRRect(
          borderRadius: BorderRadius.circular(AgoraTokens.r8),
          child: Container(
            width: AgoraTokens.logoTile50,
            height: AgoraTokens.logoTile50,
            color: theme.colorScheme.surfaceContainerHighest,
            child: item.photoUrl.isEmpty
                ? Icon(Icons.shopping_bag_outlined,
                    size: AgoraTokens.icon20, color: muted)
                : Image.network(
                    item.photoUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Icon(
                      Icons.image_not_supported_outlined,
                      size: AgoraTokens.icon20,
                      color: muted,
                    ),
                  ),
          ),
        ),
        const SizedBox(width: AgoraTokens.s10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (item.name.isNotEmpty)
                Text(
                  item.name,
                  style: ref
                      .localizedStyle(AgoraTokens.title14)
                      .copyWith(color: theme.colorScheme.onSurface),
                ),
              if (item.productType.isNotEmpty) ...<Widget>[
                const SizedBox(height: 2),
                Text(
                  item.productType,
                  style: ref
                      .localizedStyle(AgoraTokens.label115)
                      .copyWith(color: muted),
                ),
              ],
              if (item.description.isNotEmpty) ...<Widget>[
                const SizedBox(height: 2),
                Text(
                  item.description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: ref
                      .localizedStyle(AgoraTokens.body125)
                      .copyWith(color: muted),
                ),
              ],
              if (item.quantity != null) ...<Widget>[
                const SizedBox(height: 2),
                Text(
                  l10n.qtyShort(item.quantity!),
                  style: ref
                      .localizedStyle(AgoraTokens.label115)
                      .copyWith(color: muted),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(width: AgoraTokens.s10),
        _MoneyText(amount: item.subtotal),
      ],
    );
  }
}

/// "1,175 EGP" — Western digits, pinned LTR, in both languages.
class _MoneyText extends ConsumerWidget {
  final double amount;
  final bool emphasis;

  const _MoneyText({required this.amount, this.emphasis = false});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    return Directionality(
      textDirection: TextDirection.ltr,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: <Widget>[
          Text(
            orderPriceNumerals(amount),
            style: AgoraTokens.numerals(
              emphasis ? AgoraTokens.title17 : AgoraTokens.title14,
            ).copyWith(color: theme.colorScheme.onSurface),
          ),
          const SizedBox(width: 3),
          Text(
            l10n.egp,
            style: ref
                .localizedStyle(AgoraTokens.label115)
                .copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

/// Who the order is for, and where it goes.
class _CustomerCard extends ConsumerWidget {
  final Map<String, dynamic> row;
  final OrderFulfilmentType type;

  const _CustomerCard({required this.row, required this.type});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    final name = _text(row['customer_name']);
    final phone = _text(row['customer_phone']);
    final address = _text(row['delivery_address']);

    final fields = <Widget>[
      if (name.isNotEmpty) _Field(label: l10n.name, value: name),
      if (phone.isNotEmpty)
        _Field(label: l10n.phoneNumber, value: phone, numeric: true),
      // A collection has no delivery address, and an empty row is not printed
      // as a blank line.
      if (address.isNotEmpty)
        _Field(label: l10n.deliveryAddress, value: address),
    ];
    if (fields.isEmpty) return const SizedBox.shrink();

    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            ref.eyebrow(
              type == OrderFulfilmentType.pickup
                  ? l10n.pickup
                  : l10n.deliveryInformation,
            ),
            style: ref
                .localizedStyle(AgoraTokens.eyebrow10)
                .copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: AgoraTokens.s10),
          ...fields,
        ],
      ),
    );
  }
}

/// The money, and what each figure actually is.
///
/// Two shapes, decided by whether the row records a `delivery_fee` at all:
///   · recorded → goods, the fee, and the total the shopper paid;
///   · not recorded → the goods subtotal alone, labelled as the goods and with
///     a line saying carriage is not on this row. There is no "Total Amount"
///     in that case, because this page cannot know one.
///
/// Both figures come from `ShopperOrder`, parsed once — the same object screen
/// 2f shows the shopper. The store and the shopper cannot be looking at two
/// different totals for one order, and the fee's "recorded" test (absent, null
/// or the column's `DEFAULT 0` all mean *no fee*) is asked in one place.
class _SummaryCard extends ConsumerWidget {
  final Map<String, dynamic> row;

  const _SummaryCard({required this.row});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    final shopperView = ShopperOrder.fromRow(row);
    final goods = shopperView.totalPrice;
    final fee = shopperView.deliveryFee;

    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            ref.eyebrow(l10n.orderSummary),
            style: ref
                .localizedStyle(AgoraTokens.eyebrow10)
                .copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: AgoraTokens.s10),
          _MoneyRow(label: l10n.orderGoodsSubtotal, amount: goods),
          if (fee != null) ...<Widget>[
            const SizedBox(height: AgoraTokens.s10),
            _MoneyRow(label: l10n.deliveryFee, amount: fee),
            const SizedBox(height: AgoraTokens.s10),
            Divider(
              height: AgoraTokens.hairlineWidth,
              thickness: AgoraTokens.hairlineWidth,
              color: AgoraTokens.hairlineOn(context),
            ),
            const SizedBox(height: AgoraTokens.s10),
            _MoneyRow(
              label: l10n.totalAmount,
              amount: shopperView.grandTotal,
              emphasis: true,
            ),
          ] else ...<Widget>[
            const SizedBox(height: AgoraTokens.s10),
            Text(
              l10n.orderGoodsOnlyNote,
              style: ref
                  .localizedStyle(AgoraTokens.footnote115)
                  .copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
          ],
        ],
      ),
    );
  }
}

class _MoneyRow extends ConsumerWidget {
  final String label;
  final double amount;
  final bool emphasis;

  const _MoneyRow({
    required this.label,
    required this.amount,
    this.emphasis = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Expanded(
          child: Text(
            label,
            style: ref
                .localizedStyle(
                  emphasis ? AgoraTokens.title15 : AgoraTokens.body135,
                )
                .copyWith(
                  color: emphasis
                      ? theme.colorScheme.onSurface
                      : theme.colorScheme.onSurfaceVariant,
                ),
          ),
        ),
        const SizedBox(width: AgoraTokens.s10),
        _MoneyText(amount: amount, emphasis: emphasis),
      ],
    );
  }
}
