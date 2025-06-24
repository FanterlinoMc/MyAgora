import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

// Base Colors
const appBarColor = Color(0xFF082032);

// English Base TextStyle
const _baseTextStyle = TextStyle(
  fontFamily: "Roboto",
  letterSpacing: 0.2,
  height: 1.2,
);

// Arabic Base TextStyle
const _arabicBaseTextStyle = TextStyle(
  fontFamily: "Alexandria",
  letterSpacing: 0.2,
  height: 1.2,
);

/// Generic function to adapt based on locale/language code (optional)
TextStyle getLocalizedStyle(TextStyle en, TextStyle ar,
    {required bool isArabic}) {
  return isArabic ? ar : en;
}

// ------------ ENGLISH STYLES ------------
final TextStyle headingLarge = _baseTextStyle.copyWith(
  fontSize: kIsWeb ? 24 : 18,
  fontWeight: FontWeight.w500,
  letterSpacing: -0.5,
  color: Colors.white,
  leadingDistribution: TextLeadingDistribution.even,
);

final TextStyle headingMedium = _baseTextStyle.copyWith(
  fontSize: kIsWeb ? 20 : 18,
  fontWeight: FontWeight.w200,
  leadingDistribution: TextLeadingDistribution.even,
);

final TextStyle headingSmall = _baseTextStyle.copyWith(
  fontSize: kIsWeb ? 18 : 16,
  fontWeight: FontWeight.w200,
  leadingDistribution: TextLeadingDistribution.even,
);

final TextStyle bodyLarge = _baseTextStyle.copyWith(
  fontSize: kIsWeb ? 16 : 15,
  fontWeight: FontWeight.normal,
  leadingDistribution: TextLeadingDistribution.even,
);

final TextStyle bodyMedium = _baseTextStyle.copyWith(
  fontSize: kIsWeb ? 14 : 13,
  leadingDistribution: TextLeadingDistribution.even,
);

final TextStyle bodySmall = _baseTextStyle.copyWith(
  fontSize: kIsWeb ? 12 : 11,
  leadingDistribution: TextLeadingDistribution.even,
);

final TextStyle buttonStyle = _baseTextStyle.copyWith(
  fontSize: kIsWeb ? 16 : 14,
  fontWeight: FontWeight.w500,
  leadingDistribution: TextLeadingDistribution.even,
);

final TextStyle labelStyle = _baseTextStyle.copyWith(
  fontSize: kIsWeb ? 14 : 12,
  fontWeight: FontWeight.w500,
  color: Colors.grey[600],
  leadingDistribution: TextLeadingDistribution.even,
);

final TextStyle cardTitle = _baseTextStyle.copyWith(
  fontSize: kIsWeb ? 16 : 14,
  fontWeight: FontWeight.w500,
  leadingDistribution: TextLeadingDistribution.even,
);

final TextStyle rowTextStyle = _baseTextStyle.copyWith(
  fontSize: kIsWeb ? 14 : 12,
  fontWeight: FontWeight.w400,
  leadingDistribution: TextLeadingDistribution.even,
);

final TextStyle appBarTitle = _baseTextStyle.copyWith(
  fontSize: kIsWeb ? 14 : 12,
  fontWeight: FontWeight.w400,
  leadingDistribution: TextLeadingDistribution.even,
);

final TextStyle subTextStyle = _baseTextStyle.copyWith(
  fontSize: kIsWeb ? 12 : 10,
  fontWeight: FontWeight.w300,
  color: Colors.grey[600],
  leadingDistribution: TextLeadingDistribution.even,
);

// ------------ ARABIC STYLES ------------
final TextStyle headingLargeAr =
    headingLarge.copyWith(fontFamily: "Alexandria");
final TextStyle headingMediumAr =
    headingMedium.copyWith(fontFamily: "Alexandria");
final TextStyle headingSmallAr =
    headingSmall.copyWith(fontFamily: "Alexandria");

final TextStyle bodyLargeAr = bodyLarge.copyWith(fontFamily: "Alexandria");
final TextStyle bodyMediumAr = bodyMedium.copyWith(fontFamily: "Alexandria");
final TextStyle bodySmallAr = bodySmall.copyWith(fontFamily: "Alexandria");

final TextStyle buttonStyleAr = buttonStyle.copyWith(fontFamily: "Alexandria");
final TextStyle labelStyleAr = labelStyle.copyWith(fontFamily: "Alexandria");
final TextStyle cardTitleAr = cardTitle.copyWith(fontFamily: "Alexandria");
final TextStyle rowTextStyleAr =
    rowTextStyle.copyWith(fontFamily: "Alexandria");
final TextStyle appBarTitleAr = appBarTitle.copyWith(fontFamily: "Alexandria");
final TextStyle subTextStyleAr =
    subTextStyle.copyWith(fontFamily: "Alexandria");

// ------------ DEPRECATED ------------
@Deprecated('Use bodyLarge instead')
final TextStyle textStyle = bodyLarge;

@Deprecated('Use buttonStyle instead')
final TextStyle rowStyle = buttonStyle.copyWith(color: Colors.white);
