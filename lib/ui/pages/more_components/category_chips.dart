import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../systems/providers.dart';

class CategoryChips extends ConsumerWidget {
  const CategoryChips({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categories = [
      'All',
      'Coffee Shops',
      'Fashion',
      'Restaurant',
      'Beauty & Spas',
      'Cinema',
      'Art & Entertainment',
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: categories.map((category) {
          final isSelected = ref.watch(selectedCategoryProvider) == category;
          return Padding(
            padding: const EdgeInsets.only(right: 8.0),
            child: FilterChip(
              label: Text(category),
              selected: isSelected,
              onSelected: (selected) {
                ref.read(selectedCategoryProvider.notifier).state =
                    selected ? category : null;
              },
            ),
          );
        }).toList(),
      ),
    );
  }
}
