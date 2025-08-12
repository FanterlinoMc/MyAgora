import 'package:flutter/material.dart';

class ResponsiveGridDelegate extends SliverGridDelegateWithFixedCrossAxisCount {
  ResponsiveGridDelegate({
    required BuildContext context,
    double? childAspectRatio,
    super.crossAxisSpacing = 10,
    super.mainAxisSpacing = 10,
  }) : super(
          crossAxisCount: _getCrossAxisCount(MediaQuery.of(context).size.width),
          childAspectRatio: childAspectRatio ??
              _getAspectRatio(MediaQuery.of(context).size.width),
        );

  static int _getCrossAxisCount(double width) {
    if (width > 1200) {
      return 4; // Desktop
    } else if (width > 900) {
      return 3; // Large tablet
    } else if (width > 600) {
      return 2; // Tablet
    } else {
      return 2; // Mobile
    }
  }

  static double _getAspectRatio(double width) {
    if (width > 1200) {
      return 0.85; // Desktop
    } else if (width > 900) {
      return 0.8; // Large tablet
    } else if (width > 600) {
      return 0.75; // Tablet
    } else {
      return 0.7; // Mobile
    }
  }
}







