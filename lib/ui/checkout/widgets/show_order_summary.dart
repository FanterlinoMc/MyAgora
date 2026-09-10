// The pinned totals bar — spec 2e, "Totals bar pad 16/18/18 · total 22/900 ·
// Place order 50 h r13".
//
// Pinned, so the figure never scrolls out from under the button that commits
// to it. Every number comes from `checkoutMoneyProvider`; this file does no
// arithmetic of its own beyond laying it out.
//
// WHAT THE TOTAL IS. Cash on delivery means the shopper hands over goods plus
// carriage in one go, so Total is subtotal + delivery — the spec's own
// 1,140 / 35 / 1,175. But `orders` has no delivery-fee column and
// `marketplace_checkout` writes `total_price = SUM(price × quantity)`, so the
// row the store and screen 2f will read holds the subtotal alone. That
// discrepancy is disclosed in the footnote rather than smoothed over; it is
// the shopper who is about to count out the notes.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../Widgets/design_tokens.dart';
import '../../../helpers/localization_helper.dart';
import '../../../l10n/app_localizations.dart';
import '../checkout_data.dart';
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

/// Subtotal, delivery, total, and the button that commits to them.
class ShowOrderSummary extends ConsumerWidget {
  const ShowOrderSummary({
    super.key,
    required this.onPlaceOrder,
    required this.isPlacing,
    required this.blockedReason,
  });

  /// Null disables the button — the page passes null while an order is in
  /// flight or when there is nothing orderable here.
  final VoidCallback? onPlaceOrder;

  final bool isPlacing;

  /// The repository's reason this cart cannot be checked out, if any.
  final String? blockedReason;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    final money = ref.watch(checkoutMoneyProvider);

    return Container(
      decoration: BoxDecoration(
        color: colorScheme.surface,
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
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  _MoneyRow(
                    label: l10n.checkoutSubtotal,
                    amount: money.subtotal,
                  ),
                  if (money.needsDelivery) ...<Widget>[
                    const SizedBox(height: _rowGap),
                    _MoneyRow(
                      label: l10n.deliveryFee,
                      amount: money.deliveryFee,
                      // Not zero, and not a dash with no explanation: the row says
                      // what it is waiting for.
                      pendingText: l10n.checkoutFeePending,
                    ),
                  ],
                  const SizedBox(height: _rowGap),
                  _MoneyRow(
                    label: l10n.total,
                    amount: money.total,
                    isTotal: true,
                  ),
                  if (!money.isComplete) ...<Widget>[
                    const SizedBox(height: 4),
                    Text(
                      l10n.checkoutTotalNotFinal,
                      style: ref
                          .localizedStyle(AgoraTokens.footnote115)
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
                            style: ref
                                .localizedStyle(AgoraTokens.label115)
                                .copyWith(color: colorScheme.error),
                          ),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: _rowsToAction),
                  _PlaceOrderButton(
                    onPressed: onPlaceOrder,
                    isPlacing: isPlacing,
                  ),
                  if (money.needsDelivery) ...<Widget>[
                    const SizedBox(height: _actionToFootnote),
                    Text(
                      // The disclosure. See the file header: the store's order row
                      // records the items, and the carriage is settled at the door.
                      l10n.checkoutCourierNote,
                      textAlign: TextAlign.center,
                      style: ref
                          .localizedStyle(AgoraTokens.footnote115)
                          .copyWith(color: colorScheme.onSurfaceVariant),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// One line of the totals: a label that gives way, and a figure that does not.
class _MoneyRow extends ConsumerWidget {
  const _MoneyRow({
    required this.label,
    required this.amount,
    this.pendingText,
    this.isTotal = false,
  });

  final String label;

  /// Null means the figure is not yet knowable; [pendingText] is shown instead.
  final double? amount;

  final String? pendingText;
  final bool isTotal;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;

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
              child: Text(
                label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: ref
                    .localizedStyle(
                        isTotal ? AgoraTokens.title15 : AgoraTokens.label125)
                    .copyWith(
                      color: isTotal
                          ? colorScheme.onSurface
                          : colorScheme.onSurfaceVariant,
                    ),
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
                    // Spec 2e: "total 22/900".
                    numeralStyle:
                        isTotal ? AgoraTokens.numeral22 : AgoraTokens.title15,
                    currencyStyle: isTotal
                        ? AgoraTokens.label125
                        : AgoraTokens.label115.copyWith(fontSize: 10),
                    color: isTotal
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

/// Spec 2e: "Place order 50 h r13".
class _PlaceOrderButton extends ConsumerWidget {
  const _PlaceOrderButton({required this.onPressed, required this.isPlacing});

  final VoidCallback? onPressed;
  final bool isPlacing;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final enabled = onPressed != null && !isPlacing;

    return Semantics(
      button: true,
      enabled: enabled,
      label: l10n.checkoutPlaceOrder,
      child: SizedBox(
        height: AgoraTokens.dockedActionHeight,
        child: Material(
          // A filled accent surface in both themes; the content on it is navy,
          // never white — white on #4FB8F0 measures 2.22:1.
          color: enabled
              ? AgoraTokens.accent
              : theme.disabledColor.withOpacity(0.2),
          borderRadius: BorderRadius.circular(AgoraTokens.r13),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: enabled ? onPressed : null,
            child: Center(
              child: isPlacing
                  ? const SizedBox(
                      width: AgoraTokens.icon19,
                      height: AgoraTokens.icon19,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AgoraTokens.onAccent,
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
                        child: Text(
                          l10n.checkoutPlaceOrder,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style:
                              ref.localizedStyle(AgoraTokens.title15).copyWith(
                                    color: enabled
                                        ? AgoraTokens.onAccent
                                        : theme.colorScheme.onSurface
                                            .withOpacity(0.5),
                                  ),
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
