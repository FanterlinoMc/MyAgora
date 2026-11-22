import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

// Base Colors
const appBarColor = Color(0xFF0F2A1D);
const Color primaryColor = Color(0xFF0F2A1D);
const Color accentColor = Color(0xFF6B2D5C);
const Color backgroundColor = Color(0xFFF6FAF7);
const Color cardColor = Colors.white;
const Color darkText = Color(0xFF0F2A1D);
const Color conanierText = Color(0xFFE2F5E8);
const Color lightText = Color(0xFF4F6157);
const Color lightGreenBackground = Color(0xFFE2F5E8);
const Color priceCardColor = Color(0xFF8FD6A8);
// bool isDarkMode = false;
// English Base TextStyle
final _baseTextStyle = TextStyle(
  fontFamily: 'IBM Plex Sans Arabic',
  letterSpacing: 0,
  height: 1.5,
);

// Arabic Base TextStyle
final _arabicBaseTextStyle = TextStyle(
  fontFamily: 'IBM Plex Sans Arabic',
  letterSpacing: 0,
  height: 1.5,
);

/// Generic function to adapt based on locale/language code (optional)
TextStyle getLocalizedStyle(TextStyle en, TextStyle ar,
    {required bool isArabic}) {
  return isArabic ? ar : en;
}

// ------------ ENGLISH STYLES ------------
final TextStyle headingLarge = _baseTextStyle.copyWith(
  fontSize: kIsWeb ? 24 : 18,
  fontWeight: FontWeight.w700, // Bold for strong hierarchy
  letterSpacing: -0.3, // Tighter for headings
  height: 1.25, // Slightly tighter for headings
  leadingDistribution: TextLeadingDistribution.even,
);

final TextStyle headingMedium = _baseTextStyle.copyWith(
  fontSize: kIsWeb ? 20 : 18,
  fontWeight: FontWeight.w600, // SemiBold for clear hierarchy
  letterSpacing: 0,
  height: 1.3,
  leadingDistribution: TextLeadingDistribution.even,
);

final TextStyle headingSmall = _baseTextStyle.copyWith(
  fontSize: kIsWeb ? 18 : 16,
  fontWeight: FontWeight.w600, // SemiBold for consistency
  letterSpacing: 0,
  height: 1.3,
  leadingDistribution: TextLeadingDistribution.even,
);

final TextStyle bodyLarge = _baseTextStyle.copyWith(
  fontSize: kIsWeb ? 16 : 15,
  fontWeight: FontWeight.normal,
  letterSpacing: 0.15,
  height: 1.5, // Better readability
  leadingDistribution: TextLeadingDistribution.even,
);

final TextStyle bodyMedium = _baseTextStyle.copyWith(
  fontSize: kIsWeb ? 14 : 13,
  fontWeight: FontWeight.normal,
  letterSpacing: 0.1,
  height: 1.5,
  leadingDistribution: TextLeadingDistribution.even,
);

final TextStyle bodySmall = _baseTextStyle.copyWith(
  fontSize: kIsWeb ? 12 : 11,
  fontWeight: FontWeight.normal,
  letterSpacing: 0.05,
  height: 1.4,
  leadingDistribution: TextLeadingDistribution.even,
);

final TextStyle buttonStyle = _baseTextStyle.copyWith(
  fontSize: kIsWeb ? 16 : 14,
  fontWeight: FontWeight.w600, // SemiBold for confidence
  letterSpacing: 0.5, // Wider for buttons
  height: 1.2,
  leadingDistribution: TextLeadingDistribution.even,
);

final TextStyle labelStyle = _baseTextStyle.copyWith(
  fontSize: kIsWeb ? 14 : 12,
  fontWeight: FontWeight.w500, // Medium weight
  letterSpacing: 0.1,
  height: 1.3,
  leadingDistribution: TextLeadingDistribution.even,
);

final TextStyle labelLarge = labelStyle.copyWith(
  fontSize: kIsWeb ? 16 : 14,
  fontWeight: FontWeight.w700,
);

final TextStyle labelMedium = labelStyle.copyWith(
  fontSize: kIsWeb ? 14 : 12,
  fontWeight: FontWeight.w600,
);

final TextStyle cardTitle = _baseTextStyle.copyWith(
  fontSize: kIsWeb ? 16 : 14,
  fontWeight: FontWeight.w600, // SemiBold for emphasis
  letterSpacing: 0,
  height: 1.3,
  leadingDistribution: TextLeadingDistribution.even,
);

final TextStyle rowTextStyle = _baseTextStyle.copyWith(
  fontSize: kIsWeb ? 14 : 13,
  fontWeight: FontWeight.w400,
  letterSpacing: 0.1,
  height: 1.5,
  leadingDistribution: TextLeadingDistribution.even,
);

final TextStyle appBarTitle = _baseTextStyle.copyWith(
  fontSize: kIsWeb ? 18 : 16, // Larger for prominence
  fontWeight: FontWeight.w600, // SemiBold for hierarchy
  letterSpacing: 0,
  height: 1.2,
  leadingDistribution: TextLeadingDistribution.even,
);

final TextStyle subTextStyle = _baseTextStyle.copyWith(
  fontSize: kIsWeb ? 12 : 10,
  fontWeight: FontWeight.w400, // Regular, not too light
  letterSpacing: 0.05,
  height: 1.4,
  leadingDistribution: TextLeadingDistribution.even,
);

// ------------ ARABIC STYLES ------------
final TextStyle headingLargeAr =
    headingLarge.copyWith(fontFamily: 'IBM Plex Sans Arabic');
final TextStyle headingMediumAr =
    headingMedium.copyWith(fontFamily: 'IBM Plex Sans Arabic');
final TextStyle headingSmallAr =
    headingSmall.copyWith(fontFamily: 'IBM Plex Sans Arabic');

final TextStyle bodyLargeAr = bodyLarge.copyWith(fontFamily: 'IBM Plex Sans Arabic');
final TextStyle bodyMediumAr = bodyMedium.copyWith(fontFamily: 'IBM Plex Sans Arabic');
final TextStyle bodySmallAr = bodySmall.copyWith(fontFamily: 'IBM Plex Sans Arabic');

final TextStyle buttonStyleAr = buttonStyle.copyWith(fontFamily: 'IBM Plex Sans Arabic');
final TextStyle labelStyleAr = labelStyle.copyWith(fontFamily: 'IBM Plex Sans Arabic');
final TextStyle cardTitleAr = cardTitle.copyWith(fontFamily: 'IBM Plex Sans Arabic');
final TextStyle rowTextStyleAr =
    rowTextStyle.copyWith(fontFamily: 'IBM Plex Sans Arabic');
final TextStyle appBarTitleAr = appBarTitle.copyWith(fontFamily: 'IBM Plex Sans Arabic');
final TextStyle subTextStyleAr =
    subTextStyle.copyWith(fontFamily: 'IBM Plex Sans Arabic');

// ------------ LANDING PAGE THEME ------------
const LinearGradient landingPageGradient = LinearGradient(
  begin: Alignment.topCenter,
  end: Alignment.bottomCenter,
  colors: [lightGreenBackground, Colors.white],
);

ButtonStyle landingPageButtonStyle(BuildContext context) =>
    ElevatedButton.styleFrom(
      backgroundColor: accentColor,
      foregroundColor: Colors.white,
      elevation: 8,
      shadowColor: accentColor.withOpacity(0.5),
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(50), // Pill shape
      ),
    );

ButtonStyle landingPageOutlineButtonStyle(BuildContext context) =>
    OutlinedButton.styleFrom(
      foregroundColor: Colors.white,
      side: const BorderSide(color: Colors.white, width: 1.5),
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(50), // Pill shape
      ),
    );

// ------------ DEPRECATED ------------
@Deprecated('Use bodyLarge instead')
final TextStyle textStyle = bodyLarge;

@Deprecated('Use buttonStyle instead')
final TextStyle rowStyle = buttonStyle.copyWith(color: Colors.white);
