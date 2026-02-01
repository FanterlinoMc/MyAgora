import 'package:flutter/material.dart';

/// Design system spacing constants
/// All spacing uses 4px base unit for visual rhythm
class AppSpacing {
  AppSpacing._(); // Private constructor to prevent instantiation

  // Base spacing scale (4px increments)
  static const double spacing4 = 4.0;
  static const double spacing8 = 8.0;
  static const double spacing12 = 12.0;
  static const double spacing16 = 16.0;
  static const double spacing20 = 20.0;
  static const double spacing24 = 24.0;
  static const double spacing32 = 32.0;
  static const double spacing40 = 40.0;
  static const double spacing48 = 48.0;
  static const double spacing64 = 64.0;

  // Semantic spacing (for common use cases)
  static const double micro = spacing4;
  static const double tiny = spacing8;
  static const double small = spacing12;
  static const double base = spacing16;
  static const double medium = spacing24;
  static const double large = spacing32;
  static const double xlarge = spacing40;
  static const double xxlarge = spacing48;
  static const double huge = spacing64;

  // Component-specific spacing
  static const double cardPaddingMobile = spacing16;
  static const double cardPaddingTablet = spacing20;
  static const double sectionSpacingMobile = spacing24;
  static const double sectionSpacingTablet = spacing32;
  static const double pageMarginMobile = spacing16;
  static const double pageMarginTablet = spacing24;
  static const double pageMarginDesktop = spacing32;
  static const double iconToText = spacing12;
  static const double betweenRelatedItems = spacing8;
  static const double betweenSections = spacing32;

  // Button spacing
  static const EdgeInsets buttonPadding = EdgeInsets.symmetric(
    vertical: spacing16,
    horizontal: spacing24,
  );
  static const EdgeInsets buttonPaddingSmall = EdgeInsets.symmetric(
    vertical: spacing12,
    horizontal: spacing16,
  );

  // Responsive spacing helpers
  static double cardPadding(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    return width > 600 ? cardPaddingTablet : cardPaddingMobile;
  }

  static double sectionSpacing(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    return width > 600 ? sectionSpacingTablet : sectionSpacingMobile;
  }

  static double pageMargin(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    if (width > 1024) return pageMarginDesktop;
    if (width > 600) return pageMarginTablet;
    return pageMarginMobile;
  }
}

/// Design system border radius constants
class AppRadius {
  AppRadius._();

  static const double small = 8.0;
  static const double medium = 12.0;
  static const double large = 16.0;
  static const double xlarge = 24.0;

  // Component-specific radius
  static const double button = medium;
  static const double card = medium;
  static const double input = medium;
  static const double dialog = large;
  static const double bottomSheet = xlarge;

  // BorderRadius objects for convenience
  static const BorderRadius buttonRadius =
      BorderRadius.all(Radius.circular(button));
  static const BorderRadius cardRadius =
      BorderRadius.all(Radius.circular(card));
  static const BorderRadius inputRadius =
      BorderRadius.all(Radius.circular(input));
  static const BorderRadius dialogRadius =
      BorderRadius.all(Radius.circular(dialog));
  static const BorderRadius bottomSheetRadius = BorderRadius.vertical(
    top: Radius.circular(bottomSheet),
  );
}

/// Design system icon sizes
class AppIconSize {
  AppIconSize._();

  static const double small = 20.0;
  static const double medium = 24.0;
  static const double large = 32.0;
  static const double xlarge = 48.0;
  static const double xxlarge = 56.0;

  // Semantic sizes
  static const double inline = small; // Inline with text
  static const double standard = medium; // Default size
  static const double header = large; // Headers, emphasis
  static const double feature = xlarge; // Feature highlights
  static const double emptyState = xxlarge; // Empty states
}

/// Design system animation durations
class AppDuration {
  AppDuration._();

  static const Duration fast = Duration(milliseconds: 150);
  static const Duration standard = Duration(milliseconds: 200);
  static const Duration slow = Duration(milliseconds: 300);

  // Semantic durations
  static const Duration microInteraction = fast;
  static const Duration transition = standard;
  static const Duration pageTransition = slow;
}

/// Design system animation curves
class AppCurves {
  AppCurves._();

  static const Curve entering = Curves.easeOut;
  static const Curve exiting = Curves.easeIn;
  static const Curve stateChange = Curves.easeInOut;
}
