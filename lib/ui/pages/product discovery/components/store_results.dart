import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../Widgets/design_tokens.dart';
import '../../../../helpers/localization_helper.dart';
import '../../../../l10n/app_localizations.dart';
import '../../explore/category_theme.dart';
// `latinScore` / `localeInt` — number formatters, not rank.
import '../../explore/components/ranked_formatting.dart';
import '../../explore/components/storefront.dart';
import '../search_providers.dart';

// Spec 9a takes rank off Search. This file used to carry the promoted store
// strip and banner, a rank line ("#3 in Fashion" / "Not ranked yet") on every
// store row, and a gold-tier chip; all of it is gone. A store row now says
// what the store is, where it is, and how it relates to the words typed.

/// A store's logo tile — "logo 42 r11".
///
/// The `stores` table has one image column, `photo_url`; a store with none
/// gets its category mark rather than an empty grey square.
class _StoreLogo extends StatelessWidget {
  final String? photoUrl;
  final String? category;

  const _StoreLogo({required this.photoUrl, required this.category});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(AgoraTokens.r12),
      child: SizedBox(
        width: AgoraTokens.logoTile42,
        height: AgoraTokens.logoTile42,
        child: StorefrontFrontage(
          imageUrl: photoUrl,
          category: category,
          iconSize: AgoraTokens.icon19,
        ),
      ),
    );
  }
}

/// "Fashion · Zamalek", with either part simply absent when the store has
/// not recorded it.
String _storeMeta(AppLocalizations l10n, SearchStoreResult result) {
  final category = result.store.categories.split(',').first.trim();
  final city = result.store.city.trim();
  return <String>[
    // The category is localised for display only; the city is the store
    // owner's own free text and stays exactly as they typed it.
    if (category.isNotEmpty && category != 'All')
      localizedCategoryTitle(l10n, category),
    if (city.isNotEmpty) city,
  ].join(' · ');
}

/// One store in the Stores half.
///
/// No fixed row height: the 42px logo is the only fixed box and the text
/// beside it sits in an `Expanded`, so the row grows or ellipsises at any
/// width and text scale rather than overflowing.
class StoreResultRow extends ConsumerWidget {
  final SearchStoreResult result;

  const StoreResultRow({super.key, required this.result});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;
    final meta = _storeMeta(l10n, result);
    final rating = result.store.rating;
    // The store's review average, from `stores.rating` — review data, not a
    // ranking score — shown only when reviews back it.
    final hasRating = rating > 0 && result.store.reviewCount > 0;
    final metaInk = colorScheme.onSurfaceVariant;

    // Counted at any price (feature 12). A "+" when the product scan behind
    // the count stopped at its cap, so the number is a floor. The number is
    // wrapped in a left-to-right isolate so the "+" stays on its right inside
    // an Arabic sentence; the isolate characters are built from integers, not
    // written into the source.
    final count = localeInt(context, result.matchingProducts);
    final matches = result.matchingProducts > 0
        ? l10n.searchStoreMatches(
            result.matchingProducts,
            result.matchingProductsAtLeast
                ? '${String.fromCharCode(0x2066)}$count+'
                    '${String.fromCharCode(0x2069)}'
                : count,
          )
        : l10n.searchStoreMatchedByName;

    return MergeSemantics(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => openStorefront(context, result.store.ownerId),
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(
              AgoraTokens.mobilePageInset,
              AgoraTokens.listRowPadMax,
              AgoraTokens.mobilePageInset,
              AgoraTokens.listRowPadMax,
            ),
            child: Row(
              children: <Widget>[
                _StoreLogo(
                  photoUrl: result.store.photoUrl,
                  category: result.store.categories,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        result.store.businessName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        // Redesign `.sr-biz__name`: the heading face.
                        style: ref
                            .localizedStyle(AgoraTokens.title15)
                            .copyWith(
                          color: colorScheme.onSurface,
                          fontFamily: AgoraTokens.headingFamily,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (meta.isNotEmpty) ...<Widget>[
                        const SizedBox(height: 2),
                        Text(
                          meta,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: ref
                              .localizedStyle(AgoraTokens.label115)
                              .copyWith(color: metaInk),
                        ),
                      ],
                      const SizedBox(height: 2),
                      Text(
                        matches,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: ref
                            .localizedStyle(AgoraTokens.label115)
                            .copyWith(color: metaInk),
                      ),
                    ],
                  ),
                ),
                if (hasRating) ...<Widget>[
                  const SizedBox(width: AgoraTokens.s10),
                  // Redesign `.sr-biz__rating`: a star in the star role
                  // (`tertiary`), then the average in the numeral face.
                  Icon(
                    Icons.star_rounded,
                    size: AgoraTokens.icon18,
                    color: colorScheme.tertiary,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    latinScore(rating),
                    maxLines: 1,
                    textDirection: TextDirection.ltr,
                    style: AgoraTokens.numerals(AgoraTokens.numeral17)
                        .copyWith(
                      color: colorScheme.onSurface,
                      fontWeight: FontWeight.w600,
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
