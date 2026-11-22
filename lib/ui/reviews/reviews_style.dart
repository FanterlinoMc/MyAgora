import 'package:flutter/material.dart';

class ReviewsColors {
  static const Color positive = Color(0xFF2E7D32); // green
  static const Color neutral = Color(0xFF6B6B6B); // gray
  static const Color negative = Color(0xFFC62828); // red
  static const Color amber = Color(0xFFFFB300);
  static const Color background = Color(0xFF132A20);
}

class ReviewsTextStyles {
  static TextStyle ratingLarge(BuildContext context) => Theme.of(context)
      .textTheme
      .displaySmall!
      .copyWith(fontWeight: FontWeight.bold);
  static TextStyle subtitle(BuildContext context) =>
      Theme.of(context).textTheme.bodyMedium!;
}

class MotionDurations {
  static const Duration short = Duration(milliseconds: 180);
  static const Duration medium = Duration(milliseconds: 320);
}
