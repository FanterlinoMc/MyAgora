// DIRECTION CONTRACT — Category page (redesign Part 1e, 2026-11-22)
//
// THESIS: One home for "every store in a category". The Ranked board keeps the
//   race (hero, ladder, explainer); this page keeps the list, and the board
//   links here instead of repeating the list under itself.
// WHAT IT DOES: filters (Open now, when any store has structured hours; area,
//   when the category's stores name two or more `stores.city` values), a
//   sort (Place / Nearest when there is a location / Rating), one list in
//   place order with unranked stores last, and Compare two side by side.
//   Areas are grouped on the folded city (`foldForSearch`: case, spacing and
//   Arabic letter variants), labelled with the stores' own commonest spelling.
// HONESTY: every value is read from data the app has. Place and score come
//   from the same `rankingStreamProvider` emission the board renders; a store
//   missing from it is "Not ranked yet" with its real review count. "Open"
//   comes only from structured `opening_hours` (Cairo time); without them the
//   free-text `working_hours` is shown verbatim. Distance shows only with a
//   location signal. Sorting never changes a place: the numbers stay.
// SUB-TYPES (CTO-approved 2026-11-22): chips from `subTypesFor(category)`
//   (`lib/config/store_sub_types.dart`), filtering on `stores.sub_type`.
//   The row is hidden until some store in the category carries one, so an
//   unmigrated database (no column) shows no dead filter. A store without a
//   sub-type is listed only under All.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../Models/opening_hours.dart';
import '../../../Widgets/design_tokens.dart';
import '../../../config/store_sub_types.dart';
import '../../../helpers/change_notifiiers.dart';
import '../../../helpers/media_url_resolver.dart';
import '../../../helpers/search_text.dart' show foldForSearch;
import '../../../l10n/app_localizations.dart';
import '../../../providers/delivery_fee.dart' show calculateDistanceKm;
import '../../../providers/realtime_ranking_providers.dart';
import '../../../ui/Notification/commerce_ui.dart';
import '../StoerViews/components/opening_status_text.dart';
import 'category_theme.dart';
import 'components/ranked_formatting.dart';
import 'components/storefront.dart' show StorefrontFrontage;
import 'discover_providers.dart';
import 'web/ranked_desktop_kit.dart' show movementInk;

/// Opens the category page for [category] (database spelling).
void openCategoryPage(BuildContext context, String category) {
  context.push('/Category/${Uri.encodeComponent(category)}');
}

/// The board's way into this page, in place of the "Every store" grid it used
/// to repeat under itself when one category is picked.
class CategoryPageLink extends StatelessWidget {
  final String category;
  final double horizontalPadding;

  const CategoryPageLink({
    super.key,
    required this.category,
    this.horizontalPadding = 16,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
      child: Material(
        color: colorScheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AgoraTokens.r16),
          side: BorderSide(color: colorScheme.outlineVariant),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(AgoraTokens.r16),
          onTap: () => openCategoryPage(context, category),
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(16, 14, 10, 14),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        l10n.categoryPageSeeAll(
                          localizedCategoryTitle(l10n, category),
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AgoraTokens.localized(
                          context,
                          AgoraTokens.title17,
                        ).copyWith(color: colorScheme.onSurface),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        l10n.categoryPageSeeAllBody,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: AgoraTokens.localized(
                          context,
                          AgoraTokens.body13,
                        ).copyWith(color: colorScheme.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AgoraTokens.s10),
                Icon(
                  Icons.chevron_right_rounded,
                  color: colorScheme.primary,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

enum _CategorySort { place, nearest, rating }

/// How many stores can be compared at once. A third pick is refused with a
/// note rather than silently replacing the oldest.
const int _compareMax = 2;

class CategoryPage extends ConsumerStatefulWidget {
  /// The category as the database spells it; aliases are folded here.
  final String category;

  const CategoryPage({super.key, required this.category});

  @override
  ConsumerState<CategoryPage> createState() => _CategoryPageState();
}

class _CategoryPageState extends ConsumerState<CategoryPage> {
  bool _openNow = false;

  /// The area chosen, as its folded key ([_areaKeyOf]), or null for every
  /// area. Resolved against the areas present on every build, so a key that
  /// is no longer present reads as null instead of emptying the list.
  String? _areaKey;

  /// The sub-type chosen (`StoreSubType.id`), or null for All. Resolved
  /// against the offered list on every build, like [_areaKey].
  String? _subTypeId;
  _CategorySort _sort = _CategorySort.place;
  final List<String> _picked = <String>[];

  String get _category => normalizeDiscoverCategory(widget.category);

  void _togglePick(_CategoryStore store) {
    final l10n = AppLocalizations.of(context)!;
    if (_picked.contains(store.storeId)) {
      setState(() => _picked.remove(store.storeId));
      return;
    }
    if (_picked.length >= _compareMax) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(l10n.categoryPageCompareMax),
            behavior: SnackBarBehavior.floating,
          ),
        );
      return;
    }
    setState(() => _picked.add(store.storeId));
  }

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/');
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final category = _category;
    final storesAsync = ref.watch(browsingStoresProvider(category));
    final rankingAsync = ref.watch(rankingStreamProvider(category));
    final delivery = ref.watch(deliveryFeeNotifierProvider);
    final hasLocation = delivery.customerLat != 0 && delivery.customerLng != 0;
    final title = localizedCategoryTitle(l10n, category);
    final isWide = AgoraTokens.isWeb(context);

    // Nearest cannot stay selected once the location signal goes away.
    final sort = (!hasLocation && _sort == _CategorySort.nearest)
        ? _CategorySort.place
        : _sort;

    final body = storesAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (_, __) => Center(
        child: EmptyStateWidget(
          icon: Icons.wifi_tethering_error_rounded,
          title: l10n.rankedGridErrorTitle,
          message: l10n.rankedGridErrorBody,
          actionLabel: l10n.retry,
          onAction: () => ref.invalidate(browsingStoresProvider(category)),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
        ),
      ),
      data: (rows) {
        final ranking = rankingAsync.maybeWhen(
          data: (items) => items,
          orElse: () => const <RankedStoreWithMovement>[],
        );
        final all = _prepare(
          l10n: l10n,
          rows: rows,
          ranking: ranking,
          userLat: hasLocation ? delivery.customerLat : null,
          userLng: hasLocation ? delivery.customerLng : null,
        );
        final now = DateTime.now();
        final anyHours = all.any((s) => s.hours != null);
        final areas = _areasOf(all);
        final areaKey = areas.length >= 2 &&
                _areaKey != null &&
                areas.any((a) => a.key == _areaKey)
            ? _areaKey
            : null;
        // Offered only when the category has sub-types AND a store here
        // carries one: before the migration no row has `sub_type`.
        final subTypes = all.any((s) => s.subType != null)
            ? subTypesFor(category)
            : const <StoreSubType>[];
        final subTypeId =
            _subTypeId != null && subTypes.any((t) => t.id == _subTypeId)
                ? _subTypeId
                : null;
        final shown = all
            .where((s) => !_openNow || s.hours?.statusAt(now)?.isOpen == true)
            .where((s) => subTypeId == null || s.subType == subTypeId)
            .where((s) => areaKey == null || _areaKeyOf(s.city) == areaKey)
            .toList()
          ..sort((a, b) => _compare(a, b, sort));

        // A pick hidden by a filter stays picked, so the tray and the
        // comparison read from every store, not only the shown ones.
        final byId = <String, _CategoryStore>{
          for (final s in all) s.storeId: s,
        };
        final picked = <_CategoryStore>[
          for (final id in _picked)
            if (byId[id] != null) byId[id]!,
        ];

        final header = _CategoryHeader(
          category: category,
          title: title,
          count: all.length,
        );
        final filters = _Filters(
          showOpenNow: anyHours,
          openNow: _openNow,
          onOpenNow: (v) => setState(() => _openNow = v),
          areas: areas.length >= 2 ? areas : const <_Area>[],
          areaKey: areaKey,
          onArea: (key) => setState(() => _areaKey = key),
          subTypes: subTypes,
          subTypeId: subTypeId,
          onSubType: (id) => setState(() => _subTypeId = id),
          sort: sort,
          hasLocation: hasLocation,
          onSort: (v) => setState(() => _sort = v),
          vertical: isWide,
        );
        final list = _StoreList(
          stores: shown,
          sort: sort,
          title: l10n.rankedGridEveryStoreIn(title),
          picked: _picked,
          now: now,
          onPick: _togglePick,
          onReset: () => setState(() {
            _openNow = false;
            _areaKey = null;
            _subTypeId = null;
            _sort = _CategorySort.place;
          }),
        );

        return Column(
          children: <Widget>[
            Expanded(
              child: isWide
                  ? _WideLayout(header: header, filters: filters, list: list)
                  : _NarrowLayout(
                      header: header,
                      filters: filters,
                      list: list,
                    ),
            ),
            if (picked.isNotEmpty)
              _CompareTray(
                picked: picked,
                onRemove: _togglePick,
                onClear: () => setState(_picked.clear),
                onCompare: picked.length == _compareMax
                    ? () => _showCompare(context, picked, now, hasLocation)
                    : null,
              ),
          ],
        );
      },
    );

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
          onPressed: _back,
        ),
        title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
      ),
      body: SafeArea(top: false, child: body),
    );
  }

  void _showCompare(
    BuildContext context,
    List<_CategoryStore> picked,
    DateTime now,
    bool hasLocation,
  ) {
    final table = _CompareTable(
      stores: picked,
      now: now,
      hasLocation: hasLocation,
    );
    if (AgoraTokens.isWeb(context)) {
      showDialog<void>(
        context: context,
        builder: (dialogContext) => Dialog(
          insetPadding: const EdgeInsets.all(32),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: table,
            ),
          ),
        ),
      );
      return;
    }
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(sheetContext).size.height * 0.85,
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            child: table,
          ),
        ),
      ),
    );
  }
}

// ── Layouts ────────────────────────────────────────────────────────────────

class _NarrowLayout extends StatelessWidget {
  final Widget header;
  final Widget filters;
  final Widget list;

  const _NarrowLayout({
    required this.header,
    required this.filters,
    required this.list,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: AgoraTokens.mobileFrame.width),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: <Widget>[
            header,
            const SizedBox(height: AgoraTokens.s14),
            filters,
            const SizedBox(height: AgoraTokens.s18),
            list,
          ],
        ),
      ),
    );
  }
}

class _WideLayout extends StatelessWidget {
  final Widget header;
  final Widget filters;
  final Widget list;

  const _WideLayout({
    required this.header,
    required this.filters,
    required this.list,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(
        horizontal: AgoraTokens.webContentInset,
        vertical: AgoraTokens.s26,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1120),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              SizedBox(
                width: 300,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    header,
                    const SizedBox(height: AgoraTokens.s18),
                    filters,
                  ],
                ),
              ),
              const SizedBox(width: AgoraTokens.s26),
              Expanded(child: list),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Header ─────────────────────────────────────────────────────────────────

class _CategoryHeader extends ConsumerWidget {
  final String category;
  final String title;
  final int count;

  const _CategoryHeader({
    required this.category,
    required this.title,
    required this.count,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = ref.watch(categoryThemeProvider(category));
    final colorScheme = Theme.of(context).colorScheme;

    // The category's own flat tint (redesign `.ma-cathead`), ink on it in
    // both themes, and the 1px card edge.
    return Container(
      padding: const EdgeInsets.all(AgoraTokens.s16),
      decoration: BoxDecoration(
        color: categoryTintOf(context, category),
        borderRadius: BorderRadius.circular(AgoraTokens.r16),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(theme.icon, color: colorScheme.onSurface, size: 22),
              const SizedBox(width: AgoraTokens.s10),
              Expanded(
                child: Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AgoraTokens.localized(context, AgoraTokens.title20)
                      .copyWith(color: colorScheme.onSurface),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            l10n.rankedGridStoreCount(count, localeInt(context, count)),
            style: AgoraTokens.localized(context, AgoraTokens.label125)
                .copyWith(color: colorScheme.onSurface),
          ),
          const SizedBox(height: 6),
          Text(
            l10n.categoryPageLine,
            style: AgoraTokens.localized(context, AgoraTokens.body13)
                .copyWith(color: colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: 4),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              onPressed: () {
                // The board reads its category from this provider, so the
                // live board opens on the same category.
                ref.read(rankedCategoryProvider.notifier).state = category;
                context.push('/Ranked');
              },
              style: TextButton.styleFrom(
                minimumSize: const Size(44, 44),
                padding: const EdgeInsets.symmetric(horizontal: 4),
              ),
              icon: const Icon(Icons.leaderboard_rounded, size: 18),
              label: Text(l10n.categoryPageLiveBoard),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Filters ────────────────────────────────────────────────────────────────

class _Filters extends StatelessWidget {
  final bool showOpenNow;
  final bool openNow;
  final ValueChanged<bool> onOpenNow;

  /// The areas to offer, commonest first; empty hides the section.
  final List<_Area> areas;

  /// The area in force, or null for all areas.
  final String? areaKey;
  final ValueChanged<String?> onArea;

  /// The category's sub-types; empty hides the section.
  final List<StoreSubType> subTypes;

  /// The sub-type in force, or null for All.
  final String? subTypeId;
  final ValueChanged<String?> onSubType;
  final _CategorySort sort;
  final bool hasLocation;
  final ValueChanged<_CategorySort> onSort;
  final bool vertical;

  const _Filters({
    required this.showOpenNow,
    required this.openNow,
    required this.onOpenNow,
    required this.areas,
    required this.areaKey,
    required this.onArea,
    required this.subTypes,
    required this.subTypeId,
    required this.onSubType,
    required this.sort,
    required this.hasLocation,
    required this.onSort,
    required this.vertical,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    final labelStyle = AgoraTokens.localized(context, AgoraTokens.label125)
        .copyWith(color: colorScheme.onSurfaceVariant);

    final sortChips = <Widget>[
      for (final option in _CategorySort.values)
        if (option != _CategorySort.nearest || hasLocation)
          ChoiceChip(
            label: Text(_sortLabel(l10n, option)),
            selected: option == sort,
            onSelected: (_) => onSort(option),
            materialTapTargetSize: MaterialTapTargetSize.padded,
          ),
    ];

    final language = l10n.deviceLanguage;
    final subTypeChips = <Widget>[
      if (subTypes.isNotEmpty)
        ChoiceChip(
          label: Text(l10n.categoryPageAllTypes),
          selected: subTypeId == null,
          onSelected: (_) => onSubType(null),
          materialTapTargetSize: MaterialTapTargetSize.padded,
        ),
      for (final type in subTypes)
        ChoiceChip(
          label: Text(subTypeLabel(type, language)),
          selected: type.id == subTypeId,
          onSelected: (_) => onSubType(type.id == subTypeId ? null : type.id),
          materialTapTargetSize: MaterialTapTargetSize.padded,
        ),
    ];

    final areaChips = <Widget>[
      if (areas.isNotEmpty)
        ChoiceChip(
          label: Text(l10n.categoryPageAllAreas),
          selected: areaKey == null,
          onSelected: (_) => onArea(null),
          materialTapTargetSize: MaterialTapTargetSize.padded,
        ),
      for (final area in areas)
        ChoiceChip(
          // The stores' own spelling, verbatim, as the list rows show it.
          label: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 200),
            child: Text(
              area.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          selected: area.key == areaKey,
          onSelected: (_) => onArea(area.key == areaKey ? null : area.key),
          materialTapTargetSize: MaterialTapTargetSize.padded,
        ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        if (showOpenNow) ...<Widget>[
          FilterChip(
            label: Text(l10n.nearMeOpenNowChip),
            selected: openNow,
            onSelected: onOpenNow,
            materialTapTargetSize: MaterialTapTargetSize.padded,
          ),
          SizedBox(height: vertical ? AgoraTokens.s18 : AgoraTokens.s10),
        ],
        if (subTypes.isNotEmpty) ...<Widget>[
          Text(l10n.categoryPageType, style: labelStyle),
          const SizedBox(height: 6),
          _ChipRun(vertical: vertical, chips: subTypeChips),
          SizedBox(height: vertical ? AgoraTokens.s18 : AgoraTokens.s10),
        ],
        if (areas.isNotEmpty) ...<Widget>[
          Text(l10n.categoryPageArea, style: labelStyle),
          const SizedBox(height: 6),
          _ChipRun(vertical: vertical, chips: areaChips),
          SizedBox(height: vertical ? AgoraTokens.s18 : AgoraTokens.s10),
        ],
        Text(l10n.sortBy, style: labelStyle),
        const SizedBox(height: 6),
        Wrap(spacing: 8, runSpacing: 8, children: sortChips),
        if (!hasLocation) ...<Widget>[
          const SizedBox(height: 6),
          Text(l10n.categoryPageNearestNeedsLocation, style: labelStyle),
        ],
      ],
    );
  }
}

/// A run of chips: on the phone it scrolls sideways rather than pushing the
/// stores down; in the desktop side column it wraps.
class _ChipRun extends StatelessWidget {
  final bool vertical;
  final List<Widget> chips;

  const _ChipRun({required this.vertical, required this.chips});

  @override
  Widget build(BuildContext context) {
    if (vertical) return Wrap(spacing: 8, runSpacing: 8, children: chips);
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: <Widget>[
          for (var i = 0; i < chips.length; i++) ...<Widget>[
            if (i > 0) const SizedBox(width: 8),
            chips[i],
          ],
        ],
      ),
    );
  }
}

String _sortLabel(AppLocalizations l10n, _CategorySort sort) {
  switch (sort) {
    case _CategorySort.place:
      return l10n.rankedSortPopularity;
    case _CategorySort.nearest:
      return l10n.rankedSortNearest;
    case _CategorySort.rating:
      return l10n.rankedSortRating;
  }
}

// ── The list ───────────────────────────────────────────────────────────────

class _StoreList extends StatelessWidget {
  final List<_CategoryStore> stores;
  final _CategorySort sort;
  final String title;
  final List<String> picked;
  final DateTime now;
  final ValueChanged<_CategoryStore> onPick;
  final VoidCallback onReset;

  const _StoreList({
    required this.stores,
    required this.sort,
    required this.title,
    required this.picked,
    required this.now,
    required this.onPick,
    required this.onReset,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(
          title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: AgoraTokens.localized(context, AgoraTokens.title17)
              .copyWith(color: colorScheme.onSurface),
        ),
        if (sort != _CategorySort.place) ...<Widget>[
          const SizedBox(height: 2),
          Text(
            l10n.categoryPageSortNote,
            style: AgoraTokens.localized(context, AgoraTokens.label115)
                .copyWith(color: colorScheme.onSurfaceVariant),
          ),
        ],
        const SizedBox(height: AgoraTokens.s10),
        if (stores.isEmpty)
          EmptyStateWidget(
            icon: Icons.storefront_outlined,
            title: l10n.categoryPageNoMatch,
            message: l10n.rankedGridEmptyBodyCategory,
            actionLabel: l10n.rankedGridResetFilters,
            onAction: onReset,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 32),
          )
        else
          for (var i = 0; i < stores.length; i++) ...<Widget>[
            if (i > 0) const SizedBox(height: AgoraTokens.s10),
            _StoreRow(
              store: stores[i],
              now: now,
              picked: picked.contains(stores[i].storeId),
              onPick: () => onPick(stores[i]),
            ),
          ],
      ],
    );
  }
}

class _StoreRow extends StatelessWidget {
  final _CategoryStore store;
  final DateTime now;
  final bool picked;
  final VoidCallback onPick;

  const _StoreRow({
    required this.store,
    required this.now,
    required this.picked,
    required this.onPick,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    final metaStyle = AgoraTokens.localized(context, AgoraTokens.label115)
        .copyWith(color: colorScheme.onSurfaceVariant);
    final hoursLine = _hoursText(context, store, now);
    final isOpen = store.hours?.statusAt(now)?.isOpen;
    final extra = <String>[
      if (hoursLine.isNotEmpty) hoursLine,
      if (store.distanceKm != null)
        l10n.rankedKmAway(localeDistance(context, store.distanceKm!)),
      // The area, as the store spells it, so the area filter can be read
      // off the rows.
      if (store.city.isNotEmpty) store.city,
      if (subTypeById(store.subType) != null)
        subTypeLabel(subTypeById(store.subType)!, l10n.deviceLanguage),
    ];

    return Container(
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AgoraTokens.r16),
        border: Border.all(
          color: picked ? colorScheme.primary : colorScheme.outlineVariant,
          width: picked ? 2 : 1,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(AgoraTokens.r16),
          onTap: () => _openStore(context, store.profileId),
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(8, 12, 4, 12),
            child: Row(
              children: <Widget>[
                _RankPlate(rank: store.rank),
                const SizedBox(width: 6),
                SizedBox(
                  width: 48,
                  height: 48,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(AgoraTokens.r11),
                    child: StorefrontFrontage(
                      imageUrl: store.imageUrl,
                      category: store.category,
                      iconSize: 20,
                    ),
                  ),
                ),
                const SizedBox(width: AgoraTokens.s10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        store.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AgoraTokens.localized(
                          context,
                          AgoraTokens.title15,
                        ).copyWith(color: colorScheme.onSurface),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _ratingLine(context, store),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: metaStyle,
                      ),
                      if (extra.isNotEmpty) ...<Widget>[
                        const SizedBox(height: 2),
                        Row(
                          children: <Widget>[
                            if (isOpen != null) ...<Widget>[
                              Container(
                                width: 7,
                                height: 7,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: movementInk(
                                    context,
                                    climbing: isOpen,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                            ],
                            Flexible(
                              child: Text(
                                extra.join(' · '),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: metaStyle,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                IconButton(
                  onPressed: onPick,
                  tooltip: l10n.categoryPageCompareStore(store.name),
                  isSelected: picked,
                  icon: Icon(
                    Icons.compare_arrows_rounded,
                    color: colorScheme.onSurfaceVariant,
                  ),
                  selectedIcon: Icon(
                    Icons.check_circle_rounded,
                    color: colorScheme.primary,
                  ),
                  constraints:
                      const BoxConstraints(minWidth: 44, minHeight: 44),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// "#3" in Western digits, or a dash in a plate of the same width for a store
/// not ranked yet, so names line up down the list.
class _RankPlate extends StatelessWidget {
  final int? rank;

  const _RankPlate({required this.rank});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return SizedBox(
      width: 36,
      child: Text(
        rank == null ? '–' : '#${latinInt(rank!)}',
        textAlign: TextAlign.center,
        maxLines: 1,
        style: rank == null
            ? AgoraTokens.label125.copyWith(color: colorScheme.onSurfaceVariant)
            : AgoraTokens.numerals(AgoraTokens.title15).copyWith(
                color: colorScheme.primary,
                fontWeight: FontWeight.w700,
              ),
      ),
    );
  }
}

// ── Compare ────────────────────────────────────────────────────────────────

class _CompareTray extends StatelessWidget {
  final List<_CategoryStore> picked;
  final ValueChanged<_CategoryStore> onRemove;
  final VoidCallback onClear;
  final VoidCallback? onCompare;

  const _CompareTray({
    required this.picked,
    required this.onRemove,
    required this.onClear,
    required this.onCompare,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;

    return Material(
      color: AgoraTokens.raisedSurfaceOn(context),
      child: Container(
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(color: AgoraTokens.hairlineOn(context)),
          ),
        ),
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1120),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[
                    for (final store in picked)
                      InputChip(
                        label: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 120),
                          child: Text(
                            store.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        onDeleted: () => onRemove(store),
                        deleteButtonTooltipMessage:
                            l10n.categoryPageCompareRemove(store.name),
                      ),
                    if (picked.length < _compareMax)
                      Text(
                        l10n.categoryPageCompareOneMore,
                        style: AgoraTokens.localized(
                          context,
                          AgoraTokens.label125,
                        ).copyWith(color: colorScheme.onSurfaceVariant),
                      ),
                  ],
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    TextButton(
                      onPressed: onClear,
                      style: TextButton.styleFrom(
                        minimumSize: const Size(44, 44),
                      ),
                      child: Text(l10n.categoryPageCompareClear),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      onPressed: onCompare,
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(44, 44),
                      ),
                      child: Text(l10n.categoryPageCompareTwo),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CompareTable extends StatelessWidget {
  final List<_CategoryStore> stores;
  final DateTime now;
  final bool hasLocation;

  const _CompareTable({
    required this.stores,
    required this.now,
    required this.hasLocation,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    final labelStyle = AgoraTokens.localized(context, AgoraTokens.label125)
        .copyWith(color: colorScheme.onSurfaceVariant);
    final valueStyle = AgoraTokens.localized(context, AgoraTokens.title15)
        .copyWith(color: colorScheme.onSurface);

    String place(_CategoryStore s) =>
        s.rank == null ? l10n.categoryPageNotRanked : '#${latinInt(s.rank!)}';
    String score(_CategoryStore s) =>
        s.score == null ? '–' : latinScore(s.score!);
    String rating(_CategoryStore s) =>
        s.reviewCount > 0 && s.rating > 0 ? latinScore(s.rating) : '–';
    String reviews(_CategoryStore s) => s.reviewCount <= 0
        ? l10n.noReviewsYet
        : l10n.rankedReviewCount(
            s.reviewCount, localeInt(context, s.reviewCount));
    String hours(_CategoryStore s) {
      final text = _hoursText(context, s, now);
      return text.isEmpty ? l10n.categoryPageHoursUnknown : text;
    }

    String distance(_CategoryStore s) {
      if (!hasLocation) return l10n.categoryPageLocationOff;
      if (s.distanceKm == null) return '–';
      return l10n.rankedKmAway(localeDistance(context, s.distanceKm!));
    }

    final labels = <String>[
      l10n.rankedSortPopularity,
      l10n.categoryPageScore,
      l10n.rankedSortRating,
      l10n.categoryPageReviews,
      l10n.nearMeOpenNowChip,
      l10n.categoryPageDistance,
    ];
    final readers = <String Function(_CategoryStore)>[
      place,
      score,
      rating,
      reviews,
      hours,
      distance,
    ];

    TableRow line(String label, List<String> values, {bool head = false}) {
      return TableRow(
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(color: AgoraTokens.hairlineOn(context)),
          ),
        ),
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Text(label, style: labelStyle),
          ),
          for (final v in values)
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(8, 10, 0, 10),
              child: Text(
                v,
                maxLines: head ? 2 : 3,
                overflow: TextOverflow.ellipsis,
                style: valueStyle,
              ),
            ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(
          l10n.categoryPageCompareTitle,
          style: AgoraTokens.localized(context, AgoraTokens.title20)
              .copyWith(color: colorScheme.onSurface),
        ),
        const SizedBox(height: AgoraTokens.s14),
        Table(
          columnWidths: const <int, TableColumnWidth>{
            0: FlexColumnWidth(0.8),
            1: FlexColumnWidth(),
            2: FlexColumnWidth(),
          },
          children: <TableRow>[
            line('', stores.map((s) => s.name).toList(), head: true),
            for (var i = 0; i < labels.length; i++)
              line(labels[i], stores.map(readers[i]).toList()),
          ],
        ),
        const SizedBox(height: AgoraTokens.s14),
        Text(
          l10n.categoryPageCompareNote,
          style: AgoraTokens.localized(context, AgoraTokens.body13)
              .copyWith(color: colorScheme.onSurfaceVariant),
        ),
      ],
    );
  }
}

// ── Data ───────────────────────────────────────────────────────────────────

class _CategoryStore {
  final String storeId;
  final String profileId;
  final String name;
  final String category;
  final String imageUrl;

  /// Place on this category's board, or null when the store is not on it.
  final int? rank;

  /// The ranking score from the same row, or null when not ranked.
  final double? score;
  final double rating;
  final int reviewCount;
  final OpeningHours? hours;
  final String workingHours;
  final double? distanceKm;

  /// `stores.city` as the store wrote it, trimmed; '' when not set.
  final String city;

  /// `stores.sub_type` (an id such as 'pets.vets'), or null when the store
  /// has none or the column does not exist yet.
  final String? subType;

  const _CategoryStore({
    required this.storeId,
    required this.profileId,
    required this.name,
    required this.category,
    required this.imageUrl,
    required this.rank,
    required this.score,
    required this.rating,
    required this.reviewCount,
    required this.hours,
    required this.workingHours,
    required this.distanceKm,
    required this.city,
    required this.subType,
  });
}

/// One area on offer: the folded grouping key, the commonest spelling among
/// its stores (first seen wins a tie), and how many stores carry it.
class _Area {
  final String key;
  final String label;
  final int count;

  const _Area({required this.key, required this.label, required this.count});
}

/// The key an area is grouped and matched on: `foldForSearch` lower-cases,
/// collapses and trims whitespace, and folds Arabic letter variants, so
/// "Maadi", " maadi " and "MAADI" are one area, as are hamza/ta marbuta
/// spellings of one Arabic name.
String _areaKeyOf(String city) => foldForSearch(city.trim());

/// The distinct areas named by [stores], commonest first, then by label.
/// Stores without a city offer none.
List<_Area> _areasOf(List<_CategoryStore> stores) {
  final counts = <String, int>{};
  final spellings = <String, Map<String, int>>{};
  final order = <String>[];
  for (final store in stores) {
    final key = _areaKeyOf(store.city);
    if (key.isEmpty) continue;
    if (!counts.containsKey(key)) order.add(key);
    counts[key] = (counts[key] ?? 0) + 1;
    final bySpelling = spellings.putIfAbsent(key, () => <String, int>{});
    bySpelling[store.city] = (bySpelling[store.city] ?? 0) + 1;
  }
  final areas = <_Area>[
    for (final key in order)
      _Area(
        key: key,
        label: _commonestSpelling(spellings[key]!),
        count: counts[key]!,
      ),
  ];
  areas.sort((a, b) {
    final byCount = b.count.compareTo(a.count);
    return byCount != 0 ? byCount : a.label.compareTo(b.label);
  });
  return areas;
}

/// The most used spelling; a map keeps insertion order, so a strict `>`
/// leaves the first one seen ahead on a tie.
String _commonestSpelling(Map<String, int> spellings) {
  var best = '';
  var bestCount = 0;
  spellings.forEach((spelling, count) {
    if (count > bestCount) {
      best = spelling;
      bestCount = count;
    }
  });
  return best;
}

List<_CategoryStore> _prepare({
  required AppLocalizations l10n,
  required List<Map<String, dynamic>> rows,
  required List<RankedStoreWithMovement> ranking,
  required double? userLat,
  required double? userLng,
}) {
  final byId = <String, RankedStoreWithMovement>{
    for (final item in ranking) item.id: item,
  };
  final seen = <String>{};
  final result = <_CategoryStore>[];
  for (final row in rows) {
    final storeId = _text(row['id'] ?? row['storeId']);
    if (storeId.isEmpty || !seen.add(storeId)) continue;
    final ranked = byId[storeId];
    final isRanked = ranked != null && ranked.currentRank > 0;
    final lat = _double(row['latitude']);
    final lng = _double(row['longitude']);
    final distance = userLat != null &&
            userLng != null &&
            lat != null &&
            lng != null &&
            !(lat == 0 && lng == 0)
        ? calculateDistanceKm(lat, lng, userLat, userLng)
        : null;

    result.add(
      _CategoryStore(
        storeId: storeId,
        // `owner_id` can be '' rather than null (see stores_grid.dart), so the
        // first non-empty value is taken, falling back to the store id.
        profileId: _firstNonEmpty(<dynamic>[
          row['owner_id'],
          row['ownerId'],
          storeId,
        ]),
        name: CommerceFallbacks.storeName(
          _text(row['business_name'] ??
              row['businessName'] ??
              row['store_name'] ??
              row['name']),
          localizations: l10n,
        ),
        category: _text(row['category'] ?? row['categories']),
        imageUrl: resolveMediaUrl(
          row['photo_url'] ?? row['photoUrl'] ?? row['logo'],
          bucketCandidates: storeImageBuckets,
        ),
        rank: isRanked ? ranked.currentRank : null,
        score: isRanked ? ranked.rankingScore : null,
        rating: ranked?.averageRating ??
            _double(row['rating'] ?? row['averageRating']) ??
            0,
        reviewCount: ranked?.reviewCount ??
            _int(row['review_count'] ?? row['reviewCount']),
        hours: OpeningHours.tryParse(row['opening_hours']),
        workingHours: _text(row['working_hours'] ?? row['workingHours']),
        distanceKm: distance,
        // `_browsingRow` is `StoreModel.toMap`, which carries `city`. Not the
        // street address: that would offer one "area" per store.
        subType: _text(row['sub_type']).isEmpty ? null : _text(row['sub_type']),
        city: _text(row['city']).replaceAll(RegExp(r'\s+'), ' '),
      ),
    );
  }
  return result;
}

int _compare(_CategoryStore a, _CategoryStore b, _CategorySort sort) {
  switch (sort) {
    case _CategorySort.place:
      return _byPlace(a, b);
    case _CategorySort.nearest:
      final byDistance = (a.distanceKm ?? double.infinity)
          .compareTo(b.distanceKm ?? double.infinity);
      return byDistance != 0 ? byDistance : _byPlace(a, b);
    case _CategorySort.rating:
      final byRating = b.rating.compareTo(a.rating);
      if (byRating != 0) return byRating;
      final byReviews = b.reviewCount.compareTo(a.reviewCount);
      return byReviews != 0 ? byReviews : _byPlace(a, b);
  }
}

/// Ranked stores in place order, then the unranked ones by reviews and name.
int _byPlace(_CategoryStore a, _CategoryStore b) {
  if (a.rank != null && b.rank != null) return a.rank!.compareTo(b.rank!);
  if (a.rank != null) return -1;
  if (b.rank != null) return 1;
  final byReviews = b.reviewCount.compareTo(a.reviewCount);
  return byReviews != 0 ? byReviews : a.name.compareTo(b.name);
}

/// "Score 4.3 · 4.5 · 12 reviews", "Not ranked yet · 3 reviews", or
/// "Not ranked yet · No reviews yet".
String _ratingLine(BuildContext context, _CategoryStore store) {
  final l10n = AppLocalizations.of(context)!;
  final parts = <String>[
    if (store.score != null)
      l10n.categoryPageScoreValue(latinScore(store.score!))
    else
      l10n.categoryPageNotRanked,
    if (store.reviewCount > 0 && store.rating > 0) latinScore(store.rating),
    if (store.reviewCount > 0)
      l10n.rankedReviewCount(
          store.reviewCount, localeInt(context, store.reviewCount))
    else
      l10n.noReviewsYet,
  ];
  return parts.join(' · ');
}

/// The opening sentence from structured hours, else `working_hours` verbatim,
/// else ''.
String _hoursText(BuildContext context, _CategoryStore store, DateTime now) {
  final structured = openingHoursStatusText(context, store.hours, now: now);
  if (structured != null) return structured;
  return store.workingHours;
}

void _openStore(BuildContext context, String profileId) {
  if (profileId.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(AppLocalizations.of(context)!.storeUnavailable),
        behavior: SnackBarBehavior.floating,
      ),
    );
    return;
  }
  context.pushNamed(
    'profile_direct',
    pathParameters: <String, String>{'userId': profileId},
  );
}

String _text(dynamic value) => value?.toString().trim() ?? '';

String _firstNonEmpty(List<dynamic> values) {
  for (final value in values) {
    final text = _text(value);
    if (text.isNotEmpty) return text;
  }
  return '';
}

double? _double(dynamic value) {
  if (value is num) return value.toDouble();
  return double.tryParse(value?.toString() ?? '');
}

int _int(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? 0;
}
