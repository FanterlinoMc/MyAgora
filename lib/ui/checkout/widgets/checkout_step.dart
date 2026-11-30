// One numbered step — spec 2e, "Step rows pad 13/14 r14 gap 10 · badge 22
// circle".
//
// The steps are numbered because they are ordered, not because they are
// separate pages: 2e is one scroll, and the numbering is what lets the totals
// bar stay pinned without the shopper losing their place. A step's badge shows
// a tick once the step is genuinely satisfied — from the same state the Place
// order button reads, so the two can never disagree about whether the address
// is there.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../Widgets/design_tokens.dart';
import '../../../helpers/localization_helper.dart';
import '../checkout_data.dart';
import 'checkout_metrics.dart';

// Spec 2e: "Step rows pad 13/14" — now `CheckoutMetrics.mobile`, beside 4c's
// desktop "pad 18 r18 · badge 24". The pad, radius and badge come from
// [CheckoutMetrics.of], which is 2e's values unless the desktop composition
// installed its scope.
//
// 13 vertical sits inside the spec's own list-row band (11–14, page 3) and 14
// horizontal is [AgoraTokens.s14]. The 13 is not a token for the reason
// `cart_product_widget.dart` gives about its 12: it is one screen's row inset.
// `AgoraTokens.listRowPadSheet` is also 13, but it is named for a bottom
// sheet's rows and reading it here would be misleading.

/// How far the digit inside the 22 badge may grow with the text setting.
///
/// The badge cannot grow — the step-row measurements are drawn around it — so
/// the glyph stops at 1.3, the usual ceiling for type inside a fixed plate.
const double _badgeMaxScaleFactor = 1.3;

/// Gap between the step header and whatever the step contains.
const double _headerToBody = AgoraTokens.s10;

/// Gap between the badge and the title, and between wrapped runs of the
/// header when the title and its action cannot share a line.
const double _headerGap = AgoraTokens.s10;
const double _headerRunGap = 8;

/// A numbered step: badge, title, an optional action opposite it, and a body.
class CheckoutStep extends ConsumerWidget {
  const CheckoutStep({
    super.key,
    required this.number,
    required this.title,
    required this.isComplete,
    required this.child,
    this.action,
  });

  final int number;
  final String title;

  /// Whether the step's requirement is met. Drives the badge only.
  final bool isComplete;

  /// The control that sits opposite the title — 2's "Use my location".
  final Widget? action;

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final metrics = CheckoutMetrics.of(context);

    final heading = Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        _StepBadge(
          number: number,
          isComplete: isComplete,
          size: metrics.badgeSize,
        ),
        const SizedBox(width: _headerGap),
        Flexible(
          child: Text(
            title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            // The redesign's section title (17, the heading face), as the
            // shopper order page's section heads. At 360 the step's inner
            // width is 296 (324 frame - 2 x 14); badge + gap leave 264, and
            // "Delivery address" / its Arabic at 17 is ~140, so the title
            // shares its line with "Use my location" or the action drops to
            // its own run (the `Wrap` below); it never overflows.
            style: ref
                .localizedStyle(AgoraTokens.title17)
                .copyWith(color: colorScheme.onSurface),
          ),
        ),
      ],
    );

    return Container(
      padding: EdgeInsetsDirectional.symmetric(
        vertical: metrics.stepPadVertical,
        horizontal: metrics.stepPadHorizontal,
      ),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(metrics.stepRadius),
        border: Border.all(color: AgoraTokens.hairlineOn(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (action == null)
            heading
          else
            // `Wrap`, not a `Row` with two `Expanded`s. At 424 the title and
            // its action share the line with room to spare and sit at
            // opposite ends, which is the composition. At 320 — or in Arabic,
            // or at a large text scale — "Delivery address" plus "Use my
            // location" is wider than the 224 available, and a Row would
            // overflow where a Wrap simply drops the action onto its own run.
            // An action whose own label ellipsises is worse than one that
            // moves down a line.
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: _headerGap,
              runSpacing: _headerRunGap,
              children: <Widget>[heading, action!],
            ),
          const SizedBox(height: _headerToBody),
          child,
        ],
      ),
    );
  }
}

/// Spec 2e: "badge 22 circle"; spec 4c: "badge 24 circle".
///
/// 2e reuses [AgoraTokens.checkBadge22], added for 2i's role-card selection
/// tick. Same size, and near enough the same job — a small round mark that
/// says a choice has been made — that a second token carrying 22 would be
/// noise. 4c's [AgoraTokens.checkBadge24] is its desktop step.
class _StepBadge extends StatelessWidget {
  const _StepBadge({
    required this.number,
    required this.isComplete,
    required this.size,
  });

  final int number;
  final bool isComplete;
  final double size;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return SizedBox(
      width: size,
      height: size,
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          // The redesign's done step: a primary fill with an `onPrimary`
          // check; an open step is an `outline` ring.
          color: isComplete ? colorScheme.primary : Colors.transparent,
          border: isComplete ? null : Border.all(color: colorScheme.outline),
        ),
        child: Center(
          child: isComplete
              ? Icon(
                  Icons.check_rounded,
                  size: AgoraTokens.icon13,
                  color: colorScheme.onPrimary,
                )
              // The circle is a fixed 22 because the step-row rhythm — 13/14
              // pad, r14, gap 10 — is measured around it, so a badge that grew
              // with the text setting would push every step out of the spec.
              // The glyph inside is what gives: a ceiling on its scaling, and
              // a `FittedBox` behind that for the case scaling cannot cause
              // and cannot fix. 11.5 at 1.3 is 15 in a 22 circle; unclamped at
              // 3× it is 34 and bursts it.
              : FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    latinInt(number),
                    textScaler: MediaQuery.textScalerOf(context)
                        .clamp(maxScaleFactor: _badgeMaxScaleFactor),
                    // A step number, like a rank plate: Western digits in both
                    // languages, and in Roboto rather than Alexandria.
                    style: AgoraTokens.numerals(AgoraTokens.label115)
                        .copyWith(color: colorScheme.onSurfaceVariant),
                  ),
                ),
        ),
      ),
    );
  }
}
