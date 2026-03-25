import 'package:myagoraz/systems/providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

const List<Map<String, dynamic>> kRichDiscoverCategories = [
  {'key': 'All', 'label': 'All', 'icon': Icons.grid_view},
  // Shopping & Fashion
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
  {'key': 'Active Life', 'label': 'Active Life', 'icon': Icons.fitness_center},

  // Services
  {
    'key': 'Home Services',
    'label': 'Home Services',
    'icon': Icons.home_repair_service
  },
  {'key': 'Hoteles & Travel', 'label': 'Hoteles & Travel', 'icon': Icons.hotel},

  // Other
  {'key': 'Pets', 'label': 'Pets', 'icon': Icons.pets},
];

class CategoryPills extends ConsumerWidget {
  const CategoryPills({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(selectedCategoryProvider) ?? 'All';
    final theme = Theme.of(context);

    // Filter categories to ensure we only show ones that match keys we expect or just show all rich ones.
    // The previous list was simple strings. We will use the rich list now.

    return SizedBox(
      height: 50,
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: kRichDiscoverCategories.length,
        itemBuilder: (context, index) {
          final category = kRichDiscoverCategories[index];
          final key = category['key'] as String;
          // Robust comparison: handle case-insensitive if needed, but for now exact match or 'All' default
          final isSelected = selected == key;

          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: FilterChip(
              showCheckmark: false,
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
              onSelected: (bool value) {
                // If 'All' is selected or clicking active one (optional toggle logic, here we enforce selection)
                if (!isSelected) {
                  // If "All" is selected, we might want to store null or 'All'.
                  // The previous implementation stored 'All' as string in provider if 'All' was selected?
                  // Actually previous: ref.read(selectedCategoryProvider.notifier).state = cat;
                  // And provider defaults/checks?
                  // Let's stick to storing the key.
                  ref.read(selectedCategoryProvider.notifier).state = key;
                }
              },
              backgroundColor: theme.colorScheme.surface,
              selectedColor: theme.colorScheme.primary,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: BorderSide(
                  color: isSelected
                      ? Colors.transparent
                      : theme.colorScheme.outline.withOpacity(0.1),
                ),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 0),
            ),
          );
        },
      ),
    );
  }
}
