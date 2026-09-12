// The desktop filter rail — spec 3b: "The collapsing filter accordion becomes
// a persistent rail, which is what desktop width is for."
//
// On mobile the same four filters live behind a chip row and a modal sheet,
// because a 424 frame cannot spend 264 of itself on controls. At 1440 it can,
// and the point of the rail is that the state of every filter is readable
// without opening anything: the counts beside the categories are the results
// each one would return, and a filter with nothing to filter says so in a
// sentence rather than offering a control that does nothing.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../Widgets/design_tokens.dart';
import '../../../../helpers/localization_helper.dart';
import '../../../../helpers/streams_providers.dart';
import '../../../../l10n/app_localizations.dart';
import '../../explore/category_theme.dart';
import '../../explore/components/ranked_formatting.dart';
import '../search_providers.dart';
import 'search_filter_bar.dart';
// `searchCountLabel` — the facet counts wear the same "+" the segment counts
// do, from the same function.
import 'search_header.dart';

/// Space between the rail's sections.
const double _sectionGap = AgoraTokens.s22;

/// True when any filter the rail owns is set. Drives "Clear all", which is the
/// only control that can undo a standing filter set at this width and then
/// carried to a narrow one.
bool searchFiltersAreSet(WidgetRef ref) =>
    ref.watch(discoveryPriceRangeProvider) != kSearchPriceFullRange ||
    ref.watch(discoveryCategoryProvider) != 'All' ||
    ref.watch(discoveryLocationProvider) != 'All' ||
    ref.watch(searchStandingProvider).isNotEmpty;

/// Resets every filter the rail owns. The ordering control is deliberately
/// untouched: how results are sorted is not a claim about which results there
/// are, and "Clear all" beside a filter list should not silently re-sort the
/// grid.
void clearSearchFilters(WidgetRef ref) {
  ref.read(discoveryPriceRangeProvider.notifier).state = kSearchPriceFullRange;
  ref.read(discoveryCategoryProvider.notifier).state = 'All';
  ref.read(discoveryLocationProvider.notifier).state = 'All';
  ref.read(searchStandingProvider.notifier).state = const <SearchStanding>{};
}

/// Spec 3b: "Filter rail 264 w with 1px divider".
///
/// Scrolls on its own axis. The results column beside it is a second
/// scrollable, which is what makes the rail *persistent* — the whole reason
/// the accordion was replaced.
class SearchFilterRail extends ConsumerWidget {
  const SearchFilterRail({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;

    return SizedBox(
      width: AgoraTokens.filterRailWidth,
      child: DecoratedBox(
        decoration: BoxDecoration(
          // A rule on the trailing edge, which is the right in English and the
          // left in Arabic — the Row that hosts the rail reverses, and the
          // divider has to reverse with it.
          border: BorderDirectional(
            end: BorderSide(color: AgoraTokens.hairlineOn(context)),
          ),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsetsDirectional.fromSTEB(
            0,
            AgoraTokens.s18,
            AgoraTokens.webContentInset,
            AgoraTokens.s26,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      l10n.searchFiltersTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ref
                          .localizedStyle(AgoraTokens.title17)
                          .copyWith(color: colorScheme.onSurface),
                    ),
                  ),
                  if (searchFiltersAreSet(ref))
                    _TextAction(
                      label: l10n.searchFiltersClearAll,
                      onTap: () => clearSearchFilters(ref),
                    ),
                ],
              ),
              const SizedBox(height: _sectionGap),
              const _PriceSection(),
              const SizedBox(height: _sectionGap),
              const _CategorySection(),
              const SizedBox(height: _sectionGap),
              const _ServiceSection(),
              const SizedBox(height: _sectionGap),
              const _LocationSection(),
              const SizedBox(height: _sectionGap),
              const _StandingSection(),
            ],
          ),
        ),
      ),
    );
  }
}

/// A section heading. Caps and tracked in Latin; in Arabic neither, because
/// `AgoraTokens.arabic` clears the tracking and an all-caps transform means
/// nothing in a script with no case.
class _Eyebrow extends ConsumerWidget {
  final String label;

  const _Eyebrow({required this.label});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isArabic = AgoraTokens.isArabic(context);

    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: AgoraTokens.s10),
      child: Text(
        isArabic ? label : label.toUpperCase(),
        style: ref.localizedStyle(AgoraTokens.eyebrow10).copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
      ),
    );
  }
}

class _TextAction extends ConsumerWidget {
  final String label;
  final VoidCallback onTap;

  const _TextAction({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(AgoraTokens.r8),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: 6,
            vertical: 6,
          ),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: ref
                .localizedStyle(AgoraTokens.label12)
                .copyWith(color: AgoraTokens.accentOn(context)),
          ),
        ),
      ),
    );
  }
}

/// A sentence where a control would be.
///
/// Used wherever the design draws a filter this database cannot answer. It is
/// deliberately not a disabled checkbox: a greyed control invites the reader
/// to work out how to enable it, and there is nothing to enable.
class _RailNote extends ConsumerWidget {
  final String text;

  const _RailNote({required this.text});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Text(
      text,
      style: ref
          .localizedStyle(AgoraTokens.body125)
          .copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
    );
  }
}

// ── Price ───────────────────────────────────────────────────────────────────

/// Spec 3b: "Range track 4 h · handles 14", labelled "0" and "700".
///
/// The endpoints are the range's own bounds, not the cheapest and dearest
/// product in the results: a track whose ends moved as you filtered would make
/// the same drag mean a different price each time.
class _PriceSection extends ConsumerStatefulWidget {
  const _PriceSection();

  @override
  ConsumerState<_PriceSection> createState() => _PriceSectionState();
}

class _PriceSectionState extends ConsumerState<_PriceSection> {
  /// The handles' position while a drag is in flight.
  ///
  /// Committed on release rather than on every frame: the provider behind this
  /// is watched by two network queries, and writing it continuously would fire
  /// one per pixel dragged.
  RangeValues? _dragging;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    final committed = ref.watch(discoveryPriceRangeProvider);
    final shown = _dragging ?? committed;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _Eyebrow(label: l10n.searchFilterPriceEgp),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            trackHeight: AgoraTokens.bar4,
            activeTrackColor: AgoraTokens.accentOn(context),
            inactiveTrackColor: colorScheme.surfaceContainerHighest,
            thumbColor: AgoraTokens.accentOn(context),
            overlayColor: AgoraTokens.accent.withOpacity(0.14),
            rangeThumbShape: const RoundRangeSliderThumbShape(
              enabledThumbRadius: AgoraTokens.rangeHandle14 / 2,
            ),
            showValueIndicator: ShowValueIndicator.never,
          ),
          child: RangeSlider(
            values: shown,
            min: kSearchPriceFullRange.start,
            max: kSearchPriceFullRange.end,
            // 50 EGP a step. Finer than the shopper can aim at this width, and
            // coarse enough that the committed value is a round number.
            divisions:
                ((kSearchPriceFullRange.end - kSearchPriceFullRange.start) / 50)
                    .round(),
            onChanged: (values) => setState(() => _dragging = values),
            onChangeEnd: (values) {
              setState(() => _dragging = null);
              ref.read(discoveryPriceRangeProvider.notifier).state = values;
            },
          ),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            // Prices stay Western digits in both languages, and the pair reads
            // low-to-high left-to-right in both — a numeric range is not a
            // sentence, so it does not mirror.
            _PriceBound(value: shown.start),
            _PriceBound(value: shown.end),
          ],
        ),
      ],
    );
  }
}

class _PriceBound extends StatelessWidget {
  final double value;

  const _PriceBound({required this.value});

  @override
  Widget build(BuildContext context) {
    return Text(
      latinInt(value.round()),
      textDirection: TextDirection.ltr,
      style: AgoraTokens.numerals(AgoraTokens.label125).copyWith(
        color: Theme.of(context).colorScheme.onSurface,
      ),
    );
  }
}

// ── Category ────────────────────────────────────────────────────────────────

/// Spec 3b: "Fashion 98 · Shopping 21 · Tech 9".
///
/// One category at a time — `discoveryCategoryProvider` holds a single value
/// and the repository matches it with `.eq`. The boxes are drawn as the spec
/// draws them and behave accordingly: ticking one unticks the last, and
/// unticking the current one returns to every category. At most one is ever
/// ticked, so the control never claims a union it cannot query.
class _CategorySection extends ConsumerWidget {
  const _CategorySection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final selected = ref.watch(discoveryCategoryProvider);
    final facets = ref.watch(searchCategoryFacetsProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _Eyebrow(label: l10n.searchFilterCategory),
        _categories(ref, l10n, facets, selected),
      ],
    );
  }

  Widget _categories(
    WidgetRef ref,
    AppLocalizations l10n,
    AsyncValue<SearchCategoryFacets> facets,
    String selected,
  ) {
    // `valueOrNull`, not `when`: a debounced keystroke sends this provider
    // back to loading, and swapping the whole category list for a spinner on
    // every re-query would make the rail flash while the shopper is still
    // typing. It holds its last answer until the next one lands — the same
    // rule `searchStoreResultsProvider` follows for the results themselves.
    final data = facets.valueOrNull;
    if (data == null) {
      return facets.hasError
          ? _RailNote(text: l10n.searchResultsUnavailable)
          : const _RailPlaceholder();
    }

    // The chosen category always keeps a row, even once nothing in it survives
    // the other filters. Narrowing the price until a category is empty must
    // not take away the control that would undo it.
    final rows = <SearchCategoryFacet>[
      ...data.categories,
      if (selected != 'All' &&
          !data.categories.any((facet) => facet.category == selected))
        SearchCategoryFacet(category: selected, count: 0),
    ];

    if (rows.isEmpty) return _RailNote(text: l10n.searchNothingTitle);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        for (final facet in rows)
          _CheckRow(
            // Localised label, English token. `facet.category` is what the
            // tap below writes to `discoveryCategoryProvider` and what the
            // facet query counted, so only the text on screen changes.
            label: localizedCategoryTitle(l10n, facet.category),
            // No count at all once the facet query hit the ceiling.
            //
            // The "+" the segment counts wear does not work here. Those count
            // the rows they are about to show; this one buckets a 200-row page
            // drawn from *every* category, so a truncated page might find 40
            // Fashion rows while the grid — which queries Fashion directly and
            // gets its own 200 — shows 200. "40+" is true and reads as "about
            // forty", which is worse than the silence of not knowing.
            count: data.truncated ? null : searchCountLabel(facet.count),
            checked: selected == facet.category,
            onTap: () => ref.read(discoveryCategoryProvider.notifier).state =
                selected == facet.category ? 'All' : facet.category,
          ),
      ],
    );
  }
}

/// Holds the rail's width while a count is still being fetched, so the
/// sections below it do not jump when the numbers land.
class _RailPlaceholder extends StatelessWidget {
  const _RailPlaceholder();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: AgoraTokens.minTarget,
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: SizedBox(
          width: AgoraTokens.icon17,
          height: AgoraTokens.icon17,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: AgoraTokens.accentOn(context),
          ),
        ),
      ),
    );
  }
}

// ── Service ─────────────────────────────────────────────────────────────────

/// The spec's SERVICE radio group, as an honest statement.
///
/// `getDiscoveryProducts` opens with `.eq('product_type', 'DELIVERY')`, so
/// every product this screen can return is a delivery product and all three
/// radios would resolve to the same result set. Lifting that is a change to
/// the repository and to the cart path behind it, not to a search screen —
/// reported to the parent rather than faked here.
class _ServiceSection extends ConsumerWidget {
  const _ServiceSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _Eyebrow(label: l10n.searchFilterService),
        _RailNote(text: l10n.searchServiceDeliveryOnly),
      ],
    );
  }
}

// ── Location ────────────────────────────────────────────────────────────────

/// The real filter in the slot the spec gave to service — the same
/// substitution screen 1c made in its chip row, for the same reason.
///
/// Radios, per the spec's "radio 17": a product has one city, so these are
/// genuinely exclusive, unlike the category boxes above.
class _LocationSection extends ConsumerWidget {
  const _LocationSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final selected = ref.watch(discoveryLocationProvider);
    final stores = ref.watch(getStores).valueOrNull;

    if (stores == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          _Eyebrow(label: l10n.searchFilterLocation),
          const _RailPlaceholder(),
        ],
      );
    }

    // Cities that actually have a store, spelled as the store records them —
    // `discoveryProductsStreamProvider` compares this value against the store
    // record, so a prettified label would match nothing.
    final cities = <String>{
      for (final store in stores)
        if (store.city.trim().isNotEmpty) store.city.trim(),
      // A city filtered on but no longer present keeps its row, so the
      // selection that emptied the results can still be undone.
      if (selected != 'All') selected,
    }.toList()
      ..sort();

    if (cities.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _Eyebrow(label: l10n.searchFilterLocation),
        _CheckRow(
          label: l10n.searchLocationAll,
          checked: selected == 'All',
          circular: true,
          onTap: () => ref.read(discoveryLocationProvider.notifier).state =
              'All',
        ),
        for (final city in cities)
          _CheckRow(
            label: city,
            checked: selected == city,
            circular: true,
            onTap: () =>
                ref.read(discoveryLocationProvider.notifier).state = city,
          ),
      ],
    );
  }
}

// ── Store standing ──────────────────────────────────────────────────────────

/// Spec 3b's addition: "Store standing joins price and category as a filter."
///
/// The two terms are read off the same `top_ranks` derivation the feed chip
/// and the Ranked board use. When no store among the current matches carries a
/// rank — the ordinary case against a database where nothing writes ranking
/// scores — the boxes would silently empty the grid, so the section states the
/// fact instead.
class _StandingSection extends ConsumerWidget {
  const _StandingSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final standing = ref.watch(searchStandingProvider);
    final applicable = ref.watch(searchStandingApplicableProvider);

    void toggle(SearchStanding term) {
      final next = <SearchStanding>{...standing};
      if (!next.remove(term)) next.add(term);
      ref.read(searchStandingProvider.notifier).state = next;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _Eyebrow(label: l10n.searchFilterStanding),
        if (!applicable)
          _RailNote(text: l10n.searchStandingUnavailable)
        else ...<Widget>[
          for (final term in SearchStanding.values)
            _CheckRow(
              label: standingLabel(l10n, term),
              checked: standing.contains(term),
              onTap: () => toggle(term),
            ),
        ],
      ],
    );
  }
}

// ── The control both groups are drawn with ──────────────────────────────────

/// Spec 3b: "checkbox 17 r5 · radio 17".
///
/// Drawn rather than themed: Material's `Checkbox` is an 18px glyph inside a
/// 48px box with a radius this system does not use, and a `RadioListTile`
/// brings its own leading/trailing geometry. The 17px box is the *painted*
/// size — the row around it is at least [AgoraTokens.minTarget] tall, the same
/// arrangement the 30px add-to-cart button uses.
class _CheckRow extends ConsumerWidget {
  final String label;
  final String? count;
  final bool checked;

  /// A circle for an exclusive choice, a rounded box for a toggle.
  final bool circular;
  final VoidCallback onTap;

  const _CheckRow({
    required this.label,
    required this.checked,
    required this.onTap,
    this.count,
    this.circular = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final accent = AgoraTokens.accentOn(context);

    return Semantics(
      inMutuallyExclusiveGroup: circular,
      checked: checked,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(AgoraTokens.r8),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints:
                const BoxConstraints(minHeight: AgoraTokens.minTarget),
            child: Padding(
              padding: const EdgeInsetsDirectional.symmetric(vertical: 6),
              child: Row(
                children: <Widget>[
                  _CheckMark(checked: checked, circular: circular),
                  const SizedBox(width: AgoraTokens.s10),
                  Expanded(
                    child: Text(
                      label,
                      // Two lines, not one: a category or a city can be a long
                      // word, and 264 minus the box and the count is about 180.
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: ref.localizedStyle(AgoraTokens.body135).copyWith(
                            color: colorScheme.onSurface,
                            fontWeight:
                                checked ? FontWeight.w700 : FontWeight.w400,
                          ),
                    ),
                  ),
                  if (count != null) ...<Widget>[
                    const SizedBox(width: 8),
                    Text(
                      count!,
                      maxLines: 1,
                      textDirection: TextDirection.ltr,
                      style: AgoraTokens.numerals(AgoraTokens.label125)
                          .copyWith(
                        color: checked ? accent : colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CheckMark extends StatelessWidget {
  final bool checked;
  final bool circular;

  const _CheckMark({required this.checked, required this.circular});

  @override
  Widget build(BuildContext context) {
    final accent = AgoraTokens.accentOn(context);

    return SizedBox(
      width: AgoraTokens.checkbox17,
      height: AgoraTokens.checkbox17,
      child: DecoratedBox(
        decoration: BoxDecoration(
          // A filled accent surface carries navy content, never white — the
          // same rule the segmented control and every primary button follow.
          color: checked ? AgoraTokens.accent : Colors.transparent,
          borderRadius: circular
              ? null
              : BorderRadius.circular(AgoraTokens.r5),
          shape: circular ? BoxShape.circle : BoxShape.rectangle,
          border: Border.all(
            color: checked ? accent : AgoraTokens.hairlineOn(context),
            width: checked ? AgoraTokens.focusRingWidth : 1,
          ),
        ),
        child: checked
            ? Center(
                child: circular
                    // A radio's mark is its own centre, not a tick.
                    ? Container(
                        width: 6,
                        height: 6,
                        decoration: const BoxDecoration(
                          color: AgoraTokens.onAccent,
                          shape: BoxShape.circle,
                        ),
                      )
                    : const Icon(
                        Icons.check_rounded,
                        size: AgoraTokens.icon13,
                        color: AgoraTokens.onAccent,
                      ),
              )
            : null,
      ),
    );
  }
}
