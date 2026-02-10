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
    // Categories organized by relevance: Shopping/Fashion → Food/Drink → Entertainment → Health/Wellness → Services → Other
    final categories = const [
      // Shopping & Fashion (most common for retail)
      {'key': 'shopping', 'label': 'Shopping', 'icon': Icons.shopping_bag},
      {'key': 'Fashion', 'label': 'Fashion', 'icon': Icons.checkroom},
      {
        'key': 'Tech Stores',
        'label': 'Tech Stores',
        'icon': Icons.electrical_services
      },

      // Food & Drink
      {'key': 'Coffee Shops', 'label': 'Coffee Shops', 'icon': Icons.coffee},
      {
        'key': 'Local & Flavor',
        'label': 'Local & Flavor',
        'icon': Icons.restaurant
      },

      // Entertainment
      {'key': 'Cinema', 'label': 'Cinema', 'icon': Icons.movie_creation},
      {
        'key': 'Art & Entertainment',
        'label': 'Art & Entertainment',
        'icon': Icons.palette
      },
      {
        'key': 'Event Planning & Services',
        'label': 'Event Planning & Services',
        'icon': Icons.event
      },

      // Health & Wellness
      {'key': 'Beauty & Spa', 'label': 'Beauty & Spa', 'icon': Icons.spa},
      {
        'key': 'Health & Medical',
        'label': 'Health & Medical',
        'icon': Icons.local_hospital
      },
      {
        'key': 'Active Life',
        'label': 'Active Life',
        'icon': Icons.fitness_center
      },

      // Services
      {
        'key': 'Home Services',
        'label': 'Home Services',
        'icon': Icons.home_repair_service
      },
      {
        'key': 'Hoteles & Travel',
        'label': 'Hoteles & Travel',
        'icon': Icons.hotel
      },

      // Other
      {'key': 'Pets', 'label': 'Pets', 'icon': Icons.pets},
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
                  final targetKey = sel ? key : 'all';
                  // Persist selection using cache provider to align with codebase streams
                  cache.chanageRandomMap(targetKey);
                  onCategoryChange(targetKey);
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
