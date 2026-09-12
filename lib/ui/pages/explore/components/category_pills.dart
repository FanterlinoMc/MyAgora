import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../Widgets/design_tokens.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../systems/providers.dart';
import '../category_theme.dart';

/// Spec 1a: category pills are 6×12 padding at r9, with a 7px row gap.
///
/// The strip is text only. The spec draws it as "All · Fashion · Coffee ·
/// Tech · Bea…" — a filter, not a colour chart — and dropping the glyph fits
/// two more categories on a 424 frame.

/// Vertical breathing room above and below the strip (the spec's row gap).
const double categoryPillsGap = 7;

/// The height of the pills themselves at the user's current text scale.
///
/// Derived rather than fixed: at a large accessibility text scale a 29px pill
/// clips its own label, and the sticky header that hosts this strip has to
/// agree with it exactly or the row is either cropped or floating in dead
/// space. Both callers read this one function.
double categoryPillsRowHeight(BuildContext context) {
  final labelHeight = MediaQuery.textScalerOf(context).scale(12) * 1.35;
  return math.max(AgoraTokens.filterChipHeight, labelHeight + 12);
}

/// The full sticky band: the pills plus their gap, top and bottom.
double categoryPillsBandHeight(BuildContext context) =>
    categoryPillsRowHeight(context) + categoryPillsGap * 2;

class CategoryPills extends ConsumerWidget {
  const CategoryPills({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;
    final selected =
        normalizeDiscoverCategory(ref.watch(selectedCategoryProvider));
    final categories = discoverCategoryThemes;

    return SizedBox(
      height: categoryPillsRowHeight(context),
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(
          horizontal: AgoraTokens.mobilePageInset,
        ),
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: categories.length,
        separatorBuilder: (_, __) => const SizedBox(width: categoryPillsGap),
        itemBuilder: (context, index) {
          final category = categories[index];
          final isSelected = selected == category.key;

          return Material(
            // A filled accent pill carries navy content, never white: white
            // on #4FB8F0 measures 2.22:1.
            color: isSelected
                ? AgoraTokens.accent
                : colorScheme.surfaceContainerHighest.withOpacity(0.5),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AgoraTokens.r9),
              side: BorderSide(
                color: isSelected
                    ? AgoraTokens.accent
                    : AgoraTokens.hairlineOn(context),
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () {
                if (!isSelected) {
                  ref.read(selectedCategoryProvider.notifier).state =
                      category.key;
                }
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                child: Center(
                  widthFactor: 1,
                  child: Text(
                    // The label is translated; `category.key`, which the tap
                    // above writes to the provider, stays the English token.
                    localizedCategoryTitle(l10n, category.key),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AgoraTokens.localized(
                      context,
                      AgoraTokens.label12,
                    ).copyWith(
                      color: isSelected
                          ? AgoraTokens.onAccent
                          : colorScheme.onSurfaceVariant,
                      fontWeight:
                          isSelected ? FontWeight.w700 : FontWeight.w500,
                    ),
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
