import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../helpers/change_notifiiers.dart';

class NearMeCategoryChips extends StatelessWidget {
  final String selectedCategory;
  final ValueChanged<String> onCategoryChange;

  const NearMeCategoryChips({
    super.key,
    required this.selectedCategory,
    required this.onCategoryChange,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final categories = const [
      {'key': 'food', 'label': 'Food & Dining', 'icon': Icons.restaurant},
      {'key': 'shopping', 'label': 'Shopping', 'icon': Icons.shopping_bag},
      {'key': 'Fashion', 'label': 'Fashion', 'icon': Icons.checkroom},
      {'key': 'beauty_spa', 'label': 'Beauty & Spa', 'icon': Icons.spa},
      {'key': 'electronics', 'label': 'Electronics', 'icon': Icons.devices},
      {
        'key': 'automotive',
        'label': 'Automotive',
        'icon': Icons.directions_car
      },
      {
        'key': 'health',
        'label': 'Health & Medical',
        'icon': Icons.local_hospital
      },
      {'key': 'education', 'label': 'Education', 'icon': Icons.school},
      {'key': 'entertainment', 'label': 'Entertainment', 'icon': Icons.movie},
      {'key': 'sports', 'label': 'Sports & Fitness', 'icon': Icons.sports},
      {'key': 'home', 'label': 'Home & Garden', 'icon': Icons.home},
      {'key': 'travel', 'label': 'Travel & Tourism', 'icon': Icons.flight},
      {
        'key': 'services',
        'label': 'Professional Services',
        'icon': Icons.business
      },
      {'key': 'pharmacy', 'label': 'Pharmacy', 'icon': Icons.local_pharmacy},
      {
        'key': 'grocery',
        'label': 'Grocery & Supermarket',
        'icon': Icons.local_grocery_store
      },
    ];

    return Consumer(builder: (context, ref, child) {
      final cache = ref.read(cacheState);
      return SizedBox(
        height: 50,
        child: ListView.builder(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 4),
          itemCount: categories.length,
          itemBuilder: (context, index) {
            final category = categories[index];
            final key = category['key'] as String;
            final isSelected = selectedCategory == key;

            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: FilterChip(
                avatar: Icon(
                  category['icon'] as IconData,
                  size: 18,
                  color: isSelected
                      ? theme.colorScheme.onPrimary
                      : theme.colorScheme.primary,
                ),
                label: Text(
                  category['label'] as String,
                  style: TextStyle(
                    color: isSelected
                        ? theme.colorScheme.onPrimary
                        : theme.colorScheme.onSurface,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                    fontSize: 13,
                  ),
                ),
                selected: isSelected,
                onSelected: (sel) {
                  // Persist selection using cache provider to align with codebase streams
                  cache.chanageRandomMap(key);
                  onCategoryChange(key);
                  cache.routeSates();
                },
                backgroundColor: theme.colorScheme.surface,
                selectedColor: theme.colorScheme.primary,
              ),
            );
          },
        ),
      );
    });
  }
}
