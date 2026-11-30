// The measurements a checkout step is drawn at — spec 2e on a phone, spec 4c
// on the desktop canvas.
//
// One set of step and field widgets serves both compositions. The desktop
// branch does not get its own contact form, address form or payment card —
// those carry the fee semantics, the (0,0) guards and every
// `DeliveryLocationIssue` wording, and a second copy of any of them is a
// second copy of the money path. What differs between 2e and 4c is only how
// roomy the boxes are, so that is all this carries.
//
// Read through [CheckoutMetrics.of], which falls back to [CheckoutMetrics.mobile]
// when no scope is present. The mobile composition installs no scope at all,
// so its output is exactly what it was before this file existed.

import 'package:flutter/widgets.dart';

import '../../../Widgets/design_tokens.dart';

// ── Type roles (redesign, 2026-11-30) ─────────────────────────────────────────
//
// The readability floor of docs/design/redesign/BRIEF.md: body and field text
// 16, secondary text never under 14. The same values the merchant forms use
// (`kMerchantBodyStyle`, `kMerchantSmallStyle`, `kMerchantLabelStyle` in
// merchant_form_parts.dart), restated here rather than imported so checkout
// does not depend on another team's form file. Always drawn through
// `ref.localizedStyle`, which picks the Arabic face and clears tracking.

/// Field text and sentences: 16, line height 1.6.
const TextStyle checkoutBodyStyle =
    TextStyle(fontSize: 16, fontWeight: FontWeight.w400, height: 1.6);

/// Notes, helpers, errors and meta lines: 14, the floor for secondary text.
const TextStyle checkoutSmallStyle =
    TextStyle(fontSize: 14, fontWeight: FontWeight.w400, height: 1.5);

/// A field's standing label, above it: 16 medium.
const TextStyle checkoutLabelStyle =
    TextStyle(fontSize: 16, fontWeight: FontWeight.w500, height: 1.5);

/// A compact text action ("Edit", "Use my location"): 14 semibold.
const TextStyle checkoutActionStyle =
    TextStyle(fontSize: 14, fontWeight: FontWeight.w600, height: 1.3);

/// The field floor on both compositions — the merchant forms' 48.
const double checkoutFieldMinHeight = 48;

@immutable
class CheckoutMetrics {
  const CheckoutMetrics({
    required this.stepPadVertical,
    required this.stepPadHorizontal,
    required this.stepRadius,
    required this.badgeSize,
    required this.fieldMinHeight,
  });

  final double stepPadVertical;
  final double stepPadHorizontal;
  final double stepRadius;

  /// The numbered circle beside a step's title.
  final double badgeSize;

  /// A floor, not a fixed height: at a large text scale an enforced height
  /// clips the text it exists to hold.
  final double fieldMinHeight;

  /// Spec 2e: "Step rows pad 13/14 · badge 22 circle", in the redesign's
  /// card (r16, the shopper order card's radius) and field (48 high, the
  /// merchant forms' `kMerchantFieldMinHeight`, since the field text is now
  /// the redesign's 16 body).
  ///
  /// The 13 is the value `checkout_step.dart` has always used; see the note
  /// there on why it is not `AgoraTokens.listRowPadSheet`.
  static const CheckoutMetrics mobile = CheckoutMetrics(
    stepPadVertical: 13,
    stepPadHorizontal: AgoraTokens.s14,
    stepRadius: AgoraTokens.r16,
    badgeSize: AgoraTokens.checkBadge22,
    fieldMinHeight: checkoutFieldMinHeight,
  );

  /// Spec 4c: "Step cards pad 18 r18 · badge 24 circle", fields 48 as on 2e.
  static const CheckoutMetrics desktop = CheckoutMetrics(
    stepPadVertical: AgoraTokens.s18,
    stepPadHorizontal: AgoraTokens.s18,
    stepRadius: AgoraTokens.r18,
    badgeSize: AgoraTokens.checkBadge24,
    fieldMinHeight: checkoutFieldMinHeight,
  );

  static CheckoutMetrics of(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<CheckoutMetricsScope>()
          ?.metrics ??
      mobile;
}

/// Hands [metrics] to every checkout step and field below it.
class CheckoutMetricsScope extends InheritedWidget {
  const CheckoutMetricsScope({
    super.key,
    required this.metrics,
    required super.child,
  });

  final CheckoutMetrics metrics;

  @override
  bool updateShouldNotify(CheckoutMetricsScope oldWidget) =>
      !identical(metrics, oldWidget.metrics);
}
