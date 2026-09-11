import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../Widgets/design_tokens.dart';
import '../../../../Widgets/state_builders.dart';
import '../../../../helpers/error_mapper.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../systems/providers.dart';
import '../../explore/category_theme.dart';
import '../../explore/components/ranked_formatting.dart';
import '../../explore/components/storefront.dart';
import '../../explore/discover_providers.dart';
import '../near_me_controller.dart';
import '../near_me_data.dart';
import '../near_me_store_list.dart';
import 'near_me_desktop_data.dart';

/// The list rail of screen 4e: "List rail 452 w", on the start side of the
/// map (left in English, right in Arabic — the `Row` it sits in follows the
/// ambient direction, so nothing here names a side).
///
/// One scrollable for the whole rail, header included. At a raised text scale
/// on a short window the header alone can outgrow the rail's height, and a
/// fixed header over an `Expanded` list would overflow exactly then; as one
/// `CustomScrollView` it scrolls instead.

/// Spec 4e: "List cards pad 14 r16 gap 10". 14 is the open end of the list
/// row band ([AgoraTokens.listRowPadMax]); 10 is [AgoraTokens.s10].
const double _cardPad = AgoraTokens.listRowPadMax;

/// Chips keep 1e's "7×12 r999" shape; see `near_me_category_chips.dart`.
const double _chipPadV = 7;
const double _chipPadH = 12;

class NearMeDesktopRail extends ConsumerWidget {
  final TextEditingController searchController;
  final AsyncValue<List<NearMeStore>> storesAsync;

  /// The visible stores in rank order — the same list the mobile sheet shows.
  final List<NearMeStore> stores;
  final String? selectedStoreId;
  final String? leaderStoreId;
  final bool hasLocationSignal;
  final ValueChanged<NearMeStore> onTapStore;
  final VoidCallback onUseCurrentLocation;
  final VoidCallback onRetry;

  const NearMeDesktopRail({
    super.key,
    required this.searchController,
    required this.storesAsync,
    required this.stores,
    required this.selectedStoreId,
    required this.leaderStoreId,
    required this.hasLocationSignal,
    required this.onTapStore,
    required this.onUseCurrentLocation,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final sort = ref.watch(nearMeDesktopSortProvider);
    final ordered = sortNearMeDesktop(
      stores,
      sort,
      hasLocationSignal: hasLocationSignal,
    );
    final isSettling = storesAsync.isLoading && stores.isEmpty;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colorScheme.surface,
        // The rule sits on the rail's end edge, against the map, in either
        // direction.
        border: BorderDirectional(
          end: BorderSide(
            color: AgoraTokens.hairlineOn(context),
            width: AgoraTokens.hairlineWidth,
          ),
        ),
      ),
      child: CustomScrollView(
        slivers: <Widget>[
          SliverPadding(
            padding: const EdgeInsetsDirectional.fromSTEB(
              AgoraTokens.s18,
              AgoraTokens.s18,
              AgoraTokens.s18,
              AgoraTokens.s14,
            ),
            sliver: SliverToBoxAdapter(
              child: _RailHeader(
                searchController: searchController,
                count: stores.length,
                // The count is stated once there is a list to count: never
                // "0 stores" while the first load is in flight or has failed.
                showCount: stores.isNotEmpty ||
                    (!isSettling && storesAsync.error == null),
                hasLocationSignal: hasLocationSignal,
                hasLeader: leaderStoreId != null,
                onUseCurrentLocation: onUseCurrentLocation,
              ),
            ),
          ),
          if (ordered.isNotEmpty)
            SliverPadding(
              padding: const EdgeInsetsDirectional.fromSTEB(
                AgoraTokens.s18,
                0,
                AgoraTokens.s18,
                AgoraTokens.s18,
              ),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final store = ordered[index];
                    return Padding(
                      padding: EdgeInsets.only(
                        top: index == 0 ? 0 : AgoraTokens.s10,
                      ),
                      child: _RailCard(
                        store: store,
                        isSelected: store.id == selectedStoreId,
                        isLeader: store.id == leaderStoreId,
                        onTap: () => onTapStore(store),
                      ),
                    );
                  },
                  childCount: ordered.length,
                ),
              ),
            )
          else
            SliverToBoxAdapter(
              child: _RailStatus(storesAsync: storesAsync, onRetry: onRetry),
            ),
        ],
      ),
    );
  }
}

/// Loading, failed, or genuinely empty — the same three readings the mobile
/// sheet gives, so the two compositions cannot disagree about why a list is
/// short.
class _RailStatus extends StatelessWidget {
  final AsyncValue<List<NearMeStore>> storesAsync;
  final VoidCallback onRetry;

  const _RailStatus({required this.storesAsync, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final error = storesAsync.error;

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AgoraTokens.s18,
        vertical: AgoraTokens.s26,
      ),
      child: storesAsync.isLoading
          ? const Center(child: CircularProgressIndicator())
          : error != null
              ? ErrorRetryWidget(
                  message: ErrorMapper.mapFirebaseException(error),
                  onRetry: onRetry,
                )
              : Text(
                  l10n.rankedBoardEmptyBody,
                  textAlign: TextAlign.center,
                  style: AgoraTokens.localized(context, AgoraTokens.body135)
                      .copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
    );
  }
}

/// Search, the count, the location line, the sort, and the chips.
///
/// The spec's "24 stores near you / Within 2 km of Maadi, Cairo" is not
/// rendered as drawn. Nothing on this screen filters by a radius, so there is
/// no "2 km" to state; and the place name would need reverse geocoding, which
/// the web Maps key is denied (`REQUEST_DENIED`, see CLAUDE.md) — the same
/// trap as the fabricated Cairo map centre 1e deleted. What is left is the
/// count, which is the length of the list below it, and 1e's own line about
/// distances.
class _RailHeader extends StatelessWidget {
  final TextEditingController searchController;
  final int count;
  final bool showCount;
  final bool hasLocationSignal;
  final bool hasLeader;
  final VoidCallback onUseCurrentLocation;

  const _RailHeader({
    required this.searchController,
    required this.count,
    required this.showCount,
    required this.hasLocationSignal,
    required this.hasLeader,
    required this.onUseCurrentLocation,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;
    final isArabic = AgoraTokens.isArabic(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        // The spec draws this field in the top bar, which is shell chrome
        // (`tab.dart`) this screen does not own. It lives at the head of the
        // rail instead, driving the same debounced controller as 1e's field.
        _RailSearchField(controller: searchController),
        const SizedBox(height: AgoraTokens.s18),
        Text(
          isArabic
              ? l10n.nearMeSheetEyebrow
              : l10n.nearMeSheetEyebrow.toUpperCase(),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AgoraTokens.localized(context, AgoraTokens.eyebrow11)
              .copyWith(color: colorScheme.onSurfaceVariant),
        ),
        if (showCount) ...<Widget>[
          const SizedBox(height: 6),
          Text(
            l10n.nearMeStoreCount(count, localeInt(context, count)),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AgoraTokens.localized(context, AgoraTokens.title22)
                .copyWith(color: colorScheme.onSurface),
          ),
        ],
        const SizedBox(height: 6),
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: <Widget>[
            Expanded(
              child: hasLocationSignal
                  ? (hasLeader
                      ? Text(
                          l10n.nearMeLeaderLegend,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AgoraTokens.localized(
                            context,
                            AgoraTokens.footnote115,
                          ).copyWith(color: colorScheme.onSurfaceVariant),
                        )
                      : const SizedBox.shrink())
                  : _NoDistanceLine(onUseCurrentLocation: onUseCurrentLocation),
            ),
            const SizedBox(width: AgoraTokens.s10),
            // Flush to the rail's end edge, as drawn, rather than left-aligned
            // in the middle of its flex share.
            Flexible(
              child: Align(
                alignment: AlignmentDirectional.centerEnd,
                child: _SortControl(hasLocationSignal: hasLocationSignal),
              ),
            ),
          ],
        ),
        const SizedBox(height: AgoraTokens.s14),
        _CountedChips(listedCount: showCount ? count : null),
      ],
    );
  }
}

/// 1e's "Turn on location to see distances" with the control that fixes it,
/// wrapped rather than ellipsised — on desktop there is room for both halves.
class _NoDistanceLine extends StatelessWidget {
  final VoidCallback onUseCurrentLocation;

  const _NoDistanceLine({required this.onUseCurrentLocation});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;

    return Wrap(
      spacing: 6,
      runSpacing: 2,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: <Widget>[
        Text(
          l10n.nearMeNoDistances,
          style: AgoraTokens.localized(context, AgoraTokens.footnote115)
              .copyWith(color: colorScheme.onSurfaceVariant),
        ),
        InkWell(
          onTap: onUseCurrentLocation,
          borderRadius: BorderRadius.circular(AgoraTokens.r5),
          child: Text(
            l10n.useCurrentLocation,
            style: AgoraTokens.localized(context, AgoraTokens.label115)
                .copyWith(color: AgoraTokens.accentOn(context)),
          ),
        ),
      ],
    );
  }
}

class _RailSearchField extends StatelessWidget {
  final TextEditingController controller;

  const _RailSearchField({required this.controller});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;

    return Container(
      // A minimum, not a height: at a raised text scale the field grows
      // rather than clipping its own text. 38 is the spec's web control.
      constraints: const BoxConstraints(minHeight: AgoraTokens.searchFieldWeb),
      padding: const EdgeInsetsDirectional.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest.withOpacity(0.5),
        borderRadius: BorderRadius.circular(AgoraTokens.r11),
        border: Border.all(
          color: AgoraTokens.hairlineOn(context),
          width: AgoraTokens.hairlineWidth,
        ),
      ),
      child: Row(
        children: <Widget>[
          Icon(
            Icons.search_rounded,
            size: AgoraTokens.icon17,
            color: colorScheme.onSurfaceVariant,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: controller,
              textAlignVertical: TextAlignVertical.center,
              cursorColor: AgoraTokens.accentOn(context),
              style: AgoraTokens.localized(context, AgoraTokens.body135)
                  .copyWith(color: colorScheme.onSurface),
              decoration: InputDecoration(
                isCollapsed: true,
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 9),
                hintText: l10n.nearMeSearchHint,
                hintStyle: AgoraTokens.localized(context, AgoraTokens.body135)
                    .copyWith(color: colorScheme.onSurfaceVariant),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// "Best ranked ▾" — offered only as far as the data goes.
///
/// Without a location signal there is exactly one honest order, so the
/// control is a plain label rather than a menu with a single item in it.
class _SortControl extends ConsumerWidget {
  final bool hasLocationSignal;

  const _SortControl({required this.hasLocationSignal});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;
    final chosen = ref.watch(nearMeDesktopSortProvider);
    final sort = hasLocationSignal ? chosen : NearMeDesktopSort.bestRanked;

    String labelOf(NearMeDesktopSort option) =>
        option == NearMeDesktopSort.nearest
            ? l10n.rankedSortNearest
            : l10n.nearMeSortBestRanked;

    final label = Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Flexible(
          child: Text(
            labelOf(sort),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AgoraTokens.localized(context, AgoraTokens.label125)
                .copyWith(color: colorScheme.onSurface),
          ),
        ),
        if (hasLocationSignal) ...<Widget>[
          const SizedBox(width: 4),
          Icon(
            Icons.expand_more_rounded,
            size: AgoraTokens.icon17,
            color: colorScheme.onSurfaceVariant,
          ),
        ],
      ],
    );

    if (!hasLocationSignal) return label;

    return PopupMenuButton<NearMeDesktopSort>(
      initialValue: sort,
      tooltip: labelOf(sort),
      position: PopupMenuPosition.under,
      onSelected: (option) =>
          ref.read(nearMeDesktopSortProvider.notifier).state = option,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AgoraTokens.r12),
      ),
      itemBuilder: (context) => <PopupMenuEntry<NearMeDesktopSort>>[
        for (final option in NearMeDesktopSort.values)
          PopupMenuItem<NearMeDesktopSort>(
            value: option,
            child: Text(
              labelOf(option),
              style: AgoraTokens.localized(context, AgoraTokens.body135),
            ),
          ),
      ],
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: label,
      ),
    );
  }
}

/// The category chips, with counts ("Coffee 6") — spec 4e puts them on the
/// desktop chips "because on desktop there is room for them".
///
/// Every number is a list length; see [nearMeCategoryCounts]. The selected
/// chip shows [listedCount], the length of the list actually rendered below,
/// so the chip and the header can never disagree. While the store table is
/// loading the chips carry no number rather than a false "0".
///
/// A category with no stores at all is left off (All and the selected chip
/// always stay): a chip that can only lead to an empty list is a dead end the
/// mobile strip has to tolerate for want of counts, and this one does not.
/// Emptiness is judged before the search box narrows anything, so chips do
/// not appear and vanish as the shopper types — a search can still take a
/// shown chip's count to 0, which is the true number.
class _CountedChips extends ConsumerWidget {
  final int? listedCount;

  const _CountedChips({required this.listedCount});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final selected =
        normalizeDiscoverCategory(ref.watch(selectedCategoryProvider));
    final query = ref.watch(nearMeProvider.select((s) => s.searchQuery));
    final rows = ref.watch(browsingStoresProvider('All')).valueOrNull;

    final counts = nearMeCategoryCounts(rows, query);
    final present = nearMeCategoryCounts(rows, '');

    final chips = discoverCategoryThemes.where((category) {
      if (present == null) return true;
      if (category.key == 'All' || category.key == selected) return true;
      return (present[category.key] ?? 0) > 0;
    });

    return Wrap(
      spacing: 7,
      runSpacing: 7,
      children: <Widget>[
        for (final category in chips)
          _CountedChip(
            label: category.title,
            count: category.key == selected
                ? listedCount
                : counts?[category.key],
            isSelected: category.key == selected,
            onTap: () =>
                ref.read(selectedCategoryProvider.notifier).state = category.key,
            colorScheme: colorScheme,
          ),
      ],
    );
  }
}

class _CountedChip extends StatelessWidget {
  final String label;
  final int? count;
  final bool isSelected;
  final VoidCallback onTap;
  final ColorScheme colorScheme;

  const _CountedChip({
    required this.label,
    required this.count,
    required this.isSelected,
    required this.onTap,
    required this.colorScheme,
  });

  @override
  Widget build(BuildContext context) {
    final ink = isSelected ? AgoraTokens.onAccent : colorScheme.onSurfaceVariant;

    return Material(
      // A filled accent chip carries navy content, never white.
      color: isSelected
          ? AgoraTokens.accent
          : colorScheme.surfaceContainerHighest.withOpacity(0.5),
      shape: StadiumBorder(
        side: BorderSide(
          color: isSelected ? AgoraTokens.accent : AgoraTokens.hairlineOn(context),
          width: AgoraTokens.hairlineWidth,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: isSelected ? null : onTap,
        child: Padding(
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: _chipPadH,
            vertical: _chipPadV,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AgoraTokens.localized(context, AgoraTokens.label12)
                      .copyWith(
                    color: ink,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ),
              if (count != null) ...<Widget>[
                const SizedBox(width: 6),
                Text(
                  latinInt(count!),
                  maxLines: 1,
                  // A count beside a label is a numeral, Western in both
                  // languages like every other number on the map screens.
                  style: AgoraTokens.numerals(AgoraTokens.label12).copyWith(
                    color: isSelected
                        ? AgoraTokens.onAccent
                        : colorScheme.onSurfaceVariant.withOpacity(0.8),
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// One row of the rail: "pad 14 r16 · thumb 56 r14", and "Selected card 1.5px
/// accent ring".
///
/// The ring is painted as a foreground decoration, not as the card's border:
/// swapping a 1px hairline for a 1.5px ring would change the card's box and
/// shuffle every card below it each time a pin is tapped.
class _RailCard extends StatelessWidget {
  final NearMeStore store;
  final bool isSelected;
  final bool isLeader;
  final VoidCallback onTap;

  const _RailCard({
    required this.store,
    required this.isSelected,
    required this.isLeader,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;
    final radius = BorderRadius.circular(AgoraTokens.r16);
    final meta = nearMeMetaLine(context, l10n, store);
    final atFullStrength = ratingIsAtFullStrength(store.reviewCount);

    // The trailing score column is the card's only fixed-width text box, so
    // it grows with the text scale rather than clipping — capped, like 1e's.
    final double scale = math.min(
      1.6,
      math.max(1.0, MediaQuery.textScalerOf(context).scale(14) / 14),
    );

    return Container(
      foregroundDecoration: isSelected
          ? BoxDecoration(
              borderRadius: radius,
              border: Border.all(
                color: AgoraTokens.accentOn(context),
                width: AgoraTokens.focusRingWidth,
              ),
            )
          : null,
      decoration: BoxDecoration(
        color: isSelected
            ? AgoraTokens.accent.withOpacity(0.08)
            : colorScheme.surface,
        borderRadius: radius,
        border: Border.all(
          color: AgoraTokens.hairlineOn(context),
          width: AgoraTokens.hairlineWidth,
        ),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: Padding(
            padding: const EdgeInsets.all(_cardPad),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                ClipRRect(
                  borderRadius: BorderRadius.circular(AgoraTokens.r14),
                  child: SizedBox(
                    width: AgoraTokens.logoTile56,
                    height: AgoraTokens.logoTile56,
                    child: StorefrontFrontage(
                      imageUrl: store.photoUrl,
                      category: store.category,
                      iconSize: AgoraTokens.icon22,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: Text(
                              store.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AgoraTokens.localized(
                                context,
                                AgoraTokens.title15,
                              ).copyWith(color: colorScheme.onSurface),
                            ),
                          ),
                          // Unranked stores get no plate at all — not a blank.
                          if (store.rank != null) ...<Widget>[
                            const SizedBox(width: 6),
                            NearMeRankBadge(
                              rank: store.rank!,
                              isLeader: isLeader,
                            ),
                          ],
                        ],
                      ),
                      if (meta.isNotEmpty) ...<Widget>[
                        const SizedBox(height: 3),
                        Text(
                          meta,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AgoraTokens.localized(
                            context,
                            AgoraTokens.label115,
                          ).copyWith(color: colorScheme.onSurfaceVariant),
                        ),
                      ],
                      // The spec's "7 reviews, building trust": the count is
                      // already under the score, so this line carries only
                      // the half that says what seven reviews does not buy.
                      if (!atFullStrength) ...<Widget>[
                        const SizedBox(height: 4),
                        Text(
                          store.reviewCount == 0
                              ? l10n.noReviewsYet
                              : l10n.rankedBuildingTrust,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AgoraTokens.localized(
                            context,
                            AgoraTokens.eyebrow95,
                          ).copyWith(color: colorScheme.onSurfaceVariant),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: AgoraTokens.s10),
                SizedBox(
                  width: 64 * scale,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        store.hasRating
                            ? latinScore(store.averageRating)
                            : '—',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.end,
                        style: AgoraTokens.numerals(AgoraTokens.numeral19)
                            .copyWith(
                          color: store.hasRating
                              ? AgoraTokens.accentOn(context)
                              : colorScheme.onSurfaceVariant,
                        ),
                      ),
                      if (store.reviewCount > 0) ...<Widget>[
                        const SizedBox(height: 4),
                        Text(
                          l10n.rankedReviewCount(
                            store.reviewCount,
                            localeInt(context, store.reviewCount),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.end,
                          style: AgoraTokens.localized(
                            context,
                            AgoraTokens.label11,
                          ).copyWith(color: colorScheme.onSurfaceVariant),
                        ),
                      ],
                    ],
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
