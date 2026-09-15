import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../Widgets/design_tokens.dart';
import '../../../../Widgets/state_builders.dart';
import '../../../../helpers/error_mapper.dart';
import '../../../../l10n/app_localizations.dart';
import '../../explore/components/storefront.dart';
import '../near_me_category_chips.dart';
import '../near_me_data.dart';
import '../near_me_no_location.dart';
import '../near_me_store_list.dart';

/// The list rail of screen 4e: "List rail 452 w", on the start side of the
/// map (the `Row` it sits in follows the ambient direction).
///
/// One scrollable for the whole rail, header included, so at a raised text
/// scale on a short window the header scrolls rather than overflowing.

/// Spec 4e: "List cards pad 14 r16 gap 10".
const double _cardPad = AgoraTokens.listRowPadMax;

const TextStyle _title = TextStyle(
  fontSize: 23,
  fontWeight: FontWeight.w900,
  height: 1.1,
  letterSpacing: -0.8,
);

class NearMeDesktopRail extends StatelessWidget {
  final TextEditingController searchController;
  final AsyncValue<List<NearMeStore>> storesAsync;
  final List<NearMeStore> stores;
  final List<NearMeStore> searchedStores;
  final List<String> categories;
  final String? activeCategory;
  final ValueChanged<String?> onSelectCategory;

  /// The Open now chip (feature 11): drawn, on, its handler, and its count.
  final bool showOpenNow;
  final bool openNow;
  final ValueChanged<bool> onOpenNowChanged;
  final int openNowCount;
  final String? selectedStoreId;
  final bool hasLocationSignal;
  final bool isLocating;
  final String? area;
  final VoidCallback? onAreaTap;
  final String? locationIssue;
  final VoidCallback? onTypeAddress;
  final ValueChanged<NearMeStore> onTapStore;
  final VoidCallback onUseCurrentLocation;
  final VoidCallback onRetry;

  const NearMeDesktopRail({
    super.key,
    required this.searchController,
    required this.storesAsync,
    required this.stores,
    required this.searchedStores,
    required this.categories,
    required this.activeCategory,
    required this.onSelectCategory,
    required this.showOpenNow,
    required this.openNow,
    required this.onOpenNowChanged,
    required this.openNowCount,
    required this.selectedStoreId,
    required this.hasLocationSignal,
    required this.isLocating,
    required this.area,
    required this.onAreaTap,
    required this.locationIssue,
    required this.onTypeAddress,
    required this.onTapStore,
    required this.onUseCurrentLocation,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;

    const railPad = EdgeInsetsDirectional.symmetric(
      horizontal: AgoraTokens.s18,
    );

    final List<Widget> slivers;
    if (!hasLocationSignal) {
      // Spec 8f in the rail: never 9b with blank distances.
      slivers = <Widget>[
        SliverPadding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            AgoraTokens.s18,
            AgoraTokens.s18,
            AgoraTokens.s18,
            0,
          ),
          sliver: SliverToBoxAdapter(
            child: Semantics(
              header: true,
              child: Text(
                l10n.navNearMe,
                style: AgoraTokens.localized(context, _title)
                    .copyWith(color: colorScheme.onSurface),
              ),
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            AgoraTokens.s18,
            AgoraTokens.s18,
            AgoraTokens.s18,
            0,
          ),
          sliver: SliverToBoxAdapter(
            child: NearMePermissionCard(
              onUseLocation: onUseCurrentLocation,
              isLocating: isLocating,
              onTypeAddress: onTypeAddress,
              issue: locationIssue,
            ),
          ),
        ),
        const SliverPadding(
          padding: EdgeInsetsDirectional.fromSTEB(
            AgoraTokens.s18,
            22,
            AgoraTokens.s18,
            AgoraTokens.s18,
          ),
          sliver: SliverToBoxAdapter(child: NearMeRankedFallback()),
        ),
      ];
    } else {
      final settling = storesAsync.isLoading && searchedStores.isEmpty;
      final counts = <String, int>{
        for (final category in categories)
          category: filterNearMeByCategory(searchedStores, category).length,
      };

      slivers = <Widget>[
        SliverPadding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            AgoraTokens.s18,
            AgoraTokens.s18,
            AgoraTokens.s18,
            AgoraTokens.s14,
          ),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                // The spec draws this field in the top bar, which is shell
                // chrome (`tab.dart`) this screen does not own.
                _RailSearchField(controller: searchController),
                const SizedBox(height: AgoraTokens.s18),
                Semantics(
                  header: true,
                  child: Text(
                    l10n.navNearMe,
                    style: AgoraTokens.localized(context, _title)
                        .copyWith(color: colorScheme.onSurface),
                  ),
                ),
                _RailSub(
                  count: settling ? null : stores.length,
                  area: area,
                  onAreaTap: onAreaTap,
                ),
                if (categories.isNotEmpty || showOpenNow) ...<Widget>[
                  const SizedBox(height: 7),
                  NearMeFilterChips(
                    categories: categories,
                    selected: activeCategory,
                    onSelected: onSelectCategory,
                    showOpenNow: showOpenNow,
                    openNow: openNow,
                    onOpenNowChanged: onOpenNowChanged,
                    openNowCount: settling ? null : openNowCount,
                    counts: settling ? null : counts,
                    nearestCount: settling ? null : searchedStores.length,
                    wrap: true,
                  ),
                ],
              ],
            ),
          ),
        ),
        if (stores.isNotEmpty)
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
                  final store = stores[index];
                  return Padding(
                    padding: EdgeInsets.only(
                      top: index == 0 ? 0 : AgoraTokens.s10,
                    ),
                    child: _RailCard(
                      store: store,
                      isSelected: store.id == selectedStoreId,
                      onTap: () => onTapStore(store),
                    ),
                  );
                },
                childCount: stores.length,
              ),
            ),
          )
        else
          SliverPadding(
            padding: railPad,
            sliver: SliverToBoxAdapter(
              child: _RailStatus(
                storesAsync: storesAsync,
                searching: searchController.text.trim().isNotEmpty,
                openNow: openNow,
                onRetry: onRetry,
              ),
            ),
          ),
      ];
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colorScheme.surface,
        // The rule sits on the rail's end edge, against the map.
        border: BorderDirectional(
          end: BorderSide(
            color: AgoraTokens.hairlineOn(context),
            width: AgoraTokens.hairlineWidth,
          ),
        ),
      ),
      child: CustomScrollView(slivers: slivers),
    );
  }
}

/// "{n} shops · from {area}" — the area only where the location store has a
/// readable line, and tappable only where a location chooser can work.
class _RailSub extends StatelessWidget {
  final int? count;
  final String? area;
  final VoidCallback? onAreaTap;

  const _RailSub({
    required this.count,
    required this.area,
    required this.onAreaTap,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final parts = <String>[
      if (count != null) nearMeShopCount(context, l10n, count!),
      if (area != null) l10n.nearMeV2FromArea(area!),
    ];
    if (parts.isEmpty) return const SizedBox.shrink();

    final text = Text(
      parts.join(' · '),
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: AgoraTokens.localized(
        context,
        const TextStyle(fontSize: 12, fontWeight: FontWeight.w400, height: 1.4),
      ).copyWith(color: AgoraTokens.metaInkOn(context)),
    );

    if (onAreaTap == null) {
      return Padding(padding: const EdgeInsets.only(top: 6), child: text);
    }
    return Semantics(
      button: true,
      hint: l10n.nearMeV2ChangeLocation,
      child: InkWell(
        onTap: onAreaTap,
        borderRadius: BorderRadius.circular(AgoraTokens.r9),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: nearMeHitTarget),
          child: Row(
            children: <Widget>[
              Flexible(child: text),
              Icon(
                Icons.expand_more_rounded,
                size: 16,
                color: AgoraTokens.metaInkOn(context),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Loading, failed, a search that found nothing, or genuinely empty.
class _RailStatus extends StatelessWidget {
  final AsyncValue<List<NearMeStore>> storesAsync;
  final bool searching;

  /// The Open now chip is on, so an empty list means "none open now", not
  /// "no stores".
  final bool openNow;
  final VoidCallback onRetry;

  const _RailStatus({
    required this.storesAsync,
    required this.searching,
    required this.openNow,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final error = storesAsync.error;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AgoraTokens.s26),
      child: storesAsync.isLoading
          ? const Center(child: CircularProgressIndicator())
          : error != null
              ? ErrorRetryWidget(
                  message: ErrorMapper.mapFirebaseException(error),
                  onRetry: onRetry,
                )
              : Text(
                  searching
                      ? l10n.nearMeV2NoNameMatch
                      : openNow
                          ? l10n.nearMeOpenNowEmpty
                          : l10n.rankedBoardEmptyBody,
                  textAlign: TextAlign.center,
                  style: AgoraTokens.localized(context, AgoraTokens.body135)
                      .copyWith(color: AgoraTokens.metaInkOn(context)),
                ),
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
    final style = AgoraTokens.localized(context, AgoraTokens.body135);

    return Container(
      // A minimum, not a height: at a raised text scale the field grows.
      constraints: const BoxConstraints(minHeight: AgoraTokens.searchFieldWeb),
      padding: const EdgeInsetsDirectional.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: AgoraTokens.controlSurfaceOn(context),
        borderRadius: BorderRadius.circular(AgoraTokens.r11),
        border: Border.all(color: AgoraTokens.ruleOn(context, 0.20)),
      ),
      child: Row(
        children: <Widget>[
          Icon(
            Icons.search_outlined,
            size: AgoraTokens.icon17,
            color: AgoraTokens.accentOn(context),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: controller,
              textAlignVertical: TextAlignVertical.center,
              cursorColor: AgoraTokens.accentOn(context),
              style: style.copyWith(color: colorScheme.onSurface),
              decoration: InputDecoration(
                isCollapsed: true,
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 9),
                hintText: l10n.nearMeV2SearchShops,
                hintStyle: style.copyWith(color: AgoraTokens.metaInkOn(context)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// One rail row: spec 4e's card ("pad 14 r16 · thumb 56 r14", "Selected card
/// 1.5px accent ring") carrying 9b's content — name, "{category} · {address}",
/// hours as written, distance, Go.
///
/// The ring is a foreground decoration, so selecting a card never changes its
/// box or shuffles the cards below it. A card selects its store and flies the
/// map to it; the floating card is where the store opens.
class _RailCard extends StatelessWidget {
  final NearMeStore store;
  final bool isSelected;
  final VoidCallback onTap;

  const _RailCard({
    required this.store,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;
    final radius = BorderRadius.circular(AgoraTokens.r16);
    final meta = nearMeRowMeta(l10n, store);
    final distance = store.distanceKm;
    final directions = nearMeDirectionsUri(store);
    final scale = nearMeTextScale(context);
    const metaStyle =
        TextStyle(fontSize: 12, fontWeight: FontWeight.w400, height: 1.4);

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
            : AgoraTokens.raisedSurfaceOn(context),
        borderRadius: radius,
        border: Border.all(color: AgoraTokens.ruleOn(context, 0.16)),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: Padding(
            padding: const EdgeInsets.all(_cardPad),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: <Widget>[
                ClipRRect(
                  borderRadius: BorderRadius.circular(AgoraTokens.r14),
                  child: ColoredBox(
                    color: AgoraTokens.placeholderFillOn(context),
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
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        store.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AgoraTokens.localized(
                          context,
                          const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            height: 1.25,
                          ),
                        ).copyWith(color: colorScheme.onSurface),
                      ),
                      if (meta.isNotEmpty) ...<Widget>[
                        const SizedBox(height: 5),
                        Text(
                          meta,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AgoraTokens.localized(context, metaStyle)
                              .copyWith(color: AgoraTokens.metaInkOn(context)),
                        ),
                      ],
                      const SizedBox(height: 2),
                      NearMeHoursText(
                        store: store,
                        style: AgoraTokens.localized(context, metaStyle)
                            .copyWith(color: AgoraTokens.metaInkOn(context)),
                      ),
                    ],
                  ),
                ),
                if (distance != null || directions != null) ...<Widget>[
                  const SizedBox(width: 12),
                  ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: 96 * scale),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        if (distance != null) NearMeDistance(km: distance),
                        if (directions != null) ...<Widget>[
                          SizedBox(height: distance != null ? 2 : 0),
                          NearMeGoButton(
                            uri: directions,
                            storeName: store.name,
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
