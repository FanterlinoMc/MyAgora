// Search 9a — the meta row's two controls: the sort chip and the filter
// button, and the sheets they open.
//
// The 1c chip row (price · category · location, dashed when unset) is gone:
// 9a puts every filter behind one button carrying a dot when any is applied.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../Widgets/design_tokens.dart';
import '../../../../helpers/localization_helper.dart';
import '../../../../helpers/streams_providers.dart';
import '../../../../l10n/app_localizations.dart';
import '../search_providers.dart';
import 'discovery_filters.dart';

/// The spec's floor for any tap target (Design System Tokens: "Hit targets
/// ≥ 44 × 44px … an invisible expanded tap area, not a bigger box").
const double kSearchHitTarget = 44;

/// The filter panel, in a sheet.
///
/// It no longer carries a sort dropdown: the sort chip is the one sort control
/// on this screen, so its label can always name the active order.
void openSearchFilters(BuildContext context, WidgetRef ref) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Theme.of(context).colorScheme.surfaceContainerLow,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(AgoraTokens.sheetTopRadius),
      ),
    ),
    builder: (sheetContext) {
      return SafeArea(
        top: false,
        child: Consumer(
          builder: (context, ref, _) => DiscoveryFilters(
            selectedCategory: ref.watch(discoveryCategoryProvider),
            priceRange: ref.watch(discoveryPriceRangeProvider),
            selectedLocation: ref.watch(discoveryLocationProvider),
            onCategoryChanged: (value) =>
                ref.read(discoveryCategoryProvider.notifier).state = value,
            onPriceRangeChanged: (value) =>
                ref.read(discoveryPriceRangeProvider.notifier).state = value,
            onLocationChanged: (value) =>
                ref.read(discoveryLocationProvider.notifier).state = value,
          ),
        ),
      );
    },
  );
}

String searchOrderLabel(AppLocalizations l10n, SearchOrder order) {
  switch (order) {
    case SearchOrder.cheapest:
      return l10n.searchGridSortCheapest;
    case SearchOrder.mostExpensive:
      return l10n.searchGridSortMostExpensive;
    case SearchOrder.newest:
      return l10n.searchOrderNewest;
    case SearchOrder.closest:
      return l10n.searchGridSortClosest;
  }
}

/// Opens the sort options — a sheet on the phone, a menu under the chip on
/// desktop — and applies the pick.
///
/// [context] must be the chip's own context: the desktop menu is anchored to
/// its box.
Future<void> openSearchSortOptions(BuildContext context, WidgetRef ref) async {
  final options = ref.read(searchOrderOptionsProvider);
  final current = ref.read(effectiveSearchOrderProvider);
  final l10n = AppLocalizations.of(context)!;

  SearchOrder? picked;

  if (AgoraTokens.isWeb(context)) {
    final box = context.findRenderObject();
    final overlay = Overlay.of(context).context.findRenderObject();
    if (box is! RenderBox || overlay is! RenderBox) return;
    final topLeft =
        box.localToGlobal(Offset(0, box.size.height), ancestor: overlay);
    final bottomRight = box.localToGlobal(
      box.size.bottomRight(Offset.zero),
      ancestor: overlay,
    );

    picked = await showMenu<SearchOrder>(
      context: context,
      position: RelativeRect.fromRect(
        Rect.fromPoints(topLeft, bottomRight),
        Offset.zero & overlay.size,
      ),
      initialValue: current,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AgoraTokens.r13),
      ),
      items: <PopupMenuEntry<SearchOrder>>[
        for (final option in options)
          PopupMenuItem<SearchOrder>(
            value: option,
            child: Text(
              searchOrderLabel(l10n, option),
              style: AgoraTokens.localized(context, AgoraTokens.label125)
                  .copyWith(
                color: option == current
                    ? Theme.of(context).colorScheme.primary
                    : Theme.of(context).colorScheme.onSurface,
                fontWeight:
                    option == current ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
          ),
      ],
    );
  } else {
    picked = await showModalBottomSheet<SearchOrder>(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surfaceContainerLow,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AgoraTokens.sheetTopRadius),
        ),
      ),
      builder: (sheetContext) {
        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsetsDirectional.only(
              top: AgoraTokens.s18,
              bottom: AgoraTokens.s10,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(
                    AgoraTokens.mobilePageInset,
                    0,
                    AgoraTokens.mobilePageInset,
                    AgoraTokens.s10,
                  ),
                  child: Text(
                    l10n.searchGridSortTitle,
                    style:
                        AgoraTokens.localized(sheetContext, AgoraTokens.title15)
                            .copyWith(
                      color: Theme.of(sheetContext).colorScheme.onSurface,
                    ),
                  ),
                ),
                for (final option in options)
                  _SortOptionRow(
                    label: searchOrderLabel(l10n, option),
                    selected: option == current,
                    onTap: () => Navigator.of(sheetContext).pop(option),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  if (picked == null || !context.mounted) return;
  setSearchOrder(ref, picked);
}

class _SortOptionRow extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _SortOptionRow({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  static const TextStyle _style =
      TextStyle(fontSize: 15, fontWeight: FontWeight.w500, height: 1.3);

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;

    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: AgoraTokens.mobilePageInset,
              vertical: AgoraTokens.s10,
            ),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    label,
                    style: AgoraTokens.localized(context, _style).copyWith(
                      color: selected
                          ? accent
                          : Theme.of(context).colorScheme.onSurface,
                      fontWeight:
                          selected ? FontWeight.w600 : FontWeight.w500,
                    ),
                  ),
                ),
                if (selected)
                  Icon(Icons.check_rounded, size: AgoraTokens.icon19, color: accent),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Spec 9a's sort chip, drawn as the redesign's `.ma-chip.sr-sortchip`: a
/// pill on the card surface with a control edge, a sort glyph, the label in
/// ink and a caret. Its label is always the active order.
///
/// The painted chip is about 26 high; the tap area is at least 44 × 44 around
/// it (acceptance 6), and the row hosting it compensates for the extra height.
class SearchSortChip extends ConsumerWidget {
  const SearchSortChip({super.key});

  static const TextStyle _labelStyle =
      TextStyle(fontSize: 13, fontWeight: FontWeight.w500, height: 1);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    final label = searchOrderLabel(l10n, ref.watch(effectiveSearchOrderProvider));
    // Kept alive while the chip is on screen, so the sheet reads a settled
    // list rather than recomputing it on open.
    ref.watch(searchOrderOptionsProvider);

    return Semantics(
      button: true,
      label: '${l10n.searchOrderTooltip}: $label',
      excludeSemantics: true,
      child: Tooltip(
        message: l10n.searchOrderTooltip,
        child: InkWell(
          onTap: () => openSearchSortOptions(context, ref),
          borderRadius: BorderRadius.circular(AgoraTokens.pill),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minWidth: kSearchHitTarget,
              minHeight: kSearchHitTarget,
            ),
            child: Center(
              widthFactor: 1,
              heightFactor: 1,
              child: Container(
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(AgoraTokens.pill),
                  border: Border.all(color: colorScheme.outline),
                ),
                // The phone row bounds the chip and the label ellipsises;
                // the desktop header places it after a Spacer, unbounded, where
                // a Flexible would assert. Decide on the constraints given.
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final text = Text(
                      label,
                      maxLines: 1,
                      softWrap: false,
                      overflow: TextOverflow.ellipsis,
                      style: ref
                          .localizedStyle(_labelStyle)
                          .copyWith(color: colorScheme.onSurface),
                    );
                    return Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Icon(
                          Icons.sort_rounded,
                          size: 16,
                          color: colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 6),
                        if (constraints.hasBoundedWidth)
                          Flexible(child: text)
                        else
                          text,
                        const SizedBox(width: 2),
                        Icon(
                          Icons.expand_more_rounded,
                          size: 16,
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Spec 9a's filter button, drawn as the redesign's `.ma-iconbtn.sr-filterbtn`
/// — 40 × 40, radius 12, the card surface with a control edge, an ink tune
/// glyph — with a plum dot ringed in the card surface inside its top end when
/// any filter is applied. The dot sits at the top *end*, so it mirrors in
/// Arabic.
///
/// The 40 × 40 box holds an icon and no text, so it can be fixed; the tap area
/// around it is 44 × 44.
class SearchFilterButton extends ConsumerWidget {
  const SearchFilterButton({super.key});

  static const double _width = 40;
  static const double _height = 40;
  static const double _dot = 9;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final applied = ref.watch(searchFiltersSetProvider);
    final colorScheme = Theme.of(context).colorScheme;

    return Semantics(
      button: true,
      label: l10n.searchFiltersTitle,
      excludeSemantics: true,
      child: Tooltip(
        message: l10n.searchFiltersTitle,
        child: InkWell(
          onTap: () => openSearchFilters(context, ref),
          borderRadius: BorderRadius.circular(AgoraTokens.r12),
          child: SizedBox(
            width: kSearchHitTarget,
            height: kSearchHitTarget,
            child: Center(
              child: SizedBox(
                width: _width,
                height: _height,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: <Widget>[
                    Positioned.fill(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: colorScheme.surfaceContainerLow,
                          borderRadius: BorderRadius.circular(AgoraTokens.r12),
                          border: Border.all(color: colorScheme.outline),
                        ),
                        child: Center(
                          child: Icon(
                            Icons.tune_rounded,
                            size: AgoraTokens.icon19,
                            color: colorScheme.onSurface,
                          ),
                        ),
                      ),
                    ),
                    if (applied)
                      PositionedDirectional(
                        top: 5,
                        end: 5,
                        child: Container(
                          width: _dot,
                          height: _dot,
                          decoration: BoxDecoration(
                            color: colorScheme.primary,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: colorScheme.surfaceContainerLow,
                              width: 2,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
