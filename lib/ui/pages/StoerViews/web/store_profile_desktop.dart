// DIRECTION CONTRACT — Store profile, desktop (spec 4b)
//
// THESIS: "The storefront card ... stays beside the catalogue, holding rank,
//   tier, score and the review summary while the products scroll — the
//   identity does not scroll away." Desktop does not get a wider 2b. The
//   stack a phone reads top to bottom — who, where it stands, what it sells —
//   splits into a fixed identity column and a scrolling catalogue, so the
//   reason to trust a product is still on screen when the product is.
// OWN-WORLD: Themed throughout, like 2b. Nothing here is a navy signage
//   surface; the only fixed-colour ink is what sits on photography (the back
//   button, the stock badge).
// COMPOSITION DEVIATION: the spec lifts the card 72px over a full-bleed cover.
//   That overlap only survives scrolling if the card's position is driven off
//   the catalogue's scroll offset — an overlay whose clamp, height and wheel
//   routing change every frame, and which nobody on this project can run to
//   check. So this takes 4g's verified shape instead: two sibling columns,
//   each with its own scrollable. The card column is fixed and scrolls only
//   if it is taller than the window; the cover is the catalogue's first sliver,
//   228 high with its 120 fade, and scrolls away with the goods. The thesis —
//   the identity never scrolls away — holds; the 72px overlap does not.
// DEVIATION: the section bar is not pinned. See `StoreDesktopSectionBar`.
// HONESTY: see the headers of `store_profile_desktop_card.dart` and
//   `store_profile_desktop_catalogue.dart` — every substitution for the
//   drawing is listed where it is made.
//
// WIDTHS THIS WAS BUILT AGAINST
//   spine     = min(viewport − 2×32, 1376), centred.
//   catalogue = spine − 352 (card) − 28 (gap).
//   columns   = 4, dropping while a column would be under 130.
//   1440 → spine 1376 → catalogue 996 → 4 cols of 235.5. Cover 996×228.
//   1272 → spine 1208 → catalogue 828 → 4 cols of 193.5.
//   1024 → spine  960 → catalogue 580 → 4 cols of 131.5 — the tightest case;
//          a four-digit price and "EGP" is about 118 and ellipsises past it.
//    900 → spine  836 → catalogue 456 → 3 cols of 140 (4 would be 100.5).
//          Tabs + menus need ~490, so the menus wrap under the tabs.
//    899 → 2b, unchanged: `ProfileView` clamps to the 424 mobile frame.
//   The card is 352 at every width: 308 inside its 22 padding, three stat
//   tiles of ~96.7 (74.7 inner). Every text in it ellipsises or wraps, the
//   buttons scale their label down rather than grow, and the chips Wrap — so
//   raised text scale in Arabic makes the card taller, never wider.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../Models/store.dart';
import '../../../../Widgets/design_tokens.dart';
import '../../../../helpers/localization_helper.dart';
import '../../../../helpers/streams_providers.dart';
import '../../explore/components/storefront.dart';
import '../components/store_order.dart'
    show StoreOrderStrip, storeOrderStripSummary, storeTakesTileOrders;
import '../components/store_products_grid.dart'
    show storeCatalogueCategories, storeProfileProductsProvider;
import '../components/store_profile_data.dart';
import 'store_profile_desktop_card.dart';
import 'store_profile_desktop_catalogue.dart';

/// The card column and the gap after it: what the catalogue is measured
/// against.
const double _cardCost =
    AgoraTokens.webSideColumn352 + AgoraTokens.webColumnGapMax;

/// Spec 4b: "Cover 228 h ... with 120px bottom fade".
const double _coverFade = 120;

class StoreProfileDesktop extends StatelessWidget {
  final StoreModel store;

  /// Whether to draw the back affordance over the cover.
  ///
  /// False when this storefront is a TAB rather than a pushed page — the
  /// owner's Business destination. There `canPop()` is false and the button's
  /// fallback goes to the location already showing, so it read as a prominent
  /// control that did nothing. A cold shared link reports `canPop()` false
  /// too, which is why this is a parameter rather than a `canPop` check: only
  /// the caller knows which of the two it is. The mobile cover carries the
  /// same flag for the same reason.
  final bool showBackButton;

  const StoreProfileDesktop({
    super.key,
    required this.store,
    this.showBackButton = true,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // Written out rather than `clamp`, which returns `num`.
        final double available =
            constraints.maxWidth - AgoraTokens.webContentInset * 2;
        final double spine = available <= 0
            ? 0
            : (available > AgoraTokens.webSpineMax
                ? AgoraTokens.webSpineMax
                : available);
        final double catalogue = spine > _cardCost ? spine - _cardCost : 0;

        return Align(
          alignment: Alignment.topCenter,
          child: SizedBox(
            width: spine,
            height: constraints.maxHeight,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                SizedBox(
                  width: AgoraTokens.webSideColumn352,
                  // Its own scrollable, so a short window can still reach the
                  // review summary at the bottom of the card.
                  child: SingleChildScrollView(
                    // Not primary: on a tablet-landscape target (iOS/Android
                    // at ≥900) both columns would otherwise inherit the one
                    // PrimaryScrollController and share it. The catalogue is
                    // the page's main scrollable and keeps it.
                    primary: false,
                    padding: const EdgeInsetsDirectional.only(
                      top: AgoraTokens.s26,
                      bottom: AgoraTokens.s26,
                    ),
                    child: StoreDesktopCard(store: store),
                  ),
                ),
                const SizedBox(width: AgoraTokens.webColumnGapMax),
                SizedBox(
                  width: catalogue,
                  child: _Catalogue(
                    store: store,
                    width: catalogue,
                    showBackButton: showBackButton,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Cover, section bar, and whichever section is showing, in one scrollable.
class _Catalogue extends ConsumerWidget {
  final StoreModel store;
  final double width;
  final bool showBackButton;

  const _Catalogue({
    required this.store,
    required this.width,
    required this.showBackButton,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final products = ref.watch(storeProfileProductsProvider(store.id));
    // Keyed on this store rather than resolved again — 2b's note applies here
    // for the same reason: an owner reaching their own storefront from the
    // account destination holds a store the profile provider would not pick.
    final posts = ref.watch(
      getStorePostsFamily((storeId: store.id, ownerId: store.ownerId)),
    );
    final hasAbout = store.description.trim().isNotEmpty;

    var section = ref.watch(storeDesktopSectionProvider(store.id));
    if (section == StoreDesktopSection.about && !hasAbout) {
      section = StoreDesktopSection.products;
    }

    // business.html's ordering pieces, as on 2b: Add on each tile, and the
    // "Your order" strip under the catalogue once this store's goods are in
    // the cart. Neither for the owner or a store refusing orders.
    final ordering = storeTakesTileOrders(ref, store);
    final orderSummary = storeOrderStripSummary(ref, store);

    final Widget body;
    switch (section) {
      case StoreDesktopSection.products:
        body = StoreDesktopProductsSliver(
          storeId: store.id,
          width: width,
          ordering: ordering,
        );
      case StoreDesktopSection.feed:
        body = StoreDesktopFeedSliver(store: store);
      case StoreDesktopSection.about:
        body = StoreDesktopAboutSliver(store: store);
    }

    final scrollView = CustomScrollView(
      slivers: <Widget>[
        SliverPadding(
          padding: const EdgeInsetsDirectional.only(top: AgoraTokens.s26),
          sliver: SliverToBoxAdapter(
            child: _DesktopCover(
              store: store,
              showBackButton: showBackButton,
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: StoreDesktopSectionBar(
            store: store,
            section: section,
            productCount: products.valueOrNull?.length,
            postCount: posts.valueOrNull?.length,
            hasAbout: hasAbout,
            categories: storeCatalogueCategories(
              products.valueOrNull ?? const [],
            ),
          ),
        ),
        body,
      ],
    );

    // Always this Column, so the catalogue keeps its scroll offset when the
    // strip comes or goes. The strip is under the catalogue, at its width
    // (456 at the 900 floor; the strip's text gives way there).
    return Column(
      children: <Widget>[
        Expanded(child: scrollView),
        if (orderSummary != null)
          StoreOrderStrip(
            summary: orderSummary,
            horizontalPadding: 0,
            bottomPadding: AgoraTokens.s16,
          ),
      ],
    );
  }
}

/// "Cover 228 h with 120px bottom fade" — the store's one photograph, fading
/// into the page so the section bar under it reads as the cover's floor.
class _DesktopCover extends StatelessWidget {
  final StoreModel store;
  final bool showBackButton;

  const _DesktopCover({required this.store, required this.showBackButton});

  @override
  Widget build(BuildContext context) {
    final surface = Theme.of(context).colorScheme.surface;

    return ClipRRect(
      borderRadius: const BorderRadius.vertical(
        top: Radius.circular(AgoraTokens.r20),
      ),
      child: SizedBox(
        height: AgoraTokens.storeCoverWeb,
        width: double.infinity,
        child: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            StorefrontFrontage(
              imageUrl: store.photoUrl,
              category: storePrimaryCategory(store),
              iconSize: AgoraTokens.icon24 * 1.75,
            ),
            // The scrim under the back button only — 2b's. Vertical, so it
            // does not mirror.
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: <Color>[Color(0x990F2A1D), Color(0x000F2A1D)],
                  stops: <double>[0, 0.42],
                ),
              ),
            ),
            // The 120 fade into the page, in the page's own colour so it
            // works in both themes.
            PositionedDirectional(
              start: 0,
              end: 0,
              bottom: 0,
              height: _coverFade,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: <Color>[surface.withOpacity(0), surface],
                  ),
                ),
              ),
            ),
            if (showBackButton)
              const PositionedDirectional(
                top: AgoraTokens.s14,
                start: AgoraTokens.s14,
                child: _BackButton(),
              ),
          ],
        ),
      ),
    );
  }
}

/// Back, over the cover — 2b's control and 2b's two outcomes. Opened from the
/// board it pops; opened from a shared `/p/` link, which sits outside the tab
/// shell, there is nothing to pop to and it goes home instead.
class _BackButton extends ConsumerWidget {
  const _BackButton();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final label = ref.l((l) => l.back);

    return Tooltip(
      message: label,
      child: Semantics(
        button: true,
        label: label,
        child: Material(
          // Navy behind the glyph: the surface underneath is a photograph.
          color: AgoraTokens.navy.withOpacity(0.55),
          shape: const CircleBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () {
              if (Navigator.of(context).canPop()) {
                Navigator.of(context).pop();
              } else {
                context.go('/');
              }
            },
            child: const SizedBox(
              width: AgoraTokens.iconButton34,
              height: AgoraTokens.iconButton34,
              // `Icons.arrow_back` is `matchTextDirection`; it mirrors itself.
              child: Icon(
                Icons.arrow_back,
                size: AgoraTokens.icon19,
                color: AgoraTokens.ink,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
