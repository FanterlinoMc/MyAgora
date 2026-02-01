import 'package:Myagoraz/systems/providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

const List<String> kDiscoverCategories = [
  'All',
  'Active Life',
  'Art & Entertainment',
  'Beauty & Spa',
  'Cinema',
  'Event Planning & Services',
  'Coffee Shops',
  'Fashion',
  'Health & Medical',
  'Home Services',
  'Hoteles & Travel',
  'Local & Flavor',
  'Pets',
  'shopping',
  'Tech Stores',
];

class CategoryPills extends ConsumerWidget {
  const CategoryPills({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(selectedCategoryProvider) ?? 'All';
    final theme = Theme.of(context);

    return SizedBox(
      height: 40,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemBuilder: (context, index) {
          final cat = kDiscoverCategories[index];
          final active = cat == selected;

          return GestureDetector(
            onTap: () {
              if (!active) {
                ref.read(selectedCategoryProvider.notifier).state = cat;
              }
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: active
                    ? theme.colorScheme.primary
                    : theme.colorScheme.surfaceVariant.withOpacity(0.5),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                children: [
                  Text(
                    cat,
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontWeight: active ? FontWeight.bold : FontWeight.w500,
                      color: active
                          ? theme.colorScheme.onPrimary
                          : theme.colorScheme.onSurfaceVariant,
                      fontSize: 13,
                    ),
                  ),
                  if (active) ...[
                    const SizedBox(width: 6),
                    Container(
                      width: 4,
                      height: 4,
                      decoration: BoxDecoration(
                        color: theme.colorScheme.onPrimary.withOpacity(0.8),
                        shape: BoxShape.circle,
                      ),
                    ),
                  ],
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
