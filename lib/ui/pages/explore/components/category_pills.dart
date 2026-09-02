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
    final selected = normalizeDiscoverCategory(ref.watch(selectedCategoryProvider));
    final categories = discoverCategoryThemes;

    return SizedBox(
      height: 58,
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
              gradient: isSelected
                  ? LinearGradient(
                      colors: <Color>[
                        category.primaryColor.withOpacity(isLight ? 0.98 : 0.92),
                        category.secondaryColor.withOpacity(isLight ? 0.94 : 0.88),
                      ],
                    )
                  : null,
              color: isSelected
                  ? null
                  : isLight
                      ? theme.colorScheme.surfaceContainerLow.withOpacity(0.98)
                      : theme.colorScheme.surface.withOpacity(0.84),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: isSelected
                    ? category.primaryColor.withOpacity(0.24)
                    : theme.colorScheme.outline.withOpacity(isLight ? 0.18 : 0.16),
              ),
              boxShadow: isSelected
                  ? <BoxShadow>[
                      BoxShadow(
                        color: category.primaryColor.withOpacity(0.18),
                        blurRadius: 18,
                        offset: const Offset(0, 8),
                      ),
                    ]
                  : null,
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: () {
                  if (!isSelected) {
                    ref.read(selectedCategoryProvider.notifier).state =
                        category.key;
                  }
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: isSelected
                              ? Colors.white.withOpacity(isLight ? 0.24 : 0.18)
                              : category.primaryColor.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          category.icon,
                          size: 18,
                          color: isSelected
                              ? Colors.white
                              : category.primaryColor,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        category.title,
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: isSelected
                              ? Colors.white
                              : theme.colorScheme.onSurface,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.1,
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
