// DIRECTION CONTRACT — Near me, desktop (spec 4e, under the 9b / 8f rules)
//
// THESIS: The phone screen inverts. There is room for the list and the map
//   at once, so the list is a rail on the start side and the map fills the
//   rest. Distance organises it, as on the phone: no rank plates, no "best
//   ranked" sort, plain dot pins.
// TWO STATES: without a location the rail is spec 8f — permission card, then
//   the ranked "meanwhile" list labelled "no distance" — and the map still
//   shows where the shops are. With one, the rail is 9b's content in 4e's
//   cards: shops by distance, hours as written, distance, and Go.
// HONESTY: The area name is the location store's reverse-geocoded line, which
//   the web key cannot produce today (REQUEST_DENIED, see CLAUDE.md), so on
//   web the header states the count alone. No radius is claimed: nothing
//   filters by one. Counts are list lengths.
//
// ONE MAP
//   This file does not own a `GoogleMap`. `NearMePage` builds the map from
//   the same state — controller, pin cache, camera placement — and hands it
//   in as [NearMeDesktopLayout.mapLayer]. Crossing the 900 breakpoint
//   re-creates the platform view; the page resets its controller on that
//   flip.
//
// WIDTHS (the page gets the full viewport width; the map is full-bleed)
//   1440: rail 452, map 988. Card 330 at start 16 / bottom 16; controls 40 at
//         top 16 / end 16; 642 clear between them.
//    900: rail 452, map 448. Card 330 spans 16–346; controls 392–432.
//   Card width is `min(330, mapWidth − 32)` regardless.
//
// RAIL ROW (452): 18 rail padding each side → 416; card border 1 + pad 14
//   each side → 386 of content: thumb 56, gap 12, details (Expanded), gap 12,
//   trailing distance/Go capped at 96×textScale. Details ≥ 210 at 1×, ≥ 136
//   at the 1.6× cap. Hours wrap in full; rows have no fixed height.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../Widgets/design_tokens.dart';
import '../near_me_data.dart';
import 'near_me_desktop_map_overlay.dart';
import 'near_me_desktop_rail.dart';

class NearMeDesktopLayout extends StatelessWidget {
  /// The page's own map area — map or placeholder — filled into the map side.
  final Widget mapLayer;

  /// False when [mapLayer] holds no map (nothing here has coordinates).
  final bool hasMap;

  final TextEditingController searchController;
  final AsyncValue<List<NearMeStore>> storesAsync;

  /// The rows the rail lists: by distance, search and chip applied.
  final List<NearMeStore> stores;

  /// The stores after the search but before the chip — what chip counts are
  /// counted from.
  final List<NearMeStore> searchedStores;
  final List<String> categories;
  final String? activeCategory;
  final ValueChanged<String?> onSelectCategory;

  /// The Open now chip (feature 11), passed through to the rail.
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
  final VoidCallback onClearSelection;
  final VoidCallback onUseCurrentLocation;
  final VoidCallback onRetry;
  final VoidCallback onZoomIn;
  final VoidCallback onZoomOut;

  const NearMeDesktopLayout({
    super.key,
    required this.mapLayer,
    required this.hasMap,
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
    required this.onClearSelection,
    required this.onUseCurrentLocation,
    required this.onRetry,
    required this.onZoomIn,
    required this.onZoomOut,
  });

  NearMeStore? get _selected {
    final id = selectedStoreId;
    if (id == null) return null;
    for (final store in stores) {
      if (store.id == id) return store;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final selected = _selected;

    // A `Row` follows the ambient direction, so in Arabic the rail is laid
    // out from the right without this file naming a side.
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        SizedBox(
          width: AgoraTokens.webMapListRail,
          child: NearMeDesktopRail(
            searchController: searchController,
            storesAsync: storesAsync,
            stores: stores,
            searchedStores: searchedStores,
            categories: categories,
            activeCategory: activeCategory,
            onSelectCategory: onSelectCategory,
            showOpenNow: showOpenNow,
            openNow: openNow,
            onOpenNowChanged: onOpenNowChanged,
            openNowCount: openNowCount,
            selectedStoreId: selectedStoreId,
            hasLocationSignal: hasLocationSignal,
            isLocating: isLocating,
            area: area,
            onAreaTap: onAreaTap,
            locationIssue: locationIssue,
            onTypeAddress: onTypeAddress,
            onTapStore: onTapStore,
            onUseCurrentLocation: onUseCurrentLocation,
            onRetry: onRetry,
          ),
        ),
        // The map takes the remainder. It must sit in `Expanded`: a
        // `GoogleMap` offered unbounded width inside a `Row` throws.
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final double room = constraints.maxWidth - AgoraTokens.s16 * 2;
              final double cardWidth = room < AgoraTokens.mapFloatingCardWidth
                  ? room
                  : AgoraTokens.mapFloatingCardWidth;

              return Stack(
                children: <Widget>[
                  Positioned.fill(child: mapLayer),
                  PositionedDirectional(
                    top: AgoraTokens.s16,
                    end: AgoraTokens.s16,
                    child: NearMeMapControls(
                      hasMap: hasMap,
                      isLocating: isLocating,
                      onZoomIn: onZoomIn,
                      onZoomOut: onZoomOut,
                      onUseCurrentLocation: onUseCurrentLocation,
                    ),
                  ),
                  if (selected != null && cardWidth > 0)
                    PositionedDirectional(
                      start: AgoraTokens.s16,
                      bottom: AgoraTokens.s16,
                      child: NearMeFloatingCard(
                        store: selected,
                        width: cardWidth,
                        onClose: onClearSelection,
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}
