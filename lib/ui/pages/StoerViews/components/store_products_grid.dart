// The store's products — spec 2b: "Product grid 2-col gap 12 · media 122 h r14".
//
// This replaces the nested per-type TabBar the profile used to carry. A store
// profile is a shopfront, not a filing cabinet: the shopper wants to see what
// is for sale, and a second row of tabs above the goods buys nothing on a
// 424-wide frame.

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

/// The products half of the profile.
class StoreProductsSliver extends ConsumerWidget {
  final String storeId;

  const StoreProductsSliver({super.key, required this.storeId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final productsAsync = ref.watch(storeProfileProductsProvider(storeId));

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

        return SliverPadding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            AgoraTokens.mobilePageInset,
            AgoraTokens.s14,
            AgoraTokens.mobilePageInset,
            AgoraTokens.s26,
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
              mainAxisExtent: _tileExtent(context, ref),
            ),
            delegate: SliverChildBuilderDelegate(
              (context, index) => _ProductTile(product: products[index]),
              childCount: products.length,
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
  static double _tileExtent(BuildContext context, WidgetRef ref) {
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
        _tileSlack;
  }
}

const double _mediaToName = 8;
const double _nameToPrice = 4;

/// Two pixels against the strut. The price line mixes a 15/900 numeral with a
/// currency word at a different size, and the line box the pair actually
/// produces can round a fraction above the taller of the two.
const double _tileSlack = 2;

/// Media 122 r14, a one-line name, and the price.
class _ProductTile extends ConsumerWidget {
  final ProductModel product;

  const _ProductTile({required this.product});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;

    return Semantics(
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
