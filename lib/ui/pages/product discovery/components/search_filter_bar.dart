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
    backgroundColor: Theme.of(context).colorScheme.surface,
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
                    ? AgoraTokens.accentOn(context)
                    : Theme.of(context).colorScheme.onSurface,
                fontWeight:
                    option == current ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ),
      ],
    );
  } else {
    picked = await showModalBottomSheet<SearchOrder>(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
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
    final accent = AgoraTokens.accentOn(context);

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
                          selected ? FontWeight.w700 : FontWeight.w500,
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

/// Spec 9a's sort chip — "padding 7 12, radius 9, surface, border .18, label
/// 600 12/1 ink-secondary". Its label is always the active order.
///
/// The painted chip is about 26 high; the tap area is at least 44 × 44 around
/// it (acceptance 6), and the row hosting it compensates for the extra height.
class SearchSortChip extends ConsumerWidget {
  const SearchSortChip({super.key});

  static const TextStyle _labelStyle =
      TextStyle(fontSize: 12, fontWeight: FontWeight.w600, height: 1);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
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
          borderRadius: BorderRadius.circular(AgoraTokens.r9),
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
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: AgoraTokens.controlSurfaceOn(context),
                  borderRadius: BorderRadius.circular(AgoraTokens.r9),
                  border: Border.all(color: AgoraTokens.ruleOn(context, 0.18)),
                ),
                child: Text(
                  label,
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.ellipsis,
                  style: ref
                      .localizedStyle(_labelStyle)
                      .copyWith(color: AgoraTokens.chipInkOn(context)),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Spec 9a's filter button — "36 × 31, radius 9, border .20, tune Round 17
/// accent", with "a 6px accent dot at its top-right when any filter is
/// applied". The dot sits at the top *end*, so it mirrors in Arabic.
///
/// The 36 × 31 box holds an icon and no text, so it can be fixed; the tap area
/// around it is 44 × 44.
class SearchFilterButton extends ConsumerWidget {
  const SearchFilterButton({super.key});

  static const double _width = 36;
  static const double _height = 31;
  static const double _dot = 6;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final applied = ref.watch(searchFiltersSetProvider);
    final accent = AgoraTokens.accentOn(context);

    return Semantics(
      button: true,
      label: l10n.searchFiltersTitle,
      excludeSemantics: true,
      child: Tooltip(
        message: l10n.searchFiltersTitle,
        child: InkWell(
          onTap: () => openSearchFilters(context, ref),
          borderRadius: BorderRadius.circular(AgoraTokens.r9),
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
                          color: AgoraTokens.controlSurfaceOn(context),
                          borderRadius: BorderRadius.circular(AgoraTokens.r9),
                          border: Border.all(
                            color: AgoraTokens.ruleOn(context, 0.20),
                          ),
                        ),
                        child: Center(
                          child: Icon(
                            Icons.tune_rounded,
                            size: AgoraTokens.icon17,
                            color: accent,
                          ),
                        ),
                      ),
                    ),
                    if (applied)
                      PositionedDirectional(
                        top: -_dot / 3,
                        end: -_dot / 3,
                        child: Container(
                          width: _dot,
                          height: _dot,
                          decoration: BoxDecoration(
                            color: accent,
                            shape: BoxShape.circle,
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
