import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../systems/providers.dart';
import '../category_theme.dart';

class CategoryPills extends ConsumerWidget {
  const CategoryPills({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isLight = theme.brightness == Brightness.light;
    final selected =
        normalizeDiscoverCategory(ref.watch(selectedCategoryProvider));
    final categories = discoverCategoryThemes;

    return SizedBox(
      height: 46,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: categories.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final category = categories[index];
          final isSelected = selected == category.key;

          return AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            decoration: BoxDecoration(
              color: isSelected
                  ? category.primaryColor
                  : isLight
                      ? theme.colorScheme.surfaceContainerLow
                      : theme.colorScheme.surface,
              borderRadius: BorderRadius.circular(14),
              // The fill already marks selection; a coloured glow on top of it
              // was the loudest thing in the row.
              border: Border.all(
                color: isSelected
                    ? category.primaryColor
                    : theme.colorScheme.outlineVariant
                        .withOpacity(isLight ? 0.9 : 0.4),
              ),
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () {
                  if (!isSelected) {
                    ref.read(selectedCategoryProvider.notifier).state =
                        category.key;
                  }
                },
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      // Only the selected pill carries a filled colour block.
                      // Unselected pills keep the category hue on the glyph
                      // alone, so the row reads as one accent instead of eight.
                      Icon(
                        category.icon,
                        size: 16,
                        color:
                            isSelected ? Colors.white : category.primaryColor,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        category.title,
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: isSelected
                              ? Colors.white
                              : theme.colorScheme.onSurface,
                          fontWeight:
                              isSelected ? FontWeight.w600 : FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
