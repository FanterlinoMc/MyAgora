import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../Models/store.dart';
import '../../../../Widgets/design_tokens.dart';
import '../../../../Widgets/state_builders.dart';
import '../../../../Widgets/text_styles.dart';
import '../../../../helpers/streams_providers.dart';
import '../../../../helpers/text_normalizer.dart';
import '../../../../l10n/app_localizations.dart';
import '../../explore/category_theme.dart';
import '../../explore/components/ranked_formatting.dart' show localeInt;
import '../search_providers.dart';

// This widget was migrated away from Firestore types. It accepts either
// adapter snapshot-like objects or plain Map data produced by Supabase
// providers in `streams_providers.dart`.

class DiscoveryFilters extends ConsumerWidget {
  final String selectedCategory;
  final RangeValues priceRange;
  final String selectedLocation;
  final Function(String) onCategoryChanged;
  final Function(RangeValues) onPriceRangeChanged;
  final Function(String) onLocationChanged;

  // No sort here (spec 9a): the sort chip is the screen's one sort control,
  // so its label can always name the active order. This panel used to offer
  // six sort tokens of its own, three of which the chip could not name.
  const DiscoveryFilters({
    super.key,
    required this.selectedCategory,
    required this.priceRange,
    required this.selectedLocation,
    required this.onCategoryChanged,
    required this.onPriceRangeChanged,
    required this.onLocationChanged,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    // Hidden on the Stores half, where a store has no price to filter.
    final segment = ref.watch(searchSegmentProvider);
    final showPrice = searchPriceFilterApplies(segment);
    // Stores half only, and only once the database has `is_open_now`:
    // hidden while the probe is out and when it says no (Wave B).
    final showOpenNow = searchOpenNowFilterApplies(segment) &&
        ref.watch(searchOpenNowAvailableProvider);
    final openNowOn = ref.watch(searchOpenNowOnlyProvider);
    final hasActiveFilters = selectedCategory != 'All' ||
        selectedLocation != 'All' ||
        (showPrice && priceRange != kSearchPriceFullRange) ||
        (showOpenNow && openNowOn);

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.65,
      ),
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      l.refineResults,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                  ),
                  if (hasActiveFilters)
                    TextButton.icon(
                      onPressed: () {
                        onCategoryChanged('All');
                        onLocationChanged('All');
                        // The hidden price is kept on the Stores half.
                        if (showPrice) {
                          onPriceRangeChanged(kSearchPriceFullRange);
                        }
                        // And the hidden Open now on the Products half.
                        if (showOpenNow) {
                          ref.read(searchOpenNowOnlyProvider.notifier).state =
                              false;
                        }
                      },
                      icon: const Icon(Icons.restart_alt_rounded, size: 18),
                      label: Text(l.reset),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              // Open now (Stores half, supported databases only)
              if (showOpenNow) ...[
                _buildOpenNowFilter(context, ref, openNowOn),
                const SizedBox(height: 16),
              ],
              // Category Filter
              _buildCategoryFilter(context, ref),
              const SizedBox(height: 16),

              // Price Range Filter (Products half only)
              if (showPrice) ...[
                _buildPriceRangeFilter(context),
                const SizedBox(height: 16),
              ],

              // Location Filter
              _buildLocationFilter(context, ref),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCategoryFilter(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    // The same source as the desktop rail's categories. It used to subscribe
    // to the whole `products` table (`getProducts`) just to collect names, and
    // title-cased them, so a chip could send a spelling the repository's exact
    // `.eq('category', ...)` never matched. Facet values are the stored
    // spelling, already limited to active DELIVERY products.
    final facets = ref.watch(searchCategoryFacetsProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l.categories,
          style: labelStyle.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        Builder(
          builder: (context) {
            // `valueOrNull`, not `when`, as the rail does: the facets re-query
            // whenever the price or city in this same sheet changes, and the
            // chips must not flash to a spinner on every slider drag.
            final data = facets.valueOrNull;
            if (data == null) {
              if (facets.hasError) {
                return _buildCompactError(
                  context,
                  l.errorLoadingCategories,
                  () => ref.invalidate(searchCategoryFacetsProvider),
                );
              }
              return const Center(
                child: Padding(
                  padding: EdgeInsets.all(8.0),
                  child: CircularProgressIndicator(),
                ),
              );
            }

            // Raw values: the chip's label is localised below, its value is
            // what the query compares. Noise and service tokens are still
            // dropped, as this sheet always did.
            final categoryList = <String>['All'];
            for (final facet in data.categories) {
              final category = facet.category;
              if (category == 'All' || categoryList.contains(category)) {
                continue;
              }
              if (_isValidFilter(category) && !_isServiceType(category)) {
                categoryList.add(category);
              }
            }
            // The chosen category keeps its chip even when the other filters
            // leave nothing in it, so the control that undoes it stays.
            if (selectedCategory != 'All' &&
                !categoryList.contains(selectedCategory)) {
              categoryList.add(selectedCategory);
            }
            final theme = Theme.of(context);
            final cs = theme.colorScheme;

            final chips = Wrap(
              spacing: 8,
              runSpacing: 8,
              children: categoryList.map((category) {
                final isSelected = selectedCategory == category;
                return FilterChip(
                  showCheckmark: false,
                  label: Text(
                    // `onCategoryChanged` below still receives the raw
                    // `category`, so the filter keeps comparing the stored
                    // English token. A category with no translation (this
                    // list is built from whatever `products.category` holds,
                    // not from a fixed set) comes back through unchanged.
                    localizedCategoryTitle(l, category),
                    style: bodySmall.copyWith(
                      color: isSelected ? cs.onPrimary : cs.onSurface,
                      fontWeight:
                          isSelected ? FontWeight.w600 : FontWeight.w500,
                    ),
                  ),
                  avatar: isSelected
                      ? Icon(Icons.check, size: 18, color: cs.onPrimary)
                      : null,
                  selected: isSelected,
                  onSelected: (selected) {
                    if (selected) onCategoryChanged(category);
                  },
                  backgroundColor: cs.surface,
                  selectedColor: cs.primary,
                  side: BorderSide(
                    color: isSelected
                        ? Colors.transparent
                        : cs.outline.withOpacity(0.3),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 4, vertical: 0),
                  elevation: isSelected ? 2 : 0,
                  pressElevation: 2,
                );
              }).toList(),
            );
            if (!data.truncated) return chips;
            // Past the facet ceiling the chips come from the first matches
            // only, so a category can be missing. Said, as the rail says it.
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                chips,
                const SizedBox(height: 6),
                Text(
                  l.searchCategoriesSampledNote(
                    localeInt(context, kDiscoveryProductLimit),
                  ),
                  style: AgoraTokens.localized(
                    context,
                    bodySmall.copyWith(color: cs.onSurfaceVariant),
                  ),
                ),
              ],
            );
          },
        ),
      ],
    );
  }

  /// One toggle chip: only stores whose listed hours say they are open now.
  /// The note under it says what is left out, so a shorter list is not read
  /// as "the other stores are closed".
  Widget _buildOpenNowFilter(BuildContext context, WidgetRef ref, bool on) {
    final l = AppLocalizations.of(context)!;
    final cs = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l.searchFilterOpeningHours,
          style: AgoraTokens.localized(
            context,
            labelStyle.copyWith(
              color: cs.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(height: 8),
        FilterChip(
          showCheckmark: false,
          label: Text(
            l.nearMeOpenNowChip,
            style: AgoraTokens.localized(
              context,
              bodySmall.copyWith(
                color: on ? cs.onPrimary : cs.onSurface,
                fontWeight: on ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
          ),
          avatar: Icon(
            on ? Icons.check : Icons.schedule_rounded,
            size: 16,
            color: on ? cs.onPrimary : cs.onSurfaceVariant,
          ),
          selected: on,
          onSelected: (selected) =>
              ref.read(searchOpenNowOnlyProvider.notifier).state = selected,
          backgroundColor: cs.surface,
          selectedColor: cs.primary,
          side: BorderSide(
            color: on ? Colors.transparent : cs.outline.withOpacity(0.3),
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 0),
          elevation: on ? 2 : 0,
          pressElevation: 2,
        ),
        const SizedBox(height: 6),
        Text(
          l.searchOpenNowNote,
          style: AgoraTokens.localized(
            context,
            bodySmall.copyWith(color: cs.onSurfaceVariant),
          ),
        ),
      ],
    );
  }

  Widget _buildPriceRangeFilter(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final cs = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l.priceRange,
          style: labelStyle.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        _PriceRangeControl(
          committed: priceRange,
          onCommit: onPriceRangeChanged,
          egp: l.egp,
          activeColor: cs.primary,
          inactiveColor: cs.outline,
          textColor: cs.onSurface,
        ),
      ],
    );
  }

  Widget _buildLocationFilter(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l.location,
          style: labelStyle.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        AsyncValueBuilder<List<StoreModel>>(
          value: ref.watch(allStoresLocationsProvider),
          data: (items) {
            final Set<String> locations = {'All'};
            for (var store in items) {
              final city = store.city;
              if (city.trim().isNotEmpty) {
                final normalized = TextNormalizer.toTitleCase(city);
                if (_isValidFilter(normalized)) locations.add(normalized);
              }
            }

            final locationList = locations.toList()..sort();
            final theme = Theme.of(context);
            final cs = theme.colorScheme;

            return Wrap(
              spacing: 8,
              runSpacing: 8,
              children: locationList.map((location) {
                // Case-blind, as the filter itself is: the desktop rail
                // writes the city as the store spells it, and this chip is
                // title-cased, so an exact compare left no chip ticked.
                final isSelected =
                    selectedLocation.trim().toLowerCase() ==
                        location.trim().toLowerCase();
                return FilterChip(
                  showCheckmark: false,
                  label: Text(
                    // Only the label is localised; the chip's value stays
                    // 'All', which is what the location filter compares.
                    location == 'All' ? l.searchLocationAll : location,
                    style: bodySmall.copyWith(
                      color: isSelected ? cs.onPrimary : cs.onSurface,
                      fontWeight:
                          isSelected ? FontWeight.w600 : FontWeight.w500,
                    ),
                  ),
                  avatar: isSelected
                      ? Icon(Icons.check, size: 16, color: cs.onPrimary)
                      : null,
                  selected: isSelected,
                  onSelected: (selected) {
                    if (selected && !isSelected) onLocationChanged(location);
                  },
                  backgroundColor: cs.surface,
                  selectedColor: cs.primary,
                  side: BorderSide(
                    color: isSelected
                        ? Colors.transparent
                        : cs.outline.withOpacity(0.3),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 4, vertical: 0),
                  elevation: isSelected ? 2 : 0,
                  pressElevation: 2,
                );
              }).toList(),
            );
          },
          error: (error, stack) => _buildCompactError(
            context,
            l.errorLoadingLocations,
            () => ref.refresh(allStoresLocationsProvider),
          ),
          loading: () => const Center(
            child: Padding(
              padding: EdgeInsets.all(8.0),
              child: CircularProgressIndicator(),
            ),
          ),
        ),
      ],
    );
  }

  bool _isServiceType(String text) {
    final normalized =
        text.toLowerCase().replaceAll('_', ' ').replaceAll('-', ' ').trim();
    return normalized == 'delivery' ||
        normalized == 'in store' ||
        normalized == 'dine in';
  }

  bool _isValidFilter(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return false;

    // Filter out obvious noise and testing data
    final lower = trimmed.toLowerCase();
    const noise = {
      'asdf',
      'test',
      'none',
      'null',
      'undefined',
      'werr',
      'qwer',
      'zxcv',
      'unknown'
    };
    if (noise.contains(lower)) return false;

    // Filter out long strings that look like IDs (no spaces, alphanumeric)
    // Most categories and cities are under 20 chars and use spaces if multi-word
    if (trimmed.length > 18 && !trimmed.contains(' ')) {
      return false;
    }

    // High entropy check: if it contains both letters and numbers and is long with no spaces
    // This is a common pattern for automatically generated IDs
    if (trimmed.length > 10 &&
        !trimmed.contains(' ') &&
        RegExp(r'[0-9]').hasMatch(trimmed) &&
        RegExp(r'[a-zA-Z]').hasMatch(trimmed)) {
      return false;
    }

    // Filter out purely numeric strings (unless they are very short categories, but unlikely)
    if (RegExp(r'^\d+$').hasMatch(trimmed) && trimmed.length > 2) {
      return false;
    }

    // Minimum length for a valid entry (avoid "a", "x", etc. unless specific)
    if (trimmed.length < 2) return false;

    return true;
  }

  Widget _buildCompactError(
    BuildContext context,
    String message,
    VoidCallback onRetry,
  ) {
    final cs = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.warning_amber_rounded, color: cs.error, size: 24),
            const SizedBox(height: 4),
            Text(
              message,
              style: bodySmall.copyWith(color: cs.onSurfaceVariant),
              textAlign: TextAlign.center,
            ),
            TextButton(
              onPressed: onRetry,
              style: TextButton.styleFrom(
                minimumSize: Size.zero,
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                AppLocalizations.of(context)!.tryAgain,
                style: bodySmall.copyWith(color: cs.primary),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The phone sheet's price slider, committed on release.
///
/// It used to write `discoveryPriceRangeProvider` from `onChanged`, once per
/// drag frame. Two network queries watch that provider (the grid and the
/// category facets), so a drag fired a query per frame and the grid kept
/// restarting until the finger lifted. The desktop rail already commits on
/// release (`_PriceSectionState`); this is the same rule.
class _PriceRangeControl extends StatefulWidget {
  final RangeValues committed;
  final ValueChanged<RangeValues> onCommit;
  final String egp;
  final Color activeColor;
  final Color inactiveColor;
  final Color textColor;

  const _PriceRangeControl({
    required this.committed,
    required this.onCommit,
    required this.egp,
    required this.activeColor,
    required this.inactiveColor,
    required this.textColor,
  });

  @override
  State<_PriceRangeControl> createState() => _PriceRangeControlState();
}

class _PriceRangeControlState extends State<_PriceRangeControl> {
  /// The handles' position while a drag is in flight.
  RangeValues? _dragging;

  @override
  Widget build(BuildContext context) {
    final shown = _dragging ?? widget.committed;
    final style =
        AgoraTokens.numerals(bodySmall).copyWith(color: widget.textColor);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RangeSlider(
          values: shown,
          min: kSearchPriceFullRange.start,
          max: kSearchPriceFullRange.end,
          divisions: 50,
          labels: RangeLabels(
            '${shown.start.round()} ${widget.egp}',
            '${shown.end.round()} ${widget.egp}',
          ),
          onChanged: (values) => setState(() => _dragging = values),
          onChangeEnd: (values) {
            setState(() => _dragging = null);
            widget.onCommit(values);
          },
          activeColor: widget.activeColor,
          inactiveColor: widget.inactiveColor,
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            // Ambient direction and text scale; Western digits through
            // `AgoraTokens.numerals`.
            Text(
              '${shown.start.round()} ${widget.egp}',
              style: style,
              textAlign: TextAlign.center,
            ),
            Text(
              '${shown.end.round()} ${widget.egp}',
              style: style,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ],
    );
  }
}
