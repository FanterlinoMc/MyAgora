// Search 9a — the product card, its skeleton, and the grid that lays them out.
//
// A new widget rather than a restyle of `DiscoveryProductCard`: that card (and
// `SearchProductGrid` around it) is also the Favourites grid
// (`ui/pages/User/favorite.dart`), which keeps its wishlist heart, add-to-cart
// button and rating line. 9a's search card carries none of those: the whole
// card is the one tap target, and it opens the product.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
// Shown, not exposed: `package:intl` also exports a `TextDirection`.
import 'package:intl/intl.dart' show NumberFormat;

import '../../../../Widgets/design_tokens.dart';
import '../../../../helpers/change_notifiiers.dart';
import '../../../../helpers/localization_helper.dart';
import '../../../../helpers/media_url_resolver.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../Notification/commerce_ui.dart';

/// Opens product detail — the same navigation the 1c/3b grid used.
void openSearchProduct(
  BuildContext context,
  WidgetRef ref,
  Map<String, dynamic> data,
) {
  final router = ref.read(cacheState);
  router.chanageCollectionName(data['storeId']?.toString() ?? '');
  router.chanageDocId(data['productId']?.toString() ?? '');
  router.routeSates();
  if (context.mounted) {
    context.push('/DetailPage');
  }
}

/// Spec 9a's product card.
///
/// | Part | Spec |
/// |---|---|
/// | Image | 186, r14, placeholder fill, cover |
/// | Discount badge | only if a discount exists; bottom/start 10, pad 4 9, r7, sale |
/// | Title | 500 14/1.35, margin-top 10, 2 lines max |
/// | Price | margin-top 7, baseline row gap 7 — 900 19/1 −.5, then "EGP" 700 10.5 |
/// | Store line | 400 12/1.3, margin-top 6, "{store} · {area}", one line |
///
/// No fixed height: the card is a column of its own content, and the grid
/// lays cards out in rows rather than in fixed-extent tiles, so a raised text
/// scale grows the card instead of clipping it.
class SearchResultCard extends ConsumerWidget {
  final Map<String, dynamic> data;
  final VoidCallback onTap;
  final double mediaHeight;

  const SearchResultCard({
    super.key,
    required this.data,
    required this.onTap,
    this.mediaHeight = AgoraTokens.productMedia186,
  });

  // Redesign (2026-11-22, `.sr-card__*`): the name in the heading face at
  // semibold, the amount in the numeral face at semibold, unit and store
  // line muted.
  static const TextStyle _titleStyle = TextStyle(
    fontFamily: AgoraTokens.headingFamily,
    fontSize: 14,
    fontWeight: FontWeight.w600,
    height: 1.35,
  );
  static const TextStyle _priceStyle = TextStyle(
    fontSize: 19,
    fontWeight: FontWeight.w600,
    height: 1,
  );
  static const TextStyle _unitStyle =
      TextStyle(fontSize: 12, fontWeight: FontWeight.w500, height: 1);
  static const TextStyle _storeStyle =
      TextStyle(fontSize: 12.5, fontWeight: FontWeight.w400, height: 1.3);

  static final NumberFormat _wholeFormat = NumberFormat.decimalPattern('en');

  /// Spec 9a: "Price has no decimals". Rounded to the nearest pound, Western
  /// digits in both languages.
  static String formatWholePrice(double value) =>
      _wholeFormat.format(value.round());

  static double _toDouble(Object? v) {
    if (v is num) return v.toDouble();
    return double.tryParse(v?.toString() ?? '') ?? 0.0;
  }

  /// The whole percentage off, or null when there is no discount to show.
  ///
  /// Products carry `original_price` (0 = none), not a percentage, so the
  /// percentage is the arithmetic of the two prices the product record holds:
  /// shown only when `originalPrice > price > 0`, floored, and only when it
  /// comes to at least 1%. Multiplied before dividing so a true 29% is not
  /// floored to 28 by `0.29 * 100 = 28.999…`.
  ///
  /// NOTE: no product form currently writes `original_price`, so in practice
  /// this badge will rarely, if ever, appear. That is the honest outcome — the
  /// badge is never shown for a discount the record does not carry.
  static int? discountPercent({
    required double price,
    required double originalPrice,
  }) {
    if (!(originalPrice > price && price > 0)) return null;
    final percent = ((originalPrice - price) * 100 / originalPrice + 1e-9).floor();
    return percent >= 1 ? percent : null;
  }

  /// "{store} · {area}". Stores have no area field; the store's own `city`
  /// stands in for it (copied onto the row from the store record by
  /// `enrichDiscoveryProducts`). With no city, the store name alone — never a
  /// dangling " · ".
  static String storeLine(Map<String, dynamic> data) {
    final store = data['storeName']?.toString().trim() ?? '';
    final city = data['storeCity']?.toString().trim() ?? '';
    if (city.isEmpty) return store;
    if (store.isEmpty) return city;
    return '$store · $city';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;

    final productName = data['name']?.toString() ?? '';
    final photoUrl = resolveMediaUrl(
      data['photoUrl'] ??
          data['photo_url'] ??
          data['productPhotoUrl'] ??
          data['imageUrl'],
      bucketCandidates: productImageBuckets,
    );
    final price = _toDouble(data['price']);
    final originalPrice =
        _toDouble(data['original_price'] ?? data['originalPrice']);
    final percent =
        discountPercent(price: price, originalPrice: originalPrice);
    final priceText = formatWholePrice(price);
    final store = storeLine(data);

    final meta = colorScheme.onSurfaceVariant;

    return MergeSemantics(
      child: Semantics(
        button: true,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AgoraTokens.r16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              // Redesign `.sr-media`: radius 16, the inset fill, and a 1px
              // `outlineVariant` edge drawn over the photo.
              Container(
                height: mediaHeight,
                foregroundDecoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AgoraTokens.r16),
                  border: Border.all(color: colorScheme.outlineVariant),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(AgoraTokens.r16),
                  child: ColoredBox(
                    color: colorScheme.surfaceContainer,
                    child: Stack(
                      fit: StackFit.expand,
                      children: <Widget>[
                        AdaptiveRemoteImage(
                          imageUrl: photoUrl,
                          fit: BoxFit.cover,
                          borderRadius:
                              BorderRadius.circular(AgoraTokens.r16),
                          backgroundColor: colorScheme.surfaceContainer,
                          placeholderIcon: Icons.photo_outlined,
                          errorIcon: Icons.broken_image_outlined,
                        ),
                        if (percent != null)
                          // Start, not left: the badge corner mirrors in
                          // Arabic (spec 9a, acceptance 7).
                          PositionedDirectional(
                            start: 10,
                            bottom: 10,
                            end: 10,
                            child: Align(
                              alignment: AlignmentDirectional.bottomStart,
                              child: _DiscountBadge(
                                label: l10n.percentOff(percent),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                productName,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: ref
                    .localizedStyle(_titleStyle)
                    .copyWith(color: colorScheme.onSurface),
              ),
              const SizedBox(height: 7),
              // A Row in the ambient direction, so the amount and its unit
              // swap sides in Arabic ("price/unit order mirrors"). The amount
              // itself stays LTR so digit grouping never reorders.
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: <Widget>[
                  Flexible(
                    child: Text(
                      priceText,
                      maxLines: 1,
                      softWrap: false,
                      overflow: TextOverflow.ellipsis,
                      textDirection: TextDirection.ltr,
                      style: AgoraTokens.numerals(_priceStyle)
                          .copyWith(color: colorScheme.onSurface),
                    ),
                  ),
                  const SizedBox(width: 7),
                  Text(
                    l10n.egp,
                    maxLines: 1,
                    softWrap: false,
                    style: ref.localizedStyle(_unitStyle).copyWith(color: meta),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              // Always drawn, even empty, so two cards in a row differ by at
              // most the title's second line (spec 9a, acceptance 5).
              Text(
                store,
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.ellipsis,
                style: ref.localizedStyle(_storeStyle).copyWith(color: meta),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "{n}% OFF" — spec 9a's "padding 4 9, radius 7, 700 10.5/1.3", in the
/// redesign's sale role: `--danger` text on `--danger-tint`
/// (`onErrorContainer` on `errorContainer`), 6.1:1 in light.
class _DiscountBadge extends ConsumerWidget {
  final String label;

  const _DiscountBadge({required this.label});

  static const TextStyle _style =
      TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, height: 1.3);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsetsDirectional.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: colorScheme.errorContainer,
        borderRadius: BorderRadius.circular(7),
      ),
      child: Text(
        label,
        maxLines: 1,
        softWrap: false,
        overflow: TextOverflow.ellipsis,
        style: ref
            .localizedStyle(_style)
            .copyWith(color: colorScheme.onErrorContainer),
      ),
    );
  }
}

/// A loading card at the same geometry as [SearchResultCard]: the photograph
/// box, two title lines, the price line and the store line, each at the
/// height its text would take at the current text scale.
class SearchResultCardSkeleton extends StatelessWidget {
  final double mediaHeight;

  const SearchResultCardSkeleton({
    super.key,
    this.mediaHeight = AgoraTokens.productMedia186,
  });

  @override
  Widget build(BuildContext context) {
    final fill = Theme.of(context).colorScheme.surfaceContainer;
    final scaler = MediaQuery.textScalerOf(context);

    Widget line(double fontSize, double lineHeight, double widthFactor) {
      return SizedBox(
        height: scaler.scale(fontSize) * lineHeight,
        child: FractionallySizedBox(
          alignment: AlignmentDirectional.centerStart,
          widthFactor: widthFactor,
          heightFactor: 0.72,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: fill,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
        ),
      );
    }

    return ExcludeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            height: mediaHeight,
            decoration: BoxDecoration(
              color: fill,
              borderRadius: BorderRadius.circular(AgoraTokens.r16),
            ),
          ),
          const SizedBox(height: 10),
          line(14, 1.35, 0.92),
          line(14, 1.35, 0.6),
          const SizedBox(height: 7),
          line(19, 1, 0.42),
          const SizedBox(height: 6),
          line(12, 1.3, 0.7),
        ],
      ),
    );
  }
}

/// Cards in rows of [columns] — spec 9a: "grid-template-columns: 1fr 1fr,
/// gap: 16px 14px".
///
/// Rows rather than a `SliverGrid`: a grid needs one fixed tile extent, which
/// has to be computed ahead of the text it holds and overflows the moment the
/// two disagree. A row of `Expanded` cards is exactly as tall as its tallest
/// card, so a card can never clip at any text scale, and siblings differ only
/// by the title's second line. Rows mirror in Arabic by themselves.
class SearchResultsGrid extends StatelessWidget {
  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;
  final int columns;
  final double rowGap;
  final double columnGap;
  final EdgeInsetsGeometry padding;

  const SearchResultsGrid({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    required this.columns,
    this.rowGap = 16,
    this.columnGap = 14,
    this.padding = EdgeInsets.zero,
  });

  @override
  Widget build(BuildContext context) {
    final rows = itemCount == 0 ? 0 : (itemCount + columns - 1) ~/ columns;

    return SliverPadding(
      padding: padding,
      sliver: SliverList(
        delegate: SliverChildBuilderDelegate(
          (context, row) {
            final first = row * columns;
            return Padding(
              padding: EdgeInsetsDirectional.only(top: row == 0 ? 0 : rowGap),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  for (var column = 0; column < columns; column++) ...<Widget>[
                    if (column > 0) SizedBox(width: columnGap),
                    Expanded(
                      child: first + column < itemCount
                          ? itemBuilder(context, first + column)
                          : const SizedBox.shrink(),
                    ),
                  ],
                ],
              ),
            );
          },
          childCount: rows,
        ),
      ),
    );
  }
}
