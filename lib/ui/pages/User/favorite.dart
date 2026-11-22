// DIRECTION CONTRACT — Favourites (`/FavoritePage`)
//
// NO SPEC PAGE. The redesign is 26 screens, 1a–1f, 2a–2i, 3a–3c, 4a–4h, and
// none of them is a favourites list. So this screen is not drawn anywhere: it
// EXTENDS the system rather than following a drawing. Everything below is
// borrowed from a screen that shipped, and where it is borrowed is named.
//
// THESIS: "Saved" is two different things in this codebase and this screen
//   says so. `favorites` holds store rows and product rows under one `type`
//   column, and `unifiedFavoritesProvider` keeps them in two sets for exactly
//   that reason. A single merged list would have to invent a common card for a
//   shop and a T-shirt; a tray of two segments — 2f's and 1c's control — keeps
//   each one the shape it already has elsewhere.
// REUSE, NOT INVENTION: the products segment is `SearchProductGrid` with
//   `DiscoveryProductCard`, the grid 1c and 3b already ship, down to the
//   wishlist heart — which is the point, because that heart is wired to
//   `unifiedFavoritesProvider` and so removes a favourite optimistically. A
//   new card here would have had to re-implement that, and the pending-state
//   handling with it. The stores segment is a list of rows in 2g's settings
//   rhythm, each carrying `StoreRankChip` — the one fact about a shop this
//   product exists to tell.
// OWN-WORLD: themed, never signage — 2g's rule for the account's own pages.
//   Every colour is a `colorScheme` role (the 2026-11-22 redesign palette):
//   the selected segment is `primaryContainer` with `onPrimaryContainer`, and
//   the empty state's action is the page's one filled `primary` button.
// HONESTY:
//   · The two counts on the tray are each segment's OWN resolved list length,
//     never `youSavedCountProvider`. That provider sums the favourite *ids*
//     (`productIds.length + storeIds.length`), while `getFavorites` and
//     `getFavoriteStores` fetch each row and drop products that are no longer
//     active and stores that no longer exist. The three numbers legitimately
//     disagree, and `you_data.dart` says so in as many words. The You tile may
//     therefore read higher than this page lists; that is the tile counting
//     what was saved and this page counting what is still there.
//   · A count appears only once its list has resolved. "Not loaded" is not 0.
//   · Both empty states carry a route onward — the board for stores, search
//     for products — because an empty favourites page with no exit is a dead
//     end, and this page is only ever reached by a push from somewhere else.
//   · No signed-out branch. `/FavoritePage` is absent from `isPublicAppPath`,
//     so the router sends a signed-out visitor to sign-in before this builds.
//     2g needs its own fallback because it is a tab; a pushed route does not.
//
// A BUG THIS FIXES: the page set `automaticallyImplyLeading: false` on its
// AppBar and is reached only by `context.push` — from 2g's Favourites tile,
// from 4f's rail. On web there is no back gesture, so it was a dead end with
// no way out but the URL bar. The masthead now carries 4f's back button,
// `canPop` guarded because the route is also reachable by URL.
//
// WIDTHS THIS WAS BUILT AGAINST
//   Below 900 the page is clamped to the 424 the mobile spec was drawn at
//   (2g's `SizedBox`, which still honours a narrower viewport), inset 18 a
//   side, products 2-up at gap 13:
//     320 → column 284 → card (284 − 13) / 2 = 135.5. This is the width
//          `StoreRankChip` already documents `DiscoveryProductCard` at, so the
//          tightest case on this page is a case the shipped card was measured
//          for.
//     424 → column 388 → card 187.5.
//     899 → still the mobile branch, still clamped to 424.
//   At 900 and up the grid spreads: content = viewport − 2×32, capped at
//   `_contentMax` 1120 and centred, columns from `searchGridColumns` on that
//   measured width (this screen has no 264 filter rail, so its counts differ
//   from 3b's table — same function, different input):
//     900  → inner 836  → 3 columns → card 266.7
//     1024 → inner 960  → 4 columns → card 226.5
//     1272 → inner 1120 (capped) → 4 columns → card 266.5
//     1440 → inner 1120 (capped) → 4 columns → card 266.5, side 160
//     1920 → inner 1120 (capped) → card 266.5, side 400 — centred, not
//            stretched. No card ever exceeds 267.
//   The stores list is prose-shaped, not grid-shaped, so above 900 it keeps
//   `AgoraTokens.webReadingColumnMax` (720) inside the same content column;
//   a 1120-wide row holding one shop name is a line nobody reads to the end
//   of. No store row has a fixed height: it is a `SliverList`, so Arabic
//   wrapping or a 1.3× text scale makes a row taller instead of bursting it.

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../Widgets/design_tokens.dart';
import '../../../Widgets/store_rank_chip.dart';
import '../../../helpers/localization_helper.dart';
import '../../../helpers/media_url_resolver.dart';
import '../../../helpers/router.dart';
import '../../../helpers/streams_providers.dart';
import '../../../l10n/app_localizations.dart';
import '../../../providers/unified_favorites_provider.dart';
import '../product discovery/components/product_grid.dart';

/// The widest the content column grows. 4f's precedent, and its figure: the
/// 1440 spec canvas less its 256 rail and 2×32 inset. Deliberately a
/// file-local constant rather than an `AgoraTokens` entry — it is this
/// screen's composition, not a system measurement.
const double _contentMax = 1120;

/// The Products · Stores tray on desktop, where it sits beside the title.
/// 4f's figure, for the same reason: two segments of 149 hold either label
/// with its count at 1.3× in both languages. On mobile the tray is full width
/// instead — at 320 the column is 284, and a fixed 304 would overflow it.
const double _tabsWidth = 304;

/// The store row's inner rhythm — 2g's settings row, with 4f's rail card mark.
const double _storeRowPad = 12;
const double _storeGlyphGap = 12;

enum _FavouritesTab { products, stores }

class FavoritePage extends ConsumerStatefulWidget {
  const FavoritePage({super.key});

  @override
  ConsumerState<FavoritePage> createState() => _FavoritePageState();
}

class _FavoritePageState extends ConsumerState<FavoritePage> {
  _FavouritesTab _tab = _FavouritesTab.products;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      body: SafeArea(
        bottom: false,
        // Constraints, not MediaQuery: this route can be pushed over either
        // shell, and the width it is actually given is what decides.
        child: LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth >= AgoraTokens.webBreakpoint) {
              return _FavouritesBody(
                tab: _tab,
                onTabChanged: _select,
                viewportWidth: constraints.maxWidth,
                isDesktop: true,
              );
            }
            return Center(
              // min(424, viewport): a clamp on a tablet, a no-op on a 320
              // phone. 2g's arrangement.
              child: SizedBox(
                width: AgoraTokens.mobileFrame.width,
                child: _FavouritesBody(
                  tab: _tab,
                  onTabChanged: _select,
                  viewportWidth:
                      constraints.maxWidth < AgoraTokens.mobileFrame.width
                          ? constraints.maxWidth
                          : AgoraTokens.mobileFrame.width,
                  isDesktop: false,
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  void _select(_FavouritesTab tab) {
    if (tab != _tab) setState(() => _tab = tab);
  }
}

class _FavouritesBody extends ConsumerWidget {
  final _FavouritesTab tab;
  final ValueChanged<_FavouritesTab> onTabChanged;
  final double viewportWidth;
  final bool isDesktop;

  const _FavouritesBody({
    required this.tab,
    required this.onTabChanged,
    required this.viewportWidth,
    required this.isDesktop,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final productsState = ref.watch(getFavorites);
    final storesState = ref.watch(getFavoriteStores);

    final products = productsState.valueOrNull?.docs
        .map((doc) => doc.data())
        .toList(growable: false);
    final stores = storesState.valueOrNull?.docs
        .map((doc) => doc.data())
        .toList(growable: false);

    // Written out rather than `clamp`, which returns `num`.
    final double inset =
        isDesktop ? AgoraTokens.webContentInset : AgoraTokens.mobilePageInset;
    final double available = viewportWidth - inset * 2;
    final double inner = available <= 0
        ? 0
        : (isDesktop && available > _contentMax ? _contentMax : available);
    final double side = (viewportWidth - inner) / 2;

    final Widget content = tab == _FavouritesTab.products
        ? _productsSliver(context, ref, products, productsState, inner, side)
        : _storesSliver(context, ref, stores, storesState, inner, side);

    return CustomScrollView(
      slivers: <Widget>[
        SliverPadding(
          padding: EdgeInsetsDirectional.fromSTEB(
            side,
            isDesktop ? AgoraTokens.s26 : AgoraTokens.s10,
            side,
            AgoraTokens.s18,
          ),
          sliver: SliverToBoxAdapter(
            child: _Masthead(
              isDesktop: isDesktop,
              tabs: _FavouritesTabs(
                selected: tab,
                productCount: products?.length,
                storeCount: stores?.length,
                onChanged: onTabChanged,
              ),
            ),
          ),
        ),
        content,
      ],
    );
  }

  Widget _productsSliver(
    BuildContext context,
    WidgetRef ref,
    List<Map<String, dynamic>>? products,
    AsyncValue<Object?> state,
    double inner,
    double side,
  ) {
    final l10n = AppLocalizations.of(context)!;

    if (products == null) {
      if (!state.hasError) return const _FavouritesPending();
      return _FavouritesMessage(
        icon: Icons.favorite_outline_rounded,
        title: l10n.favouritesUnavailable,
        body: l10n.favouritesUnavailableBody,
        actionLabel: l10n.tryAgain,
        onAction: () => ref.invalidate(getFavorites),
      );
    }

    if (products.isEmpty) {
      return _FavouritesMessage(
        icon: Icons.favorite_outline_rounded,
        title: l10n.noFavoritesYet,
        body: l10n.favouritesProductsEmptyBody,
        actionLabel: l10n.favouritesBrowseProducts,
        onAction: () => context.push('/SearchScreen'),
      );
    }

    return SearchProductGrid(
      products: products,
      columns:
          isDesktop ? searchGridColumns(inner) : AgoraTokens.mobileGridColumns,
      gap: isDesktop ? AgoraTokens.webGridGap : AgoraTokens.mobileGridGapMax,
      // 1c's 132 on the phone, 3b's 186 against a column half again as wide.
      mediaHeight:
          isDesktop ? AgoraTokens.productMedia186 : AgoraTokens.productMedia132,
      padding: EdgeInsetsDirectional.fromSTEB(
        side,
        0,
        side,
        AgoraTokens.s26 + MediaQuery.paddingOf(context).bottom,
      ),
    );
  }

  Widget _storesSliver(
    BuildContext context,
    WidgetRef ref,
    List<Map<String, dynamic>>? stores,
    AsyncValue<Object?> state,
    double inner,
    double side,
  ) {
    final l10n = AppLocalizations.of(context)!;

    if (stores == null) {
      if (!state.hasError) return const _FavouritesPending();
      return _FavouritesMessage(
        icon: Icons.storefront_outlined,
        title: l10n.favouritesUnavailable,
        body: l10n.favouritesUnavailableBody,
        actionLabel: l10n.tryAgain,
        onAction: () => ref.invalidate(getFavoriteStores),
      );
    }

    if (stores.isEmpty) {
      return _FavouritesMessage(
        icon: Icons.storefront_outlined,
        title: l10n.favouritesStoresEmptyTitle,
        body: l10n.favouritesStoresEmptyBody,
        actionLabel: l10n.favouritesBrowseStores,
        onAction: () => context.push('/Ranked'),
      );
    }

    // A list of shop names is prose, not a gallery: above 900 it keeps the
    // reading column rather than spreading to 1120.
    final double listWidth = inner > AgoraTokens.webReadingColumnMax
        ? AgoraTokens.webReadingColumnMax
        : inner;
    final double gutter = side + (inner - listWidth) / 2;

    return SliverPadding(
      padding: EdgeInsetsDirectional.fromSTEB(
        gutter,
        0,
        gutter,
        AgoraTokens.s26 + MediaQuery.paddingOf(context).bottom,
      ),
      sliver: SliverList(
        delegate: SliverChildBuilderDelegate(
          (context, index) {
            // Odd indices are the 1px rule between rows — 2g's settings list
            // rhythm, so the two account surfaces read as one system.
            if (index.isOdd) return const _StoreRule();
            return _FavouriteStoreRow(data: stores[index ~/ 2]);
          },
          childCount: stores.length * 2 - 1,
        ),
      ),
    );
  }
}

/// "Favourites", a way back, and the tray.
class _Masthead extends ConsumerWidget {
  final Widget tabs;
  final bool isDesktop;

  const _Masthead({required this.tabs, required this.isDesktop});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;

    final TextStyle titleStyle = isDesktop
        ? (AgoraTokens.isArabic(context)
            ? AgoraTokens.arabic(AgoraTokens.displayMobile30)
            : AgoraTokens.displayMobile30.copyWith(letterSpacing: -0.5))
        : ref.localizedStyle(AgoraTokens.displayMobile22);

    final title = Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        const _BackButton(),
        const SizedBox(width: AgoraTokens.s14),
        Flexible(
          child: Text(
            l10n.youFavouritesLabel,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: titleStyle.copyWith(color: theme.colorScheme.onSurface),
          ),
        ),
      ],
    );

    if (!isDesktop) {
      // Stacked on a phone: the title keeps its line, the tray takes the full
      // column beneath it. At 320 that column is 284 and each segment 139 —
      // the tray can no more overflow than the page can.
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Align(alignment: AlignmentDirectional.centerStart, child: title),
          const SizedBox(height: AgoraTokens.s14),
          tabs,
        ],
      );
    }

    // A Wrap, as on 3c's and 4f's mastheads: at the narrow end of the desktop
    // range the tray drops under the title rather than crushing it, and
    // neither side can overflow.
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: AgoraTokens.s26,
      runSpacing: AgoraTokens.s14,
      children: <Widget>[
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: title,
        ),
        SizedBox(width: _tabsWidth, child: tabs),
      ],
    );
  }
}

/// 4f's back button, restated because 4f keeps it private.
///
/// Pops only when there is something beneath: this route is reachable by URL
/// on web, where popping would leave a blank history entry.
class _BackButton extends StatelessWidget {
  const _BackButton();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    // A back chevron carries reading direction, so it mirrors: the glyph
    // declares `matchTextDirection`, and `Icon` flips it in RTL itself.
    const icon = Icons.chevron_left_rounded;

    return Semantics(
      button: true,
      label: l10n.back,
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/');
            }
          },
          borderRadius: BorderRadius.circular(AgoraTokens.r10),
          child: Container(
            width: AgoraTokens.iconButton34,
            height: AgoraTokens.iconButton34,
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(AgoraTokens.r10),
              border: Border.all(
                color: theme.colorScheme.outline,
                width: AgoraTokens.hairlineWidth,
              ),
            ),
            child: Icon(
              icon,
              size: AgoraTokens.icon19,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}

/// "Products 12 · Stores 4" — 2f's segmented control, restated because 2f
/// keeps it private: 34-tall segments in a 3px tray, r8 in r11, the selected
/// segment accent with navy content.
///
/// A count is `null` until its list resolves, and the segment then shows its
/// label alone. Printing a 0 while a stream is in flight is how a page tells
/// somebody they have saved nothing when they have saved nine things.
class _FavouritesTabs extends ConsumerWidget {
  final _FavouritesTab selected;
  final int? productCount;
  final int? storeCount;
  final ValueChanged<_FavouritesTab> onChanged;

  const _FavouritesTabs({
    required this.selected,
    required this.productCount,
    required this.storeCount,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;

    // Redesign: the prototype's `.ma-segmented` — a `surface` tray with a
    // control edge (`outline`), the selected segment `primary-tint`.
    return Container(
      padding: const EdgeInsets.all(AgoraTokens.segmentedTrayPad),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AgoraTokens.r11),
        border: Border.all(
          color: theme.colorScheme.outline,
          width: AgoraTokens.hairlineWidth,
        ),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: _TabButton(
              label: l10n.searchSegmentProducts,
              count: productCount,
              isSelected: selected == _FavouritesTab.products,
              onTap: () => onChanged(_FavouritesTab.products),
            ),
          ),
          Expanded(
            child: _TabButton(
              label: l10n.searchSegmentStores,
              count: storeCount,
              isSelected: selected == _FavouritesTab.stores,
              onTap: () => onChanged(_FavouritesTab.stores),
            ),
          ),
        ],
      ),
    );
  }
}

class _TabButton extends ConsumerWidget {
  final String label;
  final int? count;
  final bool isSelected;
  final VoidCallback onTap;

  const _TabButton({
    required this.label,
    required this.count,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    // The selected segment is `primary-tint` with `primary` content.
    final foreground = isSelected
        ? theme.colorScheme.onPrimaryContainer
        : theme.colorScheme.onSurfaceVariant;
    final style =
        ref.localizedStyle(AgoraTokens.label13).copyWith(color: foreground);
    final value = count;

    return Semantics(
      button: true,
      selected: isSelected,
      label: value == null ? label : '$label $value',
      excludeSemantics: true,
      child: Material(
        color:
            isSelected ? theme.colorScheme.primaryContainer : Colors.transparent,
        borderRadius: BorderRadius.circular(AgoraTokens.r8),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AgoraTokens.r8),
          child: SizedBox(
            height: AgoraTokens.segmentedButtonHeight,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: style,
                  ),
                ),
                if (value != null) ...<Widget>[
                  const SizedBox(width: 6),
                  // A count beside a label is a numeral: Western digits, and
                  // exempt from text scaling so it cannot shove the label out
                  // of a 139-wide segment at 320.
                  MediaQuery.withNoTextScaling(
                    child: Text(
                      '$value',
                      textDirection: TextDirection.ltr,
                      maxLines: 1,
                      style: AgoraTokens.numerals(AgoraTokens.label12)
                          .copyWith(color: foreground),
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

/// One saved shop: its mark, its name, where it trades, and where it stands on
/// the board — the last of which is the only thing this product knows that a
/// generic marketplace does not.
///
/// [StoreRankChip] renders nothing at all for an unranked store rather than a
/// "#—" placeholder, which is why the meta line is a `Wrap`: it has one child
/// or two depending on the data, and it can wrap instead of overflowing.
class _FavouriteStoreRow extends ConsumerWidget {
  final Map<String, dynamic> data;

  const _FavouriteStoreRow({required this.data});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;

    final storeId = (data['id'] ??
            data['storeId'] ??
            data['store_id'] ??
            data['owner_id'] ??
            '')
        .toString();
    final name =
        (data['business_name'] ?? data['businessName'] ?? '').toString().trim();
    final city = (data['city'] ?? '').toString().trim();
    final photoUrl = resolveMediaUrl(
      data['photo_url'] ?? data['photoUrl'] ?? '',
      bucketCandidates: storeImageBuckets,
    );

    // A row with no business name is an incomplete store row, not an anonymous
    // shop. The word "Stores" is a label; the monogram beside it is the same
    // fallback 2b and 4f make.
    final headline = name.isEmpty ? l10n.storesLabel : name;

    return Semantics(
      button: true,
      label: city.isEmpty ? headline : '$headline, $city',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: storeId.isEmpty
              ? null
              : () => context.push(profileLocation(storeId)),
          child: ExcludeSemantics(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: _storeRowPad),
              child: Row(
                children: <Widget>[
                  _StoreMark(photoUrl: photoUrl, name: name),
                  const SizedBox(width: _storeGlyphGap),
                  // The only flexible child, against two fixed siblings: the
                  // identity absorbs every width from 284 up and ellipsises.
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Text(
                          headline,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: ref
                              .localizedStyle(AgoraTokens.title15)
                              .copyWith(color: theme.colorScheme.onSurface),
                        ),
                        const SizedBox(height: 4),
                        Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: AgoraTokens.s10,
                          runSpacing: 4,
                          children: <Widget>[
                            StoreRankChip(storeId: storeId),
                            if (city.isNotEmpty)
                              Text(
                                city,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: ref
                                    .localizedStyle(AgoraTokens.label115)
                                    .copyWith(
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AgoraTokens.s10),
                  _StoreFavouriteButton(storeId: storeId, storeName: name),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 48px, squared at r12, and a monogram when there is no photograph — 2b's and
/// 4f's choice. A generic shop glyph says "we have nothing"; an initial says
/// "this is them".
class _StoreMark extends StatelessWidget {
  final String photoUrl;
  final String name;

  const _StoreMark({required this.photoUrl, required this.name});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final initial = name.isEmpty ? '' : name.characters.first.toUpperCase();

    final Widget fallback = Container(
      alignment: Alignment.center,
      color: theme.colorScheme.surfaceContainerHighest,
      child: initial.isEmpty
          ? Icon(
              Icons.storefront_outlined,
              size: AgoraTokens.icon20,
              color: theme.colorScheme.onSurfaceVariant,
            )
          : Text(
              initial,
              // A mark, not prose: it cannot burst a 48px tile at any scale.
              textScaler: TextScaler.noScaling,
              style: AgoraTokens.title17
                  .copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
    );

    return ClipRRect(
      borderRadius: BorderRadius.circular(AgoraTokens.r12),
      child: SizedBox.square(
        dimension: AgoraTokens.logoTile48,
        child: photoUrl.isEmpty
            ? fallback
            : CachedNetworkImage(
                imageUrl: photoUrl,
                fit: BoxFit.cover,
                placeholder: (_, __) => fallback,
                errorWidget: (_, __, ___) => fallback,
              ),
      ),
    );
  }
}

/// The heart, backed by `unifiedFavoritesProvider` — the same controller the
/// product card's wishlist button uses, and the reason removal here is
/// optimistic: the override flips the glyph on the frame of the tap, the row
/// leaves the list when `getFavoriteStores` next emits, and a failed write
/// puts the heart back rather than leaving a lie on screen.
///
/// It is INERT until that controller hydrates, and this page is the one place
/// where that matters. `getFavoriteStores` and `unifiedFavoritesProvider` are
/// two different subscriptions to the same table, and the list can arrive
/// first: `FavoritesState.empty()` carries an empty `remoteStoreIds`, so an
/// ungated heart would render hollow on a page whose entire premise is that
/// these stores are saved — and a tap in that window would read `false`,
/// decide the store needs ADDING, and write an add for a store that is
/// already there. The row's own presence is the truth on that first frame, so
/// the glyph is filled and the control waits one stream frame.
///
/// After hydration the heart is a real toggle, not a one-way remove: a row
/// stays on screen until `getFavoriteStores` re-emits, and tapping it again in
/// that window puts the store back. That window is the only place
/// `favouritesSaveStore` is read, and it is a deliberate undo rather than an
/// unreachable string.
class _StoreFavouriteButton extends ConsumerWidget {
  final String storeId;
  final String storeName;

  const _StoreFavouriteButton({required this.storeId, required this.storeName});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (storeId.isEmpty) return const SizedBox.shrink();

    final theme = Theme.of(context);
    // All three watched unconditionally — a conditional `ref.watch` is not a
    // thing Riverpod supports.
    final isHydrated =
        ref.watch(unifiedFavoritesProvider.select((s) => s.isHydrated));
    final favourited = ref.watch(isStoreFavoritedProvider(storeId));
    final pending = ref.watch(isStoreFavoritePendingProvider(storeId));

    final isFavourite = isHydrated ? favourited : true;
    final isBusy = !isHydrated || pending;
    final label = ref.l(
      (l) => isFavourite ? l.favouritesRemoveStore : l.favouritesSaveStore,
    );

    return Semantics(
      button: true,
      label: label,
      child: IconButton(
        // The spec's minimum target, not Material's 48: this is the row's
        // secondary action beside a 48px mark.
        constraints: const BoxConstraints(
          minWidth: AgoraTokens.minTarget,
          minHeight: AgoraTokens.minTarget,
        ),
        padding: EdgeInsets.zero,
        visualDensity: VisualDensity.compact,
        tooltip: label,
        onPressed: isBusy
            ? null
            : () => ref.read(unifiedFavoritesProvider.notifier).toggleStore(
                  storeId: storeId,
                  storeName: storeName.isEmpty ? null : storeName,
                ),
        icon: Icon(
          isFavourite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
          size: AgoraTokens.icon20,
          color: isFavourite
              ? theme.colorScheme.error
              : theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

/// The 1px rule between store rows — 2g's settings rule, so the account's two
/// list surfaces read as one.
class _StoreRule extends StatelessWidget {
  const _StoreRule();

  @override
  Widget build(BuildContext context) {
    return Divider(
      height: AgoraTokens.hairlineWidth,
      thickness: AgoraTokens.hairlineWidth,
      color: Theme.of(context).colorScheme.outlineVariant,
    );
  }
}

/// An empty state or a failure — 4f's one shape for both, always with a route
/// onward. A sliver, so it fills the remaining viewport without fighting the
/// masthead above it.
class _FavouritesMessage extends ConsumerWidget {
  final IconData icon;
  final String title;
  final String body;
  final String actionLabel;
  final VoidCallback onAction;

  const _FavouritesMessage({
    required this.icon,
    required this.title,
    required this.body,
    required this.actionLabel,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    // `hasScrollBody: false` measures the child's max intrinsic height and
    // grows the sliver past the viewport when the content is taller — the
    // OUTER `CustomScrollView` then scrolls it, which is why there is no inner
    // `SingleChildScrollView` here. Nesting one would be a second scrollable
    // that can never scroll (this sliver lays it out at exactly the height it
    // asked for), and `RenderSliverFillRemaining` asserts against a scrollable
    // child for that reason.
    return SliverFillRemaining(
      hasScrollBody: false,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(AgoraTokens.s22),
          child: ConstrainedBox(
            constraints:
                const BoxConstraints(maxWidth: AgoraTokens.webReadingColumnMax),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(
                  icon,
                  size: AgoraTokens.icon24,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                const SizedBox(height: AgoraTokens.s18),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: ref
                      .localizedStyle(AgoraTokens.title17)
                      .copyWith(color: theme.colorScheme.onSurface),
                ),
                const SizedBox(height: AgoraTokens.s10),
                Text(
                  body,
                  textAlign: TextAlign.center,
                  style: ref
                      .localizedStyle(AgoraTokens.body135)
                      .copyWith(color: theme.colorScheme.onSurfaceVariant),
                ),
                const SizedBox(height: AgoraTokens.s18),
                SizedBox(
                  height: AgoraTokens.primaryButtonMin,
                  child: ElevatedButton(
                    onPressed: onAction,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: theme.colorScheme.primary,
                      foregroundColor: theme.colorScheme.onPrimary,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AgoraTokens.r14),
                      ),
                    ),
                    child: Text(
                      actionLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ref.localizedStyle(AgoraTokens.title15),
                    ),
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

/// The page's shape while a stream is still in flight — the same surface it
/// becomes, so the transition is not a flash of a different screen.
class _FavouritesPending extends StatelessWidget {
  const _FavouritesPending();

  @override
  Widget build(BuildContext context) {
    return const SliverFillRemaining(
      hasScrollBody: false,
      child: Center(
        child: SizedBox.square(
          dimension: AgoraTokens.icon24,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      ),
    );
  }
}
