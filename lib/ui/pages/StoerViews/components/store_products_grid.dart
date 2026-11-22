// The store's products — spec 2b: "Product grid 2-col gap 12 · media 122 h r14".
//
// This replaces the nested per-type TabBar the profile used to carry, which
// split the goods by fulfilment type. What a shopper filters by is what the
// goods are, so the only row above the grid is the store's own product
// categories (`StoreCategoryTabs`), and only when there are two to choose
// between.
//
// The category derivation and the selected category live here, below both
// compositions, so 2b's tabs and 4b's category menu read one list and one
// selection and can never disagree.

import 'dart:math' as math;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../Models/product.dart';
import '../../../../Widgets/design_tokens.dart';
import '../../../../Widgets/empty_states.dart';
import '../../../../helpers/localization_helper.dart';
import '../../../../helpers/remote_image_decode.dart';
import '../../../../helpers/router.dart' show productLocation;
import '../../../../helpers/streams_providers.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../store/products/components/product_detail_data.dart'
    show productCategoryLabel;
import 'store_order.dart';
import 'store_profile_data.dart';

/// Active products for [storeId], newest listing order as the repository
/// returns them.
final storeProfileProductsProvider = Provider.autoDispose
    .family<AsyncValue<List<ProductModel>>, String>((ref, storeId) {
  if (storeId.isEmpty) {
    return const AsyncValue.data(<ProductModel>[]);
  }

  return ref
      .watch(getProductsFamily((storeId: storeId, productType: '')))
      .whenData((products) =>
          products.where((product) => product.isActive).toList(growable: false));
});

/// The selected product category on a store's page, lower-cased; null is All.
///
/// Keyed by store: two profiles on the navigation stack must not share a
/// filter. Read by both compositions (2b's category tabs, 4b's category menu),
/// so a window crossing the 900 breakpoint keeps the shopper's choice.
final storeCatalogueCategoryProvider =
    StateProvider.autoDispose.family<String?, String>((ref, storeId) => null);

/// The customer-facing categories the store's products carry, in first-seen
/// order, de-duplicated case-insensitively. Each is the product's stored
/// category as `productCategoryLabel` normalises it; display it through
/// `localizedCategoryTitle`, compare it lower-cased. Products with no category
/// contribute nothing, so they appear only under All.
List<String> storeCatalogueCategories(List<ProductModel> products) {
  final seen = <String>{};
  final labels = <String>[];
  for (final product in products) {
    final label = productCategoryLabel(product);
    if (label.isEmpty) continue;
    if (seen.add(label.toLowerCase())) labels.add(label);
  }
  return labels;
}

/// [selected] if it still names one of [categories], otherwise null (All).
///
/// A category the store has since edited away reads as All rather than as an
/// empty grid under a tab that no longer exists.
String? storeCatalogueActiveCategory(
  List<String> categories,
  String? selected,
) {
  if (selected == null || selected.isEmpty) return null;
  for (final category in categories) {
    if (category.toLowerCase() == selected) return selected;
  }
  return null;
}

/// The products under [category] (a lower-cased key, null for All), in the
/// order given. Never sorts, and returns [products] itself for All, so a
/// caller that sorts must copy first.
List<ProductModel> storeCatalogueFiltered(
  List<ProductModel> products, {
  required String? category,
}) {
  final active = storeCatalogueActiveCategory(
    storeCatalogueCategories(products),
    category,
  );
  if (active == null) return products;
  return products
      .where((product) => productCategoryLabel(product).toLowerCase() == active)
      .toList(growable: false);
}

/// The products half of the profile, filtered to the selected category.
class StoreProductsSliver extends ConsumerWidget {
  final String storeId;

  /// The least scroll extent the grid takes, its padding included.
  ///
  /// Zero by default. The profile passes the viewport less its pinned header
  /// while the category tabs show, so a short category still leaves the page
  /// long enough for the header to stay pinned: without it, choosing a
  /// category with two products from deep in the grid clamps the scroll back
  /// up to the store's identity. The extra room is added as bottom padding.
  final double minExtent;

  /// Whether each tile carries its order slot (Add, Added or "Out of stock").
  /// The page decides, from `storeTakesTileOrders`: never on the owner's own
  /// shop or a store known to be refusing orders.
  final bool ordering;

  const StoreProductsSliver({
    super.key,
    required this.storeId,
    this.minExtent = 0,
    this.ordering = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final productsAsync = ref.watch(storeProfileProductsProvider(storeId));
    final category = ref.watch(storeCatalogueCategoryProvider(storeId));

    return productsAsync.when(
      // A bare adapter would leave the section bar hanging over blank space;
      // `SliverFillRemaining` gives the state the rest of the viewport.
      loading: () => const SliverFillRemaining(
        hasScrollBody: false,
        child: Center(child: CircularProgressIndicator()),
      ),
      // A failed fetch, not a store that genuinely has nothing for sale: said
      // as a load failure, or a network error reads as an empty shopfront.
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

        // Never empty: the categories come from these products, and a key
        // that no longer matches reads as All.
        final visible = storeCatalogueFiltered(products, category: category);
        final tileExtent = _tileExtent(context, ref, ordering: ordering);
        final rows = (visible.length / AgoraTokens.mobileGridColumns).ceil();
        final gridExtent = AgoraTokens.s14 +
            tileExtent * rows +
            AgoraTokens.mobileGridGap * math.max(0, rows - 1);
        final bottom = math.max(AgoraTokens.s26, minExtent - gridExtent);

        return SliverPadding(
          padding: EdgeInsetsDirectional.fromSTEB(
            AgoraTokens.mobilePageInset,
            AgoraTokens.s14,
            AgoraTokens.mobilePageInset,
            bottom,
          ),
          sliver: SliverGrid(
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: AgoraTokens.mobileGridColumns,
              crossAxisSpacing: AgoraTokens.mobileGridGap,
              mainAxisSpacing: AgoraTokens.mobileGridGap,
              // Height, not aspect ratio: the media is a fixed 122 and only
              // the two text lines under it move, so tying the whole tile to
              // the column width would resize the photograph every time the
              // frame changed.
              mainAxisExtent: tileExtent,
            ),
            delegate: SliverChildBuilderDelegate(
              (context, index) => _ProductTile(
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

  /// Media, plus however tall the name and price actually render.
  ///
  /// Derived rather than constant: Arabic sits 2px smaller but at 1.45 leading
  /// in Alexandria, which is *taller* than the Latin line it replaces, and the
  /// user's text scale moves both. A hardcoded extent overflows one of those
  /// combinations.
  static double _tileExtent(
    BuildContext context,
    WidgetRef ref, {
    required bool ordering,
  }) {
    final scaler = MediaQuery.textScalerOf(context);

    double lineOf(TextStyle style) =>
        // Roboto's own line box is about 1.17× its size; 1.35 leaves the
        // descender room a tight ratio would clip.
        scaler.scale(style.fontSize ?? 14) * (style.height ?? 1.35);

    return AgoraTokens.productMediaMobile +
        _mediaToName +
        lineOf(ref.localizedStyle(AgoraTokens.label125)) +
        _nameToPrice +
        lineOf(AgoraTokens.numerals(AgoraTokens.title15)) +
        _tileSlack +
        storeTileOrderExtent(ordering: ordering);
  }
}

const double _mediaToName = 8;
const double _nameToPrice = 4;

/// Two pixels against the strut. The price line mixes a 15/900 numeral with a
/// currency word at a different size, and the line box the pair actually
/// produces can round a fraction above the taller of the two.
const double _tileSlack = 2;

/// Media 122 r14, a one-line name, the price, and (with [ordering]) the
/// order slot. The slot is a sibling of the tile's own tap target, not inside
/// it, so the two taps and their semantics stay apart.
class _ProductTile extends ConsumerWidget {
  final ProductModel product;
  final bool ordering;

  const _ProductTile({required this.product, required this.ordering});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;

    final tile = Semantics(
      button: true,
      label: product.name,
      child: InkWell(
        // `productLocation` drops an empty store id instead of sending
        // `?storeId=` with nothing after it.
        onTap: () => context.push(
          productLocation(productId: product.id, storeId: product.storeId),
        ),
        borderRadius: BorderRadius.circular(AgoraTokens.r14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            ClipRRect(
              borderRadius: BorderRadius.circular(AgoraTokens.r14),
              child: SizedBox(
                height: AgoraTokens.productMediaMobile,
                width: double.infinity,
                child: _ProductMedia(url: product.photoUrl),
              ),
            ),
            const SizedBox(height: _mediaToName),
            Text(
              product.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: ref
                  .localizedStyle(AgoraTokens.label125)
                  .copyWith(color: theme.colorScheme.onSurface),
            ),
            const SizedBox(height: _nameToPrice),
            // Western digits in weight 900 in both languages, per the spec and
            // the existing `DiscoveryProductCard` treatment; the currency word
            // beside them follows the locale.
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

/// A product photo, or the same quiet block a missing one gets everywhere else
/// on this page — never a broken-image glyph on a bright background.
class _ProductMedia extends StatelessWidget {
  final String? url;

  const _ProductMedia({required this.url});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final placeholder = ColoredBox(
      color: theme.colorScheme.surfaceContainerHighest,
      child: Center(
        child: Icon(
          Icons.image_outlined,
          size: AgoraTokens.icon21,
          color: theme.colorScheme.onSurfaceVariant.withOpacity(0.6),
        ),
      ),
    );

    final resolved = (url ?? '').trim();
    if (resolved.isEmpty) return placeholder;

    // Decoded at the 122-high tile, not at camera size: see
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
