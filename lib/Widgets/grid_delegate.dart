import 'package:flutter/material.dart';

class ResponsiveGridConfiguration {
  static SliverGridDelegateWithFixedCrossAxisCount forScreen({
    required BuildContext context,
    double? childAspectRatio,
    double crossAxisSpacing = 10,
    double mainAxisSpacing = 16,
    GridType type = GridType.regular,
  }) {
    final width = MediaQuery.of(context).size.width;
    int crossAxisCount;
    double defaultAspectRatio;

    switch (type) {
      case GridType.compact:
        if (width > 1200) {
          crossAxisCount = 6;
          defaultAspectRatio = 0.85;
        } else if (width > 900) {
          crossAxisCount = 4;
          defaultAspectRatio = 0.8;
        } else if (width > 600) {
          crossAxisCount = 3;
          defaultAspectRatio = 0.75;
        } else {
          crossAxisCount = 2;
          defaultAspectRatio = 0.7;
        }
        break;

      case GridType.wide:
        if (width > 1200) {
          crossAxisCount = 4;
          defaultAspectRatio = 1.2;
        } else if (width > 900) {
          crossAxisCount = 3;
          defaultAspectRatio = 1.1;
        } else if (width > 600) {
          crossAxisCount = 2;
          defaultAspectRatio = 1.0;
        } else {
          crossAxisCount = 1;
          defaultAspectRatio = 0.9;
        }
        break;

      case GridType.regular:
      default:
        if (width > 1200) {
          crossAxisCount = 4;
          defaultAspectRatio = 0.85;
        } else if (width > 900) {
          crossAxisCount = 3;
          defaultAspectRatio = 0.8;
        } else if (width > 600) {
          crossAxisCount = 2;
          defaultAspectRatio = 0.75;
        } else {
          crossAxisCount = 2;
          defaultAspectRatio = 0.7;
        }
    }

    return SliverGridDelegateWithFixedCrossAxisCount(
      crossAxisCount: crossAxisCount,
      childAspectRatio: childAspectRatio ?? defaultAspectRatio,
      crossAxisSpacing: crossAxisSpacing,
      mainAxisSpacing: mainAxisSpacing,
    );
  }
}

enum GridType {
  regular, // Standard grid for most use cases
  compact, // More items per row
  wide, // Fewer items per row, wider items
}
