// The desktop order card and the compact finished-order row — spec 4f, "Order
// card r18 · header pad 16/20 · thumb 54 r13 · Timeline block 380 w · dots 10
// · buttons 40 h r11".
//
// OWN-WORLD: the account's history inside the app's chrome, themed throughout,
//   as 2f's card is.
// HONESTY — the same rules 2f's card keeps, because it is the same order and
// the same code: every rule below is `orders_sections.dart`'s, imported.
//   · The track is `orderTrackOf`, verbatim: Placed · Confirmed · Preparing ·
//     On the way · Delivered for a delivery, Placed · Confirmed · Preparing ·
//     Picked up for an in-store order (`isPickup`, which reads both 'in_store'
//     and 'pickup'), and a sentence instead of dots for one that ended without
//     a delivery. The real status word is also the pill.
//   · The stages are laid out horizontally here and vertically on the phone —
//     380 ÷ 5 = 76 per stage inside the timeline block, and 107 in the stacked
//     case at 900, where the phone's 250 would truncate three labels out of
//     five. Same stages, same reached index; only the orientation differs.
//   · A stage lights only when a row actually says so. Both checkout RPCs
//     insert an order as `pending` and then set it to `confirmed` in the same
//     call (20260912_add_order_delivery_fee.sql), so a new order arrives at
//     Confirmed. Only a legacy row, or one written some other way, sits at
//     Placed.
//   · The spec's "TOTAL 1,175 EGP" follows one money rule, `OrderMoney`:
//     `total_price` is the goods, `delivery_fee` is `double?`, and null means
//     no fee was recorded — never zero, never "free". With a fee recorded the
//     header prints the real total over its two parts; without one it prints
//     the goods and keeps 3c's "goods only" footnote, except on a pickup
//     order, where the goods *are* what was paid.
//   · "Delivering to …" is `delivery_address` verbatim, and nothing at all for
//     a pickup order or an empty column.
//   · Store and product names `_enrichOrders` could not resolve arrive as
//     English placeholders. They are absences, and they are rendered through
//     `orderStoreNameLabel` / `orderProductNameLabel` so an Arabic reader is
//     not shown an English sentence where a name should be.
//   · "Track order" is not drawn: there is no tracking screen
//     (`orderTrackingComingSoon` is the admission). As on 2f, its slot is
//     chat with the store — a real conversation — and "Details" is 2f's
//     receipt sheet (see `_openDetails`).
//   · "Write a review" appears only on a delivered order with a real store
//     id, and never on the store this account owns — the one review the
//     `reviews_reject_self` trigger would refuse (2c's rule, failing open
//     when either id is unknown).

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../Widgets/design_tokens.dart';
import '../../../../helpers/app_logger.dart';
import '../../../../helpers/change_notifiiers.dart';
import '../../../../helpers/localization_helper.dart';
import '../../../../helpers/media_url_resolver.dart';
import '../../../../helpers/streams_providers.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../reviews/write_review_sheet.dart';
import '../../chat_screen.dart';
import '../orders_data.dart';
import '../orders_sections.dart'
    show
        OrderCancelAction,
        OrderMoney,
        eyebrowStyle,
        eyebrowText,
        orderClosedNote,
        orderOwnStoreIdProvider,
        orderProductNameLabel,
        orderStatusLabel,
        orderStoreNameLabel,
        orderTrackOf,
        orderTrackStageLabel,
        showOrderDetailsSheet;
import 'account_desktop_data.dart';

/// Spec 4f: "header pad 16/20" — 16 vertical, 20 horizontal. The body band
/// under the rule uses the same horizontal 20 so its columns line up with the
/// header's facts.
const double _cardPadVertical = AgoraTokens.s16;
const double _cardPadHorizontal = 20;

/// Spec 4f: "Timeline block 380 w". Screen-specific, so a local constant.
const double _timelineWidth = 380;

/// The narrowest the items column may be beside the timeline. At 300 an item
/// line keeps 300 − 54 thumb − 14 − 10 − ~100 price = 122 for its name, two
/// lines of it. So the split needs a card body of 300 + 28 + 380 = 708.
const double _itemsMin = 300;
const double _splitGap = AgoraTokens.webColumnGapMax;
const double _splitFloor = _itemsMin + _splitGap + _timelineWidth;

/// How many lines a card lists before "+ n items" takes over. The receipt
/// sheet behind Details lists all of them.
const int _visibleLines = 3;

/// The status pill is capped so an unrecognised status — which 2f prints
/// verbatim — or an Arabic word at a raised text scale ellipsises instead of
/// taking the header.
const double _pillMaxWidth = 160;

/// A compact row's buttons, when they sit on the row rather than under it.
const double _compactActionMaxWidth = 170;

/// The compact row puts everything on one line only when it has this much
/// inner width: 54 thumb + 14 + 10 + 160 pill + 10 + 2 × 170 buttons + 10
/// leaves the name at least 122 even at the floor. Below it the buttons drop
/// under the row.
const double _compactOneLineMin = 720;

/// Spec 2f labels sit under their dots with this much air; 4f keeps it.
const double _stageLabelGap = 6;

// ── Expanded card (Active tab) ─────────────────────────────────────────────

/// One order in flight, with its track spread beside the items instead of
/// stacked under them — the spec's whole point for this card. Below
/// [_splitFloor] of body width the track drops under the items at full width.
class AccountOrderCard extends ConsumerWidget {
  final AccountOrder entry;

  const AccountOrderCard({super.key, required this.entry});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AgoraTokens.r18),
        border: Border.all(
          color: AgoraTokens.hairlineOn(context),
          width: AgoraTokens.hairlineWidth,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _CardHeader(order: entry.order),
          Divider(
            height: AgoraTokens.hairlineWidth,
            thickness: AgoraTokens.hairlineWidth,
            color: AgoraTokens.hairlineOn(context),
          ),
          Padding(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: _cardPadHorizontal,
              vertical: AgoraTokens.s18,
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final items = _ItemsColumn(entry: entry);
                final timeline = _TimelineBlock(order: entry.order);

                if (constraints.maxWidth >= _splitFloor) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Expanded(child: items),
                      const SizedBox(width: _splitGap),
                      SizedBox(width: _timelineWidth, child: timeline),
                    ],
                  );
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    items,
                    const SizedBox(height: AgoraTokens.s18),
                    timeline,
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// ORDER · PLACED · TOTAL, and the status.
///
/// The three facts are a `Wrap`, not a row of fixed columns: at 900 in Arabic
/// three eyebrow columns and a pill do not fit on one line, and a `Wrap`
/// drops the last fact under the first instead of overflowing. The pill sits
/// outside it, pinned to the trailing edge.
class _CardHeader extends ConsumerWidget {
  final ShopperOrder order;

  const _CardHeader({required this.order});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final reference = order.shortReference;
    final placed = accountPlacedLabel(context, order.placedAt);
    final strong = theme.colorScheme.onSurface;
    final money = OrderMoney.of(order);

    return Padding(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: _cardPadHorizontal,
        vertical: _cardPadVertical,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: <Widget>[
          Expanded(
            child: Wrap(
              spacing: _splitGap,
              runSpacing: AgoraTokens.s10,
              crossAxisAlignment: WrapCrossAlignment.start,
              children: <Widget>[
                // No `#` fact at all for a row with no reference — the column
                // default is `''`, and a lone hash is not an identifier.
                if (reference != null)
                  _Fact(
                    label: l10n.order,
                    child: Text(
                      '#$reference',
                      textDirection: TextDirection.ltr,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AgoraTokens.numerals(AgoraTokens.title15)
                          .copyWith(color: strong),
                    ),
                  ),
                if (placed != null)
                  _Fact(
                    label: l10n.ordersStagePlaced,
                    child: Text(
                      placed,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ref
                          .localizedStyle(AgoraTokens.title14)
                          .copyWith(color: strong),
                    ),
                  ),
                _Fact(
                  label: l10n.total,
                  // The headline is the real total when a fee was recorded and
                  // the goods alone when none was. What sits under it says
                  // which: the two parts of a recorded total, or the admission
                  // that the carriage is missing from this figure.
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      _Amount(
                        value: money.headline,
                        footnote: money.isGoodsOnly
                            ? l10n.dashboardGoodsOnly
                            : null,
                      ),
                      if (money.showsBreakdown) ...<Widget>[
                        const SizedBox(height: 1),
                        _BreakdownLine(
                          label: l10n.checkoutSubtotal,
                          value: money.goods,
                        ),
                        _BreakdownLine(
                          label: l10n.deliveryFee,
                          value: money.recordedFee,
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AgoraTokens.s10),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: _pillMaxWidth),
            child: _StatusPill(order: order),
          ),
        ],
      ),
    );
  }
}

/// An eyebrow over its value.
class _Fact extends ConsumerWidget {
  final String label;
  final Widget child;

  const _Fact({required this.label, required this.child});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(
          eyebrowText(context, label),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: eyebrowStyle(context, ref)
              .copyWith(color: theme.colorScheme.onSurfaceVariant),
        ),
        const SizedBox(height: 3),
        child,
      ],
    );
  }
}

/// "1,175 EGP", optionally over a footnote — 3c's "goods only", or the note
/// that says the carriage is already in this figure.
///
/// The pair is pinned LTR while its position follows the locale — a number
/// and its currency read digits-first in both languages, as on 2f's price
/// line — and exempt from text scaling like 3c's, so a raised scale cannot
/// push it out of a line it shares.
class _Amount extends ConsumerWidget {
  final double value;

  /// A smaller line under the figure, or nothing. Nothing is the right answer
  /// for a figure that needs no qualification.
  final String? footnote;

  final TextStyle numeralStyle;

  const _Amount({
    required this.value,
    this.footnote,
    this.numeralStyle = AgoraTokens.title15,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;

    final figure = MediaQuery.withNoTextScaling(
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
            const SizedBox(width: 3),
            Text(
              l10n.egp,
              maxLines: 1,
              style: ref
                  .localizedStyle(AgoraTokens.label115)
                  .copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );

    final note = footnote;
    if (note == null) return figure;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        figure,
        const SizedBox(height: 1),
        Text(
          note,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: ref
              .localizedStyle(AgoraTokens.footnote115)
              .copyWith(color: theme.colorScheme.onSurfaceVariant),
        ),
      ],
    );
  }
}

/// "Subtotal 1,175 EGP" — one of the two parts under a recorded total.
///
/// The label is the only flexible child, so it ellipsises before the figure
/// can be squeezed; the figure is [_Amount] at footnote size, which means it
/// is still exempt from text scaling and still reads digits-first in Arabic.
class _BreakdownLine extends ConsumerWidget {
  final String label;
  final double value;

  const _BreakdownLine({required this.label, required this.value});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: <Widget>[
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: ref
                .localizedStyle(AgoraTokens.footnote115)
                .copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
        ),
        const SizedBox(width: 6),
        _Amount(value: value, numeralStyle: AgoraTokens.footnote115),
      ],
    );
  }
}

/// The status in the shopper's words — 2f's pill, restated because 2f keeps
/// it private. In flight wears the accent with navy content; arrived wears an
/// outline; cancelled borrows `colorScheme.error`.
class _StatusPill extends ConsumerWidget {
  final ShopperOrder order;

  const _StatusPill({required this.order});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;

    final Color foreground;
    final Color? fill;
    if (!order.settled) {
      foreground = AgoraTokens.onAccent;
      fill = AgoraTokens.accent;
    } else if (order.isCancelled) {
      foreground = theme.colorScheme.error;
      fill = null;
    } else {
      foreground = theme.colorScheme.onSurfaceVariant;
      fill = null;
    }

    return Container(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: AgoraTokens.statusPillPadH,
        vertical: AgoraTokens.statusPillPadV,
      ),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(AgoraTokens.pill),
        border: fill == null
            ? Border.all(color: foreground, width: AgoraTokens.hairlineWidth)
            : null,
      ),
      child: Text(
        orderStatusLabel(l10n, order.status),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: ref
            .localizedStyle(AgoraTokens.title115)
            .copyWith(color: foreground),
      ),
    );
  }
}

/// Every line of the order, up to [_visibleLines], each with its own photo.
class _ItemsColumn extends ConsumerWidget {
  final AccountOrder entry;

  const _ItemsColumn({required this.entry});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final order = entry.order;
    final language = ref.currentLanguage;
    final storeName = orderStoreNameLabel(l10n, order.storeName);

    // A legacy row with no `items_detail` still has the order-level product
    // name and photo `_enrichOrders` copies onto it: one line, and no price
    // beside it — the only figure there is the order's, already in the header.
    if (order.items.isEmpty) {
      final meta = <String>[
        if (storeName.isNotEmpty) storeName,
        if (order.itemCount > 0)
          l10n.ordersItemsCount(
            order.itemCount,
            orderLocaleInt(language, order.itemCount),
          ),
      ].join(' · ');
      return _ItemLine(
        name: orderProductNameLabel(l10n, order.productName),
        meta: meta,
        photoUrl: order.imageUrl,
      );
    }

    final shown =
        order.items.length > _visibleLines ? _visibleLines : order.items.length;
    // Things, not lines: the rest is counted by quantity, the arithmetic 2f's
    // "3 items" and the cart use.
    var restQuantity = 0;
    for (var i = shown; i < order.items.length; i++) {
      restQuantity += order.items[i].quantity;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        for (var i = 0; i < shown; i++) ...<Widget>[
          if (i > 0) const SizedBox(height: AgoraTokens.s14),
          _ItemLine(
            name: orderProductNameLabel(l10n, order.items[i].name),
            meta: <String>[
              if (storeName.isNotEmpty) storeName,
              '× ${orderLocaleInt(language, order.items[i].quantity)}',
            ].join(' · '),
            photoUrl: entry.photoAt(i),
            price: order.items[i].subtotal,
          ),
        ],
        if (restQuantity > 0) ...<Widget>[
          const SizedBox(height: AgoraTokens.s10),
          Text(
            '+ ${l10n.ordersItemsCount(restQuantity, orderLocaleInt(language, restQuantity))}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: ref
                .localizedStyle(AgoraTokens.label125)
                .copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
        ],
      ],
    );
  }
}

/// Thumb · name over "Store · × 1" · the line's price.
class _ItemLine extends ConsumerWidget {
  final String name;
  final String meta;
  final String photoUrl;
  final double? price;

  const _ItemLine({
    required this.name,
    required this.meta,
    required this.photoUrl,
    this.price,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final linePrice = price;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: <Widget>[
        _Thumb(imageUrl: photoUrl),
        const SizedBox(width: AgoraTokens.s14),
        // The only flexible child, against a 54 box and a no-scaling price.
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (name.isNotEmpty)
                Text(
                  name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: ref
                      .localizedStyle(AgoraTokens.title14)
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
            ],
          ),
        ),
        if (linePrice != null) ...<Widget>[
          const SizedBox(width: AgoraTokens.s10),
          _Amount(value: linePrice, numeralStyle: AgoraTokens.label13),
        ],
      ],
    );
  }
}

/// 54 square, r13, the product's photograph or a glyph on the theme's own
/// container — 2f's thumb at the desktop size.
class _Thumb extends StatelessWidget {
  final String imageUrl;

  const _Thumb({required this.imageUrl});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final resolved =
        resolveMediaUrl(imageUrl, bucketCandidates: productImageBuckets);

    final Widget fallback = Container(
      alignment: Alignment.center,
      color: theme.colorScheme.surfaceContainerHighest,
      child: Icon(
        Icons.shopping_bag_outlined,
        size: AgoraTokens.icon20,
        color: theme.colorScheme.onSurfaceVariant,
      ),
    );

    return ClipRRect(
      borderRadius: BorderRadius.circular(AgoraTokens.r13),
      child: SizedBox.square(
        dimension: AgoraTokens.logoTile54,
        child: resolved.isEmpty
            ? fallback
            : CachedNetworkImage(
                imageUrl: resolved,
                fit: BoxFit.cover,
                placeholder: (_, __) => fallback,
                errorWidget: (_, __, ___) => fallback,
              ),
      ),
    );
  }
}

/// The 380 block: the track, where it is going, and the two actions.
class _TimelineBlock extends ConsumerWidget {
  final ShopperOrder order;

  const _TimelineBlock({required this.order});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final showAddress = !order.isPickup && order.address.isNotEmpty;

    return Container(
      padding: const EdgeInsetsDirectional.all(AgoraTokens.s16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withOpacity(
          theme.brightness == Brightness.dark ? 0.35 : 0.5,
        ),
        borderRadius: BorderRadius.circular(AgoraTokens.r14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          _Track(order: order),
          if (showAddress) ...<Widget>[
            const SizedBox(height: AgoraTokens.s14),
            Semantics(
              label: '${l10n.deliveryAddress}: ${order.address}',
              excludeSemantics: true,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Padding(
                    padding: const EdgeInsetsDirectional.only(top: 2),
                    child: Icon(
                      Icons.location_on_outlined,
                      size: AgoraTokens.icon15,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(width: 6),
                  // Free text the shopper typed, as likely Arabic as Latin,
                  // so it takes the ambient direction rather than a forced one.
                  Expanded(
                    child: Text(
                      order.address,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: ref
                          .localizedStyle(AgoraTokens.body125)
                          .copyWith(color: theme.colorScheme.onSurfaceVariant),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: AgoraTokens.s16),
          AccountOrderActions(order: order, expand: true),
        ],
      ),
    );
  }
}

/// Placed · Confirmed · Preparing · On the way · Delivered — or the pickup
/// ladder, or a sentence.
///
/// Equal `Expanded` stages, so no stage assumes a width: 76 each inside the
/// 380 block and 107 each stacked at 900, against the ~54 the longest label,
/// "Delivered", needs at 10.5px. A four-stage pickup ladder gets 95 and 134.
class _Track extends ConsumerWidget {
  final ShopperOrder order;

  const _Track({required this.order});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final track = orderTrackOf(order);

    if (track == null) {
      return Text(
        orderClosedNote(l10n, order.status),
        style: ref
            .localizedStyle(AgoraTokens.body125)
            .copyWith(color: theme.colorScheme.onSurfaceVariant),
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        for (var i = 0; i < track.stages.length; i++)
          Expanded(
            child: _Stage(
              label: orderTrackStageLabel(l10n, track.stages[i]),
              isFirst: i == 0,
              isLast: i == track.stages.length - 1,
              isReached: i <= track.reachedIndex,
              isBefore: i < track.reachedIndex,
            ),
          ),
      ],
    );
  }
}

class _Stage extends ConsumerWidget {
  final String label;
  final bool isFirst;
  final bool isLast;
  final bool isReached;

  /// The next stage has happened too, so the connector leaving this one is
  /// lit.
  final bool isBefore;

  const _Stage({
    required this.label,
    required this.isFirst,
    required this.isLast,
    required this.isReached,
    required this.isBefore,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final lit = AgoraTokens.accentOn(context);
    final unlit = AgoraTokens.hairlineOn(context);

    Widget connector({required bool visible, required Color color}) => Center(
          child: Container(
            height: AgoraTokens.timelineConnector,
            color: visible ? color : Colors.transparent,
          ),
        );

    return Semantics(
      label: label,
      excludeSemantics: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          SizedBox(
            height: AgoraTokens.timelineDotDesktop,
            child: Row(
              children: <Widget>[
                Expanded(
                  child: connector(
                    visible: !isFirst,
                    color: isReached ? lit : unlit,
                  ),
                ),
                Container(
                  width: AgoraTokens.timelineDotDesktop,
                  height: AgoraTokens.timelineDotDesktop,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isReached ? lit : Colors.transparent,
                    border: isReached
                        ? null
                        : Border.all(
                            color: unlit,
                            width: AgoraTokens.hairlineWidth,
                          ),
                  ),
                ),
                Expanded(
                  child: connector(
                    visible: !isLast,
                    color: isBefore ? lit : unlit,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: _stageLabelGap),
          Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: ref.localizedStyle(AgoraTokens.timelineLabel105).copyWith(
                  color: isReached
                      ? theme.colorScheme.onSurface
                      : theme.colorScheme.onSurfaceVariant,
                ),
          ),
        ],
      ),
    );
  }
}

// ── Compact row (Completed tab) ────────────────────────────────────────────

/// A finished order on one line — the spec's "#A-10391 · Flannel overshirt ·
/// Delivered · Write a review". Its track has nothing left to say, so the row
/// keeps the facts and the one action that feeds the ranking.
class AccountCompactOrderRow extends ConsumerWidget {
  final AccountOrder entry;

  const AccountCompactOrderRow({super.key, required this.entry});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final order = entry.order;
    final language = ref.currentLanguage;
    final reference = order.shortReference;
    final placed = accountPlacedLabel(context, order.placedAt);
    final money = OrderMoney.of(order);
    final storeName = orderStoreNameLabel(l10n, order.storeName);
    final productName = orderProductNameLabel(l10n, order.productName);

    final meta = <String>[
      if (storeName.isNotEmpty) storeName,
      if (order.itemCount > 0)
        l10n.ordersItemsCount(
          order.itemCount,
          orderLocaleInt(language, order.itemCount),
        ),
      if (placed != null) placed,
    ].join(' · ');

    final identity = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        if (reference != null)
          Text.rich(
            TextSpan(
              children: <InlineSpan>[
                TextSpan(
                  text: eyebrowText(context, l10n.order),
                  style: eyebrowStyle(context, ref),
                ),
                const TextSpan(text: '  '),
                // A left-to-right mark keeps "#3F9A21" one token when the line
                // around it is Arabic — 3c's treatment of the same handle.
                TextSpan(
                  text: '‎#$reference',
                  style: AgoraTokens.numerals(AgoraTokens.label12),
                ),
              ],
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
          ),
        if (productName.isNotEmpty) ...<Widget>[
          const SizedBox(height: 2),
          Text(
            productName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: ref
                .localizedStyle(AgoraTokens.title14)
                .copyWith(color: theme.colorScheme.onSurface),
          ),
        ],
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
        const SizedBox(height: 4),
        // A finished order on one line has no room for a three-row receipt,
        // and Details opens one. What it owes the reader is whether this
        // figure is the whole of what they paid: "goods only" when no fee was
        // recorded, "includes delivery" when one was, and nothing at all on a
        // pickup order, where the goods have never been half the story.
        Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            _Amount(value: money.headline, numeralStyle: AgoraTokens.label13),
            if (money.isGoodsOnly || money.showsBreakdown) ...<Widget>[
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  money.isGoodsOnly
                      ? l10n.dashboardGoodsOnly
                      : l10n.ordersTotalIncludesDelivery,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ref
                      .localizedStyle(AgoraTokens.footnote115)
                      .copyWith(color: theme.colorScheme.onSurfaceVariant),
                ),
              ),
            ],
          ],
        ),
      ],
    );

    final pill = ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: _pillMaxWidth),
      child: _StatusPill(order: order),
    );

    return Container(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: _cardPadHorizontal,
        vertical: _cardPadVertical,
      ),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AgoraTokens.r18),
        border: Border.all(
          color: AgoraTokens.hairlineOn(context),
          width: AgoraTokens.hairlineWidth,
        ),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final oneLine = constraints.maxWidth >= _compactOneLineMin;

          final top = Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              _Thumb(imageUrl: _firstPhoto(entry)),
              const SizedBox(width: AgoraTokens.s14),
              Expanded(child: identity),
              const SizedBox(width: AgoraTokens.s10),
              pill,
              if (oneLine) ...<Widget>[
                const SizedBox(width: AgoraTokens.s10),
                AccountOrderActions(order: order, expand: false),
              ],
            ],
          );

          if (oneLine) return top;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              top,
              const SizedBox(height: AgoraTokens.s14),
              AccountOrderActions(order: order, expand: true),
            ],
          );
        },
      ),
    );
  }

  static String _firstPhoto(AccountOrder entry) {
    final first = entry.photoAt(0);
    return first.isNotEmpty ? first : entry.order.imageUrl;
  }
}

// ── Actions ─────────────────────────────────────────────────────────────────

/// The leading action — Write a review on a delivered order, otherwise chat
/// with the store — and Details. 2f's pair, with the own-store rule added.
///
/// [expand] shares the width equally (the timeline block, a stacked row);
/// otherwise each button takes its content up to [_compactActionMaxWidth].
class AccountOrderActions extends ConsumerWidget {
  final ShopperOrder order;
  final bool expand;

  const AccountOrderActions({
    super.key,
    required this.order,
    required this.expand,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final ownStoreId = ref.watch(orderOwnStoreIdProvider);
    // Fails open, the direction 2c documents: only a known, equal pair of ids
    // hides the store's actions.
    final isOwnStore =
        order.hasStore && ownStoreId.isNotEmpty && ownStoreId == order.storeId;

    final Widget? leading;
    if (isOwnStore) {
      leading = null;
    } else if (order.canReview) {
      leading = _ActionButton(
        label: l10n.writeReview,
        isPrimary: true,
        expand: expand,
        onTap: () => WriteReviewSheet.show(context, storeId: order.storeId),
      );
    } else if (order.hasStore) {
      leading = _ActionButton(
        icon: Icons.chat_bubble_outline_rounded,
        label: l10n.storeChatAction,
        expand: expand,
        onTap: () => _openChat(context, ref),
      );
    } else {
      leading = null;
    }

    final details = _ActionButton(
      icon: Icons.receipt_long_outlined,
      label: l10n.details,
      expand: expand,
      onTap: () => _openDetails(context),
    );

    if (expand) {
      final Widget pair = leading == null
          ? details
          : Row(
              children: <Widget>[
                Expanded(child: leading),
                const SizedBox(width: AgoraTokens.s10),
                Expanded(child: details),
              ],
            );
      if (!order.canShopperCancel) return pair;
      // 2f's placement: Cancel on its own full-width line under the pair.
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          pair,
          const SizedBox(height: AgoraTokens.s10),
          OrderCancelAction(
            key: ValueKey<String>('orderCancel:${order.id}'),
            order: order,
          ),
        ],
      );
    }

    // The one-line form is only drawn by `AccountCompactOrderRow`, which lists
    // the Completed tab: settled orders, none of which `canShopperCancel`
    // admits. So Cancel is not offered here.

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        if (leading != null) ...<Widget>[
          leading,
          const SizedBox(width: AgoraTokens.s10),
        ],
        details,
      ],
    );
  }

  /// 2f's receipt sheet — every line, the full reference, status, address,
  /// payment and the amount — read off the row already in memory.
  ///
  /// Deliberately not `/OrderDetail`. That route is the store-side
  /// `OrderDetailPage`: it is written for the store (the customer's contact,
  /// the fulfilment ladder for the owner), not for the shopper who placed the
  /// order. Its old English copy and hard-coded `deliveryFee = 0.0` are gone.
  /// Under Material 3 the sheet is capped at 640 wide, so it does not span
  /// 1440.
  void _openDetails(BuildContext context) {
    showOrderDetailsSheet(context: context, order: order);
  }

  /// Opens this store's conversation, creating it on first message — the same
  /// call and signed-out behaviour as 2f's card and 2b's chat pill. Restated
  /// here because 2f keeps its copy private.
  ///
  /// `saveRoom` is given the store name as the row stores it, placeholder and
  /// all: that value is written to a chat room and read back by the other
  /// side, so this reader's language must not be stamped on it. Only the title
  /// this shopper sees is localised.
  Future<void> _openChat(BuildContext context, WidgetRef ref) async {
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
}

/// Spec 4f: "buttons 40 h r11". The primary is filled accent with navy
/// content — white on #4FB8F0 measures 2.22:1 — and the other an outline.
class _ActionButton extends ConsumerWidget {
  final IconData? icon;
  final String label;
  final bool isPrimary;
  final bool expand;
  final VoidCallback onTap;

  const _ActionButton({
    this.icon,
    required this.label,
    this.isPrimary = false,
    required this.expand,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final foreground =
        isPrimary ? AgoraTokens.onAccent : AgoraTokens.accentOn(context);

    final button = Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: isPrimary ? AgoraTokens.accent : Colors.transparent,
        borderRadius: BorderRadius.circular(AgoraTokens.r11),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AgoraTokens.r11),
          child: Container(
            height: AgoraTokens.secondaryButtonMin,
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: AgoraTokens.s14,
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AgoraTokens.r11),
              border: isPrimary
                  ? null
                  : Border.all(
                      color: foreground,
                      width: AgoraTokens.hairlineWidth,
                    ),
            ),
            child: Row(
              mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                if (icon != null) ...<Widget>[
                  Icon(icon, size: AgoraTokens.icon15, color: foreground),
                  const SizedBox(width: 6),
                ],
                // Flexible, so a long label at a raised text scale ellipsises
                // inside its 40px box instead of overflowing it.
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
    );

    if (expand) return button;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: _compactActionMaxWidth),
      child: button,
    );
  }
}
