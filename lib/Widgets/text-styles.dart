import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

// Colors
const appBarColor = Color(0xFF082032);

// Base text style that all other styles inherit from
const _baseTextStyle = TextStyle(
  fontFamily: "Roboto",
  letterSpacing: 0.2,
);

// Heading Styles
final TextStyle headingLarge = _baseTextStyle.copyWith(
  fontSize: kIsWeb ? 24 : 22,
  fontWeight: FontWeight.bold,
  letterSpacing: -0.5,
);

final TextStyle headingMedium = _baseTextStyle.copyWith(
  fontSize: kIsWeb ? 20 : 18,
  fontWeight: FontWeight.w600,
);

final TextStyle headingSmall = _baseTextStyle.copyWith(
  fontSize: kIsWeb ? 18 : 16,
  fontWeight: FontWeight.w600,
);

// Body Styles
final TextStyle bodyLarge = _baseTextStyle.copyWith(
  fontSize: kIsWeb ? 16 : 15,
  fontWeight: FontWeight.normal,
);

final TextStyle bodyMedium = _baseTextStyle.copyWith(
  fontSize: kIsWeb ? 14 : 13,
  fontWeight: FontWeight.normal,
);

final TextStyle bodySmall = _baseTextStyle.copyWith(
  fontSize: kIsWeb ? 12 : 11,
  fontWeight: FontWeight.normal,
);

// Special Styles
final TextStyle appBarTitle = headingMedium.copyWith(
  color: Colors.white,
  fontWeight: FontWeight.w500,
);

final TextStyle cardTitle = bodyLarge.copyWith(
  fontWeight: FontWeight.w500,
);

final TextStyle labelStyle = bodyMedium.copyWith(
  color: Colors.grey[700],
);

final TextStyle buttonStyle = bodyMedium.copyWith(
  fontWeight: FontWeight.w500,
  letterSpacing: 0.5,
);

// Legacy styles - kept for backward compatibility but should be migrated
@Deprecated('Use bodyLarge instead')
final TextStyle textStyle = bodyLarge;

@Deprecated('Use bodyMedium instead')
final TextStyle subTextStyle = bodyMedium.copyWith(color: Colors.black);

@Deprecated('Use buttonStyle instead')
final TextStyle rowStyle = buttonStyle.copyWith(color: Colors.white);

@Deprecated('Use bodySmall instead')
final TextStyle rowTextStyle = bodySmall.copyWith(color: Colors.black);
