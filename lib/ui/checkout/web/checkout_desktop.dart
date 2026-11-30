// DIRECTION CONTRACT — Checkout, desktop (spec 4c)
//
// THESIS: "Forms at 700px, summary pinned at 400px." The steps a phone reads
//   as one scroll stand in a form column here, and the summary — the lines,
//   the figures and the button that commits to them — stays put beside them
//   while the form scrolls, so the total is never out of sight of the address
//   that prices it.
// ONE CHECKOUT, TWO COMPOSITIONS: this file owns layout and nothing else. The
//   steps arrive already built by `_CheckOutState` (checkout.dart), with its
//   controllers, its debounce, its location handling and its validation; the
//   figures are `CheckoutTotals`, the same widget 2e's bar draws; Place order
//   calls the State's `_placeOrder`, gated by the same `blockedReason == null`
//   expression. There is no money arithmetic, no fee logic and no order write
//   in this file, and there must never be. The desktop measurements (pad 18
//   r18, badge 24, fields 46) reach the shared step widgets through
//   `CheckoutMetricsScope`, which the mobile composition never installs.
// HONESTY — what the spec drew and this does not:
//   · "Two items, two stores" cannot happen: `marketplace_checkout` rejects a
//     cart spanning two stores, and the repository marks such a cart blocked.
//     The heading states the cart's real composition — its item count and its
//     one store — and the line under it states the real delivery/pickup split.
//   · "the fee below only applies to the delivery item" is not how the fee
//     works. It is one distance fee for the order, and a mixed cart is written
//     as ONE 'delivery' order to the shopper's address (`_placeOrder`). The
//     subline says that instead.
//   · "Your details stay with the store you're buying from" is dropped. When
//     it was written, `users_select_all` was `USING (true)` and the promise
//     was false. `20260912_protect_user_contact.sql` has since limited reads
//     to the account itself and the owner of a store it ordered from, so the
//     line is now close to true. Bringing it back is a copy decision, not a
//     fix, and it has not been made.
//   · The map thumbnail is omitted. The Static Maps API is not known to be
//     enabled, and a live `GoogleMap` platform view per checkout for an 88×56
//     picture is not "what is already loaded" — and on Android, where
//     `MAPS_API_KEY` is unset, it would draw an empty box beside a price. The
//     fee row already says how the figure was derived (straight-line km, from
//     the typed address or the current location).
//   · The address is the spec's two fields, "Street and building" + "Area"
//     (`CheckoutAddressStep`), shared with 2e. The street is labelled with the
//     existing "Street, building, floor" copy.
//   · "You'll get an order number straight away" is conditional here, because
//     it is conditional in code: a transient failure queues the checkout for
//     retry and returns no order, and the dialog has a no-number variant. The
//     footnote says "when the order goes through". The store's dashboard shows
//     the order (as a six-character reference), so the line claims the ORDER
//     appears there, not the same number.
//   · The goods-only disclosure (`checkoutCourierNote`) stays under Place
//     order, as on mobile. `orders.total_price` is the goods alone, and the
//     carriage is `orders.delivery_fee`: priced by the server on a 20260916
//     database, by this screen on an older one. An unpriced order still
//     records the goods alone while the shopper pays goods + carriage.
//   · Summary lines print the LINE total, so the lines reconcile with the
//     subtotal under them — where 2e's item card prints the unit price beside
//     "× n". To keep the figure unambiguous, a line with more than one unit
//     states "2 × 500" in its detail, Western digits, pinned LTR.
//
// WIDTHS THIS WAS BUILT AGAINST (viewport → form column; summary 400, gap 26)
//   available = viewport − 2×32; form = min(available − 426, 700).
//   1440 → 1376 available → form 700 (capped), composition 1126, centred.
//   1272 → 1208 available → form 700 (capped), composition 1126.
//   1024 →  960 available → form 534. Step inner width 498.
//    900 →  836 available → form 410. Step inner width 374 (410 − 2×18) —
//          still wider than a 2e step on the 424 frame (388 − 2×14 = 360),
//          so the split holds at every width this branch runs at and there is
//          no stacked fallback to maintain. Summary inner width is 364 at
//          every width.
//    899 → the mobile composition, 2e, unchanged.
//   Vertically, each column is its own scrollable, so neither a short window
//   nor Arabic at a raised text scale can overflow the page: the heading lives
//   inside the form column's scroll, not above it.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../Widgets/design_tokens.dart';
import '../../../helpers/localization_helper.dart';
import '../../../l10n/app_localizations.dart';
import '../../Notification/commerce_ui.dart';
import '../checkout_data.dart';
import '../widgets/checkout_metrics.dart';
import '../widgets/show_order_summary.dart';

/// Spec 4c: "Form column 700 w · summary 400 w · gap 26".
const double _summaryWidth = AgoraTokens.webSideColumn400;
const double _columnGap = AgoraTokens.webColumnGap;
const double _summaryCost = _summaryWidth + _columnGap;

/// Air above and below both columns' scroll content.
const double _columnPadVertical = AgoraTokens.s26;

/// The summary panel — spec 4c draws it in the step cards' "pad 18 r18".
const double _summaryPad = AgoraTokens.s18;

/// Spec 4c: "Summary rows 13px rhythm".
const double _summaryRowGap = 13;

/// Gap between the summary's title and its first line, and around the rule
/// that separates the lines from the totals.
const double _summarySectionGap = AgoraTokens.s14;

/// Between the heading block and the first step.
const double _headingToSteps = AgoraTokens.s22;

/// Between the back row, the heading and the line under it.
const double _backToHeading = AgoraTokens.s16;
const double _headingToSubline = 6;

/// How far the "2 × 500" multiplier may grow with the text setting — the same
/// ceiling `MoneyText` puts on the figures it sits beside.
const double _multiplierMaxScale = 1.3;

/// Screen 4c — the desktop checkout.
class CheckoutDesktop extends StatelessWidget {
  const CheckoutDesktop({
    super.key,
    required this.lines,
    required this.steps,
    required this.isPlacing,
    required this.blockedReason,
    required this.onPlaceOrder,
    required this.onBack,
    this.isQueued = false,
  });

  /// Never empty: the page shows its empty state instead of this.
  final List<CheckoutLine> lines;

  /// The numbered steps, built by the page's State — see the header.
  final List<Widget> steps;

  final bool isPlacing;

  /// This checkout was saved for retry; Place order shows the saved state.
  final bool isQueued;
  final String? blockedReason;

  /// Null disables Place order.
  final VoidCallback? onPlaceOrder;

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return CheckoutMetricsScope(
      metrics: CheckoutMetrics.desktop,
      // No `ref` in here: this builder runs during layout. It measures and
      // places; the widgets it places do their own watching in their own
      // `build`.
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          // Written out rather than `clamp`, which returns `num`.
          final double available =
              constraints.maxWidth - AgoraTokens.webContentInset * 2;
          final double room = available - _summaryCost;
          final double form = room <= 0
              ? 0
              : (room > AgoraTokens.webFormColumnMax
                  ? AgoraTokens.webFormColumnMax
                  : room);

          return Align(
            alignment: Alignment.topCenter,
            child: SizedBox(
              width: form + _summaryCost,
              height: constraints.maxHeight,
              // A `Row` in the ambient direction: the form column is at the
              // start, so in Arabic it stands on the right and the summary
              // on the left.
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  SizedBox(
                    width: form,
                    child: ListView(
                      padding: const EdgeInsetsDirectional.symmetric(
                        vertical: _columnPadVertical,
                      ),
                      children: <Widget>[
                        _Heading(lines: lines, onBack: onBack),
                        const SizedBox(height: _headingToSteps),
                        ...steps,
                      ],
                    ),
                  ),
                  const SizedBox(width: _columnGap),
                  SizedBox(
                    width: _summaryWidth,
                    // Its own scrollable, so a short window can still reach
                    // Place order without scrolling the form away.
                    child: SingleChildScrollView(
                      padding: const EdgeInsetsDirectional.symmetric(
                        vertical: _columnPadVertical,
                      ),
                      child: _Summary(
                        lines: lines,
                        isPlacing: isPlacing,
                        isQueued: isQueued,
                        blockedReason: blockedReason,
                        onPlaceOrder: onPlaceOrder,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// "← Checkout", then "2 items from Store name", then the delivery/pickup
/// split in a sentence.
class _Heading extends ConsumerWidget {
  const _Heading({required this.lines, required this.onBack});

  final List<CheckoutLine> lines;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;

    var itemCount = 0;
    var deliveryUnits = 0;
    for (final line in lines) {
      itemCount += line.quantity;
      if (line.isDelivery) deliveryUnits += line.quantity;
    }
    final pickupUnits = itemCount - deliveryUnits;

    String count(int value) =>
        l10n.checkoutItemCount(value, localeCount(context, value));

    // One store by construction — `marketplace_checkout` rejects a split cart
    // — but the name is only printed when the lines actually agree on one.
    // A cart that does span two is blocked, says so in the summary, and gets
    // the count alone here rather than one store's name on another's goods.
    final stores = <String>{
      for (final line in lines)
        if (line.storeName.trim().isNotEmpty) line.storeName.trim(),
    };
    final heading = stores.length == 1
        ? l10n.checkoutDesktopHeading(count(itemCount), stores.first)
        : count(itemCount);

    final split = pickupUnits == 0
        ? l10n.checkoutSplitAllDelivery
        : deliveryUnits == 0
            ? l10n.checkoutSplitAllPickup
            : l10n.checkoutSplitMixed(count(deliveryUnits), count(pickupUnits));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Row(
          children: <Widget>[
            CheckoutBackButton(onPressed: onBack),
            const SizedBox(width: AgoraTokens.s10),
            Expanded(
              child: Text(
                l10n.checkOutTitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: ref
                    .localizedStyle(AgoraTokens.title15)
                    .copyWith(color: colorScheme.onSurfaceVariant),
              ),
            ),
          ],
        ),
        const SizedBox(height: _backToHeading),
        // Unbounded lines, deliberately: this is inside the column's scroll,
        // so a long store name in Arabic at a raised text scale wraps rather
        // than ellipsising the one fact the heading exists to state.
        Text(
          heading,
          style: ref
              .localizedStyle(AgoraTokens.title28)
              .copyWith(color: colorScheme.onSurface),
        ),
        const SizedBox(height: _headingToSubline),
        Text(
          split,
          style: ref
              .localizedStyle(AgoraTokens.body145)
              .copyWith(color: colorScheme.onSurfaceVariant),
        ),
      ],
    );
  }
}

/// The back control of both checkout compositions — 2e's header and the head
/// of 4c's form column.
///
/// Redesign (2026-11-30): the shopper order page's back box (`_Header` in
/// `order_page.dart`): a transparent 34 box with a hairline edge and a
/// chevron, inside a 44 tap area (`AgoraTokens.minTarget`). One widget for
/// both compositions, where each used to draw its own tinted copy.
class CheckoutBackButton extends StatelessWidget {
  const CheckoutBackButton({super.key, required this.onPressed});

  /// The page's `_onBack`, which holds while an order is being placed.
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;

    return Tooltip(
      message: l10n.back,
      child: Semantics(
        button: true,
        label: l10n.back,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onPressed,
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
                  child: Icon(
                    // Declares `matchTextDirection`, so it mirrors in Arabic.
                    Icons.chevron_left_rounded,
                    size: AgoraTokens.icon19,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// "Order summary": the lines, then 2e's totals at 4c's measurements.
class _Summary extends ConsumerWidget {
  const _Summary({
    required this.lines,
    required this.isPlacing,
    required this.isQueued,
    required this.blockedReason,
    required this.onPlaceOrder,
  });

  final List<CheckoutLine> lines;
  final bool isPlacing;
  final bool isQueued;
  final String? blockedReason;
  final VoidCallback? onPlaceOrder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    final itemCount = ref.watch(checkoutMoneyProvider).itemCount;

    final children = <Widget>[
      Text(
        l10n.orderSummary,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: ref
            .localizedStyle(AgoraTokens.title17)
            .copyWith(color: colorScheme.onSurface),
      ),
      const SizedBox(height: _summarySectionGap),
    ];
    for (var i = 0; i < lines.length; i++) {
      if (i > 0) children.add(const SizedBox(height: _summaryRowGap));
      children.add(_SummaryLine(line: lines[i]));
    }
    children.addAll(<Widget>[
      const SizedBox(height: _summarySectionGap),
      Divider(
        height: AgoraTokens.hairlineWidth,
        thickness: AgoraTokens.hairlineWidth,
        color: AgoraTokens.hairlineOn(context),
      ),
      const SizedBox(height: _summarySectionGap),
      CheckoutTotals(
        onPlaceOrder: onPlaceOrder,
        isPlacing: isPlacing,
        isQueued: isQueued,
        blockedReason: blockedReason,
        subtotalLabel: l10n.checkoutSubtotalItems(
          l10n.checkoutItemCount(itemCount, localeCount(context, itemCount)),
        ),
        rowGap: _summaryRowGap,
        // Spec 4c: "total 26/900" and "Place order 52 h r13".
        totalNumeralStyle: AgoraTokens.numeral26,
        buttonHeight: AgoraTokens.primaryButtonMax,
        footer: Text(
          l10n.checkoutPlacedNote,
          textAlign: TextAlign.center,
          style: ref
              .localizedStyle(checkoutSmallStyle)
              .copyWith(color: colorScheme.onSurfaceVariant),
        ),
      ),
    ]);

    return Container(
      padding: const EdgeInsetsDirectional.all(_summaryPad),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AgoraTokens.r18),
        // A rule, not a shadow — the spec's "hairline 1px · no shadows".
        border: Border.all(color: AgoraTokens.hairlineOn(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: children,
      ),
    );
  }
}

/// "Ribbed knit tee / Store name · delivery · × 1 ········ 500 EGP".
///
/// Drawn with `CheckoutMoneyRow`, so a line's figure obeys the same rule as
/// the total: capped, scaled down under pressure, never truncated.
class _SummaryLine extends ConsumerWidget {
  const _SummaryLine({required this.line});

  final CheckoutLine line;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;

    final fulfilment =
        line.isDelivery ? l10n.checkoutLineDelivery : l10n.checkoutLinePickup;
    final store = line.storeName.trim();
    final meta = store.isEmpty ? fulfilment : '$store · $fulfilment';

    // The figure at the end of this row is the LINE total. With one unit that
    // is also the unit price and "× 1" says so; with more, the unit price is
    // stated beside the count so "1,000" cannot be read as the price of one.
    final multiplier = line.quantity == 1
        ? l10n.checkoutLineQuantity(latinInt(1))
        : '${latinInt(line.quantity)} × ${latinPrice(line.unitPrice)}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        CheckoutMoneyRow(
          label: CommerceFallbacks.productName(line.name, localizations: l10n),
          amount: line.lineTotal,
          isLine: true,
          // A `Wrap`, not a `Row`: when the store's name and the multiplier
          // cannot share the label's width — Arabic at a raised text scale
          // beside a five-figure line — the multiplier takes its own run
          // instead of overflowing or being cut.
          detail: Wrap(
            spacing: 8,
            runSpacing: 2,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              Text(
                meta,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: ref
                    .localizedStyle(checkoutSmallStyle)
                    .copyWith(color: colorScheme.onSurfaceVariant),
              ),
              Text(
                multiplier,
                maxLines: 1,
                // Numerals beside a price: Western digits, left to right in
                // both languages, so "2 × 500" cannot become "500 × 2".
                textDirection: TextDirection.ltr,
                textScaler: MediaQuery.textScalerOf(context)
                    .clamp(maxScaleFactor: _multiplierMaxScale),
                style: AgoraTokens.numerals(AgoraTokens.label115)
                    .copyWith(color: colorScheme.onSurfaceVariant),
              ),
            ],
          ),
        ),
        if (line.blockedReason != null) ...<Widget>[
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Icon(
                Icons.error_outline_rounded,
                size: AgoraTokens.icon15,
                color: colorScheme.error,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  // The repository's verdict, in the reader's language — the
                  // condition `marketplace_checkout` would reject the order on.
                  cartBlockedLabel(l10n, line),
                  style: ref
                      .localizedStyle(checkoutSmallStyle)
                      .copyWith(color: colorScheme.error),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}
