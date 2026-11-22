// The section switcher — spec 2b: "Products 34 · Feed 12", underline 3px,
// label 14/700.
//
// Products lead over Feed because that is what a shopper came for. The counts
// are the lengths of the lists actually loaded; until a list has loaded, its
// tab carries no number rather than a zero it has not verified.

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderSliver;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../Widgets/design_tokens.dart';
import '../../../../helpers/localization_helper.dart';
import '../../../../l10n/app_localizations.dart';
import '../../explore/category_theme.dart' show localizedCategoryTitle;
import 'store_products_grid.dart'
    show storeCatalogueActiveCategory, storeCatalogueCategoryProvider;
import 'store_profile_data.dart';

/// Which half of the profile is showing.
enum StoreProfileSection { products, feed }

/// The selected section. Held above the page so it survives a rebuild of the
/// slivers underneath it.
final storeProfileSectionProvider =
    StateProvider.autoDispose<StoreProfileSection>(
        (ref) => StoreProfileSection.products);

/// Two labels over a 3px rule.
class StoreProfileSectionBar extends ConsumerWidget {
  /// Null while the count is unknown — the tab then shows its label alone.
  final int? productCount;
  final int? postCount;

  const StoreProfileSectionBar({
    super.key,
    required this.productCount,
    required this.postCount,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(storeProfileSectionProvider);
    final productLabel = ref.l((l) => l.products);
    // The redesign names this tab "Posts" (Arabic المنشورات, as before).
    final feedLabel = ref.l((l) => l.storeTabPosts);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border(
          bottom: BorderSide(
            color: AgoraTokens.hairlineOn(context),
            width: AgoraTokens.hairlineWidth,
          ),
        ),
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: AgoraTokens.mobilePageInset,
        ),
        child: Row(
          children: <Widget>[
            _SectionTab(
              label: productLabel,
              count: productCount,
              selected: selected == StoreProfileSection.products,
              onTap: () => ref
                  .read(storeProfileSectionProvider.notifier)
                  .state = StoreProfileSection.products,
            ),
            const SizedBox(width: AgoraTokens.s22),
            _SectionTab(
              label: feedLabel,
              count: postCount,
              selected: selected == StoreProfileSection.feed,
              onTap: () => ref
                  .read(storeProfileSectionProvider.notifier)
                  .state = StoreProfileSection.feed,
            ),
          ],
        ),
      ),
    );
  }
}

/// Spec 1a's filter pill, reused for 2b's category tabs: "6×12 padding at r9"
/// with a 7px gap, painted at least [AgoraTokens.filterChipHeight] high.
const double _categoryPillPadV = 6;
const double _categoryPillPadH = 12;
const double _categoryPillGap = 7;

/// The hit target around each pill. The painted pill stays in 1a's family
/// (29 at 1×); the transparent band above and below it is what a thumb lands
/// on. Local to this strip: it is not a token.
const double _categoryTabTarget = 44;

/// Between the targets and the hairlines above and below the strip.
const double _categoryBandPad = 2;

/// A long category name ellipsises rather than taking a 320 frame to itself.
const double _categoryLabelMaxWidth = 180;

/// "All · Coffee · Pastries": the store's product categories as tabs over the
/// grid, drawn under the section bar inside the same pinned header.
///
/// The caller draws it only when the grid has data and [categories] (from
/// `storeCatalogueCategories`) holds two or more. A horizontal list, so the
/// order mirrors in Arabic by itself and no label is ever squeezed.
class StoreCategoryTabs extends ConsumerWidget {
  final String storeId;
  final List<String> categories;

  const StoreCategoryTabs({
    super.key,
    required this.storeId,
    required this.categories,
  });

  static double _labelLine(BuildContext context, WidgetRef ref) {
    final style = ref.localizedStyle(AgoraTokens.label12);
    return MediaQuery.textScalerOf(context).scale(style.fontSize ?? 12) *
        (style.height ?? 1.35);
  }

  static double _pillHeight(BuildContext context, WidgetRef ref) => math.max(
        AgoraTokens.filterChipHeight,
        _labelLine(context, ref) + _categoryPillPadV * 2,
      );

  /// The strip's full height, which the pinned header has to state up front.
  /// Grows with the text scale rather than clipping the pills.
  static double bandHeight(BuildContext context, WidgetRef ref) =>
      math.max(_categoryTabTarget, _pillHeight(context, ref)) +
      _categoryBandPad * 2;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final active = storeCatalogueActiveCategory(
      categories,
      ref.watch(storeCatalogueCategoryProvider(storeId)),
    );
    final pillHeight = _pillHeight(context, ref);

    void select(String? key) {
      if (key == active) return;
      _keepPlace(context);
      ref.read(storeCatalogueCategoryProvider(storeId).notifier).state = key;
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border(
          bottom: BorderSide(
            color: AgoraTokens.hairlineOn(context),
            width: AgoraTokens.hairlineWidth,
          ),
        ),
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.symmetric(
          vertical: _categoryBandPad,
        ),
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: AgoraTokens.mobilePageInset,
          ),
          itemCount: categories.length + 1,
          separatorBuilder: (_, __) => const SizedBox(width: _categoryPillGap),
          itemBuilder: (_, index) {
            if (index == 0) {
              return _CategoryTab(
                label: l10n.storeAllCategories,
                selected: active == null,
                pillHeight: pillHeight,
                onTap: () => select(null),
              );
            }
            // Displayed translated; the key written to the provider stays the
            // stored label, lower-cased, as 4b's menu writes it.
            final category = categories[index - 1];
            final key = category.toLowerCase();
            return _CategoryTab(
              label: localizedCategoryTitle(l10n, category),
              selected: active == key,
              pillHeight: pillHeight,
              onTap: () => select(key),
            );
          },
        ),
      ),
    );
  }

  /// Keeps the shopper's place when the category changes.
  ///
  /// Above the point where this header pins, the page does not move. Past it,
  /// the page settles exactly there: the header stays pinned and the chosen
  /// category starts right under it, rather than the old offset landing in
  /// the middle of a different list. Never scrolls to the top of the store.
  ///
  /// [context] is the strip's own, outside its horizontal list, so the
  /// ancestors found are the page's scroll view and the pinned header sliver.
  static void _keepPlace(BuildContext context) {
    final scrollable = context.findAncestorStateOfType<ScrollableState>();
    final header = context.findAncestorRenderObjectOfType<RenderSliver>();
    if (scrollable == null || header == null) return;

    final position = scrollable.position;
    final pinAt = header.constraints.precedingScrollExtent;
    if (position.pixels > pinAt) position.jumpTo(pinAt);
  }
}

/// One category pill in a 44-high target: 1a's look, accent fill when chosen.
class _CategoryTab extends ConsumerWidget {
  final String label;
  final bool selected;
  final double pillHeight;
  final VoidCallback onTap;

  const _CategoryTab({
    required this.label,
    required this.selected,
    required this.pillHeight,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;

    return Semantics(
      button: true,
      selected: selected,
      // The margin around the painted pill answers taps too; the pill's own
      // InkWell wins the arena for taps on the pill, so one tap is one call.
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Center(
          widthFactor: 1,
          child: Material(
            // The redesign's chip: chosen is the plum tint with a plum edge
            // and plum label (`.ma-chip.is-selected`), never a filled plum,
            // which is kept for the page's one primary action. Unchosen is
            // the card fill with a control edge.
            color: selected
                ? colorScheme.primaryContainer
                : colorScheme.surfaceContainerLow,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AgoraTokens.r9),
              side: BorderSide(
                color: selected ? colorScheme.primary : colorScheme.outline,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              child: SizedBox(
                height: pillHeight,
                child: Padding(
                  padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: _categoryPillPadH,
                  ),
                  child: Center(
                    widthFactor: 1,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxWidth: _categoryLabelMaxWidth,
                      ),
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: ref
                            .localizedStyle(AgoraTokens.label12)
                            .copyWith(
                              color: selected
                                  ? colorScheme.primary
                                  : colorScheme.onSurface,
                              fontWeight:
                                  selected ? FontWeight.w700 : FontWeight.w500,
                            ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SectionTab extends ConsumerWidget {
  final String label;
  final int? count;
  final bool selected;
  final VoidCallback onTap;

  const _SectionTab({
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final color = selected
        ? theme.colorScheme.onSurface
        : theme.colorScheme.onSurface.withOpacity(0.55);

    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsetsDirectional.only(top: 12),
          // The rule is as wide as the label above it, and the label's width
          // is whatever the translation needs. `IntrinsicWidth` is what lets
          // the Column stretch its children to that measured width — inside a
          // Row the cross axis is otherwise unbounded, and a rule asking for
          // infinite width there is a layout error, not a wide rule.
          child: IntrinsicWidth(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      label,
                      maxLines: 1,
                      style: ref
                          .localizedStyle(AgoraTokens.title14)
                          .copyWith(color: color),
                    ),
                    if (count != null) ...<Widget>[
                      const SizedBox(width: 6),
                      Text(
                        localeInt(context, count!),
                        maxLines: 1,
                        style:
                            ref.localizedStyle(AgoraTokens.label125).copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 9),
                // The rule is drawn in both states so the label never shifts
                // by 3px on selection; the unselected one is transparent.
                Container(
                  height: AgoraTokens.tabUnderline,
                  decoration: BoxDecoration(
                    color: selected
                        ? theme.colorScheme.primary
                        : Colors.transparent,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(AgoraTokens.tabUnderline),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
