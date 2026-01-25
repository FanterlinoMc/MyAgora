import 'package:Myagoraz/systems/providers.dart';
import 'package:Myagoraz/ui/pages/discover/category_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

const List<String> kDiscoverCategories = [
  'All',
  'Coffee Shops',
  'Art & Entertainment',
  'Beauty & Spas',
  'Cinema',
  'Restaurant',
  'Fashion',
  'Health & Medical',
  'Home Repair & Services',
  'Hotel & Travel',
  'Pets',
  'Tech Stores',
];

class CategoryPills extends ConsumerWidget {
  const CategoryPills({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(selectedCategoryProvider) ?? 'All';

    return SizedBox(
      height: 48,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        scrollDirection: Axis.horizontal,
        itemBuilder: (context, index) {
          final cat = kDiscoverCategories[index];
          final active = cat == selected;
          final theme = ref.watch(categoryThemeProvider(cat));

          return GestureDetector(
            onTap: () {
              if (!active)
                ref.read(selectedCategoryProvider.notifier).state = cat;
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: active
                    ? theme.primaryColor.withOpacity(0.14)
                    : Theme.of(context).colorScheme.surfaceVariant,
                borderRadius: BorderRadius.circular(999),
                border: active
                    ? Border.all(
                        color: theme.primaryColor.withOpacity(0.3),
                        width: 1.5,
                      )
                    : null,
                boxShadow: active
                    ? [
                        BoxShadow(
                          color: theme.primaryColor.withOpacity(0.12),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ]
                    : null,
              ),
              child: Row(
                children: [
                  if (active)
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child:
                          Icon(theme.icon, color: theme.primaryColor, size: 16),
                    ),
                  Text(
                    cat,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontWeight:
                              active ? FontWeight.w700 : FontWeight.w500,
                          color: active
                              ? theme.primaryColor
                              : Theme.of(context).colorScheme.onSurface,
                        ),
                  ),
                  const SizedBox(width: 6),
                  if (active)
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: theme.primaryColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                ],
              ),
            ),
          );
        },
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemCount: kDiscoverCategories.length,
      ),
    );
  }
}
