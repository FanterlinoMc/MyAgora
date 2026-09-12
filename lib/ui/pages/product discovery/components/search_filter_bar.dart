import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../Widgets/design_tokens.dart';
import '../../../../helpers/localization_helper.dart';
import '../../../../helpers/streams_providers.dart';
import '../../../../l10n/app_localizations.dart';
import '../../explore/category_theme.dart';
import '../../explore/components/ranked_formatting.dart';
import '../search_providers.dart';
import 'discovery_filters.dart';

/// The price filter's full range. Anything narrower is a *set* filter and the
/// chip says so; the full range is the unset state and the chip stays dashed.
const RangeValues kSearchPriceFullRange = RangeValues(0, 5000);

/// The chips — spec 1c: "Filter chips 6×11 r9 · dashed 1px for unset".
///
/// Three chips for the three filters this app can actually apply to a search:
/// price, category and location. The spec's third chip reads "Delivery", but
/// `discoveryProductsStreamProvider` already admits only `DELIVERY` products,
/// so a delivery filter here would be a control that looks live and changes
/// nothing — the exact defect the brief forbids. Location is the real filter
/// in that slot.
///
/// A dashed outline is doing work, not decoration: it is how an unset filter
/// says "there is a choice here that you have not made", which a solid chip
/// with no value reads as an already-applied one.
class SearchFilterBar extends ConsumerWidget {
  const SearchFilterBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final category = ref.watch(discoveryCategoryProvider);
    final location = ref.watch(discoveryLocationProvider);
    final price = ref.watch(discoveryPriceRangeProvider);
    final standing = ref.watch(searchStandingProvider);

    final priceSet = price != kSearchPriceFullRange;
    final priceLabel = priceSet
        ? (price.start <= kSearchPriceFullRange.start
            ? l10n.searchPriceUnder(latinInt(price.end.round()))
            : l10n.searchPriceBetween(
                latinInt(price.start.round()),
                latinInt(price.end.round()),
              ))
        : l10n.searchFilterPrice;

    return SizedBox(
      height: _chipRowHeight(context),
      child: ListView(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: AgoraTokens.mobilePageInset,
        ),
        children: <Widget>[
          _FilterChip(
            label: priceLabel,
            isSet: priceSet,
            onTap: () => openSearchFilters(context, ref),
            onClear: () => ref
                .read(discoveryPriceRangeProvider.notifier)
                .state = kSearchPriceFullRange,
          ),
          const SizedBox(width: 7),
          _FilterChip(
            // Label only. `discoveryCategoryProvider` keeps the English token
            // the query filters on, and the clear action still writes 'All'.
            label: category == 'All'
                ? l10n.searchFilterCategory
                : localizedCategoryTitle(l10n, category),
            isSet: category != 'All',
            onTap: () => openSearchFilters(context, ref),
            onClear: () =>
                ref.read(discoveryCategoryProvider.notifier).state = 'All',
          ),
          const SizedBox(width: 7),
          _FilterChip(
            label: location == 'All' ? l10n.searchFilterLocation : location,
            isSet: location != 'All',
            onTap: () => openSearchFilters(context, ref),
            onClear: () =>
                ref.read(discoveryLocationProvider.notifier).state = 'All',
          ),
          // Store standing has no chip of its own: it is set from screen 3b's
          // desktop rail, which does not exist at this width. It appears here
          // only once it *is* set, because a filter a shopper can turn on at
          // 1440 and not turn off at 424 is a trap — the window can be
          // narrowed, and the results would stay quietly filtered by a control
          // that is no longer on screen.
          for (final term in standing) ...<Widget>[
            const SizedBox(width: 7),
            _FilterChip(
              label: standingLabel(l10n, term),
              isSet: true,
              // Nothing to open: the panel this chip row summons has no
              // standing section, so tapping the label would promise a control
              // that is not in there.
              onTap: () => _clearStanding(ref, term),
              onClear: () => _clearStanding(ref, term),
            ),
          ],
        ],
      ),
    );
  }

  static void _clearStanding(WidgetRef ref, SearchStanding term) {
    ref.read(searchStandingProvider.notifier).state =
        <SearchStanding>{...ref.read(searchStandingProvider)}..remove(term);
  }

  /// Tall enough for the chip at the user's text scale, never shorter than
  /// the spec's 29.
  static double _chipRowHeight(BuildContext context) {
    final label = MediaQuery.textScalerOf(context).scale(12) * 1.35;
    final height = label + 12;
    return height > AgoraTokens.filterChipHeight
        ? height
        : AgoraTokens.filterChipHeight;
  }
}

/// The existing filter panel, in the sheet the redesign gives it.
///
/// It was previously an `ExpansionTile` pinned above the results, which cost
/// a permanent row of chrome on a 764-tall frame to host a panel that is used
/// once and then wanted out of the way.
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
            selectedSort: ref.watch(discoverySortProvider),
            onCategoryChanged: (value) =>
                ref.read(discoveryCategoryProvider.notifier).state = value,
            onPriceRangeChanged: (value) =>
                ref.read(discoveryPriceRangeProvider.notifier).state = value,
            onLocationChanged: (value) =>
                ref.read(discoveryLocationProvider.notifier).state = value,
            // The panel's own sort dropdown and the header's sort control are
            // the same setting; changing it here moves the header too.
            onSortChanged: (value) => _adoptRepositorySort(ref, value),
          ),
        ),
      );
    },
  );
}

/// Maps the filter panel's sort token onto the header's [SearchOrder].
///
/// The panel offers six tokens and the header four. The three it does not
/// name — `oldest`, `name_a_z`, `name_z_a` — are still applied by the
/// database, and the header goes to null for them: it stops claiming to name
/// the ordering rather than leaving "Newest" over rows the database sorted by
/// name.
void _adoptRepositorySort(WidgetRef ref, String token) {
  ref.read(discoverySortProvider.notifier).state = token;
  ref.read(searchOrderProvider.notifier).state = <String, SearchOrder>{
    'newest': SearchOrder.newest,
    'price_low_high': SearchOrder.priceLowHigh,
    'price_high_low': SearchOrder.priceHighLow,
  }[token];
}

class _FilterChip extends ConsumerWidget {
  final String label;
  final bool isSet;
  final VoidCallback onTap;
  final VoidCallback onClear;

  const _FilterChip({
    required this.label,
    required this.isSet,
    required this.onTap,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;
    final line =
        isSet ? AgoraTokens.accentOn(context) : AgoraTokens.hairlineOn(context);

    // Two targets in one chip, not one doing both jobs: the label reopens the
    // panel so a set filter can still be *changed*, and the × clears it. A
    // chip whose only action is "clear" strands the user with a filter they
    // can remove but not adjust.
    final content = Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        InkWell(
          onTap: onTap,
          child: Padding(
            // Spec 1c: "Filter chips 6×11".
            padding: EdgeInsetsDirectional.fromSTEB(11, 6, isSet ? 4 : 11, 6),
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: ref.localizedStyle(AgoraTokens.label12).copyWith(
                    color: isSet
                        ? colorScheme.onSurface
                        : colorScheme.onSurfaceVariant,
                    fontWeight: isSet ? FontWeight.w700 : FontWeight.w500,
                  ),
            ),
          ),
        ),
        if (isSet)
          Semantics(
            button: true,
            label: l10n.searchClearFilter(label),
            child: InkWell(
              onTap: onClear,
              child: Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(2, 6, 9, 6),
                child: Icon(
                  Icons.close_rounded,
                  size: AgoraTokens.icon15,
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
      ],
    );

    return Material(
      color: isSet ? AgoraTokens.accent.withOpacity(0.14) : Colors.transparent,
      borderRadius: BorderRadius.circular(AgoraTokens.r9),
      clipBehavior: Clip.antiAlias,
      child: isSet
          ? DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AgoraTokens.r9),
                border: Border.all(color: line),
              ),
              child: content,
            )
          : CustomPaint(
              painter: _DashedOutlinePainter(
                color: line,
                radius: AgoraTokens.r9,
              ),
              child: content,
            ),
    );
  }
}

/// A 1px dashed rounded outline — the spec's "dashed 1px for unset".
class _DashedOutlinePainter extends CustomPainter {
  final Color color;
  final double radius;

  const _DashedOutlinePainter({required this.color, required this.radius});

  static const double _dash = 3.5;
  static const double _gap = 3;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = AgoraTokens.hairlineWidth;

    final outline = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          // Inset by half the stroke so the line lands inside the chip rather
          // than straddling its edge.
          Offset.zero & size,
          Radius.circular(radius),
        ).deflate(AgoraTokens.hairlineWidth / 2),
      );

    for (final metric in outline.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final next = distance + _dash;
        canvas.drawPath(
          metric.extractPath(
            distance,
            next < metric.length ? next : metric.length,
          ),
          paint,
        );
        distance = next + _gap;
      }
    }
  }

  @override
  bool shouldRepaint(_DashedOutlinePainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.radius != radius;
}

/// The counts, written out, and the control that orders them — spec 1c's
/// "128 products from 24 stores · Best ranked ▾".
///
/// The two numbers here are the same two numbers on the segmented control
/// above, by construction: one product count, one store count, and no third
/// definition of "store" anywhere on the screen.
class SearchSummaryRow extends ConsumerWidget {
  final String? products;
  final String? stores;

  const SearchSummaryRow({
    super.key,
    required this.products,
    required this.stores,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;
    final order = ref.watch(searchOrderProvider);

    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AgoraTokens.mobilePageInset,
        AgoraTokens.s10,
        AgoraTokens.mobilePageInset,
        AgoraTokens.s10,
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text(
              products == null || stores == null
                  ? ''
                  : l10n.searchCountsSummary(products!, stores!),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: ref
                  .localizedStyle(AgoraTokens.label115)
                  .copyWith(color: colorScheme.onSurfaceVariant),
            ),
          ),
          const SizedBox(width: AgoraTokens.s10),
          SearchOrderButton(order: order),
        ],
      ),
    );
  }
}

/// The name of a standing term, in one place — the rail and the mobile chip
/// row both read it.
String standingLabel(AppLocalizations l10n, SearchStanding term) {
  switch (term) {
    case SearchStanding.topTen:
      return l10n.searchStandingTopTen;
    case SearchStanding.goldTier:
      return l10n.rankedGoldTier;
  }
}

String searchOrderLabel(AppLocalizations l10n, SearchOrder order) {
  switch (order) {
    case SearchOrder.bestRanked:
      return l10n.searchOrderBestRanked;
    case SearchOrder.newest:
      return l10n.searchOrderNewest;
    case SearchOrder.priceLowHigh:
      return l10n.searchOrderPriceLowHigh;
    case SearchOrder.priceHighLow:
      return l10n.searchOrderPriceHighLow;
  }
}

/// The "Best ranked ▾" control. Public because screen 3b's desktop header
/// composes its own summary row and must not grow a second sort menu with a
/// second idea of what the tokens mean.
class SearchOrderButton extends ConsumerWidget {
  /// Null when the ordering was set from the filter panel to something this
  /// control cannot name — the label falls back to the neutral "Sort by".
  final SearchOrder? order;

  const SearchOrderButton({super.key, required this.order});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;

    return PopupMenuButton<SearchOrder>(
      tooltip: l10n.searchOrderTooltip,
      initialValue: order,
      position: PopupMenuPosition.under,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AgoraTokens.r13),
      ),
      onSelected: (selected) {
        ref.read(searchOrderProvider.notifier).state = selected;
        // `bestRanked` has no database ordering; the repository is asked for
        // `newest` and the rank order is applied over the result.
        ref.read(discoverySortProvider.notifier).state =
            repositorySortToken(selected);
      },
      itemBuilder: (context) => <PopupMenuEntry<SearchOrder>>[
        for (final option in SearchOrder.values)
          PopupMenuItem<SearchOrder>(
            value: option,
            child: Text(
              searchOrderLabel(l10n, option),
              style: ref
                  .localizedStyle(AgoraTokens.label125)
                  .copyWith(color: colorScheme.onSurface),
            ),
          ),
      ],
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            order == null ? l10n.sortBy : searchOrderLabel(l10n, order!),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: ref
                .localizedStyle(AgoraTokens.label12)
                .copyWith(color: colorScheme.onSurface),
          ),
          const SizedBox(width: 2),
          // A disclosure caret, not a direction: it points at the menu below
          // it in both writing directions.
          Icon(
            Icons.expand_more_rounded,
            size: AgoraTokens.icon17,
            color: colorScheme.onSurfaceVariant,
          ),
        ],
      ),
    );
  }
}
