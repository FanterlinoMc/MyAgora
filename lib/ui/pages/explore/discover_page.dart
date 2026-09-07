// DIRECTION CONTRACT — Explore / Market Street
//
// THESIS: Stores are shopfronts on a street, not rows in a database. Refuses
//   the category default this page shipped before: a podium, then a ladder,
//   then two near-identical card grids saying the same thing three times.
// OWN-WORLD: MyAgoraz brand blue #0185cc and navy #0D2136; per-category colour
//   used once per tile, as a solid signage band under the store's own frontage
//   image; hairline borders, no shadows, 16px corners, one divider weight.
// STORY: The visitor arrives with no target, sees which local shops are
//   winning right now, and opens one they had not heard of.
// FIRST VIEWPORT: Title and search, the category strip, the category summary,
//   then the ranked street — a horizontal run of storefronts in rank order,
//   each with its rank hung off the top of its frontage. Mobile shows one and
//   a half tiles so the next shop is visibly there; desktop shows a run.
//   Primary action is tapping a storefront.
// FORM: Market Street, position 5 of 7 on the resonance list, dealt as the
//   lead of re-roll round 1. Seed key myagora01, --scope surface --mode operate.
// FINISH: unreviewed and undocumented is unfinished; this build ends with the
//   finish review, the verdict, DESIGN.md, and every shipping raster carrying
//   its provenance.
//   DISCHARGED: reviewed against this contract in light and dark; documented in
//   .impeccable/surfaces/lib-ui-pages-explore-discover-page-dart.md. DESIGN.md
//   is deliberately NOT written — this is one surface inside the inherited
//   MyAgoraz world, not a replacement world, and an extension does not get to
//   rewrite the system rulebook. No rasters were generated, so none to stamp.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../helpers/change_notifiiers.dart';
import '../../../providers/realtime_ranking_providers.dart';
import 'category_theme.dart';
import 'components/category_header.dart';
import 'components/category_pills.dart';
import 'components/monthly_movers_section.dart';
import 'components/storefront.dart';
import 'components/stores_grid.dart';
import 'discover_providers.dart';

class DiscoverPage extends ConsumerWidget {
  const DiscoverPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final compactHeader = MediaQuery.of(context).size.width < 720;
    final category = ref.watch(selectedDiscoverCategoryProvider);
    final categoryTheme = ref.watch(categoryThemeProvider(category));
    final storesAsync = ref.watch(browsingStoresProvider(category));
    final rankingsAsync = ref.watch(rankingStreamProvider(category));
    final sort = ref.watch(discoverSortOptionProvider);
    final serviceFilter = ref.watch(discoverServiceFilterProvider);
    final delivery = ref.watch(deliveryFeeNotifierProvider);
    final hasLocationSignal =
        delivery.customerLat != 0 && delivery.customerLng != 0;

    final storeCount = storesAsync.maybeWhen(
      data: (stores) => stores.length,
      orElse: () => 0,
    );
    final topStoreName = rankingsAsync.maybeWhen(
      data: (stores) => stores.isEmpty ? null : stores.first.name,
      orElse: () => null,
    );

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.background,
      // The page sits on a flat themed surface. It previously carried three
      // blurred colour orbs behind the content, which tinted every card
      // unevenly and fought the solid palette.
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: <Widget>[
          SliverAppBar(
            automaticallyImplyLeading: false,
            pinned: true,
            floating: false,
            toolbarHeight: compactHeader ? 64 : 70,
            elevation: 0,
            backgroundColor: Theme.of(context).colorScheme.background,
            expandedHeight: compactHeader ? 76 : 86,
            flexibleSpace: FlexibleSpaceBar(
              expandedTitleScale: 1,
              titlePadding: EdgeInsetsDirectional.only(
                start: 20,
                end: 104,
                bottom: compactHeader ? 12 : 14,
              ),
              title: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'Explore',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: (compactHeader
                            ? Theme.of(context).textTheme.titleLarge
                            : Theme.of(context).textTheme.headlineSmall)
                        ?.copyWith(
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.4,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Find the best stores in seconds',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context)
                              .colorScheme
                              .onBackground
                              .withOpacity(0.66),
                          fontWeight: FontWeight.w600,
                          fontSize: 11.5,
                        ),
                  ),
                ],
              ),
            ),
            actions: <Widget>[
              IconButton(
                onPressed: () => context.push('/SearchScreen'),
                icon: const Icon(Icons.search_rounded),
                style: IconButton.styleFrom(
                  backgroundColor: Theme.of(context)
                      .colorScheme
                      .surfaceVariant
                      .withOpacity(0.5),
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                onPressed: () => _showDiscoveryControls(
                  context,
                  ref,
                  hasLocationSignal: hasLocationSignal,
                ),
                icon: const Icon(Icons.tune_rounded),
                style: IconButton.styleFrom(
                  backgroundColor: Theme.of(context)
                      .colorScheme
                      .surfaceVariant
                      .withOpacity(0.5),
                ),
              ),
              const SizedBox(width: 12),
            ],
          ),
          SliverPersistentHeader(
            pinned: true,
            delegate: _StickyCategoryHeaderDelegate(
              minExtentValue: 60,
              maxExtentValue: 60,
              child: const _StickyCategoryBar(),
            ),
          ),
          SliverToBoxAdapter(
            child: storesAsync.isLoading && topStoreName == null
                ? const DiscoverCategoryHeaderSkeleton()
                : DiscoverCategoryHeader(
                    theme: categoryTheme,
                    storeCount: storeCount,
                    // No "best first pick" row: the ranked street directly
                    // below opens with #1 as a shopfront, which says it
                    // better than a line of text repeating the name.
                    topStoreName: null,
                    sortLabel: _sortLabel(sort),
                    hasLocationSignal: hasLocationSignal,
                    onOpenFilters: () => _showDiscoveryControls(
                      context,
                      ref,
                      hasLocationSignal: hasLocationSignal,
                    ),
                  ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
              child: _ActiveControlsRow(
                serviceFilter: serviceFilter,
                hasLocationSignal: hasLocationSignal,
              ),
            ),
          ),
          // The ranked street leads: it is the live Top 10, rendered as
          // shopfronts with their rank hung off the frontage.
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(top: 14),
              child: RankedStreet(category: category),
            ),
          ),
          // Movement sits directly under the ranked street: it is a second
          // reading of the same leaderboard, so it belongs next to it rather
          // than below the browse grid.
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(top: 22),
              child: const MonthlyMoversSection(),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(top: 22, bottom: 32),
              child: const DiscoverStoresGrid(),
            ),
          ),
        ],
      ),
    );
  }

  void _showDiscoveryControls(
    BuildContext context,
    WidgetRef ref, {
    required bool hasLocationSignal,
  }) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetContext) {
        return Consumer(
          builder: (context, ref, _) {
            final sort = ref.watch(discoverSortOptionProvider);
            final serviceFilter = ref.watch(discoverServiceFilterProvider);

            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Center(
                      child: Container(
                        width: 56,
                        height: 5,
                        decoration: BoxDecoration(
                          color: Theme.of(context)
                              .colorScheme
                              .outline
                              .withOpacity(0.24),
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      'Sort & filters',
                      style:
                          Theme.of(context).textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.w900,
                              ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Keep discovery lightweight, fast, and easier to compare.',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: Theme.of(context)
                                .colorScheme
                                .onSurface
                                .withOpacity(0.7),
                          ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Sort by',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: DiscoverSortOption.values
                          .where((option) =>
                              option != DiscoverSortOption.nearest ||
                              hasLocationSignal)
                          .map((option) {
                        return _ControlChip(
                          label: _sortLabel(option),
                          selected: option == sort,
                          onTap: () => ref
                              .read(discoverSortOptionProvider.notifier)
                              .state = option,
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Service type',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: DiscoverServiceFilter.values.map((option) {
                        return _ControlChip(
                          label: _serviceFilterLabel(option),
                          selected: option == serviceFilter,
                          onTap: () => ref
                              .read(discoverServiceFilterProvider.notifier)
                              .state = option,
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 24),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () {
                              ref
                                  .read(discoverSortOptionProvider.notifier)
                                  .state = DiscoverSortOption.popularity;
                              ref
                                  .read(discoverServiceFilterProvider.notifier)
                                  .state = DiscoverServiceFilter.all;
                            },
                            child: const Text('Reset'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: FilledButton(
                            onPressed: () => Navigator.of(sheetContext).pop(),
                            child: const Text('Done'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _StickyCategoryBar extends StatelessWidget {
  const _StickyCategoryBar();

  @override
  Widget build(BuildContext context) {
    // Solid, not a translucent blur band: the pills need to read clearly
    // against whatever scrolls under them. 46px pills + 2x7 padding = 60,
    // matching the sliver's fixed extent.
    return Container(
      color: Theme.of(context).colorScheme.background,
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: const CategoryPills(),
    );
  }
}

class _ActiveControlsRow extends StatelessWidget {
  final DiscoverServiceFilter serviceFilter;
  final bool hasLocationSignal;

  const _ActiveControlsRow({
    required this.serviceFilter,
    required this.hasLocationSignal,
  });

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.of(context).size.width < 420;

    // This row reports only state the user has actively turned on. The sort is
    // already shown in the header, and repeating it here meant the default view
    // opened with two chips restating the same thing.
    final chips = <String>[
      if (serviceFilter != DiscoverServiceFilter.all)
        compact
            ? _serviceFilterLabel(serviceFilter)
            : 'Mode: ${_serviceFilterLabel(serviceFilter)}',
      if (hasLocationSignal && !compact) 'Nearby relevance active',
    ];

    if (chips.isEmpty) {
      return const SizedBox.shrink();
    }

    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: chips.map((label) {
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface.withOpacity(0.8),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: Theme.of(context).colorScheme.outline.withOpacity(0.14),
            ),
          ),
          child: Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color:
                      Theme.of(context).colorScheme.onSurface.withOpacity(0.72),
                ),
          ),
        );
      }).toList(),
    );
  }
}

class _ControlChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _ControlChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: selected
                ? Theme.of(context).colorScheme.primary.withOpacity(0.14)
                : Theme.of(context)
                    .colorScheme
                    .surfaceVariant
                    .withOpacity(0.34),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: selected
                  ? Theme.of(context).colorScheme.primary.withOpacity(0.22)
                  : Theme.of(context).colorScheme.outline.withOpacity(0.14),
            ),
          ),
          child: Text(
            label,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: selected
                      ? Theme.of(context).colorScheme.primary
                      : Theme.of(context)
                          .colorScheme
                          .onSurface
                          .withOpacity(0.76),
                ),
          ),
        ),
      ),
    );
  }
}

class _StickyCategoryHeaderDelegate extends SliverPersistentHeaderDelegate {
  final double minExtentValue;
  final double maxExtentValue;
  final Widget child;

  const _StickyCategoryHeaderDelegate({
    required this.minExtentValue,
    required this.maxExtentValue,
    required this.child,
  });

  @override
  double get minExtent => minExtentValue;

  @override
  double get maxExtent => maxExtentValue;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return child;
  }

  @override
  bool shouldRebuild(covariant _StickyCategoryHeaderDelegate oldDelegate) {
    return minExtentValue != oldDelegate.minExtentValue ||
        maxExtentValue != oldDelegate.maxExtentValue ||
        child != oldDelegate.child;
  }
}

String _sortLabel(DiscoverSortOption option) {
  switch (option) {
    case DiscoverSortOption.popularity:
      return 'Popularity';
    case DiscoverSortOption.rating:
      return 'Rating';
    case DiscoverSortOption.newest:
      return 'Newest';
    case DiscoverSortOption.nearest:
      return 'Nearest';
  }
}

String _serviceFilterLabel(DiscoverServiceFilter option) {
  switch (option) {
    case DiscoverServiceFilter.all:
      return 'All';
    case DiscoverServiceFilter.delivery:
      return 'Delivery';
    case DiscoverServiceFilter.inStore:
      return 'In-store';
  }
}
