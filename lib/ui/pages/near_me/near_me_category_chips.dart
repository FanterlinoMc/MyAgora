import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../Widgets/design_tokens.dart';
import '../../../systems/providers.dart';
import '../explore/category_theme.dart';

/// The category filter floating over the map (spec 1e: "chips 7×12 r999").
///
/// Rounder and slightly taller than the Ranked tab's 6×12 r9 pills, because
/// these sit on photography rather than on a page: a pill on a map has to
/// hold its own shape against whatever is underneath it.
///
/// They carry no counts. The spec puts counts on the *desktop* chips only —
/// "because on desktop there is room for them" — and a count on a 424 frame
/// costs a category off the end of the strip.
///
/// Selection is `selectedCategoryProvider`, shared with the Ranked tab, so
/// the two never disagree about what the shopper is browsing.

/// The height of the strip at the user's current text scale.
///
/// Derived rather than fixed: at a large accessibility scale a 29px chip
/// clips its own label, and the float layer above the map has to reserve the
/// real height or the map's first pin sits under it.
double nearMeChipsRowHeight(BuildContext context) {
  final labelHeight = MediaQuery.textScalerOf(context).scale(12) * 1.35;
  return math.max(
    AgoraTokens.filterChipHeight,
    labelHeight + _chipPadV * 2,
  );
}

/// Spec 1e: chips are 7×12 padding.
const double _chipPadV = 7;
const double _chipPadH = 12;

class NearMeCategoryChips extends ConsumerWidget {
  const NearMeCategoryChips({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final selected =
        normalizeDiscoverCategory(ref.watch(selectedCategoryProvider));
    final categories = discoverCategoryThemes;

    return SizedBox(
      height: nearMeChipsRowHeight(context),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: EdgeInsets.zero,
        itemCount: categories.length,
        separatorBuilder: (_, __) => const SizedBox(width: AgoraTokens.s10),
        itemBuilder: (context, index) {
          final category = categories[index];
          final isSelected = selected == category.key;

          return Material(
            // A filled accent chip carries navy content, never white.
            color: isSelected
                ? AgoraTokens.accent
                : colorScheme.surface.withOpacity(0.92),
            shape: const StadiumBorder(),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () {
                if (isSelected) return;
                ref.read(selectedCategoryProvider.notifier).state =
                    category.key;
              },
              child: Container(
                decoration: ShapeDecoration(
                  shape: StadiumBorder(
                    side: BorderSide(
                      color: isSelected
                          ? AgoraTokens.accent
                          : AgoraTokens.hairlineOn(context),
                      width: AgoraTokens.hairlineWidth,
                    ),
                  ),
                ),
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: _chipPadH,
                  vertical: _chipPadV,
                ),
                alignment: Alignment.center,
                child: Text(
                  category.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style:
                      AgoraTokens.localized(context, AgoraTokens.label12)
                          .copyWith(
                    color: isSelected
                        ? AgoraTokens.onAccent
                        : colorScheme.onSurfaceVariant,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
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
