// The pinned totals bar — spec 2e, "Totals bar pad 16/18/18 · total 22/900 ·
// Place order 50 h r13".
//
// Pinned, so the figure never scrolls out from under the button that commits
// to it. Every number comes from `checkoutMoneyProvider`; this file does no
// arithmetic of its own beyond laying it out.
//
// WHAT THE TOTAL IS. Cash on delivery means the shopper hands over goods plus
// carriage in one go, so Total is subtotal + delivery — the spec's own
// 1,140 / 35 / 1,175. `marketplace_checkout` writes `total_price = SUM(price ×
// quantity)`, the goods alone; the carriage goes in `orders.delivery_fee`.
// The fee on this bar is the screen's own. A 20260916 server prices the
// delivery again from its store row and the shopper's location and records
// its own figure, which the confirmation dialog then prints (checkout.dart
// `_PlacedFigures`); an older server records this one. An order placed
// unpriced still records only the goods. That gap is disclosed in the
// footnote rather than smoothed over; it is the shopper who is about to count
// out the notes.
//
// 4c, the desktop checkout, draws its summary with [CheckoutTotals],
// [CheckoutMoneyRow] and [CheckoutPlaceOrderButton] from this file at its own
// sizes (total 26/900, Place order 52 h), so the disclosure and the
// no-truncation rule exist once for both compositions.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../Widgets/design_tokens.dart';
import '../../../helpers/localization_helper.dart';
import '../../../l10n/app_localizations.dart';
import '../checkout_data.dart';
import 'checkout_metrics.dart';
import 'money_text.dart';

/// Spec 2e: "Totals bar pad 16/18/18".
const double _barPadTop = AgoraTokens.s16;
const double _barPadHorizontal = AgoraTokens.s18;
const double _barPadBottom = AgoraTokens.s18;

/// The most of a totals row a figure may occupy before it starts scaling down.
///
/// The remaining 38% is the label's floor — enough for "Total" or "الإجمالي"
/// over the two lines it is allowed, at a raised text scale, on a 320 phone.
/// At the spec's own figures the cap is nowhere near reached: "1,175 EGP" at
/// 22/900 is about a quarter of the row.
const double _figureMaxFraction = 0.62;

/// Leading between the money rows, and the gap before the action.
const double _rowGap = 6;
const double _rowsToAction = 12;
const double _actionToFootnote = 8;

/// The ceiling on the notes inside the totals (not final, blocked, courier).
///
/// These sit in the pinned bar, a Scaffold `bottomNavigationBar` whose height
/// is taken from the body (see the trap at the top of checkout.dart). At 14
/// (the redesign's floor, 2026-11-30) and unbounded text scale, Arabic at 360
/// at 200% would make the bar taller than the screen and the body 0 high.
/// Capped at 1.3, the ceiling `MoneyText` and the multiplier already use.
const double _noteMaxScale = 1.3;

TextScaler _noteScaler(BuildContext context) =>
    MediaQuery.textScalerOf(context).clamp(maxScaleFactor: _noteMaxScale);

/// Subtotal, delivery, total, and the button that commits to them.
class ShowOrderSummary extends ConsumerWidget {
  const ShowOrderSummary({
    super.key,
    required this.onPlaceOrder,
    required this.isPlacing,
    required this.blockedReason,
    this.isQueued = false,
  });

  /// Null disables the button — the page passes null while an order is in
  /// flight or when there is nothing orderable here.
  final VoidCallback? onPlaceOrder;

  final bool isPlacing;

  /// This checkout was saved for retry; see [CheckoutPlaceOrderButton.isQueued].
  final bool isQueued;

  /// The repository's reason this cart cannot be checked out, if any.
  final String? blockedReason;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLow,
        // A rule, not a shadow: the spec's system line is "hairline 1px · no
        // shadows".
        border: Border(
          top: BorderSide(
            color: AgoraTokens.hairlineOn(context),
            width: AgoraTokens.hairlineWidth,
          ),
        ),
      ),
      child: SafeArea(
        top: false,
        // `/CheckOut` is a pushed route, not a tab, so there is no 64h bottom
        // nav under this bar — only the device inset, which SafeArea adds on
        // top of the spec's 18.
        child: Center(
          // `heightFactor: 1` is load-bearing, not decoration. This widget is
          // a Scaffold `bottomNavigationBar`, and that slot is laid out with a
          // FINITE `maxHeight` of the whole screen; a `Center` without a
          // height factor sizes to `maxHeight`, which made the bar screen-tall
          // and left the Scaffold's body exactly 0 pixels to draw the checkout
          // in. See the ⚠️ note at the top of `checkout.dart`. With the factor
          // it shrink-wraps to the figures, which is all it ever meant to do.
          heightFactor: 1,
          // The rule above spans the viewport; the figures under it stay in
          // the 424 frame the page's body is clamped to, so the two columns
          // of type line up.
          child: SizedBox(
            width: AgoraTokens.mobileFrame.width,
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(
                _barPadHorizontal,
                _barPadTop,
                _barPadHorizontal,
                _barPadBottom,
              ),
              child: CheckoutTotals(
                onPlaceOrder: onPlaceOrder,
                isPlacing: isPlacing,
                isQueued: isQueued,
                blockedReason: blockedReason,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The figures, the blocked reason, Place order and the goods-only disclosure,
/// without the bar around them.
///
/// Split out of [ShowOrderSummary] so the desktop summary (spec 4c) renders
/// these exact rows in its own column instead of restating them. Everything
/// money-related on either composition is in here, once. Each optional
/// parameter defaults to what 2e's bar draws.
class CheckoutTotals extends ConsumerWidget {
  const CheckoutTotals({
    super.key,
    required this.onPlaceOrder,
    required this.isPlacing,
    required this.blockedReason,
    this.isQueued = false,
    this.subtotalLabel,
    this.rowGap = _rowGap,
    this.totalNumeralStyle = AgoraTokens.numeral22,
    this.buttonHeight = AgoraTokens.dockedActionHeight,
    this.footer,
  });

  final VoidCallback? onPlaceOrder;
  final bool isPlacing;
  final String? blockedReason;

  /// This checkout was saved for retry; see [CheckoutPlaceOrderButton.isQueued].
  final bool isQueued;

  /// Replaces "Subtotal" — 4c's "Subtotal, 2 items".
  final String? subtotalLabel;

  /// Leading between the money rows. 2e: 6; 4c: "Summary rows 13px rhythm".
  final double rowGap;

  final TextStyle totalNumeralStyle;
  final double buttonHeight;

  /// A last line under the disclosure, when the composition has room for one.
  final Widget? footer;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    final money = ref.watch(checkoutMoneyProvider);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        CheckoutMoneyRow(
          label: subtotalLabel ?? l10n.checkoutSubtotal,
          amount: money.subtotal,
        ),
        if (money.needsDelivery) ...<Widget>[
          SizedBox(height: rowGap),
          CheckoutMoneyRow(
            label: l10n.deliveryFee,
            amount: money.deliveryFee,
            // Not zero, and not a dash with no explanation: the row says
            // what it is waiting for.
            pendingText: l10n.checkoutFeePending,
          ),
        ],
        SizedBox(height: rowGap),
        CheckoutMoneyRow(
          label: l10n.total,
          amount: money.total,
          isTotal: true,
          totalNumeralStyle: totalNumeralStyle,
        ),
        if (!money.isComplete) ...<Widget>[
          const SizedBox(height: 4),
          Text(
            l10n.checkoutTotalNotFinal,
            textScaler: _noteScaler(context),
            style: ref
                .localizedStyle(checkoutSmallStyle)
                .copyWith(color: colorScheme.onSurfaceVariant),
          ),
        ],
        if (blockedReason != null) ...<Widget>[
          const SizedBox(height: _rowsToAction),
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
                  blockedReason!,
                  textScaler: _noteScaler(context),
                  style: ref
                      .localizedStyle(checkoutSmallStyle)
                      .copyWith(color: colorScheme.error),
                ),
              ),
            ],
          ),
        ],
        const SizedBox(height: _rowsToAction),
        CheckoutPlaceOrderButton(
          onPressed: onPlaceOrder,
          isPlacing: isPlacing,
          isQueued: isQueued,
          height: buttonHeight,
        ),
        if (money.needsDelivery) ...<Widget>[
          const SizedBox(height: _actionToFootnote),
          Text(
            // The disclosure. See the file header: the store's order row
            // records the items, and the carriage is settled at the door.
            l10n.checkoutCourierNote,
            textAlign: TextAlign.center,
            textScaler: _noteScaler(context),
            style: ref
                .localizedStyle(checkoutSmallStyle)
                .copyWith(color: colorScheme.onSurfaceVariant),
          ),
        ],
        if (footer != null) ...<Widget>[
          const SizedBox(height: _actionToFootnote),
          footer!,
        ],
      ],
    );
  }
}

/// One line of the totals: a label that gives way, and a figure that does not.
///
/// Public because the desktop summary (spec 4c) draws its money with this same
/// row rather than a second one — the no-truncation rule below is the thing
/// that must not exist in two versions. Every optional parameter defaults to
/// what 2e's bar has always drawn.
class CheckoutMoneyRow extends ConsumerWidget {
  const CheckoutMoneyRow({
    super.key,
    required this.label,
    required this.amount,
    this.pendingText,
    this.isTotal = false,
    this.isLine = false,
    this.detail,
    this.totalNumeralStyle = AgoraTokens.numeral22,
  });

  final String label;

  /// Null means the figure is not yet knowable; [pendingText] is shown instead.
  final double? amount;

  final String? pendingText;
  final bool isTotal;

  /// A product line in a summary rather than a total: the label is the
  /// product's name, so it is drawn at full strength instead of muted.
  final bool isLine;

  /// A second line under the label — a summary line's store and quantity.
  final Widget? detail;

  /// The total's numeral. Spec 2e: "total 22/900"; spec 4c: "total 26/900".
  final TextStyle totalNumeralStyle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;

    final labelText = Text(
      label,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: ref
          .localizedStyle(
            isTotal
                ? AgoraTokens.title15
                : (isLine ? AgoraTokens.title14 : AgoraTokens.label125),
          )
          .copyWith(
            color: isTotal || isLine
                ? colorScheme.onSurface
                : colorScheme.onSurfaceVariant,
          ),
    );

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        // The figure is a non-flex child of the Row below, which means it is
        // laid out against unbounded width: it never ellipsises, and whatever
        // it takes is subtracted from the `Expanded` label's allocation. Left
        // unbounded, a long enough figure drives that allocation negative and
        // the row overflows. Capping it is what keeps the label's share real.
        //
        // The cap is a fraction rather than a pixel count because this bar is
        // min(424, viewport) wide — the same row has 388 to divide on the
        // frame the spec was drawn at and 284 on a 320 phone.
        final double figureMaxWidth = constraints.maxWidth * _figureMaxFraction;

        return Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: <Widget>[
            Expanded(
              child: detail == null
                  ? labelText
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        labelText,
                        const SizedBox(height: 2),
                        detail!,
                      ],
                    ),
            ),
            const SizedBox(width: AgoraTokens.s10),
            if (amount == null && pendingText != null)
              Flexible(
                child: Text(
                  pendingText!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ref
                      .localizedStyle(AgoraTokens.label115)
                      .copyWith(color: colorScheme.onSurfaceVariant),
                ),
              )
            else
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: figureMaxWidth),
                child: FittedBox(
                  // Scale down, never truncate. A price that ellipsises is a
                  // wrong price — "1,17…" is a number the shopper will read as
                  // one — so past the cap the figure shrinks instead. It only
                  // ever engages on a six-figure total at a raised text scale;
                  // at the spec's own 1,175 there is nothing to scale.
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerEnd,
                  child: MoneyText(
                    amount: amount ?? 0,
                    // Spec 2e: "total 22/900" — or the caller's total.
                    numeralStyle:
                        isTotal ? totalNumeralStyle : AgoraTokens.title15,
                    currencyStyle: isTotal
                        ? AgoraTokens.label125
                        : AgoraTokens.label115.copyWith(fontSize: 10),
                    color: isTotal || isLine
                        ? colorScheme.onSurface
                        : colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// Spec 2e: "Place order 50 h r13"; spec 4c: "Place order 52 h r13".
///
/// Public for the same reason as [CheckoutMoneyRow]: the desktop summary
/// commits the order with this button, not a lookalike. [height] defaults to
/// 2e's 50.
class CheckoutPlaceOrderButton extends ConsumerWidget {
  const CheckoutPlaceOrderButton({
    super.key,
    required this.onPressed,
    required this.isPlacing,
    this.isQueued = false,
    this.height = AgoraTokens.dockedActionHeight,
  });

  final VoidCallback? onPressed;
  final bool isPlacing;

  /// The order was saved on this device for retry (`checkout_queued`). The
  /// button is not tappable and says the order is saved instead of offering
  /// to place it again; the page also passes a null [onPressed]. Held until
  /// the shopper leaves checkout.
  final bool isQueued;

  final double height;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final enabled = onPressed != null && !isPlacing && !isQueued;
    final label =
        isQueued ? l10n.checkoutPlaceOrderQueued : l10n.checkoutPlaceOrder;

    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      child: SizedBox(
        height: height,
        child: Material(
          // The screen's one filled primary: plum with `onPrimary` content
          // (white in light, deep plum on the light-plum fill in dark).
          // Disabled: the M3 disabled container (`onSurface` at 12%), which
          // follows a custom colour theme where `disabledColor` did not.
          color: enabled
              ? theme.colorScheme.primary
              : theme.colorScheme.onSurface.withOpacity(0.12),
          // The redesign's control radius (`--radius-md`), as the merchant
          // forms' primary button.
          borderRadius: BorderRadius.circular(AgoraTokens.r12),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: enabled ? onPressed : null,
            child: Center(
              child: isPlacing
                  // While placing the button is disabled, so the spinner sits
                  // on the disabled fill and takes the muted ink.
                  ? SizedBox(
                      width: AgoraTokens.icon19,
                      height: AgoraTokens.icon19,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    )
                  : Padding(
                      padding: const EdgeInsetsDirectional.symmetric(
                        horizontal: AgoraTokens.s14,
                      ),
                      // The label gives way, not the button. 50h is the spec's
                      // own measurement and the page is laid out around it, so
                      // it stays fixed while the type inside scales down —
                      // title15 at a 3× text setting is 58 tall and would
                      // otherwise burst a 50 box. Same house pattern as the
                      // rating row on 2d and the stat plates on 2b.
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            // A saved order reads as a state, not as a greyed
                            // Place order: the glyph says "waiting", the
                            // label says it is saved.
                            if (isQueued) ...<Widget>[
                              Icon(
                                Icons.schedule_rounded,
                                size: AgoraTokens.icon17,
                                color: theme.colorScheme.onSurface
                                    .withOpacity(0.7),
                              ),
                              const SizedBox(width: 8),
                            ],
                            Text(
                              label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: ref
                                  .localizedStyle(AgoraTokens.title15)
                                  .copyWith(
                                    color: enabled
                                        ? theme.colorScheme.onPrimary
                                        : theme.colorScheme.onSurface
                                            .withOpacity(isQueued ? 0.7 : 0.5),
                                  ),
                            ),
                          ],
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
