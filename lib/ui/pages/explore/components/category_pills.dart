import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../Widgets/design_tokens.dart';
import '../../../../l10n/app_localizations.dart';
import '../category_theme.dart';
import '../discover_providers.dart';

/// The Ranked board's category strip, in the redesign's chip (BRIEF Part 1d,
/// `.ma-chip--cat`): each category on its own flat tint with its icon and
/// name, no border; the selected one keeps its tint and gains a 2px primary
/// (plum) edge and a check. 'All' has no tint of its own and sits on the
/// surface with a hairline edge.

/// Vertical breathing room above and below the strip.
const double categoryPillsGap = 7;

/// The smallest tap target the redesign allows (`--tap`, 44px).
const double _chipMinHeight = 44;

/// The height of the chips themselves at the user's current text scale.
///
/// Derived rather than fixed: at a large accessibility text scale a fixed
/// chip clips its own label, and the sticky header that hosts this strip has
/// to agree with it exactly or the row is either cropped or floating in dead
/// space. Both callers read this one function.
double categoryPillsRowHeight(BuildContext context) {
  final labelHeight = MediaQuery.textScalerOf(context).scale(13) * 1.35;
  return math.max(_chipMinHeight, labelHeight + 16);
}

/// The full sticky band: the chips plus their gap, top and bottom.
double categoryPillsBandHeight(BuildContext context) =>
    categoryPillsRowHeight(context) + categoryPillsGap * 2;

class CategoryPills extends ConsumerWidget {
  const CategoryPills({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(selectedDiscoverCategoryProvider);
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

          return CategoryChip(
            category: category,
            selected: isSelected,
            onTap: () {
              if (!isSelected) {
                ref.read(rankedCategoryProvider.notifier).state = category.key;
              }
            },
          );
        },
      ),
    );
  }
}

/// One category as the redesign draws it: tint, icon, name.
///
/// Used by the Ranked strip (phone and desktop) and by the Discover home's
/// category tiles ([expand] fills the tile's width and lets the name wrap).
class CategoryChip extends StatelessWidget {
  final CategoryTheme category;
  final bool selected;
  final VoidCallback onTap;

  /// Fill the available width and allow two lines (Discover's tiles).
  final bool expand;

  const CategoryChip({
    super.key,
    required this.category,
    required this.selected,
    required this.onTap,
    this.expand = false,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;
    final tint = category.tintFor(Theme.of(context).brightness);
    final radius = BorderRadius.circular(expand ? AgoraTokens.r12 : 999);

    // The label is translated; `category.key`, which the caller writes to a
    // provider or a route, stays the stored spelling.
    final label = localizedCategoryTitle(l10n, category.key);
    final ink = colorScheme.onSurface;

    final BorderSide side;
    if (selected) {
      side = BorderSide(color: colorScheme.primary, width: 2);
    } else if (tint == null) {
      side = BorderSide(color: colorScheme.outlineVariant);
    } else {
      side = BorderSide.none;
    }

    final text = Text(
      label,
      maxLines: expand ? 2 : 1,
      overflow: TextOverflow.ellipsis,
      style: AgoraTokens.localized(context, AgoraTokens.label13).copyWith(
        color: ink,
        fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
      ),
    );

    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: tint ?? colorScheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(borderRadius: radius, side: side),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: _chipMinHeight),
            child: Padding(
              padding: EdgeInsetsDirectional.symmetric(
                horizontal: expand ? 12 : 14,
                vertical: 6,
              ),
              child: Row(
                mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
                children: <Widget>[
                  if (selected) ...<Widget>[
                    Icon(Icons.check_rounded, size: 16, color: ink),
                    const SizedBox(width: 4),
                  ],
                  Icon(category.icon, size: expand ? 20 : 16, color: ink),
                  SizedBox(width: expand ? 10 : 6),
                  // The strip scrolls sideways, so its chips get an unbounded
                  // width: a flexible child there would throw. Tiles are
                  // bounded and let the name take what is left.
                  if (expand) Expanded(child: text) else text,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
