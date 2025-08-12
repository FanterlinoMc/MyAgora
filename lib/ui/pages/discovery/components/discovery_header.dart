import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../Widgets/text_styles.dart';

class DiscoveryHeader extends ConsumerWidget {
  final VoidCallback onExploreAll;

  const DiscoveryHeader({
    super.key,
    required this.onExploreAll,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      padding: const EdgeInsets.all(16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Discover Amazing Products',
                style: headingLarge.copyWith(
                  color: darkText,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Find the best deals from trusted stores',
                style: bodyMedium.copyWith(
                  color: lightText,
                ),
              ),
            ],
          ),
          ElevatedButton.icon(
            onPressed: onExploreAll,
            icon: const Icon(Icons.explore_outlined, size: 18),
            label: Text(
              'Explore All',
              style: buttonStyle.copyWith(color: Colors.white),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: appBarColor,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              elevation: 2,
            ),
          ),
        ],
      ),
    );
  }
}







