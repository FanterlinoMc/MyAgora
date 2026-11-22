// The catalogue column of screen 4b — "Tabs underline 3px · label 15/700 ·
// Grid 4-col gap 18 · media 168 h r16".
//
// HONESTY:
// - Tab counts are the lengths of the lists actually loaded — 2b's rule. Until
//   a list has loaded its tab carries no number, never a zero.
// - "About" appears only when the store has written a description. Its hours
//   and address are already on the card, so without a description the tab
//   would be a second copy of the card.
// - "All categories ▾" lists the categories this store's products actually
//   carry, and appears only when there are two or more to choose between.
// - "ONLY 3 LEFT" is 1d's own low-stock rule over the real stock columns. The
//   sold-out state is deliberately not badged: `stock_count` and `quantity`
//   both default to 0 and the product form writes neither, so "sold out" and
//   "never recorded" are the same row, and a grid of "Out of stock" tiles
//   would be a claim about data nobody entered. Low stock needs a positive
//   count, which only a real write produces.

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../Models/product.dart';
import '../../../../Models/store.dart';
import '../../../../Widgets/design_tokens.dart';
import '../../../../Widgets/empty_states.dart';
import '../../../../helpers/localization_helper.dart';
import '../../../../helpers/remote_image_decode.dart';
import '../../../../helpers/router.dart' show productLocation;
import '../../../../helpers/streams_providers.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../categroise/views/enhanced_feed.dart';
import '../../../store/products/components/product_detail_data.dart'
    show productEffectiveStock, productIsLowStock;
import '../../explore/category_theme.dart' show localizedCategoryTitle;
import '../components/store_order.dart'
    show StoreTileOrderSlot, storeTileOrderExtent, storeTileOrderGap;
import '../components/store_products_grid.dart'
    show
        storeCatalogueCategoryProvider,
        storeCatalogueFiltered,
        storeProfileProductsProvider;
import '../components/store_profile_data.dart';

/// Which part of the catalogue is showing on desktop.
enum StoreDesktopSection { products, feed, about }

/// Keyed by store: two profiles on the navigation stack must not share a tab.
/// Separate from 2b's `storeProfileSectionProvider`, which has no About.
final storeDesktopSectionProvider = StateProvider.autoDispose
    .family<StoreDesktopSection, String>(
        (ref, storeId) => StoreDesktopSection.products);

/// The catalogue's order. Newest first is the default — what a returning
/// shopper wants to see is what changed.
enum StoreCatalogueOrder { newest, priceLowHigh, priceHighLow }

final storeCatalogueOrderProvider = StateProvider.autoDispose
    .family<StoreCatalogueOrder, String>(
        (ref, storeId) => StoreCatalogueOrder.newest);

// The selected category (`storeCatalogueCategoryProvider`) and the category
// list (`storeCatalogueCategories`) live in `components/store_products_grid.dart`,
// shared with 2b's category tabs so the two compositions always agree.

/// Products for the active category and order.
///
/// A category that no longer exists in the list (the store edited it away)
/// reads as "All" rather than as an empty grid (`storeCatalogueFiltered`).
List<ProductModel> storeCatalogueView(
  List<ProductModel> products, {
  required String? category,
  required StoreCatalogueOrder order,
}) {
  // A copy: the filter hands back the provider's own list for All, and this
  // sorts in place.
  final visible = List<ProductModel>.of(
    storeCatalogueFiltered(products, category: category),
  );

  switch (order) {
    case StoreCatalogueOrder.newest:
      visible.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    case StoreCatalogueOrder.priceLowHigh:
      visible.sort((a, b) => a.price.compareTo(b.price));
    case StoreCatalogueOrder.priceHighLow:
      visible.sort((a, b) => b.price.compareTo(a.price));
  }
  return visible;
}

/// The narrowest a tile may be before the grid drops a column. Below about
/// 130 a four-digit price in 15/900 no longer fits beside its currency word,
/// so the catalogue at the 900 floor (456 wide) runs three columns of 140
/// rather than four of 100.
const double _minTileWidth = 130;

/// Four columns at the spec's canvas, fewer only when a column would fall
/// under [_minTileWidth]. Never fewer than two, the mobile grid's count.
int storeCatalogueColumns(double width) {
  var columns = AgoraTokens.webGridColumns;
  while (columns > AgoraTokens.mobileGridColumns &&
      (width - AgoraTokens.webGridGap * (columns - 1)) / columns <
          _minTileWidth) {
    columns--;
  }
  return columns;
}

const double _menuMaxWidth = 150;

/// "Products 34 · Feed 12 · About" with the category and order menus beside
/// them. A [Wrap] rather than a pinned Row: at the 900 floor the catalogue is
/// 456 wide and three tabs plus two menus need about 490, so the menus drop
/// under the tabs instead of overflowing. A pinned header has to declare its
/// height before it lays out, which a bar that may be one line or two cannot
/// do honestly — so on desktop the bar scrolls with the goods. The card beside
/// it is what stays.
class StoreDesktopSectionBar extends ConsumerWidget {
  final StoreModel store;

  /// The section the page is actually showing — resolved by the page, so the
  /// underline and the body can never disagree (About falls back to Products
  /// if the description disappears while it is open).
  final StoreDesktopSection section;

  /// Null while the count is unknown — the tab then shows its label alone.
  final int? productCount;
  final int? postCount;
  final bool hasAbout;

  /// The product categories on offer; the menu needs two to be a choice.
  final List<String> categories;

  const StoreDesktopSectionBar({
    super.key,
    required this.store,
    required this.section,
    required this.productCount,
    required this.postCount,
    required this.hasAbout,
    required this.categories,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final notifier = ref.read(storeDesktopSectionProvider(store.id).notifier);

    final showCategories =
        section == StoreDesktopSection.products && categories.length >= 2;
    final showOrder =
        section == StoreDesktopSection.products && (productCount ?? 0) >= 2;

    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: AgoraTokens.hairlineOn(context),
            width: AgoraTokens.hairlineWidth,
          ),
        ),
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: AgoraTokens.s18,
        runSpacing: AgoraTokens.s10,
        children: <Widget>[
          Wrap(
            spacing: AgoraTokens.s22,
            children: <Widget>[
              _SectionTab(
                label: l10n.products,
                count: productCount,
                selected: section == StoreDesktopSection.products,
                onTap: () => notifier.state = StoreDesktopSection.products,
              ),
              _SectionTab(
                // The redesign names this tab "Posts" (Arabic المنشورات).
                label: l10n.storeTabPosts,
                count: postCount,
                selected: section == StoreDesktopSection.feed,
                onTap: () => notifier.state = StoreDesktopSection.feed,
              ),
              if (hasAbout)
                _SectionTab(
                  label: l10n.about,
                  count: null,
                  selected: section == StoreDesktopSection.about,
                  onTap: () => notifier.state = StoreDesktopSection.about,
                ),
            ],
          ),
          if (showCategories || showOrder)
            Padding(
              padding: const EdgeInsetsDirectional.only(bottom: 6),
              child: Wrap(
                spacing: AgoraTokens.s10,
                runSpacing: AgoraTokens.s10,
                children: <Widget>[
                  if (showCategories)
                    _CategoryMenu(storeId: store.id, categories: categories),
                  if (showOrder) _OrderMenu(storeId: store.id),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// A 15/700 label over a 3px rule — 2b's tab at the desktop label size.
class _SectionTab extends ConsumerWidget {
  final String label;
  final int? count;
  final bool selected;
  final VoidCallback onTap;

  const _SectionTab({
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final color = selected
        ? theme.colorScheme.onSurface
        : theme.colorScheme.onSurface.withOpacity(0.55);

    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsetsDirectional.only(top: 12),
          // `IntrinsicWidth` lets the rule stretch to the label's measured
          // width; inside a Wrap the cross axis is otherwise unbounded. Same
          // construction as 2b's `_SectionTab`.
          child: IntrinsicWidth(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      label,
                      maxLines: 1,
                      style: ref
                          .localizedStyle(AgoraTokens.title15)
                          .copyWith(color: color),
                    ),
                    if (count != null) ...<Widget>[
                      const SizedBox(width: 6),
                      Text(
                        localeInt(context, count!),
                        maxLines: 1,
                        style: ref.localizedStyle(AgoraTokens.label13).copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 9),
                // Drawn in both states so the label never shifts by 3px.
                Container(
                  height: AgoraTokens.tabUnderline,
                  decoration: BoxDecoration(
                    color: selected
                        ? theme.colorScheme.primary
                        : Colors.transparent,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(AgoraTokens.tabUnderline),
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

/// "All categories ▾".
class _CategoryMenu extends ConsumerWidget {
  final String storeId;
  final List<String> categories;

  /// `PopupMenuButton` cannot select null, so "All" is the empty string.
  static const String _all = '';

  const _CategoryMenu({required this.storeId, required this.categories});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final selected = ref.watch(storeCatalogueCategoryProvider(storeId));

    String? labelOf(String? key) {
      if (key == null) return null;
      for (final category in categories) {
        if (category.toLowerCase() == key) return category;
      }
      return null;
    }

    final selectedLabel = labelOf(selected);

    // Shown through `localizedCategoryTitle`, as 2b's category tabs are; the
    // value selected stays the lower-cased stored label.
    return _MenuControl<String>(
      label: selectedLabel == null
          ? l10n.storeAllCategories
          : localizedCategoryTitle(l10n, selectedLabel),
      active: selectedLabel != null,
      tooltip: l10n.searchFilterCategory,
      initialValue: selectedLabel == null ? _all : selected!,
      entries: <MapEntry<String, String>>[
        MapEntry<String, String>(_all, l10n.storeAllCategories),
        for (final category in categories)
          MapEntry<String, String>(
            category.toLowerCase(),
            localizedCategoryTitle(l10n, category),
          ),
      ],
      onSelected: (value) => ref
          .read(storeCatalogueCategoryProvider(storeId).notifier)
          .state = value == _all ? null : value,
    );
  }
}

/// "Newest ▾" — 3b's order vocabulary, reused.
class _OrderMenu extends ConsumerWidget {
  final String storeId;

  const _OrderMenu({required this.storeId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final order = ref.watch(storeCatalogueOrderProvider(storeId));

    String labelOf(StoreCatalogueOrder option) {
      switch (option) {
        case StoreCatalogueOrder.newest:
          return l10n.searchOrderNewest;
        case StoreCatalogueOrder.priceLowHigh:
          return l10n.searchOrderPriceLowHigh;
        case StoreCatalogueOrder.priceHighLow:
          return l10n.searchOrderPriceHighLow;
      }
    }

    return _MenuControl<StoreCatalogueOrder>(
      label: labelOf(order),
      active: false,
      tooltip: l10n.searchOrderTooltip,
      initialValue: order,
      entries: <MapEntry<StoreCatalogueOrder, String>>[
        for (final option in StoreCatalogueOrder.values)
          MapEntry<StoreCatalogueOrder, String>(option, labelOf(option)),
      ],
      onSelected: (value) =>
          ref.read(storeCatalogueOrderProvider(storeId).notifier).state = value,
    );
  }
}

/// A capped menu control — 4g's toolbar menu shape. Capped so a long label
/// beside flexible text cannot push the bar into an overflow at a raised text
/// scale; the label ellipsises instead.
class _MenuControl<T> extends ConsumerWidget {
  final String label;
  final bool active;
  final String tooltip;
  final T initialValue;
  final List<MapEntry<T, String>> entries;
  final ValueChanged<T> onSelected;

  const _MenuControl({
    required this.label,
    required this.active,
    required this.tooltip,
    required this.initialValue,
    required this.entries,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    // Active is the redesign's selected chip: plum label and edge on the
    // plum tint. At rest: the card fill with a control edge.
    final foreground = active ? colorScheme.primary : colorScheme.onSurface;

    return PopupMenuButton<T>(
      initialValue: initialValue,
      tooltip: tooltip,
      position: PopupMenuPosition.under,
      onSelected: onSelected,
      itemBuilder: (context) => <PopupMenuEntry<T>>[
        for (final entry in entries)
          PopupMenuItem<T>(
            value: entry.key,
            child: Text(
              entry.value,
              style: ref.localizedStyle(AgoraTokens.label13),
            ),
          ),
      ],
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AgoraTokens.r12),
      ),
      child: Container(
        constraints: const BoxConstraints(
          minHeight: AgoraTokens.minTarget,
          maxWidth: _menuMaxWidth,
        ),
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: AgoraTokens.s10,
          vertical: 6,
        ),
        decoration: BoxDecoration(
          color: active
              ? colorScheme.primaryContainer
              : colorScheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(AgoraTokens.r9),
          border: Border.all(
            color: active ? colorScheme.primary : colorScheme.outline,
            width: AgoraTokens.hairlineWidth,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: ref
                    .localizedStyle(AgoraTokens.label12)
                    .copyWith(color: foreground),
              ),
            ),
            const SizedBox(width: 4),
            Icon(
              Icons.expand_more_rounded,
              size: AgoraTokens.icon15,
              color: colorScheme.onSurface.withOpacity(0.6),
            ),
          ],
        ),
      ),
    );
  }
}

/// The products, as a 4-up grid at the spec's canvas.
class StoreDesktopProductsSliver extends ConsumerWidget {
  final String storeId;

  /// The catalogue column's width, from which the column count is derived.
  final double width;

  /// Whether each tile carries its order slot; 2b's rule
  /// (`storeTakesTileOrders`), decided by the page.
  final bool ordering;

  const StoreDesktopProductsSliver({
    super.key,
    required this.storeId,
    required this.width,
    this.ordering = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final productsAsync = ref.watch(storeProfileProductsProvider(storeId));
    final category = ref.watch(storeCatalogueCategoryProvider(storeId));
    final order = ref.watch(storeCatalogueOrderProvider(storeId));

    return productsAsync.when(
      loading: () => const SliverFillRemaining(
        hasScrollBody: false,
        child: Center(child: CircularProgressIndicator()),
      ),
      // Same reasoning as 2b's grid: a failed fetch is not a store with an
      // empty catalogue.
      error: (_, __) {
        final l10n = AppLocalizations.of(context)!;
        return SliverFillRemaining(
          hasScrollBody: false,
          child: EmptyStates.genericEmpty(
            context,
            title: l10n.somethingWentWrong,
            message: l10n.productsLoadFailedBody,
            icon: Icons.cloud_off_rounded,
            actionLabel: l10n.retry,
            onAction: () => ref.invalidate(
              getProductsFamily((storeId: storeId, productType: '')),
            ),
          ),
        );
      },
      data: (products) {
        if (products.isEmpty) {
          return SliverFillRemaining(
            hasScrollBody: false,
            child: EmptyStates.noProducts(context, false),
          );
        }

        final visible =
            storeCatalogueView(products, category: category, order: order);

        return SliverPadding(
          padding: const EdgeInsetsDirectional.only(
            top: AgoraTokens.s18,
            bottom: AgoraTokens.s26,
          ),
          sliver: SliverGrid(
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: storeCatalogueColumns(width),
              crossAxisSpacing: AgoraTokens.webGridGap,
              mainAxisSpacing: AgoraTokens.webGridGap,
              // Height, not aspect ratio: the media is a fixed 168 and only
              // the two text lines under it move — 2b's reasoning.
              mainAxisExtent: _tileExtent(context, ref, ordering: ordering),
            ),
            delegate: SliverChildBuilderDelegate(
              (context, index) => _CatalogueTile(
                product: visible[index],
                ordering: ordering,
              ),
              childCount: visible.length,
            ),
          ),
        );
      },
    );
  }

  /// Media plus however tall the name and price actually render at the
  /// active locale and text scale — 2b's derivation at 4b's sizes.
  static double _tileExtent(
    BuildContext context,
    WidgetRef ref, {
    required bool ordering,
  }) {
    final scaler = MediaQuery.textScalerOf(context);

    double lineOf(TextStyle style) =>
        scaler.scale(style.fontSize ?? 14) * (style.height ?? 1.35);

    return AgoraTokens.productMedia168 +
        _mediaToName +
        lineOf(ref.localizedStyle(AgoraTokens.label13)) +
        _nameToPrice +
        lineOf(AgoraTokens.numerals(AgoraTokens.title15)) +
        _tileSlack +
        storeTileOrderExtent(ordering: ordering);
  }
}

const double _mediaToName = AgoraTokens.s10;
const double _nameToPrice = 4;

/// Two pixels against the strut, as on 2b: the price line mixes a 15/900
/// numeral with a currency word at another size.
const double _tileSlack = 2;

/// Media 168 r16, a one-line name, the price, and (with [ordering]) the
/// order slot, a sibling of the tile's tap target as on 2b.
class _CatalogueTile extends ConsumerWidget {
  final ProductModel product;
  final bool ordering;

  const _CatalogueTile({required this.product, required this.ordering});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final lowStock = productIsLowStock(product);

    final tile = Semantics(
      button: true,
      label: product.name,
      child: InkWell(
        // `productLocation` drops an empty store id instead of sending
        // `?storeId=` with nothing after it.
        onTap: () => context.push(
          productLocation(productId: product.id, storeId: product.storeId),
        ),
        borderRadius: BorderRadius.circular(AgoraTokens.r16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            ClipRRect(
              borderRadius: BorderRadius.circular(AgoraTokens.r16),
              child: SizedBox(
                height: AgoraTokens.productMedia168,
                width: double.infinity,
                child: Stack(
                  fit: StackFit.expand,
                  children: <Widget>[
                    _CatalogueMedia(url: product.photoUrl),
                    if (lowStock)
                      PositionedDirectional(
                        top: 8,
                        start: 8,
                        end: 8,
                        child: Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: _StockBadge(
                            label: ref.eyebrow(
                              l10n.onlyNLeft(productEffectiveStock(product)),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: _mediaToName),
            Text(
              product.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: ref
                  .localizedStyle(AgoraTokens.label13)
                  .copyWith(color: theme.colorScheme.onSurface),
            ),
            const SizedBox(height: _nameToPrice),
            // Western digits at 900 in both languages; the currency word
            // follows the locale — 2b's price line.
            Text.rich(
              TextSpan(
                children: <InlineSpan>[
                  TextSpan(
                    text: latinPrice(product.price),
                    style: AgoraTokens.numerals(AgoraTokens.title15),
                  ),
                  const TextSpan(text: ' '),
                  TextSpan(
                    text: l10n.egp,
                    style: ref.localizedStyle(AgoraTokens.label115),
                  ),
                ],
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textDirection: TextDirection.ltr,
              style: TextStyle(color: theme.colorScheme.onSurface),
            ),
          ],
        ),
      ),
    );

    if (!ordering) return tile;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        tile,
        const SizedBox(height: storeTileOrderGap),
        StoreTileOrderSlot(product: product),
      ],
    );
  }
}

/// "ONLY 3 LEFT", painted on the photograph — so navy behind it in both
/// themes, the way 2b's back button sits over the cover.
class _StockBadge extends ConsumerWidget {
  final String label;

  const _StockBadge({required this.label});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: 8,
        vertical: 4,
      ),
      decoration: BoxDecoration(
        color: AgoraTokens.navy.withOpacity(0.78),
        borderRadius: BorderRadius.circular(AgoraTokens.pill),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: ref
            .localizedStyle(AgoraTokens.eyebrow95)
            .copyWith(color: AgoraTokens.ink),
      ),
    );
  }
}

/// A product photo, or the quiet block a missing one gets everywhere on 2b.
class _CatalogueMedia extends StatelessWidget {
  final String? url;

  const _CatalogueMedia({required this.url});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final placeholder = ColoredBox(
      color: theme.colorScheme.surfaceContainerHighest,
      child: Center(
        child: Icon(
          Icons.image_outlined,
          size: AgoraTokens.icon22,
          color: theme.colorScheme.onSurfaceVariant.withOpacity(0.6),
        ),
      ),
    );

    final resolved = (url ?? '').trim();
    if (resolved.isEmpty) return placeholder;

    // Decoded at the 168-high tile, not at camera size: see
    // `remote_image_decode.dart`.
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        return CachedNetworkImage(
          imageUrl: resolved,
          fit: BoxFit.cover,
          memCacheWidth: coverDecodeWidth(
            context,
            constraints.maxWidth,
            constraints.maxHeight,
          ),
          imageRenderMethodForWeb: remoteImageWebRender,
          placeholder: (_, __) => placeholder,
          errorWidget: (_, __, ___) => placeholder,
        );
      },
    );
  }
}

/// The store's posts — 4d's card composition, at 4d's column width.
///
/// Reads `getStorePostsFamily` keyed on [store], as 2b does. The note this
/// comment used to carry — that the posts provider resolved its own store
/// through `resolvedProfileStoreProvider`, and that on this page the two
/// happened to be the same store — stopped being true the moment an owner
/// could open their *own* storefront from the account destination while
/// `cacheState.randomString` still held a rival's id. The id is passed now.
class StoreDesktopFeedSliver extends ConsumerWidget {
  final StoreModel store;

  const StoreDesktopFeedSliver({super.key, required this.store});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final postsKey = (storeId: store.id, ownerId: store.ownerId);
    final postsAsync = ref.watch(getStorePostsFamily(postsKey));

    return postsAsync.when(
      loading: () => const SliverFillRemaining(
        hasScrollBody: false,
        child: Center(child: CircularProgressIndicator()),
      ),
      // Not `noFeedPosts`: the provider surfaces its failures now, so this
      // branch means the request failed, not that the store is quiet.
      error: (_, __) => SliverFillRemaining(
        hasScrollBody: false,
        child: EmptyStates.feedLoadFailed(
          context,
          onRetry: () => ref.invalidate(getStorePostsFamily(postsKey)),
        ),
      ),
      data: (posts) {
        if (posts.isEmpty) {
          return SliverFillRemaining(
            hasScrollBody: false,
            child: EmptyStates.noFeedPosts(context),
          );
        }

        // Rows keyed by post id with a key-to-index map, as 2b's
        // `ProfileFeedSliver` and feed's `feed_post_list.dart`: after a delete
        // the rows below keep their video players instead of restarting.
        final indexById = <String, int>{
          for (var i = 0; i < posts.length; i++) posts[i].id: i,
        };

        return SliverPadding(
          padding: const EdgeInsetsDirectional.only(
            top: AgoraTokens.s18,
            bottom: AgoraTokens.s26,
          ),
          sliver: SliverList(
            delegate: SliverChildBuilderDelegate(
              (context, index) => Padding(
                // The row's outermost widget carries the key.
                key: ValueKey<String>(posts[index].id),
                padding: EdgeInsetsDirectional.only(
                  top: index == 0 ? 0 : AgoraTokens.s18,
                ),
                child: Align(
                  alignment: AlignmentDirectional.topStart,
                  // 4d's feed column: a caption at this measure reads as a
                  // sentence, and the catalogue at 1440 would give it 996.
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: AgoraTokens.webFeedColumnWidth,
                    ),
                    child: Container(
                      clipBehavior: Clip.antiAlias,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(AgoraTokens.r20),
                        border: Border.all(
                          color: AgoraTokens.hairlineOn(context),
                          width: AgoraTokens.hairlineWidth,
                        ),
                      ),
                      child: EnhancedFeedPost(
                        post: posts[index],
                        allPosts: posts,
                        currentIndex: index,
                        variant: FeedPostVariant.card,
                        showDivider: false,
                        // Already on this store's page (2b's rule).
                        showStoreLinks: false,
                      ),
                    ),
                  ),
                ),
              ),
              childCount: posts.length,
              findChildIndexCallback: (key) =>
                  key is ValueKey<String> ? indexById[key.value] : null,
            ),
          ),
        );
      },
    );
  }
}

/// The store's own description, at prose width, with the hours and address
/// under it. Only reachable when the description exists — see the header.
class StoreDesktopAboutSliver extends ConsumerWidget {
  final StoreModel store;

  const StoreDesktopAboutSliver({super.key, required this.store});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final hours = store.workingHours.trim();
    final address = store.address.trim().isNotEmpty
        ? store.address.trim()
        : store.city.trim();

    return SliverPadding(
      padding: const EdgeInsetsDirectional.only(
        top: AgoraTokens.s22,
        bottom: AgoraTokens.s26,
      ),
      sliver: SliverToBoxAdapter(
        child: Align(
          alignment: AlignmentDirectional.topStart,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AgoraTokens.webReadingColumnMax,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  store.description.trim(),
                  style: ref
                      .localizedStyle(AgoraTokens.body145)
                      .copyWith(color: theme.colorScheme.onSurface),
                ),
                // Structured hours live on the card beside this tab (status
                // line and table), so they are not drawn a second time here.
                // Without them, the owner's free text, verbatim.
                if (store.openingHours == null && hours.isNotEmpty) ...<Widget>[
                  const SizedBox(height: AgoraTokens.s22),
                  _AboutFact(label: l10n.workingHours, value: hours),
                ],
                if (address.isNotEmpty) ...<Widget>[
                  const SizedBox(height: AgoraTokens.s16),
                  _AboutFact(label: l10n.location, value: address),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A label over the owner's own words, verbatim.
class _AboutFact extends ConsumerWidget {
  final String label;
  final String value;

  const _AboutFact({required this.label, required this.value});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(
          label,
          style: ref
              .localizedStyle(AgoraTokens.label12)
              .copyWith(color: theme.colorScheme.onSurfaceVariant),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: ref
              .localizedStyle(AgoraTokens.body135)
              .copyWith(color: theme.colorScheme.onSurface),
        ),
      ],
    );
  }
}
