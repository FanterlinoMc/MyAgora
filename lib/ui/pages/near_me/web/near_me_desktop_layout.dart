// DIRECTION CONTRACT — Near me, desktop (spec 4e)
//
// THESIS: The mobile layout inverts. On a phone the map is the page and the
//   list is a sheet pulled over it; on a desktop there is room for both at
//   once, so the list becomes a rail on the start side and the map fills
//   everything else. Same data, same pins, same selection — 1e's rank still
//   rides on the pin, and the rail's plates are painted from the same tokens.
// OWN-WORLD: AgoraTokens only. Hairline outlines, no shadows, radii off the
//   10/11/14/16/18 scale. The selected card wears a 1.5px accent ring
//   (`focusRingWidth`), painted in the foreground so it never moves a row.
//   Filled accent carries navy (`onAccent`), never white.
// STORY: The shopper opens the tab, reads the count and which categories
//   around them have stores (the chips carry counts), sees the leader's filled
//   pin, clicks a card or a pin, and gets the store's hours, standing and a
//   directions link in a card that floats over the map — without the map
//   ever leaving the screen.
// FIRST VIEWPORT (1440 × 836 under the shell's 64 bar): rail 452 on the start
//   side — search, count, location line and sort, counted chips, then ranked
//   cards; map 988 wide with the control stack in its top-end corner and the
//   selected store's card in its bottom-start corner, beside the rail.
// HONESTY: Everything 1e refused to invent stays refused. No place name (the
//   web key's geocoder is REQUEST_DENIED, so "Maadi, Cairo" could only be
//   made up) and no "within 2 km" (nothing filters by a radius). Distances
//   only from a real location signal, in 1e's km format. Hours verbatim.
//   Counts are list lengths, never constants. "Nearest" is only offered when
//   there is somewhere to be near to.
//
// ONE MAP
//   This file does not own a `GoogleMap`. `NearMePage` builds the same map
//   widget from the same state — controller, pin cache, camera placement —
//   and hands it in as [NearMeDesktopLayout.mapLayer]. Crossing the 900
//   breakpoint re-creates the platform view (a `Stack` child becomes a `Row`
//   child); the page resets its controller and camera flag on that flip so
//   the new view frames the stores again. The view is deliberately *not*
//   reparented with a `GlobalKey`: moving an `HtmlElementView` between parents
//   is untested here and nobody can run the app to find out.
//
// WIDTHS THIS WAS BUILT AGAINST (the page gets the full viewport width; the
// shell has a top bar and no side nav, and this composition takes no side
// inset — the map is full-bleed)
//   1440: rail 452, map 988. Card 330 at start 16 / bottom 16; controls 40 at
//         top 16 / end 16. 988 − 16 − 330 = 642 clear between card and the
//         map's end edge.
//   1272: rail 452, map 820. Same placements; 474 clear.
//   1024: rail 452, map 572. Card 330 + 2×16 = 362 ≤ 572; 210 clear.
//    900: rail 452, map 448 — the breakpoint. Card still full 330 (362 ≤
//         448): it spans 16–346 and the 40 controls span 392–432, so even
//         horizontally they clear each other by 46. Vertically they share no rows unless the map
//         is shorter than card + controls: card ≈ 16 + 42 (two-line name) +
//         4 + 30 (meta) + 10 + 19 (score) + 14 + 38 (buttons) + 16 ≈ 190 at
//         1×, controls 3×40 + 2×8 = 136, plus both 16 insets ≈ 358. 448 is
//         narrow but the spec's rail is fixed and the map is still a map, so
//         the rail is not shrunk; a uniform 900 is the rule (CLAUDE.md).
//    899: `NearMePage`'s LayoutBuilder takes the untouched 1e path.
//   Card width is `min(330, mapWidth − 32)` regardless, so a narrower host
//   cannot push it off the map.
//
// RAIL ROW (452): 18 rail padding each side → 416; card border 1 + pad 14
//   each side → 386 of content: thumb 56, gap 12, details (Expanded), gap 10,
//   score column 64×textScale (capped 1.6). Details = 244 at 1×, 206 at 1.6×;
//   the name ellipsises against a rank plate capped at 72×textScale, so the
//   name keeps ≥ 85 even at the cap. Rows have no fixed height.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../Widgets/design_tokens.dart';
import '../near_me_data.dart';
import 'near_me_desktop_map_overlay.dart';
import 'near_me_desktop_rail.dart';

class NearMeDesktopLayout extends StatelessWidget {
  /// The page's own map — or its absent-map message — filled into the map
  /// area. Built by `NearMePage` so there is one controller and one pin cache.
  final Widget mapLayer;

  /// False when [mapLayer] is the absent-map message rather than a map.
  final bool hasMap;

  final TextEditingController searchController;
  final AsyncValue<List<NearMeStore>> storesAsync;

  /// Visible stores in rank order (search applied), as the mobile sheet has
  /// them.
  final List<NearMeStore> stores;
  final String? selectedStoreId;
  final String? leaderStoreId;
  final bool hasLocationSignal;
  final bool isLocating;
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
    required this.selectedStoreId,
    required this.leaderStoreId,
    required this.hasLocationSignal,
    required this.isLocating,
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

    // A `Row` follows the ambient direction, so in Arabic the rail is the
    // first child laid out from the right — "In RTL the rail moves to the
    // right" — without this file naming a side.
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        SizedBox(
          width: AgoraTokens.webMapListRail,
          child: NearMeDesktopRail(
            searchController: searchController,
            storesAsync: storesAsync,
            stores: stores,
            selectedStoreId: selectedStoreId,
            leaderStoreId: leaderStoreId,
            hasLocationSignal: hasLocationSignal,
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
              final double room =
                  constraints.maxWidth - AgoraTokens.s16 * 2;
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
                  // Bottom-start: beside the rail, so the eye travels from the
                  // card that was clicked to the card that answers it.
                  if (selected != null && cardWidth > 0)
                    PositionedDirectional(
                      start: AgoraTokens.s16,
                      bottom: AgoraTokens.s16,
                      child: NearMeFloatingCard(
                        store: selected,
                        isLeader: selected.id == leaderStoreId,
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
