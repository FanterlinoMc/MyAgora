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

  /// Spec 2e: "Step rows pad 13/14 r14 · badge 22 circle · field 44 h r11".
  ///
  /// The 13 is the value `checkout_step.dart` has always used; see the note
  /// there on why it is not `AgoraTokens.listRowPadSheet`.
  static const CheckoutMetrics mobile = CheckoutMetrics(
    stepPadVertical: 13,
    stepPadHorizontal: AgoraTokens.s14,
    stepRadius: AgoraTokens.r14,
    badgeSize: AgoraTokens.checkBadge22,
    fieldMinHeight: AgoraTokens.textInputMin,
  );

  /// Spec 4c: "Step cards pad 18 r18 · badge 24 circle · Fields 46 h r11".
  static const CheckoutMetrics desktop = CheckoutMetrics(
    stepPadVertical: AgoraTokens.s18,
    stepPadHorizontal: AgoraTokens.s18,
    stepRadius: AgoraTokens.r18,
    badgeSize: AgoraTokens.checkBadge24,
    fieldMinHeight: AgoraTokens.textInputMax,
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
