// DIRECTION CONTRACT — Ranked (spec 1a), the app's first tab
//
// THESIS: The ranking is the page. Stores are shopfronts on a street, not rows
//   in a database, and the store at the top gets rendered as a building: its
//   frontage fills the card and the rank is painted on it at 96/900.
// OWN-WORLD (redesign 2026-11-22, BRIEF Part 1d): colours by theme role —
//   paper page, white flat cards with a 1px outline-variant edge, plum
//   primary for the selected and the one primary action, category chips on
//   their own tints, rank pills instead of gold fills. No shadows, no
//   gradients.
// STORY: The visitor arrives with no target, sees who is winning right now and
//   how much that score is actually worth, and opens a shop they had not heard
//   of. Search is demoted to an icon because the ranking is the page.
// FIRST VIEWPORT (424 × 764): masthead, category strip, the #1 storefront,
//   then the ladder — rank, thumbnail, score bar, delta — so ten stores fit
//   without ten cards. Below the board, the "how ranking weighs reviews"
//   explainer; then the full store grid, with its own compact header,
//   continues below the fold.
//   Monthly movers sit behind `AppConfig.showMonthlyRankMovement` (off, M-15).
// HONESTY: Sparse data is the normal case here, not an edge case. Three stores
//   and some with no score is what this database holds, so "no movement" and
//   "still building trust" are the *default* renderings, and the section count
//   says "Top 3" when three is what there is.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../Widgets/design_tokens.dart';
import '../../../config/app_config.dart';
import '../../../helpers/change_notifiiers.dart';
import '../../../l10n/app_localizations.dart';
import '../../../providers/realtime_ranking_providers.dart';
import '../../reviews/earned_page.dart' show openEarned;
import 'category_page.dart';
import 'category_theme.dart' show normalizeDiscoverCategory;
import 'components/category_pills.dart';
import 'components/monthly_movers_section.dart';
import 'components/ranked_board.dart';
import 'components/ranked_formatting.dart';
import 'components/ranked_masthead.dart';
import 'components/stores_grid.dart';
import 'discover_providers.dart';
import 'web/ranked_desktop_page.dart';

class DiscoverPage extends ConsumerWidget {
  const DiscoverPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Screen 3a is the same board at desktop width: the content column is
    // kept and the width goes to a decision rail. It is a different
    // composition rather than a wider one, so it is a different widget —
    // everything below this line is 1a and is reached unchanged below 900.
    if (AgoraTokens.isWeb(context)) {
      return const RankedDesktopPage();
    }

    final category = ref.watch(selectedDiscoverCategoryProvider);
    final rankingsAsync = ref.watch(rankingStreamProvider(category));
    final serviceFilter = ref.watch(discoverServiceFilterProvider);
    final delivery = ref.watch(deliveryFeeNotifierProvider);
    final hasLocationSignal =
        delivery.customerLat != 0 && delivery.customerLng != 0;

    // The sticky strip and the pills inside it have to agree on one height, and
    // that height moves with the user's text scale.
    final pillsBandHeight = categoryPillsBandHeight(context);

    final isAllCategories = normalizeDiscoverCategory(category) == 'All';

    // The sheet's sort and service controls act on the "Every store" grid,
    // which only "All" still shows; with one category picked, the filter
    // icon goes to that category's page, where its filters live.
    void openControls() => isAllCategories
        ? _showDiscoveryControls(
            context,
            ref,
            hasLocationSignal: hasLocationSignal,
          )
        : openCategoryPage(context, category);

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.background,
      // The page sits on a flat themed surface. It previously carried three
      // blurred colour orbs behind the content, which tinted every card
      // unevenly and fought the solid palette.
      body: SafeArea(
        bottom: false,
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: <Widget>[
            // The masthead scrolls away; the category strip pins. The spec has
            // no app bar here — a title bar over a board that already names
            // itself is chrome for its own sake.
            SliverToBoxAdapter(
              child: RankedMasthead(
                onSearch: () => context.push('/SearchScreen'),
                onFilters: openControls,
              ),
            ),
            SliverPersistentHeader(
              pinned: true,
              delegate: _StickyCategoryHeaderDelegate(
                minExtentValue: pillsBandHeight,
                maxExtentValue: pillsBandHeight,
                child: const _StickyCategoryBar(),
              ),
            ),
            SliverToBoxAdapter(
              child: _ActiveControlsRow(
                serviceFilter: isAllCategories
                    ? serviceFilter
                    : DiscoverServiceFilter.all,
              ),
            ),
            // The board leads: #1 as a storefront, then the ladder chasing it.
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.only(top: AgoraTokens.s14),
                child: RankedBoard(category: category),
              ),
            ),
            // Spec 1b's explainer, adopted onto 1a by founder decision: why a
            // five-star store can sit below others. The desktop board (3a)
            // already says this in its rail; this is the phone's copy of it.
            // It carries its own top gap, so it takes no space when it hides.
            SliverToBoxAdapter(
              child: _WhyRankExplainer(category: category),
            ),
            // Month-over-month movement is a second reading of the same
            // leaderboard over a longer window than the board's live delta, so
            // it belongs next to it rather than below the browse grid.
            //
            // Off by founder decision M-15 (D-10c) until Phase 3 — see
            // `AppConfig.showMonthlyRankMovement`. Off drops the sliver and its
            // gap and never watches `monthlyMoversProvider`. The board's own
            // live deltas above are in-session movement and stay.
            if (AppConfig.showMonthlyRankMovement)
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.only(top: AgoraTokens.s26),
                  child: MonthlyMoversSection(),
                ),
              ),
            // Browse continues below the board. There used to be a category
            // card here: it repeated the pinned chips, its "Sort" button opened
            // the same sheet as the masthead's filter icon, and its pills
            // looked tappable but were not. The grid now carries a one-row
            // header of its own — title, count of what it shows, one sort
            // button onto that same sheet.
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.only(
                  top: AgoraTokens.s26,
                  bottom: 32,
                ),
                // One category picked: its list lives on the category page,
                // so the board links there instead of repeating it here.
                child: isAllCategories
                    ? DiscoverStoresGrid(onOpenControls: openControls)
                    : CategoryPageLink(category: category),
              ),
            ),
          ],
        ),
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
            final l10n = AppLocalizations.of(context)!;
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
                      l10n.rankedFiltersTooltip,
                      style:
                          Theme.of(context).textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.w900,
                              ),
                    ),
                    const SizedBox(height: 8),
                    // The masthead's filter icon opens this sheet over the
                    // board, but sort and service act only on "Every store"
                    // far below it (the board is never re-sorted). Without
                    // this line a pick closed onto an unchanged board and
                    // read as a control that does nothing.
                    Text(
                      l10n.rankedSheetScopeNote,
                      style: AgoraTokens.localized(context, AgoraTokens.body13)
                          .copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      l10n.sortBy,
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
                          label: sortOptionLabel(l10n, option),
                          selected: option == sort,
                          onTap: () => ref
                              .read(discoverSortOptionProvider.notifier)
                              .state = option,
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      l10n.rankedGridServiceType,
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
                          label: serviceFilterLabel(l10n, option),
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
                            child: Text(l10n.reset),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: FilledButton(
                            onPressed: () => Navigator.of(sheetContext).pop(),
                            child: Text(l10n.done),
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

/// Spec 1b: "explainer card pad 13/14 r12" — 13 vertical, 14 horizontal, the
/// same vertical/horizontal reading 2b's "pad 11/12" tiles take. A card's own
/// padding is screen-local, not a system rhythm, so it stays here.
const double _explainerPadVertical = 13;
const double _explainerPadHorizontal = AgoraTokens.s14;

/// Why a five-star store can rank below others — the rating weight saturates
/// around nine reviews (`RealtimeRankingService`'s log10 confidence term).
///
/// The spec heads this "Why a 5★ store can sit at #12". That "#12" is a rank
/// the board cannot source with three stores on it, so the heading is the one
/// 3a's rail already uses for the same sentence, and the body is that rail's
/// rating rule verbatim — the two boards say the same thing in the same words.
///
/// Renders nothing while the board has no ranked stores: the board shows its
/// own empty state then, and an explainer about rank beneath "no stores ranked
/// yet" would be two stacked messages about nothing. It watches the same
/// `rankingStreamProvider` family member the board does, so it adds no query.
class _WhyRankExplainer extends ConsumerWidget {
  final String category;

  const _WhyRankExplainer({required this.category});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hasRankedStores = ref.watch(rankingStreamProvider(category)).maybeWhen(
          data: (stores) => stores.isNotEmpty,
          orElse: () => false,
        );
    if (!hasRankedStores) return const SizedBox.shrink();

    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;

    // No fixed height and no `maxLines`: at a 320 frame the inner width is
    // about 256, and Arabic at a raised text scale wraps the heading and body
    // onto more lines — the card grows rather than clipping or overflowing.
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AgoraTokens.mobilePageInset,
        AgoraTokens.s26,
        AgoraTokens.mobilePageInset,
        0,
      ),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: _explainerPadHorizontal,
          vertical: _explainerPadVertical,
        ),
        decoration: BoxDecoration(
          // The redesign's quiet inset panel (`--surface-2`), flat, with
          // the 1px card edge.
          color: colorScheme.surfaceContainer,
          borderRadius: BorderRadius.circular(AgoraTokens.r12),
          border: Border.all(
            color: colorScheme.outlineVariant,
            width: AgoraTokens.hairlineWidth,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(
              l10n.rankedEarnsTitle,
              style: AgoraTokens.localized(context, AgoraTokens.title14)
                  .copyWith(color: colorScheme.onSurface),
            ),
            const SizedBox(height: 4),
            Text(
              l10n.rankedEarnsRating,
              style: AgoraTokens.localized(context, AgoraTokens.body13)
                  .copyWith(color: colorScheme.onSurfaceVariant),
            ),
            // The board's one way into the full explanation (ranking's
            // `earned_page.dart`); the rows open their stores instead.
            const SizedBox(height: 4),
            TextButton(
              onPressed: () => openEarned(context),
              style: TextButton.styleFrom(
                foregroundColor: colorScheme.primary,
                minimumSize: const Size(44, 44),
                padding: const EdgeInsets.symmetric(horizontal: 4),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Flexible(
                    child: Text(
                      l10n.homeHowEarnedLink,
                      style: AgoraTokens.localized(
                        context,
                        AgoraTokens.title14,
                      ).copyWith(color: colorScheme.primary),
                    ),
                  ),
                  const SizedBox(width: 2),
                  const Icon(Icons.chevron_right_rounded, size: 20),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StickyCategoryBar extends StatelessWidget {
  const _StickyCategoryBar();

  @override
  Widget build(BuildContext context) {
    // Solid, not a translucent blur band: the pills need to read clearly
    // against whatever scrolls under them. The padding is the spec's 7px row
    // gap, and `categoryPillsBandHeight` adds the same 7 twice to the pill
    // height to produce the sliver's extent — one source, two readers.
    return Container(
      color: Theme.of(context).colorScheme.background,
      padding: const EdgeInsets.symmetric(vertical: categoryPillsGap),
      child: const CategoryPills(),
    );
  }
}

/// Reports a service filter the shopper has actively turned on.
///
/// The sort is shown on the grid's own header, so it is not repeated here. A
/// "Nearby relevance active" chip used to appear whenever a location signal
/// existed; nothing on this page weights relevance by distance except the
/// explicit "Nearest" sort, so it described nothing true and is gone.
class _ActiveControlsRow extends StatelessWidget {
  final DiscoverServiceFilter serviceFilter;

  const _ActiveControlsRow({required this.serviceFilter});

  @override
  Widget build(BuildContext context) {
    // An empty row takes no space at all, padding included: the board should
    // start directly under the category strip when nothing is filtered.
    if (serviceFilter == DiscoverServiceFilter.all) {
      return const SizedBox.shrink();
    }

    final l10n = AppLocalizations.of(context)!;
    final label = serviceFilterLabel(l10n, serviceFilter);

    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AgoraTokens.mobilePageInset,
        AgoraTokens.s10,
        AgoraTokens.mobilePageInset,
        0,
      ),
      child: Wrap(
        spacing: 10,
        runSpacing: 10,
        children: <Widget>[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primaryContainer,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              label,
              style: AgoraTokens.localized(context, AgoraTokens.label125)
                  .copyWith(
                fontWeight: FontWeight.w600,
                color: Theme.of(context).colorScheme.onPrimaryContainer,
              ),
            ),
          ),
        ],
      ),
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
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          // The redesign's chip (`.ma-chip`): surface with a control edge;
          // selected is the primary tint with a primary edge and ink.
          decoration: BoxDecoration(
            color: selected
                ? Theme.of(context).colorScheme.primaryContainer
                : Theme.of(context).colorScheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: selected
                  ? Theme.of(context).colorScheme.primary
                  : Theme.of(context).colorScheme.outline,
            ),
          ),
          child: Text(
            label,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected
                      ? Theme.of(context).colorScheme.primary
                      : Theme.of(context).colorScheme.onSurface,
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
