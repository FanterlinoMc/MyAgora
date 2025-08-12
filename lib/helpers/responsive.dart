import 'package:flutter/material.dart';

class ResponsiveHelper {
  static bool isSmallScreen(BuildContext context) {
    return MediaQuery.of(context).size.width <= 350;
  }

  static double responsiveValue(
      BuildContext context, double small, double large) {
    return isSmallScreen(context) ? small : large;
  }

  static EdgeInsets responsivePadding(BuildContext context,
      {double small = 8, double large = 20}) {
    return EdgeInsets.symmetric(
        horizontal: responsiveValue(context, small, large));
  }

  static double fontSize(BuildContext context, double small, double large) {
    return responsiveValue(context, small, large);
  }
}







