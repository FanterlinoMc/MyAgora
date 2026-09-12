import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../Widgets/design_tokens.dart';
import '../../../../helpers/localization_helper.dart';
import '../../../../l10n/app_localizations.dart';
import '../../explore/category_theme.dart';
import '../../explore/components/ranked_formatting.dart';
import '../../explore/components/storefront.dart';
import '../search_providers.dart';

/// A store's logo tile — spec 1c: "logo 42 r11".
///
/// The `stores` table has one image column, `photo_url`. There is no logo /
/// cover split in this schema, so the same photograph that fills a storefront
/// on the Ranked board is what sits in this tile; a store with none gets its
/// category mark rather than an empty grey square.
class _StoreLogo extends StatelessWidget {
  final String? photoUrl;
  final String? category;

  const _StoreLogo({required this.photoUrl, required this.category});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(AgoraTokens.r11),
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
    // The category is localised for display only; the stored token is what
    // the `categories` filter still matches on. The city is the store owner's
    // own free text and stays exactly as they typed it.
    if (category.isNotEmpty && category != 'All')
      localizedCategoryTitle(l10n, category),
    if (city.isNotEmpty) city,
  ].join(' · ');
}

/// The rank line beside a store's name: a Western-digit plate, then the words.
///
/// Renders nothing when the store has no `top_ranks` row — there is no "#—"
/// placeholder here for the same reason there is none on the feed card.
class _RankLine extends ConsumerWidget {
  final SearchStoreResult result;
  final Color? plateColor;

  const _RankLine({required this.result, this.plateColor});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;
    final rank = result.rank;

    if (rank == null) {
      return Text(
        l10n.searchStoreUnranked,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: ref
            .localizedStyle(AgoraTokens.label115)
            .copyWith(color: colorScheme.onSurfaceVariant),
      );
    }

    final category = (result.rankCategory ?? '').trim();
    final words = category.isEmpty
        ? l10n.searchPromotedRankOverall
        : l10n.searchPromotedRankInCategory(
            localizedCategoryTitle(l10n, category),
          );

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(
          '#${latinInt(rank)}',
          maxLines: 1,
          textDirection: TextDirection.ltr,
          style: AgoraTokens.numerals(AgoraTokens.numeral17).copyWith(
            fontSize: 15,
            color: plateColor ?? AgoraTokens.accentOn(context),
          ),
        ),
        const SizedBox(width: 5),
        Flexible(
          child: Text(
            words,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: ref.localizedStyle(AgoraTokens.label115).copyWith(
                  color: plateColor == null
                      ? colorScheme.onSurfaceVariant
                      : AgoraTokens.inkMuted,
                ),
          ),
        ),
      ],
    );
  }
}

/// The promoted strip — spec 1c: "Promoted store strip pad 13/14 r14 ·
/// logo 42 r11".
///
/// A search that only returns products answers "what can I buy". This answers
/// "who should I buy from", which is the question this app's ranking exists
/// to settle, so it sits *above* the grid rather than under 128 results where
/// nobody would reach it.
///
/// It is navy in both themes, like the Ranked board's signage band: this is
/// the one surface on the page making a claim of its own rather than
/// listing what matched.
class PromotedStoreStrip extends ConsumerWidget {
  final SearchStoreResult result;

  const PromotedStoreStrip({super.key, required this.result});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final isArabic = AgoraTokens.isArabic(context);

    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AgoraTokens.mobilePageInset,
        0,
        AgoraTokens.mobilePageInset,
        AgoraTokens.s14,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            isArabic
                ? l10n.searchPromotedEyebrow
                : l10n.searchPromotedEyebrow.toUpperCase(),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: ref.localizedStyle(AgoraTokens.eyebrow10).copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
          ),
          const SizedBox(height: AgoraTokens.s10),
          // The strip announces as one thing: the InkWell supplies the button
          // role and the tap, and the strip's own text supplies the label.
          MergeSemantics(
            child: Material(
              color: AgoraTokens.navy,
              clipBehavior: Clip.antiAlias,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AgoraTokens.r14),
                side: const BorderSide(color: AgoraTokens.hairlineStrong),
              ),
              child: InkWell(
                onTap: () => openStorefront(context, result.store.ownerId),
                child: Padding(
                  // Spec 1c: "pad 13/14".
                  padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: 14,
                    vertical: 13,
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
                              style: ref
                                  .localizedStyle(AgoraTokens.title15)
                                  .copyWith(color: AgoraTokens.ink),
                            ),
                            const SizedBox(height: 3),
                            _RankLine(
                              result: result,
                              plateColor: AgoraTokens.accent,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: AgoraTokens.s10),
                      _OpenPill(label: l10n.searchOpenStore),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The promoted store at desktop width — spec 3b: "the promoted store banner
/// spans the grid", "Promoted banner pad 14/18 r15".
///
/// The same claim the mobile strip makes, in the shape the width allows: the
/// rank, the tier and the matching-product count sit on one line instead of
/// stacking, and the banner runs the full width of the four columns under it
/// rather than the width of a card.
///
/// "GOLD" appears at rank 1 and nowhere else. That is the definition
/// `storefront.dart` already ships for the Ranked board's gold chip, and this
/// screen does not get to have a second one.
class PromotedStoreBanner extends ConsumerWidget {
  final SearchStoreResult result;

  const PromotedStoreBanner({super.key, required this.result});

  /// Spec 3b: "pad 14/18".
  static const double _padV = 14;
  static const double _padH = 18;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final isArabic = AgoraTokens.isArabic(context);

    final matches = result.matchingProducts > 0
        ? l10n.searchStoreMatches(
            result.matchingProducts,
            localeInt(context, result.matchingProducts),
          )
        : l10n.searchStoreMatchedByName;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(
          isArabic
              ? l10n.searchPromotedEyebrow
              : l10n.searchPromotedEyebrow.toUpperCase(),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: ref.localizedStyle(AgoraTokens.eyebrow10).copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
        ),
        const SizedBox(height: AgoraTokens.s10),
        MergeSemantics(
          child: Material(
            color: AgoraTokens.navy,
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AgoraTokens.r15),
              side: const BorderSide(color: AgoraTokens.hairlineStrong),
            ),
            child: InkWell(
              onTap: () => openStorefront(context, result.store.ownerId),
              child: Padding(
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: _padH,
                  vertical: _padV,
                ),
                child: Row(
                  children: <Widget>[
                    _StoreLogo(
                      photoUrl: result.store.photoUrl,
                      category: result.store.categories,
                    ),
                    const SizedBox(width: AgoraTokens.s14),
                    // The name takes a third and the rank line the rest, so a
                    // long business name ellipsises rather than pushing the
                    // count and the pill off the banner.
                    Expanded(
                      flex: 4,
                      child: Text(
                        result.store.businessName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: ref
                            .localizedStyle(AgoraTokens.title17)
                            .copyWith(color: AgoraTokens.ink),
                      ),
                    ),
                    const SizedBox(width: AgoraTokens.s16),
                    Expanded(
                      flex: 5,
                      child: Row(
                        children: <Widget>[
                          Flexible(
                            child: _RankLine(
                              result: result,
                              plateColor: AgoraTokens.accent,
                            ),
                          ),
                          if (result.rank == 1) ...<Widget>[
                            const SizedBox(width: AgoraTokens.s10),
                            // Flexible, not fixed: "Gold tier" is four
                            // characters wider in Arabic ("الفئة الذهبية"),
                            // and at the 900 breakpoint this whole cell is
                            // about 143px. A chip that could not shrink would
                            // overflow the banner in Arabic and nowhere else
                            // — the defect class `flutter analyze` cannot see.
                            Flexible(child: _GoldChip(label: l10n.rankedGoldTier)),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: AgoraTokens.s16),
                    // Expanded, not Flexible: a loose child shorter than its
                    // share would leave the slack at the end of the row and
                    // pull the pill off the banner's trailing edge.
                    Expanded(
                      flex: 4,
                      child: Text(
                        matches,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.end,
                        style: ref
                            .localizedStyle(AgoraTokens.label125)
                            .copyWith(color: AgoraTokens.inkMuted),
                      ),
                    ),
                    const SizedBox(width: AgoraTokens.s16),
                    _OpenPill(label: l10n.searchOpenStore),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// The tier mark on the banner. A light fill, so its content is navy.
class _GoldChip extends StatelessWidget {
  final String label;

  const _GoldChip({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: AgoraTokens.tierGold,
        borderRadius: BorderRadius.circular(AgoraTokens.pill),
      ),
      child: Text(
        AgoraTokens.isArabic(context) ? label : label.toUpperCase(),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AgoraTokens.localized(context, AgoraTokens.eyebrow95)
            .copyWith(color: AgoraTokens.navy),
      ),
    );
  }
}

/// The strip's affordance. It is not a second tap target with its own
/// behaviour — the whole strip opens the store — so it is drawn, not wired,
/// and is excluded from the semantics tree the strip already announces.
class _OpenPill extends ConsumerWidget {
  final String label;

  const _OpenPill({required this.label});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ExcludeSemantics(
      child: Container(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: 12,
          vertical: 7,
        ),
        decoration: BoxDecoration(
          color: AgoraTokens.accent,
          borderRadius: BorderRadius.circular(AgoraTokens.pill),
        ),
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: ref.localizedStyle(AgoraTokens.label12).copyWith(
              color: AgoraTokens.onAccent, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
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
    final hasRating = rating > 0 && result.store.reviewCount > 0;

    // Prose counts follow the locale's digits — the "٨٦ مراجعة" treatment
    // from spec page 1f — while the rank plate above stays Western.
    final matches = result.matchingProducts > 0
        ? l10n.searchStoreMatches(
            result.matchingProducts,
            localeInt(context, result.matchingProducts),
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
                        style: ref
                            .localizedStyle(AgoraTokens.title15)
                            .copyWith(color: colorScheme.onSurface),
                      ),
                      const SizedBox(height: 2),
                      _RankLine(result: result),
                      if (meta.isNotEmpty) ...<Widget>[
                        const SizedBox(height: 2),
                        Text(
                          meta,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: ref
                              .localizedStyle(AgoraTokens.label115)
                              .copyWith(color: colorScheme.onSurfaceVariant),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: AgoraTokens.s10),
                // The trailing column takes a ceiling, not a fixed width: it
                // shrinks to its content when the label is short, and the
                // name column beside it — an `Expanded` — absorbs whatever is
                // left at 424 as at 320.
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 96),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        hasRating ? latinScore(rating) : '—',
                        maxLines: 1,
                        style: AgoraTokens.numerals(AgoraTokens.numeral17)
                            .copyWith(
                          color: hasRating
                              ? AgoraTokens.accentOn(context)
                              : colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        matches,
                        maxLines: 2,
                        textAlign: TextAlign.end,
                        overflow: TextOverflow.ellipsis,
                        style: ref
                            .localizedStyle(AgoraTokens.eyebrow95)
                            .copyWith(color: colorScheme.onSurfaceVariant),
                      ),
                    ],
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
