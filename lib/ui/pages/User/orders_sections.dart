// The order card and its details sheet — spec 2f.
//
// OWN-WORLD: this is the account's order history inside the app's chrome, so
//   it is theme-driven throughout — `colorScheme` roles, `hairlineOn(context)`,
//   `accentOn(context)`. Nothing here is signage.
// HONESTY, and every rule here is shared with screen 4f, which imports this
// file so the phone and the desktop cannot say two different things about one
// order:
//   · The track is drawn from `status` and nothing else — [orderTrackOf] — and
//     it carries the whole ladder the schema can now hold: Placed · Confirmed ·
//     Preparing · On the way · Delivered, or Placed · Confirmed · Preparing ·
//     Picked up for an in-store order. A stage lights only when a row actually
//     says so; nothing is inferred from a clock. A status this screen has never
//     heard of leaves the track at Placed and is printed verbatim on the pill,
//     because inventing a word for it would mislead.
//   · An order that ended without a delivery gets a sentence instead of dots,
//     and the sentence names what happened: a cancelled order was cancelled, a
//     refunded or returned one is closed — it was not cancelled.
//   · Money follows one rule. `orders.deliveryFee` is `double?`, and null means
//     *no fee was recorded* — an un-migrated database, or an order that never
//     had carriage — never zero and never "free". With a fee recorded the card
//     and the receipt print the real breakdown (goods · delivery · total) and
//     drop the goods-only caveat, because it is no longer true. Without one
//     they print the goods subtotal and say so — except on a pickup order,
//     where the goods *are* what was paid and the caveat would be a lie of its
//     own.
//   · A name `_enrichOrders` could not resolve is an absence, not a name. The
//     order-level `store_name` and `product_name` arrive as `''`; the
//     item-level names still arrive as the English 'Product' / 'Store
//     unavailable'. Both shapes are mapped to localised copy at render time
//     ([orderStoreNameLabel], [orderProductNameLabel]), and the raw value is
//     kept only where it is persisted, never where it is read.
//   · Both store-dependent actions disappear on a row whose `store_id` is not
//     real — the 2b precedent, where the map pill is absent rather than
//     apologetic — and "Write a review" also disappears on the store this
//     account owns, the one review the `reviews_reject_self` trigger refuses
//     (2c's rule, failing open when either id is unknown).
//   · "Cancel order" ([OrderCancelAction]) appears only while the order is
//     `pending` or `confirmed`, on the card, on 4f's timeline block and in the
//     order page. It sends no notification: the notification function
//     does not let a shopper write to a store owner (see the class).

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../Widgets/design_tokens.dart';
import '../../../helpers/app_logger.dart';
import '../../../helpers/change_notifiiers.dart';
import '../../../helpers/localization_helper.dart';
import '../../../helpers/media_url_resolver.dart';
import '../../../helpers/streams_providers.dart';
import '../../../l10n/app_localizations.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/review_providers.dart'
    show StoreOwnership, storeOwnershipProvider;
import '../../../providers/repository_providers.dart';
import '../../reviews/write_review_sheet.dart';
import '../chat_screen.dart';
import 'orders_data.dart';

/// Spec 2f: "Order card r18 · header pad 14/16 · 1px rule".
const double _cardPadVertical = AgoraTokens.s14;
const double _cardPadHorizontal = AgoraTokens.s16;

/// Spec 2f: "Buttons 40 h r11 gap 10".
const double _actionGap = AgoraTokens.s10;

/// The redesign's step dot (`.ma-step__dot`, 2rem) and the parts of it.
const double _stepDot = 32;
const double _stepRing = 2;
const double _stepCheck = 18;

/// The current step's dot: a 2px primary ring, 4px of the surface it sits on,
/// then a 6px primary ring around an 8px centre (`.ma-step.is-current`).
const double _stepCurrentGap = 4;
const double _stepCurrentInner = 6;

/// The connector between two dots (2px), and the air under a vertical step
/// (`.ma-step` padding-block-end, `--space-5`).
const double _stepConnector = 2;
const double _stepVerticalGap = 20;

/// Dot to label: `--space-3` beside a vertical dot, `--space-2` under a
/// horizontal one.
const double _stepLabelGapVertical = 12;
const double _stepLabelGapHorizontal = 8;

// ── The track ───────────────────────────────────────────────────────────────

/// A stage on the order track. The label is resolved at the call site, from
/// `AppLocalizations`; this enum is the vocabulary, not the copy.
///
/// It supersedes `OrderStage` in `orders_data.dart`, which knew three delivery
/// stages and could not express the middle of the ladder: an order the store
/// had confirmed, or was preparing, drew the same track as one placed a second
/// ago. Both screens read [orderTrackOf] now, so `ShopperOrder.progress` and
/// `OrderStage` have no readers left in `lib/`.
enum OrderTrackStage {
  placed,
  confirmed,
  preparing,
  onTheWay,
  delivered,
  pickedUp,
}

/// The track for one order: which stages it has, and how far it got.
class OrderTrack {
  final List<OrderTrackStage> stages;

  /// Index of the last stage this order has reached. Always ≥ 0 — an order
  /// that exists was placed, and `created_at` is the proof.
  final int reachedIndex;

  const OrderTrack({required this.stages, required this.reachedIndex});
}

/// The whole journey a delivered order can make, in the order the schema's
/// statuses make it.
const List<OrderTrackStage> _deliveryLadder = <OrderTrackStage>[
  OrderTrackStage.placed,
  OrderTrackStage.confirmed,
  OrderTrackStage.preparing,
  OrderTrackStage.onTheWay,
  OrderTrackStage.delivered,
];

/// The same ladder without the carriage: `out_for_delivery` is a delivery
/// status, and a dot for it on a pickup order would be a step that can never
/// light.
const List<OrderTrackStage> _pickupLadder = <OrderTrackStage>[
  OrderTrackStage.placed,
  OrderTrackStage.confirmed,
  OrderTrackStage.preparing,
  OrderTrackStage.pickedUp,
];

/// The track, or `null` when there is nothing honest to draw.
///
/// Every status the ladder can produce has a stage: `pending` and `''` sit at
/// Placed, `confirmed` and `preparing` each light their own dot, and
/// `out_for_delivery` — with `shipped`, which older rows carry — lights On the
/// way. Anything else stops at Placed rather than guessing, and the pill above
/// prints it verbatim.
OrderTrack? orderTrackOf(ShopperOrder order) {
  if (order.isCancelled) return null;

  final List<OrderTrackStage> stages =
      order.isPickup ? _pickupLadder : _deliveryLadder;
  final int last = stages.length - 1;
  final String status = order.status;

  int reached;
  if (status == 'delivered' || status == 'completed') {
    reached = last;
  } else if (status == 'out_for_delivery' || status == 'shipped') {
    // A pickup order cannot be out for delivery. If a row says so anyway, the
    // track stops at the last stage that is true of it rather than lighting
    // "Picked up" on goods still behind the counter.
    reached = order.isPickup
        ? _pickupLadder.indexOf(OrderTrackStage.preparing)
        : _deliveryLadder.indexOf(OrderTrackStage.onTheWay);
  } else if (status == 'preparing') {
    reached = stages.indexOf(OrderTrackStage.preparing);
  } else if (status == 'confirmed') {
    reached = stages.indexOf(OrderTrackStage.confirmed);
  } else {
    reached = 0;
  }

  return OrderTrack(stages: stages, reachedIndex: reached);
}

// ── The money ───────────────────────────────────────────────────────────────

/// What one order's figures are allowed to claim.
///
/// `total_price` is the goods subtotal and has always been; `delivery_fee` is
/// the column the checkout migration adds. The three questions every money
/// surface on 2f and 4f asks are answered here, once, so the card, the receipt
/// and the desktop header cannot disagree.
class OrderMoney {
  /// `orders.total_price` — the goods, never the carriage.
  final double goods;

  /// `orders.delivery_fee`. **Null is not zero.** It means no fee was
  /// recorded: an un-migrated database, or an order that never had one.
  final double? fee;

  /// goods + a recorded fee. Equal to [goods] when nothing was recorded.
  final double total;

  final bool isPickup;

  const OrderMoney({
    required this.goods,
    required this.fee,
    required this.total,
    required this.isPickup,
  });

  factory OrderMoney.of(ShopperOrder order) => OrderMoney(
        goods: order.totalPrice,
        fee: order.deliveryFee,
        total: order.grandTotal,
        isPickup: order.isPickup,
      );

  /// True when there is a carriage line worth printing — a fee was recorded,
  /// and this is not a pickup order that was quite properly charged nothing to
  /// carry.
  ///
  /// A recorded zero never reaches here as zero: `ShopperOrder.fromRow` reads
  /// `delivery_fee` through `_recordedAmount` (orders_data.dart), which turns
  /// 0 into null because 0 is also the column's `DEFAULT`. So a zero fee is
  /// shown as "no fee recorded", not as a free delivery.
  bool get showsBreakdown {
    final double? recorded = fee;
    return recorded != null && !(isPickup && recorded <= 0);
  }

  /// True when the figure on screen is the goods alone and the shopper paid
  /// more than it. A pickup order is exempt: nothing was carried, so the goods
  /// *are* what was paid.
  bool get isGoodsOnly => fee == null && !isPickup;

  /// The one figure to print when there is no breakdown to draw.
  double get headline => fee == null ? goods : total;

  /// The recorded fee, for the row that prints it. Only call where
  /// [showsBreakdown] is true.
  double get recordedFee => fee ?? 0;
}

/// The id of the store this account owns, or `''` when it owns none (or the
/// row has not arrived).
///
/// `appStoreStreamProvider` selects `stores` by `owner_id = auth id`, so this
/// is the one store the `reviews_reject_self` trigger would refuse a review
/// of. It lives here rather than beside screen 4f because both the phone card
/// and the desktop card ask it, and a rule that decides whether a button
/// appears must not be answered twice.
final orderOwnStoreIdProvider = Provider.autoDispose<String>((ref) {
  final doc = ref.watch(appStoreStreamProvider).valueOrNull;
  if (doc == null || !doc.exists) return '';
  return doc.id.trim();
});

/// One order.
///
/// A `Column` of bands rather than a fixed-height card: the name wraps to two
/// lines in Arabic, the address to two at 320, and every band here is sized by
/// its content so none of them can burst.
class OrderCard2f extends ConsumerWidget {
  final ShopperOrder order;

  const OrderCard2f({super.key, required this.order});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      // A flat white card on the paper page (redesign `.od-card`): the
      // `--surface` role, a 1px `--line` border, r16, no shadow.
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AgoraTokens.r16),
        border: Border.all(
          color: AgoraTokens.hairlineOn(context),
          width: AgoraTokens.hairlineWidth,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _CardHeader(order: order),
          Divider(
            height: AgoraTokens.hairlineWidth,
            thickness: AgoraTokens.hairlineWidth,
            color: AgoraTokens.hairlineOn(context),
          ),
          Padding(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: _cardPadHorizontal,
              vertical: _cardPadVertical,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                _CardBody(order: order),
                const SizedBox(height: AgoraTokens.s10),
                _PriceLine(order: order),
                _Track(order: order),
                const SizedBox(height: AgoraTokens.s14),
                _CardActions(order: order),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// "ORDER", the reference, and the status — the three things that let a
/// shopper find one order in a list of nine.
class _CardHeader extends ConsumerWidget {
  final ShopperOrder order;

  const _CardHeader({required this.order});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final reference = order.shortReference;

    return Padding(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: _cardPadHorizontal,
        vertical: _cardPadVertical,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: <Widget>[
          // 3:2 rather than "identity flexible, pill natural". A pill sized by
          // its content is a non-flexible child, and `orderStatusLabel` prints
          // an unrecognised status verbatim — so one long value in the column
          // would push the row past its width. Capped at two fifths, the pill
          // ellipsises instead: 141 at the 424 frame, 100 at 320, against the
          // 85 "On the way" actually needs.
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  eyebrowText(context, l10n.order),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: eyebrowStyle(context, ref)
                      .copyWith(color: theme.colorScheme.onSurfaceVariant),
                ),
                // No `#` line at all when the row carries no reference — the
                // column default is `''`, and a lone hash is not an identifier.
                if (reference != null) ...<Widget>[
                  const SizedBox(height: 2),
                  Text(
                    '#$reference',
                    textDirection: TextDirection.ltr,
                    textAlign: TextAlign.start,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AgoraTokens.numerals(AgoraTokens.title15)
                        .copyWith(color: theme.colorScheme.onSurface),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: AgoraTokens.s10),
          Flexible(
            flex: 2,
            // The slot is two fifths wide; `Align` fills it and puts the pill
            // against the trailing edge, so a short status does not leave the
            // pill floating in the middle of the header.
            child: Align(
              alignment: AlignmentDirectional.centerEnd,
              child: OrderStatusPill(order: order),
            ),
          ),
        ],
      ),
    );
  }
}

/// The status, in the shopper's words. Shared by 2f's card, 4f's card and
/// 4f's compact row.
///
/// The redesign's `.od-pill`: an order still in flight wears the plum tint
/// (`primaryContainer`, `primary` text); one that arrived wears a neutral
/// outline (`outline`, muted text), because its status is a fact rather than
/// a thing to watch; cancelled wears an outline in `colorScheme.error`. The
/// word is always there.
class OrderStatusPill extends ConsumerWidget {
  final ShopperOrder order;

  const OrderStatusPill({super.key, required this.order});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final label = orderStatusLabel(l10n, order.status);
    final isCancelled = order.isCancelled;

    final Color foreground;
    final Color? fill;
    final Color? edge;
    if (!order.settled) {
      foreground = theme.colorScheme.primary;
      fill = theme.colorScheme.primaryContainer;
      edge = null;
    } else if (isCancelled) {
      foreground = theme.colorScheme.error;
      fill = null;
      edge = theme.colorScheme.error;
    } else {
      foreground = theme.colorScheme.onSurfaceVariant;
      fill = null;
      edge = theme.colorScheme.outline;
    }

    return Container(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: AgoraTokens.statusPillPadH,
        vertical: AgoraTokens.statusPillPadV,
      ),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(AgoraTokens.pill),
        border: edge == null
            ? null
            : Border.all(color: edge, width: AgoraTokens.hairlineWidth),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: ref
            .localizedStyle(AgoraTokens.title115)
            .copyWith(color: foreground),
      ),
    );
  }
}

/// What was bought, from whom, and where it is going.
class _CardBody extends ConsumerWidget {
  final ShopperOrder order;

  const _CardBody({required this.order});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;

    final storeName = orderStoreNameLabel(l10n, order.storeName);
    final productName = orderProductNameLabel(l10n, order.productName);

    final meta = <String>[
      if (storeName.isNotEmpty) storeName,
      if (order.itemCount > 0)
        l10n.ordersItemsCount(
          order.itemCount,
          orderLocaleInt(ref.currentLanguage, order.itemCount),
        ),
    ].join(' · ');

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _Thumb(imageUrl: order.imageUrl),
        const SizedBox(width: AgoraTokens.s14),
        // The only flexible child in the row, against one fixed 56 box: the
        // text absorbs every width from 320 up and the row cannot overflow.
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (productName.isNotEmpty)
                Text(
                  productName,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: ref
                      .localizedStyle(AgoraTokens.title15)
                      .copyWith(color: theme.colorScheme.onSurface),
                ),
              if (meta.isNotEmpty) ...<Widget>[
                const SizedBox(height: 2),
                Text(
                  meta,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ref
                      .localizedStyle(AgoraTokens.body125)
                      .copyWith(color: theme.colorScheme.onSurfaceVariant),
                ),
              ],
              // Dropped rather than blanked when the column is empty, which is
              // normal for a pickup order.
              if (order.address.isNotEmpty) ...<Widget>[
                const SizedBox(height: 2),
                Text(
                  order.address,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: ref
                      .localizedStyle(AgoraTokens.body125)
                      .copyWith(color: theme.colorScheme.onSurfaceVariant),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// 56 square, r13, and the product's photograph when there is one.
///
/// No photograph is a glyph on the theme's own container, not a broken image
/// and not a monogram: a product has no initial that means anything.
class _Thumb extends StatelessWidget {
  final String imageUrl;

  const _Thumb({required this.imageUrl});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final resolved =
        resolveMediaUrl(imageUrl, bucketCandidates: productImageBuckets);

    Widget fallback() => Container(
          width: AgoraTokens.logoTile56,
          height: AgoraTokens.logoTile56,
          alignment: Alignment.center,
          color: theme.colorScheme.surfaceContainerHighest,
          child: Icon(
            Icons.shopping_bag_outlined,
            size: AgoraTokens.icon21,
            color: theme.colorScheme.onSurfaceVariant,
          ),
        );

    return ClipRRect(
      borderRadius: BorderRadius.circular(AgoraTokens.r13),
      child: SizedBox(
        width: AgoraTokens.logoTile56,
        height: AgoraTokens.logoTile56,
        child: resolved.isEmpty
            ? fallback()
            : CachedNetworkImage(
                imageUrl: resolved,
                width: AgoraTokens.logoTile56,
                height: AgoraTokens.logoTile56,
                fit: BoxFit.cover,
                placeholder: (_, __) => fallback(),
                errorWidget: (_, __, ___) => fallback(),
              ),
      ),
    );
  }
}

/// What it cost, on its own lines.
///
/// Not in the row above it: a price and a product name competing for one line
/// is how a 320 frame ends up with an ellipsis in the middle of both.
///
/// With a recorded delivery fee this is the real receipt — goods, delivery,
/// total — because that is now a figure the app can stand behind. Without one
/// it is the goods subtotal and the sentence that says so, which is the same
/// admission screen 4f has carried since it shipped.
class _PriceLine extends ConsumerWidget {
  final ShopperOrder order;

  const _PriceLine({required this.order});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final money = OrderMoney.of(order);

    if (money.showsBreakdown) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          _MoneyRow(label: l10n.checkoutSubtotal, value: money.goods),
          const SizedBox(height: 4),
          _MoneyRow(label: l10n.deliveryFee, value: money.recordedFee),
          const SizedBox(height: 6),
          _MoneyRow(label: l10n.total, value: money.total, isTotal: true),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        OrderAmount(value: money.headline),
        if (money.isGoodsOnly) ...<Widget>[
          const SizedBox(height: 1),
          Text(
            l10n.dashboardGoodsOnly,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: ref
                .localizedStyle(AgoraTokens.footnote115)
                .copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
        ],
      ],
    );
  }
}

/// A figure and its currency, pinned LTR and exempt from text scaling.
///
/// Both halves matter. A number and its currency read digits-first in both
/// languages — "1,175 EGP", "1,175 ج.م" — so the pair is pinned while its
/// position on the card follows the locale; and a figure that grew with the
/// text scale could be pushed out of a row it shares with a label, which is
/// the one thing a money row may never do. Screen 4f's `_Amount` is the same
/// treatment at the desktop sizes.
class OrderAmount extends ConsumerWidget {
  final double value;
  final TextStyle numeralStyle;

  const OrderAmount({
    super.key,
    required this.value,
    this.numeralStyle = AgoraTokens.numeral17,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;

    return MediaQuery.withNoTextScaling(
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: <Widget>[
            Text(
              orderPriceNumerals(value),
              maxLines: 1,
              style: AgoraTokens.numerals(AgoraTokens.numeral17).copyWith(
                fontSize: numeralStyle.fontSize,
                color: theme.colorScheme.onSurface,
              ),
            ),
            const SizedBox(width: 4),
            Text(
              l10n.egp,
              maxLines: 1,
              style: ref
                  .localizedStyle(AgoraTokens.label12)
                  .copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}

/// One line of a breakdown: a label that gives way, and a figure that does not.
///
/// The label is the only flexible child, so at 320 — 250 of card inside the
/// padding — it takes what the figure leaves (about 160 against a 78-wide
/// "1,175 EGP") and ellipsises there rather than squeezing the amount. The
/// amount cannot be squeezed at all: it is laid out at its natural width with
/// text scaling off.
class _MoneyRow extends ConsumerWidget {
  final String label;
  final double value;
  final bool isTotal;

  /// A second, smaller line under the label — the distance a fee was priced
  /// on, where the row carries one.
  final String? caption;

  const _MoneyRow({
    required this.label,
    required this.value,
    this.isTotal = false,
    this.caption,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final note = caption;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: ref
                    .localizedStyle(
                      isTotal ? AgoraTokens.title15 : AgoraTokens.body125,
                    )
                    .copyWith(
                      color: isTotal
                          ? theme.colorScheme.onSurface
                          : theme.colorScheme.onSurfaceVariant,
                    ),
              ),
              if (note != null)
                Text(
                  note,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ref
                      .localizedStyle(AgoraTokens.footnote115)
                      .copyWith(color: theme.colorScheme.onSurfaceVariant),
                ),
            ],
          ),
        ),
        const SizedBox(width: AgoraTokens.s10),
        OrderAmount(
          value: value,
          numeralStyle: isTotal ? AgoraTokens.numeral17 : AgoraTokens.label13,
        ),
      ],
    );
  }
}

/// Placed · Confirmed · Preparing · On the way · Delivered — or the pickup
/// ladder, or a sentence.
///
/// **Vertical, where the shipped version was horizontal**, and that is a
/// measurement rather than a preference. The card's track band is the page
/// inset off both sides of the frame and the card's own padding off that:
/// 424 − 36 − 2 − 32 = 354 at the frame, and 250 on a 320 phone. Three stages
/// had 83 each there and fitted. Five have 50, and "Confirmed", "Preparing"
/// and "Delivered" are single words with no break opportunity that measure
/// about that at 10.5px — so a horizontal five-stage track ellipsises three
/// labels out of five at 320, at a text scale of 1.0, before Arabic or an
/// accessibility setting touches it. Stacked, every label has the full 220
/// and cannot truncate at any scale in either language.
///
/// Screen 4f keeps the horizontal track: 380 ÷ 5 = 76 per stage inside its
/// timeline block, and 107 in the stacked case at 900. Same stages, same
/// `reachedIndex`, different orientation — the contract the two screens share
/// is *which* stages an order has, not how they are laid out.
class _Track extends ConsumerWidget {
  final ShopperOrder order;

  const _Track({required this.order});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final track = orderTrackOf(order);

    // An order that ended without a delivery says so in a sentence. A column
    // of unlit dots would put it back in a pipeline it has left.
    if (track == null) {
      return Padding(
        padding: const EdgeInsetsDirectional.only(top: AgoraTokens.s10),
        child: Text(
          orderClosedNote(l10n, order.status),
          style: ref
              .localizedStyle(AgoraTokens.body125)
              .copyWith(color: theme.colorScheme.onSurfaceVariant),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsetsDirectional.only(top: AgoraTokens.s14),
      child: OrderStatusSteps(
        track: track,
        dotBackground: theme.colorScheme.surfaceContainerLow,
      ),
    );
  }
}

/// How far one step of an [OrderTrack] has got.
enum _StepState { done, current, upcoming }

/// The redesign's order-status steps (`.ma-steps` in
/// `docs/design/redesign/shared/components.css`), drawn from the statuses the
/// business records and nothing else — [orderTrackOf] decides the stages and
/// how far the order got; this widget only paints them.
///
/// A step before the reached one is done (a filled primary dot with a check);
/// the reached one is current (a primary ring, bold label); the rest are
/// upcoming (an `outline` ring, muted label). When the order reached the last
/// stage (delivered, picked up) every step is done and none is current, as the
/// prototype draws a finished order. Connectors are 2px, primary out of a done
/// step and `outline` otherwise.
///
/// Status, not tracking (founder decision M-16): the labels are the ladder's
/// own words, with no courier, no position and no estimate.
///
/// [direction] keeps each screen's live orientation: vertical on 2f's card
/// and on the phone order page, where five labels side by side would
/// truncate at 320; horizontal inside 4f's timeline block and on the desktop
/// order page. [dotBackground] is the surface the steps sit on, so an upcoming dot and the current dot's inner ring read
/// as holes in it rather than as a second colour.
class OrderStatusSteps extends ConsumerWidget {
  final OrderTrack track;
  final Axis direction;
  final Color? dotBackground;

  const OrderStatusSteps({
    super.key,
    required this.track,
    this.direction = Axis.vertical,
    this.dotBackground,
  });

  _StepState _stateOf(int index) {
    final last = track.stages.length - 1;
    final allDone = track.reachedIndex >= last;
    if (allDone || index < track.reachedIndex) return _StepState.done;
    if (index == track.reachedIndex) return _StepState.current;
    return _StepState.upcoming;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final background = dotBackground ?? theme.colorScheme.surfaceContainerLow;
    final count = track.stages.length;

    Color connectorAfter(int index) => _stateOf(index) == _StepState.done
        ? theme.colorScheme.primary
        : theme.colorScheme.outline;

    if (direction == Axis.horizontal) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          for (var i = 0; i < count; i++)
            Expanded(
              child: _HorizontalStep(
                label: orderTrackStageLabel(l10n, track.stages[i]),
                state: _stateOf(i),
                background: background,
                leadingConnector: i == 0 ? null : connectorAfter(i - 1),
                trailingConnector: i == count - 1 ? null : connectorAfter(i),
              ),
            ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        for (var i = 0; i < count; i++)
          _VerticalStep(
            label: orderTrackStageLabel(l10n, track.stages[i]),
            state: _stateOf(i),
            background: background,
            connector: i == count - 1 ? null : connectorAfter(i),
          ),
      ],
    );
  }
}

/// One step's dot, in its three states.
class _StepDot extends StatelessWidget {
  final _StepState state;
  final Color background;

  const _StepDot({required this.state, required this.background});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    switch (state) {
      case _StepState.done:
        return Container(
          width: _stepDot,
          height: _stepDot,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: scheme.primary,
          ),
          child: Icon(
            Icons.check_rounded,
            size: _stepCheck,
            color: scheme.onPrimary,
          ),
        );
      case _StepState.current:
        return Container(
          width: _stepDot,
          height: _stepDot,
          padding: const EdgeInsets.all(_stepCurrentGap),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: background,
            border: Border.all(color: scheme.primary, width: _stepRing),
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: background,
              border: Border.all(
                color: scheme.primary,
                width: _stepCurrentInner,
              ),
            ),
          ),
        );
      case _StepState.upcoming:
        return Container(
          width: _stepDot,
          height: _stepDot,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: background,
            border: Border.all(color: scheme.outline, width: _stepRing),
          ),
        );
    }
  }
}

/// The label's colour and weight: done and current in `onSurface` (current
/// bold), upcoming muted.
TextStyle _stepLabelStyle(
  BuildContext context,
  TextStyle base,
  _StepState state,
) {
  final scheme = Theme.of(context).colorScheme;
  return base.copyWith(
    color: state == _StepState.upcoming
        ? scheme.onSurfaceVariant
        : scheme.onSurface,
    fontWeight:
        state == _StepState.current ? FontWeight.w700 : FontWeight.w500,
  );
}

/// A vertical step: the dot with its connector running down to the next one,
/// and the label beside it.
///
/// `IntrinsicHeight` so the connector runs the full height of the row even
/// when the label wraps to two lines; five short rows, so it is cheap.
class _VerticalStep extends ConsumerWidget {
  final String label;
  final _StepState state;
  final Color background;

  /// The connector down to the next step, or null on the last one.
  final Color? connector;

  const _VerticalStep({
    required this.label,
    required this.state,
    required this.background,
    required this.connector,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final line = connector;

    return Semantics(
      label: label,
      selected: state == _StepState.current,
      excludeSemantics: true,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            SizedBox(
              width: _stepDot,
              child: Column(
                children: <Widget>[
                  _StepDot(state: state, background: background),
                  if (line != null)
                    Expanded(
                      child: Center(
                        child: SizedBox(
                          width: _stepConnector,
                          child: ColoredBox(color: line),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: _stepLabelGapVertical),
            // The only flexible child, against one 32 dot: the label absorbs
            // every width from 320 up and the row cannot overflow.
            Expanded(
              child: Padding(
                padding: EdgeInsetsDirectional.only(
                  top: 6,
                  bottom: line == null ? 0 : _stepVerticalGap,
                ),
                child: Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: _stepLabelStyle(
                    context,
                    ref.localizedStyle(AgoraTokens.body135),
                    state,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A horizontal step: half a connector either side of the dot, and the label
/// centred under it. Equal `Expanded` stages, so no stage assumes a width —
/// 76 each inside 4f's 380 block — and the label keeps 4f's 10.5 size, which
/// "Preparing" needs to fit there.
class _HorizontalStep extends ConsumerWidget {
  final String label;
  final _StepState state;
  final Color background;
  final Color? leadingConnector;
  final Color? trailingConnector;

  const _HorizontalStep({
    required this.label,
    required this.state,
    required this.background,
    required this.leadingConnector,
    required this.trailingConnector,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    Widget half(Color? color) => Expanded(
          child: Center(
            child: SizedBox(
              height: _stepConnector,
              width: double.infinity,
              child: color == null ? null : ColoredBox(color: color),
            ),
          ),
        );

    return Semantics(
      label: label,
      selected: state == _StepState.current,
      excludeSemantics: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          SizedBox(
            height: _stepDot,
            child: Row(
              children: <Widget>[
                half(leadingConnector),
                _StepDot(state: state, background: background),
                half(trailingConnector),
              ],
            ),
          ),
          const SizedBox(height: _stepLabelGapHorizontal),
          Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: _stepLabelStyle(
              context,
              ref.localizedStyle(AgoraTokens.timelineLabel105),
              state,
            ),
          ),
        ],
      ),
    );
  }
}

/// Two actions, both of which go somewhere real.
///
/// The spec's pair is "Track order · Details". There is no tracking in this
/// backend — no courier, no per-status timestamps, and `orderTrackingComingSoon`
/// in `app_localizations.dart` is the admission — so the track above this row
/// *is* the tracking, and the button that would have opened it is replaced by
/// the thing a shopper actually does when they want to know where an order is:
/// ask the store. Chat is a real conversation through `MessagesPro.saveRoom`,
/// the same call screen 2b's chat pill makes.
///
/// A delivered order swaps chat for "Write a review", which is the moment the
/// ranking gets fed — and keeps Details, because a receipt is most of the
/// reason anyone opens a finished order.
class _CardActions extends ConsumerWidget {
  final ShopperOrder order;

  const _CardActions({required this.order});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    // Who owns this order's store, from the store row itself
    // (`storeOwnershipProvider`, ranking's review_providers.dart), so an owner
    // of several stores is recognised at every one of them, not only the first
    // (`orderOwnStoreIdProvider` read one). The store's action — a review the
    // `reviews_reject_self` trigger would refuse, or a chat with yourself —
    // shows only once the row says `notOwner`; while it is `unknown` it is
    // hidden, so nothing flashes and then vanishes.
    final storeActionAllowed = order.hasStore &&
        ref.watch(storeOwnershipProvider(order.storeId)) ==
            StoreOwnership.notOwner;

    final Widget? leading;
    if (!storeActionAllowed) {
      leading = null;
    } else if (order.canReview) {
      // Secondary, not the plum fill: a list of finished orders would
      // otherwise carry one filled plum button per delivered card, against
      // the redesign's one primary per screen.
      leading = _OrderAction(
        icon: Icons.edit_outlined,
        label: l10n.writeReview,
        // Screen 2d's own presentation — the 120 top inset, the r24 corner and
        // the 44×4 handle belong to the sheet's route, not to the widget, so a
        // call site that rolled its own lost all three.
        onTap: () => WriteReviewSheet.show(context, storeId: order.storeId),
      );
    } else {
      leading = _OrderAction(
        icon: Icons.chat_bubble_outline_rounded,
        label: l10n.storeChatAction,
        onTap: () => openOrderStoreChat(context, ref, order),
      );
    }

    final details = _OrderAction(
      icon: Icons.receipt_long_outlined,
      label: l10n.details,
      onTap: () => openShopperOrderPage(context, order),
    );

    // A row with no store behind it is Details alone, full width — not a
    // disabled button and not one that apologises when tapped.
    final Widget pair = leading == null
        ? details
        : Row(
            children: <Widget>[
              Expanded(child: leading),
              const SizedBox(width: _actionGap),
              Expanded(child: details),
            ],
          );

    if (!order.canShopperCancel) return pair;

    // Its own full-width line under the pair, not a third button in the row:
    // at 320 the card's inner width is ~256, and three 40h buttons would leave
    // each about 79 for an icon and an Arabic label.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        pair,
        const SizedBox(height: _actionGap),
        OrderCancelAction(
          key: ValueKey<String>('orderCancel:${order.id}'),
          order: order,
        ),
      ],
    );
  }
}

// ── Store chat ──────────────────────────────────────────────────────────────

/// Opens this store's conversation, creating it on first message — the same
/// call, and the same signed-out behaviour, as screen 2b's chat pill.
///
/// `saveRoom` is given the store name **as the row stores it**, placeholder
/// and all: that value is written to a chat room and read back by the other
/// side, so putting this reader's language into it would stamp Arabic UI
/// copy on a record. Only the title this shopper sees is localised.
Future<void> openOrderStoreChat(
  BuildContext context,
  WidgetRef ref,
  ShopperOrder order,
) async {
  final messenger = ScaffoldMessenger.of(context);
  final l10n = AppLocalizations.of(context)!;
  final storeLabel = orderStoreNameLabel(l10n, order.storeName);
  final user = ref.read(authStateStraem).valueOrNull;

  if (user == null) {
    context.push('/SignInPage');
    return;
  }

  final photoUrl = resolveMediaUrl(
    order.storePhotoUrl,
    bucketCandidates: storeImageBuckets,
  );
  final messages = ref.read(sendMessageNotifer);

  try {
    final room = await messages.saveRoom(
      senderId: order.storeId,
      roomId: order.storeId,
      photoUrl: photoUrl,
      userName: messages.name,
      storeName: order.storeName,
    );

    if (!context.mounted) return;

    context.pushNamed(
      'chatPage',
      extra: ChatPageArgs(
        title: storeLabel,
        roomId: room['roomId']?.toString() ?? '',
        storeId: order.storeId,
        photoUrl: photoUrl,
        userId: room['userId']?.toString() ?? '',
        showFavoriteAction: true,
      ).toMap(),
    );
  } catch (error) {
    AppLogger.error('Could not open chat for order ${order.id}: $error');
    if (!context.mounted) return;
    messenger.showSnackBar(
      SnackBar(
        content: Text(l10n.storeChatUnavailable),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}

// ── Cancel ──────────────────────────────────────────────────────────────────

/// The shopper's "Cancel order", shared by 2f's card, 4f's timeline block and
/// the order page, so the three cannot disagree about when it shows or what
/// it does. Callers show it only when [ShopperOrder.canShopperCancel].
///
/// The write is `OrderRepository.setOrderStatus(status: 'cancelled')`, the
/// verb the store's ladder uses. `marketplace_set_order_status` admits the
/// order's own shopper (20260912_order_status_ladder.sql:152, :160-172) and
/// refuses a cancel once the order is past `preparing` (`:207-221`). On an
/// un-migrated database the repository falls back to a direct UPDATE, which
/// `orders_user_access` admits for the shopper. That path has no rank check, so
/// the `pending`/`confirmed` gate is the only guard there.
///
/// Stock: nothing to restore. No migration decrements `products` at checkout,
/// and the status function does not touch it.
///
/// No notification is sent. `marketplace_create_notification` admits an
/// `orderstatusupdate` row only from the store owner to the shopper
/// (20260914_fix_notification_rpc_types.sql:198, :212), and no trigger on
/// `orders` writes one. The store sees the cancellation in its realtime order
/// queue until that function gains a shopper-to-store branch.
///
/// Stateful for the busy flag: a second tap while the first call is in flight
/// does nothing, and the button shows that it is working.
class OrderCancelAction extends ConsumerStatefulWidget {
  final ShopperOrder order;

  /// Called after a successful cancel while this widget is still mounted. No
  /// caller passes one today: the order page reads the live stream, so it
  /// redraws the order as cancelled rather than closing.
  final VoidCallback? onCancelled;

  const OrderCancelAction({super.key, required this.order, this.onCancelled});

  @override
  ConsumerState<OrderCancelAction> createState() => _OrderCancelActionState();
}

class _OrderCancelActionState extends ConsumerState<OrderCancelAction> {
  /// True while the status call is in flight. Drawn as a spinner.
  bool _busy = false;

  /// True while the confirm dialog is open, so a double tap cannot stack two
  /// dialogs. Not drawn: the dialog's barrier already covers the button.
  bool _asking = false;

  Future<void> _cancel() async {
    if (_busy || _asking) return;
    final order = widget.order;
    if (order.id.isEmpty) return;

    // Everything used after an await is taken now. Realtime can move the row
    // to the Completed tab, disposing this widget, the moment the write lands,
    // and a `ref` used after dispose throws.
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final container = ProviderScope.containerOf(context, listen: false);
    final repository = ref.read(orderRepositoryProvider);

    _asking = true;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => const _ShopperCancelDialog(),
    );
    _asking = false;
    if (confirmed != true || !mounted) return;

    setState(() => _busy = true);

    String? failure;
    try {
      final result = await repository.setOrderStatus(
        orderId: order.id,
        status: 'cancelled',
      );
      if (!result.success) {
        final code = result.error?.code ?? '';
        AppLogger.warning(
          'Cancel refused for order ${order.id}: $code '
          '${result.error?.message ?? ''}',
        );
        failure = code == 'order_already_shipped' || code == 'order_finalized'
            ? l10n.ordersCancelTooLate
            : l10n.ordersCancelFailed;
      }
    } catch (error, stackTrace) {
      // `setOrderStatus` promises not to throw; this is the guard in case it
      // ever does, so the button never sticks on its spinner in silence.
      AppLogger.error(
        'Could not cancel order ${order.id}: $error',
        error,
        stackTrace,
      );
      failure = l10n.ordersCancelFailed;
    }

    if (failure != null) {
      if (mounted) setState(() => _busy = false);
      messenger.showSnackBar(
        SnackBar(content: Text(failure), behavior: SnackBarBehavior.floating),
      );
      return;
    }

    // The source stream, not a Provider derived from it: invalidating
    // `youActiveOrderCountProvider` or `accountOrderTotalProvider` would only
    // re-map the cached snapshot. Realtime normally carries the new status by
    // itself; this covers a session whose channel has dropped.
    container.invalidate(getUserOrders);
    messenger.showSnackBar(
      SnackBar(
        content: Text(l10n.ordersCancelDone),
        behavior: SnackBarBehavior.floating,
      ),
    );

    // The cancel has already happened. Telling the store is best effort and
    // deliberately not awaited, so the button never waits on a store
    // read and an RPC: a failure is logged, never shown, and never reads as a
    // failed cancel. Read through the container, which outlives this widget.
    container
        .read(notificationRepositoryProvider)
        .sendOrderCancelledByShopperNotification(
          storeId: order.storeId,
          orderId: order.id,
          orderNumber: order.reference,
        )
        .then((notified) {
      if (!notified) {
        AppLogger.warning(
          'Store was not notified of the cancel of order ${order.id}.',
        );
      }
    }).catchError((Object error, StackTrace stackTrace) {
      AppLogger.error(
        'Could not notify the store of the cancel of order ${order.id}: '
        '$error',
        error,
        stackTrace,
      );
    });

    if (!mounted) return;
    setState(() => _busy = false);
    widget.onCancelled?.call();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final color = Theme.of(context).colorScheme.error;
    final label = l10n.storeOrderCancelAction;

    return Semantics(
      button: true,
      enabled: !_busy,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(AgoraTokens.r11),
        child: InkWell(
          onTap: _busy ? null : _cancel,
          borderRadius: BorderRadius.circular(AgoraTokens.r11),
          child: Container(
            height: AgoraTokens.secondaryButtonMin,
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: AgoraTokens.s10,
            ),
            // The redesign's `.ma-btn--danger`: danger text and glyph, the
            // ordinary `outline` control edge.
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AgoraTokens.r11),
              border: Border.all(
                color: Theme.of(context).colorScheme.outline,
                width: AgoraTokens.hairlineWidth,
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                if (_busy)
                  SizedBox.square(
                    dimension: AgoraTokens.icon15,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: color,
                    ),
                  )
                else
                  Icon(
                    Icons.close_rounded,
                    size: AgoraTokens.icon15,
                    color: color,
                  ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: ref
                        .localizedStyle(AgoraTokens.title14)
                        .copyWith(color: color),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Asks before the one step with no way back. The title and the two buttons
/// are the store dialog's words, which read the same from either side; the
/// body is the shopper's own, because the store's says "the shopper is told".
class _ShopperCancelDialog extends ConsumerWidget {
  const _ShopperCancelDialog();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    return AlertDialog(
      title: Text(
        l10n.storeOrderCancelTitle,
        style: ref
            .localizedStyle(AgoraTokens.title17)
            .copyWith(color: theme.colorScheme.onSurface),
      ),
      content: Text(
        l10n.ordersCancelBody,
        style: ref
            .localizedStyle(AgoraTokens.body135)
            .copyWith(color: theme.colorScheme.onSurfaceVariant),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(
            l10n.storeOrderKeepOrder,
            style: ref.localizedStyle(AgoraTokens.label125),
          ),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(true),
          style: TextButton.styleFrom(foregroundColor: theme.colorScheme.error),
          child: Text(
            l10n.storeOrderCancelAction,
            style: ref.localizedStyle(AgoraTokens.label125),
          ),
        ),
      ],
    );
  }
}

/// Spec 2f: "Buttons 40 h r11", in the redesign's roles: the primary is a
/// plum fill (`primary` / `onPrimary`), and the secondary (`.ma-btn--secondary`)
/// is plum text on the card surface with an `outline` edge.
class _OrderAction extends ConsumerWidget {
  final IconData? icon;
  final String label;
  /// Every order action is secondary today (one plum per screen); the
  /// primary look is kept for when one is needed.
  final bool isPrimary = false;
  final VoidCallback onTap;

  const _OrderAction({
    this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final foreground = isPrimary ? scheme.onPrimary : scheme.primary;

    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: isPrimary ? scheme.primary : Colors.transparent,
        borderRadius: BorderRadius.circular(AgoraTokens.r11),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AgoraTokens.r11),
          child: ExcludeSemantics(
            child: Container(
              height: AgoraTokens.secondaryButtonMin,
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: AgoraTokens.s10,
              ),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AgoraTokens.r11),
                border: isPrimary
                    ? null
                    : Border.all(
                        color: scheme.outline,
                        width: AgoraTokens.hairlineWidth,
                      ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  if (icon != null) ...<Widget>[
                    Icon(icon, size: AgoraTokens.icon15, color: foreground),
                    const SizedBox(width: 6),
                  ],
                  // Flexible, so a long label at a large text scale ellipsises
                  // instead of overflowing a 120-wide half-card at 320.
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: ref
                          .localizedStyle(AgoraTokens.title14)
                          .copyWith(color: foreground),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ── Details ─────────────────────────────────────────────────────────────────

/// The shopper's order page for [orderId] (`/UserOrders/:orderId`, route
/// name `ShopperOrder`). One place builds the path, so 2f's card, 4f's
/// actions and the notification focus on 2f cannot drift apart.
String shopperOrderPath(String orderId) =>
    '/UserOrders/${Uri.encodeComponent(orderId)}';

/// Opens [order]'s own page (`ShopperOrderPage`, `order_page.dart`).
///
/// It used to be a bottom sheet over the list. A page has a URL, so a
/// notification or a shared link lands on the order itself, and it stays
/// live: the page re-reads `getUserOrders`, so a status the store moves, or
/// the shopper's own cancel, redraws it instead of leaving a stale snapshot.
/// A row with no id has no page to open, so nothing happens.
void openShopperOrderPage(BuildContext context, ShopperOrder order) {
  final id = order.id.trim();
  if (id.isEmpty) return;
  context.push(shopperOrderPath(id));
}

/// The receipt: the store, every line of the order, what it cost, where it
/// went, how it was paid, when it was placed and how far it has got — the body
/// of `ShopperOrderPage` on both compositions.
///
/// Read off one `ShopperOrder`, so it cannot show a field the list did not
/// have. The old receipt sheet's order, kept: reference · placed · status ·
/// address (or pickup) · payment · status steps · items · money · cancel. The
/// store row on top is the card's store action (chat, or "Write a review" once
/// delivered) beside the name it belongs to, under the card's rules: no action
/// on a row with no real store, or on the store this account owns.
class OrderDetailsContent extends ConsumerWidget {
  final ShopperOrder order;

  /// Vertical on the phone, where five labels side by side would truncate at
  /// 320; horizontal on the desktop page, the way 4f's timeline block draws it.
  final Axis stepsDirection;

  const OrderDetailsContent({
    super.key,
    required this.order,
    this.stepsDirection = Axis.vertical,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final placed = orderPlacedLabel(
      Localizations.localeOf(context).languageCode,
      order.placedAt,
    );
    final money = OrderMoney.of(order);
    final track = orderTrackOf(order);
    final storeLabel = orderStoreNameLabel(l10n, order.storeName);
    // The distance the fee was priced on, where the row recorded one. It is
    // the only explanation of the figure the schema actually holds, and it is
    // dropped rather than guessed when it is absent or zero.
    final double? km = order.deliveryDistanceKm;
    final String? distance = money.showsBreakdown && km != null && km > 0
        ? l10n.ordersDeliveryDistance(orderPriceNumerals(km))
        : null;

    // 2f's card rule (`_CardActions`).
    // Who owns this order's store, from the store row itself
    // (`storeOwnershipProvider`, ranking's review_providers.dart), so an owner
    // of several stores is recognised at every one of them, not only the first
    // (`orderOwnStoreIdProvider` read one). The store's action — a review the
    // `reviews_reject_self` trigger would refuse, or a chat with yourself —
    // shows only once the row says `notOwner`; while it is `unknown` it is
    // hidden, so nothing flashes and then vanishes.
    final storeActionAllowed = order.hasStore &&
        ref.watch(storeOwnershipProvider(order.storeId)) ==
            StoreOwnership.notOwner;
    final Widget? storeAction;
    if (!storeActionAllowed) {
      storeAction = null;
    } else if (order.canReview) {
      storeAction = _OrderAction(
        icon: Icons.edit_outlined,
        label: l10n.writeReview,
        onTap: () => WriteReviewSheet.show(context, storeId: order.storeId),
      );
    } else {
      storeAction = _OrderAction(
        icon: Icons.chat_bubble_outline_rounded,
        label: l10n.storeChatAction,
        onTap: () => openOrderStoreChat(context, ref, order),
      );
    }

    const Widget sectionGap = SizedBox(height: AgoraTokens.s18);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        // The store, and the one thing a shopper does with it from here.
        if (storeLabel.isNotEmpty || storeAction != null) ...<Widget>[
          Row(
            children: <Widget>[
              Icon(
                Icons.storefront_outlined,
                size: AgoraTokens.icon19,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: AgoraTokens.s10),
              Expanded(
                child: Text(
                  storeLabel,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: ref
                      .localizedStyle(AgoraTokens.title15)
                      .copyWith(color: theme.colorScheme.onSurface),
                ),
              ),
            ],
          ),
          // Its own full-width line, as 2f places Cancel: beside the name,
          // "Write a review" would ellipsise even at the 424 frame.
          if (storeAction != null) ...<Widget>[
            const SizedBox(height: AgoraTokens.s10),
            storeAction,
          ],
          const SizedBox(height: AgoraTokens.s14),
          Divider(
            height: AgoraTokens.hairlineWidth,
            thickness: AgoraTokens.hairlineWidth,
            color: AgoraTokens.hairlineOn(context),
          ),
          const SizedBox(height: AgoraTokens.s14),
        ],
        // The full reference, verbatim — the card's short handle is a tail of
        // this string, and this is the one to read back to a store.
        if (order.reference.isNotEmpty)
          _DetailRow(
            label: l10n.ordersReferenceLabel,
            value: order.reference,
            isLatin: true,
          ),
        if (placed != null)
          _DetailRow(label: l10n.ordersStagePlaced, value: placed),
        _StatusRow(label: l10n.orderStatus, order: order),
        // A pickup order has no delivery address, and an empty row would read
        // as a missing one; it names where the goods are collected instead.
        if (order.isPickup)
          _DetailRow(
            label: l10n.pickup,
            value:
                storeLabel.isNotEmpty ? storeLabel : l10n.productInStorePickup,
          )
        else if (order.address.isNotEmpty)
          // Not forced LTR: an address is free text the shopper typed, and it
          // is as likely to be Arabic as Latin.
          _DetailRow(label: l10n.deliveryAddress, value: order.address),
        _DetailRow(
          label: l10n.ordersPaymentLabel,
          value: orderPaymentLabel(l10n, order.paymentMethod),
        ),
        // The redesign's Status section: the card's steps on a `--surface-2`
        // inset. An order that ended without a delivery gets the card's
        // sentence instead of a row of unlit dots.
        sectionGap,
        Text(
          eyebrowText(context, l10n.orderStatus),
          style: eyebrowStyle(context, ref)
              .copyWith(color: theme.colorScheme.onSurfaceVariant),
        ),
        const SizedBox(height: AgoraTokens.s10),
        if (track != null)
          Container(
            padding: const EdgeInsetsDirectional.all(AgoraTokens.s16),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainer,
              borderRadius: BorderRadius.circular(AgoraTokens.r12),
            ),
            child: OrderStatusSteps(
              track: track,
              direction: stepsDirection,
              dotBackground: theme.colorScheme.surfaceContainer,
            ),
          )
        else
          Text(
            orderClosedNote(l10n, order.status),
            style: ref
                .localizedStyle(AgoraTokens.body125)
                .copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
        if (order.items.isNotEmpty) ...<Widget>[
          sectionGap,
          Text(
            eyebrowText(context, l10n.items),
            style: eyebrowStyle(context, ref)
                .copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: AgoraTokens.s10),
          for (final item in order.items)
            _ItemRow(item: item, language: ref.currentLanguage),
        ],
        const SizedBox(height: AgoraTokens.s14),
        Divider(
          height: AgoraTokens.hairlineWidth,
          thickness: AgoraTokens.hairlineWidth,
          color: AgoraTokens.hairlineOn(context),
        ),
        const SizedBox(height: AgoraTokens.s14),
        // With a fee recorded this is a real receipt; without one it says
        // which half of the money it is showing.
        if (money.showsBreakdown) ...<Widget>[
          _MoneyRow(label: l10n.checkoutSubtotal, value: money.goods),
          const SizedBox(height: AgoraTokens.s10),
          _MoneyRow(
            label: l10n.deliveryFee,
            value: money.recordedFee,
            caption: distance,
          ),
          const SizedBox(height: AgoraTokens.s14),
          _MoneyRow(label: l10n.total, value: money.total, isTotal: true),
        ] else
          _MoneyRow(
            label: l10n.total,
            value: money.headline,
            isTotal: true,
            // The same three words screen 4f has always carried under this
            // figure, rather than a second sentence saying the same thing.
            caption: money.isGoodsOnly ? l10n.dashboardGoodsOnly : null,
          ),
        if (order.canShopperCancel) ...<Widget>[
          sectionGap,
          // No `onCancelled`: the page reads the live stream, which the
          // action invalidates, so the order redraws as cancelled and this
          // button goes with it (`canShopperCancel` turns false).
          OrderCancelAction(
            key: ValueKey<String>('orderCancel:${order.id}'),
            order: order,
          ),
        ],
      ],
    );
  }
}

/// The receipt's status line: the card's pill rather than a bare word, so the
/// page and the list show one status the same way.
class _StatusRow extends ConsumerWidget {
  final String label;
  final ShopperOrder order;

  const _StatusRow({required this.label, required this.order});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: AgoraTokens.s10),
      child: Row(
        children: <Widget>[
          Expanded(
            flex: 2,
            child: Text(
              label,
              style: ref
                  .localizedStyle(AgoraTokens.body125)
                  .copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
          ),
          const SizedBox(width: AgoraTokens.s10),
          Expanded(
            flex: 3,
            child: Align(
              alignment: AlignmentDirectional.centerEnd,
              child: OrderStatusPill(order: order),
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends ConsumerWidget {
  final String label;
  final String value;

  /// The order reference is a machine string — `ORD-1757…`, or a UUID.
  /// Mirroring it corrupts it, so it is rendered LTR whatever the locale.
  final bool isLatin;

  const _DetailRow({
    required this.label,
    required this.value,
    this.isLatin = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: AgoraTokens.s10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          // Fixed proportions rather than a fixed width: the label column has
          // to hold "عنوان التوصيل" as well as "Payment".
          Expanded(
            flex: 2,
            child: Text(
              label,
              style: ref
                  .localizedStyle(AgoraTokens.body125)
                  .copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
          ),
          const SizedBox(width: AgoraTokens.s10),
          Expanded(
            flex: 3,
            child: Text(
              value,
              textAlign: TextAlign.end,
              textDirection: isLatin ? TextDirection.ltr : null,
              style: ref
                  .localizedStyle(AgoraTokens.body125)
                  .copyWith(color: theme.colorScheme.onSurface),
            ),
          ),
        ],
      ),
    );
  }
}

class _ItemRow extends ConsumerWidget {
  final ShopperOrderItem item;
  final String language;

  const _ItemRow({required this.item, required this.language});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;

    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: AgoraTokens.s10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  orderProductNameLabel(l10n, item.name),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: ref
                      .localizedStyle(AgoraTokens.body135)
                      .copyWith(color: theme.colorScheme.onSurface),
                ),
                Text(
                  '× ${orderLocaleInt(language, item.quantity)}',
                  style: ref
                      .localizedStyle(AgoraTokens.body125)
                      .copyWith(color: theme.colorScheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
          const SizedBox(width: AgoraTokens.s10),
          Text(
            '${orderPriceNumerals(item.subtotal)} ${l10n.egp}',
            textDirection: TextDirection.ltr,
            style: AgoraTokens.numerals(AgoraTokens.label13)
                .copyWith(color: theme.colorScheme.onSurface),
          ),
        ],
      ),
    );
  }
}

// ── Copy ────────────────────────────────────────────────────────────────────

/// An eyebrow's word, cased for the active script.
///
/// `toUpperCase()` is a no-op on Arabic, so the merged screens already drop it
/// there (1a's tier chip, 1c's promoted eyebrow). This is the same call.
String eyebrowText(BuildContext context, String label) =>
    AgoraTokens.isArabic(context) ? label : label.toUpperCase();

/// [AgoraTokens.eyebrow10] with its caps tracking removed in Arabic.
///
/// The other half of the same fix, and not cosmetic: the eyebrow carries
/// `letterSpacing: 1.2`, and positive tracking on Arabic pulls apart the
/// cursive joins — the word renders as disconnected letterforms rather than a
/// word. `localizedStyle` resizes and re-leads for Alexandria but does not
/// touch tracking, so it cannot catch this on its own.
TextStyle eyebrowStyle(BuildContext context, WidgetRef ref) {
  final base = ref.localizedStyle(AgoraTokens.eyebrow10);
  return AgoraTokens.isArabic(context) ? base.copyWith(letterSpacing: 0) : base;
}

/// The status, in the vocabulary the schema actually writes.
///
/// An unrecognised value is printed as it was stored rather than mapped to a
/// friendly guess: a status this screen has never heard of is exactly the case
/// where inventing a word would mislead.
String orderStatusLabel(AppLocalizations l10n, String status) {
  switch (status) {
    case 'pending':
      return l10n.pending;
    case 'confirmed':
      return l10n.confirmed;
    case 'preparing':
      return l10n.ordersStatusPreparing;
    // Allowed by the `orders.status` CHECK though nothing in the app writes it
    // today; a row carrying it printed the raw English token.
    case 'ready':
      return l10n.arFixAOrderStatusReady;
    case 'out_for_delivery':
    case 'shipped':
      return l10n.ordersStatusOnTheWay;
    case 'delivered':
    case 'completed':
      return l10n.delivered;
    case 'cancelled':
    case 'canceled':
      return l10n.cancelled;
    // Both are in `settledOrderStatuses`, so an order can carry either and
    // land in the Completed tab. Until now they fell through to `default` and
    // an Arabic reader was shown the raw English token.
    case 'refunded':
      return l10n.ordersStatusRefunded;
    case 'returned':
      return l10n.ordersStatusReturned;
    case '':
      return l10n.pending;
    default:
      return status;
  }
}

String orderTrackStageLabel(AppLocalizations l10n, OrderTrackStage stage) {
  switch (stage) {
    case OrderTrackStage.placed:
      return l10n.ordersStagePlaced;
    case OrderTrackStage.confirmed:
      return l10n.confirmed;
    case OrderTrackStage.preparing:
      return l10n.ordersStatusPreparing;
    case OrderTrackStage.onTheWay:
      return l10n.ordersStatusOnTheWay;
    case OrderTrackStage.delivered:
      return l10n.delivered;
    case OrderTrackStage.pickedUp:
      return l10n.ordersStagePickedUp;
  }
}

/// What is said in place of a track, for an order that ended without one.
///
/// A refunded or returned order was **not** cancelled — one of them was
/// delivered first — so it does not get the cancelled sentence. Both get a
/// neutral one, and the pill above carries the word for which it was.
String orderClosedNote(AppLocalizations l10n, String status) =>
    status == 'cancelled' || status == 'canceled'
        ? l10n.ordersNoTimelineForCancelled
        : l10n.ordersNoTimelineForClosed;

/// Store names `_enrichOrders` still writes in English: the item-level
/// fallback (`items_detail[].store_name`). The order-level one is now `''`.
/// Kept too for any row enriched by an older build.
const Set<String> _storeNamePlaceholders = <String>{'Store unavailable'};

/// The same for a product: the item-level fallback `'Product'`, and the old
/// order-level `'Product not available'`, which is now `''`.
const Set<String> _productNamePlaceholders = <String>{
  'Product',
  'Product not available',
};

/// The store's name, or the localised admission that there is not one.
///
/// An unresolved store reaches this as `''` (order level) or as the English
/// placeholder (item level), and both order screens used to print the English
/// as if it were a business name, in Arabic as well. The row carries an
/// absence; the word for it belongs to the reader's language.
///
/// An empty value reads as "Store unavailable" too. Until 2026-09-14
/// `_enrichOrders` never produced an empty order-level name (it wrote the
/// placeholder), so this keeps 2f and 4f printing exactly what they printed.
String orderStoreNameLabel(AppLocalizations l10n, String raw) {
  final name = raw.trim();
  if (name.isEmpty || _storeNamePlaceholders.contains(name)) {
    return l10n.storeUnavailable;
  }
  return name;
}

/// The product's name, or the localised admission that there is not one.
/// Empty reads as unavailable, for the reason [orderStoreNameLabel] gives.
String orderProductNameLabel(AppLocalizations l10n, String raw) {
  final name = raw.trim();
  if (name.isEmpty || _productNamePlaceholders.contains(name)) {
    return l10n.ordersProductUnavailable;
  }
  return name;
}

String orderPaymentLabel(AppLocalizations l10n, String method) {
  switch (method) {
    case 'card':
      return l10n.card;
    case 'online':
      return l10n.online;
    case 'wallet':
      return l10n.wallet;
    case 'cash':
    case '':
      return l10n.cash;
    default:
      return method;
  }
}
