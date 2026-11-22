// DIRECTION CONTRACT — Ranked, desktop (spec 3a)
//
// THESIS: Same board as 1a, not a wider one. "The board keeps the content
//   column and the width goes to a decision column" — desktop does not get
//   bigger cards, it gets a second column answering what the board raises:
//   what is moving, how a store earns its place, and what moved this month.
// OWN-WORLD: Everything comes off `AgoraTokens`. The hero's signage band is
//   navy in both themes; the panels around it follow the theme, which is what
//   makes the shopfront read as the object and the rail as the commentary.
// STORY: A visitor lands with no target, sees who is winning *and* why in one
//   viewport, checks that the formula is not pay-to-play, and opens a shop.
// HONESTY: Every panel is fed from the same `rankingStreamProvider` emission
//   the ladder renders, so no two surfaces here can disagree. Where the spec
//   asks for a window the data has not got — "last hour" — the panel names
//   the window it actually has. See `ranked_desktop_rail.dart`.
//   That holds for the board and rail. The "Every store" grid below them is a
//   second source (`browsingStoresProvider`), and it is the only surface the
//   masthead's sort and service controls act on — it says so in its header.
//
// WIDTHS THIS WAS BUILT AGAINST
//   Spine  = min(width − 2×32, 1376), centred.
//   Split  = content flex + 376 fixed, gap 28 — taken only when the spine can
//            still leave the content column 600. That is spine ≥ 1004, i.e. a
//            viewport of 1068 and up.
//   1440 (the canvas): spine 1376 → content 972, rail 376. The hero runs
//        horizontal (972 ≫ 560) with a 300 frontage and a 672 band.
//   1068 (split floor): spine 1004 → content 600, rail 376. Hero still
//        horizontal; band 300, and its stat tiles wrap to two lines.
//   900 (the `webBreakpoint`, where this composition first engages): spine
//        836 < 1004, so the rail drops below the board and the content column
//        takes the whole 836. This is the case the two-column arithmetic
//        cannot serve — 836 − 404 = 432 would leave a 300 frontage 132px of
//        band — and it is why the split is gated on its own width rather than
//        on `AgoraTokens.isWeb` alone.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../Widgets/design_tokens.dart';
import '../../../../helpers/change_notifiiers.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../providers/realtime_ranking_providers.dart';
import '../category_page.dart' show CategoryPageLink;
import '../category_theme.dart';
import '../components/ranked_formatting.dart';
import '../components/stores_grid.dart';
import '../discover_providers.dart';
import 'ranked_desktop_hero.dart';
import 'ranked_desktop_kit.dart';
import 'ranked_desktop_ladder.dart';
import 'ranked_desktop_rail.dart';

/// The narrowest content column the two-column split will accept. Below it the
/// hero cannot hold a 300px frontage beside a readable band, so the rail drops
/// underneath the board instead of squeezing it.
const double _minContentColumn = 600;

/// The spec's split: "board flex + 376 fixed, gap 28".
const double _splitCost = AgoraTokens.webSideColumn376 + AgoraTokens.webColumnGapMax;

class RankedDesktopPage extends ConsumerWidget {
  const RankedDesktopPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final category = ref.watch(selectedDiscoverCategoryProvider);
    final rankingAsync = ref.watch(rankingStreamProvider(category));
    final delivery = ref.watch(deliveryFeeNotifierProvider);


    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            // Written out rather than `clamp`, which returns `num` and would
            // not satisfy `BoxConstraints.maxWidth`.
            final double available =
                constraints.maxWidth - AgoraTokens.webContentInset * 2;
            final double spine = available <= 0
                ? 0
                : (available > AgoraTokens.webSpineMax
                    ? AgoraTokens.webSpineMax
                    : available);
            final bool split = spine >= _minContentColumn + _splitCost;

            return SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.symmetric(
                horizontal: AgoraTokens.webContentInset,
                vertical: AgoraTokens.s26,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: spine),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      const _DesktopMasthead(),
                      const SizedBox(height: AgoraTokens.s18),
                      const _DesktopCategoryPills(),
                      const SizedBox(height: AgoraTokens.s26),
                      rankingAsync.when(
                        loading: () => const _BoardSkeleton(),
                        // Retry invalidates the stream provider itself: the
                        // web shell keeps this tab mounted, so a failed
                        // autoDispose member is never recreated on its own.
                        error: (_, __) => _BoardMessage(
                          title: AppLocalizations.of(context)!
                              .rankedBoardUnavailable,
                          body: AppLocalizations.of(context)!
                              .rankedBoardUnavailableBody,
                          retryLabel: AppLocalizations.of(context)!.retry,
                          onRetry: () =>
                              ref.invalidate(rankingStreamProvider(category)),
                        ),
                        data: (stores) {
                          if (stores.isEmpty) {
                            return _BoardMessage(
                              title: AppLocalizations.of(context)!
                                  .rankedBoardEmptyTitle,
                              body: AppLocalizations.of(context)!
                                  .rankedBoardEmptyBody,
                            );
                          }

                          final board = _BoardColumn(
                            stores: stores,
                            distanceKm:
                                storeDistanceKm(stores.first, delivery),
                          );
                          final rail = RankedDesktopRail(
                            stores: stores,
                            category: category,
                          );

                          if (!split) {
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: <Widget>[
                                board,
                                const SizedBox(height: AgoraTokens.s26),
                                rail,
                              ],
                            );
                          }

                          return Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Expanded(child: board),
                              const SizedBox(
                                width: AgoraTokens.webColumnGapMax,
                              ),
                              SizedBox(
                                width: AgoraTokens.webSideColumn376,
                                child: rail,
                              ),
                            ],
                          );
                        },
                      ),
                      // "Every store": the list the masthead's sort and service
                      // controls act on. It sits below board *and* rail, across
                      // the full spine, and is independent of the ranking's
                      // loading/empty state — it has its own query
                      // (`browsingStoresProvider`). The board above is never
                      // re-sorted. Header sort button off (null callback): the
                      // masthead already carries both controls.
                      const SizedBox(height: AgoraTokens.s26 * 2),
                      // One category picked: its list lives on the category
                      // page, so the board links there instead.
                      if (normalizeDiscoverCategory(category) == 'All')
                        DiscoverStoresGrid(
                          horizontalPadding: 0,
                          scopeNote: AppLocalizations.of(context)!
                              .rankedDeskGridScopeNote,
                        )
                      else
                        CategoryPageLink(
                          category: category,
                          horizontalPadding: 0,
                        ),
                      const SizedBox(height: AgoraTokens.s26),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// The hero and the ladder chasing it — one watch of the ranking feeds both,
/// so they cannot disagree about who is where.
class _BoardColumn extends StatelessWidget {
  final List<RankedStoreWithMovement> stores;
  final double? distanceKm;

  const _BoardColumn({required this.stores, required this.distanceKm});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        RankedDesktopHero(store: stores.first, distanceKm: distanceKm),
        const SizedBox(height: AgoraTokens.s26),
        RankedDesktopLadder(
          chasers: stores.skip(1).toList(growable: false),
          totalRanked: stores.length,
        ),
      ],
    );
  }
}

/// Live eyebrow, the board's own title, what earns a place on it, and the two
/// controls the spec puts on the same line ("Sort: Popularity · All services").
///
/// On mobile those live behind a filter sheet because a 424 frame has no room
/// for them. Desktop has the room, so they are on the page — which is what the
/// spec means by putting them in the masthead rather than behind an icon.
class _DesktopMasthead extends ConsumerWidget {

  const _DesktopMasthead();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;
    final isArabic = AgoraTokens.isArabic(context);

    // Negative tracking is a Latin device: Arabic is a connected script and
    // pulling the letters together damages the joins, so Arabic takes the
    // −2px size step alone.
    final titleStyle = isArabic
        ? AgoraTokens.arabic(AgoraTokens.displayWeb34)
        : AgoraTokens.displayWeb34.copyWith(letterSpacing: -1);

    return Wrap(
      // A Wrap, not a Row: at the narrow end of desktop the controls drop under
      // the title instead of crushing it, and neither side can overflow.
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: AgoraTokens.s26,
      runSpacing: AgoraTokens.s14,
      children: <Widget>[
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 620),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Container(
                    width: 6,
                    height: 6,
                    decoration: const BoxDecoration(
                      color: AgoraTokens.accent,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 7),
                  Flexible(
                    child: Text(
                      isArabic
                          ? l10n.rankedUpdatingLive
                          : l10n.rankedUpdatingLive.toUpperCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AgoraTokens.localized(
                        context,
                        AgoraTokens.eyebrow10,
                      ).copyWith(color: AgoraTokens.accent),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AgoraTokens.s10),
              Text(
                l10n.rankedLiveTitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: titleStyle.copyWith(color: colorScheme.onSurface),
              ),
              const SizedBox(height: 6),
              Text(
                l10n.rankedEarnedByReviews,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AgoraTokens.localized(context, AgoraTokens.body135)
                    .copyWith(color: colorScheme.onSurfaceVariant),
              ),
            ],
          ),
        ),
        const _BoardControls(),
      ],
    );
  }
}

/// "Sort: Popularity" and "All services", both driving the same providers the
/// mobile filter sheet drives. They sort and filter the "Every store" grid
/// under the board; the board itself always stays in rank order.
class _BoardControls extends ConsumerWidget {
  const _BoardControls();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final sort = ref.watch(discoverSortOptionProvider);
    final service = ref.watch(discoverServiceFilterProvider);
    final delivery = ref.watch(deliveryFeeNotifierProvider);
    final hasLocationSignal =
        delivery.customerLat != 0 && delivery.customerLng != 0;

    // These act only on the "Every store" grid, which only "All" shows; a
    // picked category's filters live on its category page.
    if (normalizeDiscoverCategory(ref.watch(selectedDiscoverCategoryProvider)) !=
        'All') {
      return const SizedBox.shrink();
    }

    return Wrap(
      spacing: AgoraTokens.s10,
      runSpacing: AgoraTokens.s10,
      children: <Widget>[
        _MenuControl<DiscoverSortOption>(
          label: l10n.rankedSortLabel(sortOptionLabel(l10n, sort)),
          value: sort,
          // "Nearest" is only offered when there is a location signal to sort
          // by. Offering it without one is a control that cannot do what it
          // says.
          options: DiscoverSortOption.values
              .where((o) =>
                  o != DiscoverSortOption.nearest || hasLocationSignal)
              .toList(growable: false),
          labelOf: (o) => sortOptionLabel(l10n, o),
          onSelected: (o) =>
              ref.read(discoverSortOptionProvider.notifier).state = o,
        ),
        _MenuControl<DiscoverServiceFilter>(
          label: serviceFilterLabel(l10n, service),
          value: service,
          options: DiscoverServiceFilter.values,
          labelOf: (o) => serviceFilterLabel(l10n, o),
          onSelected: (o) =>
              ref.read(discoverServiceFilterProvider.notifier).state = o,
        ),
      ],
    );
  }
}

class _MenuControl<T> extends StatelessWidget {
  final String label;
  final T value;
  final List<T> options;
  final String Function(T) labelOf;
  final ValueChanged<T> onSelected;

  const _MenuControl({
    required this.label,
    required this.value,
    required this.options,
    required this.labelOf,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return PopupMenuButton<T>(
      initialValue: value,
      onSelected: onSelected,
      tooltip: label,
      position: PopupMenuPosition.under,
      itemBuilder: (context) => <PopupMenuEntry<T>>[
        for (final option in options)
          PopupMenuItem<T>(
            value: option,
            child: Text(
              labelOf(option),
              style: AgoraTokens.localized(context, AgoraTokens.body135),
            ),
          ),
      ],
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AgoraTokens.r12),
      ),
      child: Container(
        // The spec's web control height, 38.
        constraints: const BoxConstraints(
          minHeight: AgoraTokens.searchFieldWeb,
        ),
        padding: const EdgeInsetsDirectional.fromSTEB(14, 8, 10, 8),
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainerHighest.withOpacity(0.5),
          borderRadius: BorderRadius.circular(AgoraTokens.r11),
          border: Border.all(color: AgoraTokens.hairlineOn(context)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AgoraTokens.localized(context, AgoraTokens.label125)
                    .copyWith(color: colorScheme.onSurface),
              ),
            ),
            const SizedBox(width: 6),
            Icon(
              Icons.expand_more_rounded,
              size: AgoraTokens.icon17,
              color: colorScheme.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }
}

/// The category strip. On mobile it scrolls horizontally and pins; desktop has
/// the width to wrap it, so it does neither — a strip that needs scrolling at
/// 1376 would be a mobile control wearing a desktop page.
class _DesktopCategoryPills extends ConsumerWidget {
  const _DesktopCategoryPills();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;
    final selected = ref.watch(selectedDiscoverCategoryProvider);

    return Wrap(
      spacing: 7,
      runSpacing: 7,
      children: <Widget>[
        for (final category in discoverCategoryThemes)
          Material(
            // A filled accent pill carries navy content, never white.
            color: selected == category.key
                ? AgoraTokens.accent
                : colorScheme.surfaceContainerHighest.withOpacity(0.5),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AgoraTokens.r9),
              side: BorderSide(
                color: selected == category.key
                    ? AgoraTokens.accent
                    : AgoraTokens.hairlineOn(context),
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: selected == category.key
                  ? null
                  : () => ref.read(rankedCategoryProvider.notifier).state =
                      category.key,
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                child: Text(
                  // Label only. `category.key` is what the tap writes.
                  localizedCategoryTitle(l10n, category.key),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AgoraTokens.localized(context, AgoraTokens.label125)
                      .copyWith(
                    color: selected == category.key
                        ? AgoraTokens.onAccent
                        : colorScheme.onSurfaceVariant,
                    fontWeight: selected == category.key
                        ? FontWeight.w700
                        : FontWeight.w500,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Localised names for the two board controls. These were English literals in
/// `discover_page.dart`'s filter sheet; the desktop masthead puts them on the
/// page, where an untranslated string is a good deal more visible.
String sortOptionLabel(AppLocalizations l10n, DiscoverSortOption option) {
  switch (option) {
    case DiscoverSortOption.popularity:
      return l10n.rankedSortPopularity;
    case DiscoverSortOption.rating:
      return l10n.rankedSortRating;
    case DiscoverSortOption.newest:
      return l10n.rankedSortNewest;
    case DiscoverSortOption.nearest:
      return l10n.rankedSortNearest;
  }
}

String serviceFilterLabel(
  AppLocalizations l10n,
  DiscoverServiceFilter option,
) {
  switch (option) {
    case DiscoverServiceFilter.all:
      return l10n.rankedServiceAll;
    case DiscoverServiceFilter.delivery:
      return l10n.rankedServiceDelivery;
    case DiscoverServiceFilter.inStore:
      return l10n.rankedServiceInStore;
  }
}

class _BoardMessage extends StatelessWidget {
  final String title;
  final String body;

  /// Both set, or both null. Null renders no button (the empty board).
  final String? retryLabel;
  final VoidCallback? onRetry;

  const _BoardMessage({
    required this.title,
    required this.body,
    this.retryLabel,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return RankedPanel(
      title: title,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            body,
            style: AgoraTokens.localized(context, AgoraTokens.body135)
                .copyWith(color: colorScheme.onSurfaceVariant),
          ),
          if (onRetry != null && retryLabel != null) ...<Widget>[
            const SizedBox(height: AgoraTokens.s14),
            OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: Text(
                retryLabel!,
                style: AgoraTokens.localized(context, AgoraTokens.label125),
              ),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, AgoraTokens.searchFieldWeb),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// The board's shape while the first frame of the stream is in flight: the
/// hero's box, then three ladder rows. Same geometry as the real thing, so
/// nothing jumps when the data lands.
class _BoardSkeleton extends StatelessWidget {
  const _BoardSkeleton();

  @override
  Widget build(BuildContext context) {
    final block =
        Theme.of(context).colorScheme.surfaceContainerHighest.withOpacity(0.6);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Container(
          height: AgoraTokens.heroFrontageWebMin,
          decoration: BoxDecoration(
            color: block,
            borderRadius: BorderRadius.circular(AgoraTokens.r20),
          ),
        ),
        const SizedBox(height: AgoraTokens.s26),
        for (var i = 0; i < 3; i++)
          Padding(
            padding: const EdgeInsets.symmetric(
              vertical: AgoraTokens.listRowPadSheet,
            ),
            child: Row(
              children: <Widget>[
                Container(
                  width: AgoraTokens.logoTile48,
                  height: AgoraTokens.logoTile48,
                  decoration: BoxDecoration(
                    color: block,
                    borderRadius: BorderRadius.circular(AgoraTokens.r12),
                  ),
                ),
                const SizedBox(width: AgoraTokens.s14),
                Expanded(
                  child: Container(
                    height: 14,
                    decoration: BoxDecoration(
                      color: block,
                      borderRadius: BorderRadius.circular(AgoraTokens.r5),
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
