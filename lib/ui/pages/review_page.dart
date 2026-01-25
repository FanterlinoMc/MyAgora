// DEPRECATED: This file is no longer used
// Reviews are now displayed in:
// - lib/ui/reviews/reviews_list.dart
// - lib/ui/reviews/write_review_sheet.dart
// - lib/ui/owner/review_moderation_page.dart
//
// The old review submission pattern (ReviewProvider + ReviewPage) has been replaced
// with the modern Riverpod-based system in lib/providers/review_providers.dart

import 'package:flutter/material.dart';

/// Legacy placeholder - do not use
/// Navigate to store profile view instead which shows reviews properly
@Deprecated('Use store reviews page instead')
class ReviewPage extends StatelessWidget {
  final dynamic storeInfo;
  const ReviewPage({super.key, required this.storeInfo});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Reviews')),
      body: const Center(
        child: Text(
            'This page has been moved. Navigate using the new routing system.'),
      ),
    );
  }
}
