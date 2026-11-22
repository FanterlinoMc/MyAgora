// DIRECTION CONTRACT — Ranked / the #1 storefront
//
// THESIS: The store at the top of the board is not a row with a bigger font.
//   It is a shopfront: its own frontage fills the card, the rank is set at
//   96/900 hanging off the image edge like a number painted on the building,
//   and a quiet signage band underneath carries the name, the place, the score
//   and what the score is worth.
// OWN-WORLD (redesign 2026-11-22, BRIEF Part 1d): a flat themed card with a
//   1px outline-variant edge, no navy band and no gold fill. The rank plate
//   is a surface box with primary digits; the #1 badge is the redesign's rank
//   pill (primary tint, primary text). A store with no photo shows its
//   category tint and icon.
// STORY: The visitor sees who is winning, sees how much the rating is worth
//   (86 reviews is not 7 reviews), and opens the shop.
// HONESTY: Nothing here is rendered that cannot be sourced. No score means an
//   em dash and "Not rated yet", not a zero. No location signal means the
//   distance is absent, not "-- km". No movement means "Holding position",
//   which is the *default* state of this board, not its empty state.

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../Widgets/design_tokens.dart';
import '../../../../helpers/remote_image_decode.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../providers/realtime_ranking_providers.dart';
import '../category_theme.dart';
import '../web/ranked_desktop_kit.dart' show movementInk;
import 'ranked_formatting.dart';

/// Opens a store. The app reaches a storefront through `profile_direct`, keyed
/// on the owner's profile — `/DetailPage` is the product route and would land
/// the shopper on the wrong screen entirely.
///
/// A row with no id (a store record missing `owner_id`) used to be a dead
/// tap: nothing happened, and nothing said why. It now says so.
void openStorefront(BuildContext context, String profileId) {
  if (profileId.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(AppLocalizations.of(context)!.storeUnavailable),
        behavior: SnackBarBehavior.floating,
      ),
    );
    return;
  }
  context.pushNamed(
    'profile_direct',
    pathParameters: <String, String>{'userId': profileId},
  );
}

/// The store's own photograph, filling whatever box it is given.
///
/// A shop with no photo still gets a frontage — its category tint (the
/// redesign's flat `--cat-*` colour) carrying the category mark in ink. Never
/// an empty grey rectangle.
class StorefrontFrontage extends ConsumerWidget {
  final String? imageUrl;
  final String? category;
  final double iconSize;

  const StorefrontFrontage({
    super.key,
    required this.imageUrl,
    required this.category,
    this.iconSize = AgoraTokens.icon24,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categoryTheme = ref.watch(categoryThemeProvider(category));
    final url = (imageUrl ?? '').trim();

    final placeholder = Container(
      color: categoryTintOf(context, category),
      alignment: Alignment.center,
      child: Icon(
        categoryTheme.icon,
        size: iconSize,
        color: Theme.of(context).colorScheme.onSurface.withOpacity(0.85),
      ),
    );

    if (url.isEmpty) return placeholder;

    // Decoded at the box, not the camera: see `remote_image_decode.dart`. This
    // one widget draws store photos on Ranked, Near me and Search, mostly as
    // 40–60 px tiles.
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        return CachedNetworkImage(
          imageUrl: url,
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

/// A store's own photograph at avatar size, with [fallback] underneath it.
///
/// The business dashboard's logo tile has always drawn the photograph this way
/// (`ui/store/components/dashboard_header.dart`). The storefront's logo tile
/// did not — it drew the monogram unconditionally — so an owner saw their
/// picture on their own dashboard and a bare initial on their public page.
///
/// All three states occupy the identical box: no picture, a picture still
/// loading, and a picture that will not load all render [fallback], so a slow
/// or dead URL never moves the row it sits in and a failure is never a broken
/// image glyph. A store with no picture keeps exactly the monogram it had.
class StoreLogoMark extends StatelessWidget {
  final String? imageUrl;

  /// Corner radius of the tile this fills. The caller's border paints over the
  /// image edge, so this is the tile's outer radius, not the inner one.
  final double radius;

  /// Drawn when there is no picture, while one loads, and when one fails.
  final Widget fallback;

  const StoreLogoMark({
    super.key,
    required this.imageUrl,
    required this.radius,
    required this.fallback,
  });

  @override
  Widget build(BuildContext context) {
    final url = (imageUrl ?? '').trim();
    // CachedNetworkImage asserts on an empty url rather than reporting an
    // error, so the empty case never reaches it.
    if (url.isEmpty) return fallback;

    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          return CachedNetworkImage(
            imageUrl: url,
            fit: BoxFit.cover,
            width: double.infinity,
            height: double.infinity,
            memCacheWidth: coverDecodeWidth(
              context,
              constraints.maxWidth,
              constraints.maxHeight,
            ),
            imageRenderMethodForWeb: remoteImageWebRender,
            placeholder: (_, __) => fallback,
            errorWidget: (_, __, ___) => fallback,
          );
        },
      ),
    );
  }
}

/// The #1 store, rendered as a storefront (spec 1a).
class RankedHeroStorefront extends ConsumerWidget {
  final RankedStoreWithMovement store;

  /// Straight-line distance to the shopper, or null when there is no location
  /// signal or the store has no coordinates. Null drops the distance from the
  /// meta line rather than showing a placeholder for it.
  final double? distanceKm;

  /// The board's category (stored spelling), for the rank pill's
  /// "#1 in {category}". Null or 'All' shows the tier word instead, since a
  /// place is per category.
  final String? boardCategory;

  const RankedHeroStorefront({
    super.key,
    required this.store,
    this.distanceKm,
    this.boardCategory,
  });

  /// The rank plate: a surface box of fixed height, so the band below can
  /// clear it exactly. It hangs [_plateDrop] below the frontage's edge.
  static const double _plateHeight = 64;
  static const double _plateDrop = 28;

  /// The band starts the store name below the hanging plate.
  static const double _bandTopPad = _plateDrop + 12;
  static const double _bandSidePad = AgoraTokens.s16;
  static const double _bandBottomPad = 15;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final isArabic = AgoraTokens.isArabic(context);

    final hasRating = store.reviewCount > 0 && store.averageRating > 0;
    final confidence = rankConfidence(store.reviewCount);
    final meta = storeMetaLine(context, store, distanceKm: distanceKm);

    final confidenceLabel = store.reviewCount == 0
        ? l10n.noReviewsYet
        : ratingIsAtFullStrength(store.reviewCount)
            ? l10n.rankedRatingFullStrength
            : l10n.rankedRatingBuilding;

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AgoraTokens.mobilePageInset,
      ),
      // The card announces as one thing. The InkWell supplies the button role
      // and the tap action; the band's own text supplies the label, so there
      // is no second, hand-written description to drift out of date.
      child: MergeSemantics(
        child: Material(
          color: Theme.of(context).colorScheme.surfaceContainerLow,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AgoraTokens.r18),
            side: BorderSide(
              color: Theme.of(context).colorScheme.outlineVariant,
            ),
          ),
          child: InkWell(
            onTap: () => openStorefront(context, store.profileId),
            child: Stack(
              children: <Widget>[
                // The Column is the only unpositioned child, so it alone
                // sizes the Stack. Nothing here carries a fixed height
                // except the frontage, which holds no text.
                Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    _Frontage(
                      store: store,
                      isArabic: isArabic,
                      l10n: l10n,
                      boardCategory: boardCategory,
                    ),
                    _SignageBand(
                      store: store,
                      l10n: l10n,
                      meta: meta,
                      hasRating: hasRating,
                      confidence: confidence,
                      confidenceLabel: confidenceLabel,
                    ),
                  ],
                ),
                // The rank plate paints last so it sits over both the
                // frontage and the band it hangs into.
                PositionedDirectional(
                  start: AgoraTokens.s16,
                  top: AgoraTokens.heroFrontageMobile +
                      _plateDrop -
                      _plateHeight,
                  // The display numeral is exempt from text scaling, so the
                  // fixed plate always holds it. Every other string on this
                  // card scales normally.
                  child: MediaQuery.withNoTextScaling(
                    child: RankPlate(
                      rank: store.currentRank,
                      height: _plateHeight,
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

/// The hero's rank number on its own surface plate (redesign `.rk-plate`):
/// surface fill, 1px edge, primary digits in Western numerals.
class RankPlate extends StatelessWidget {
  final int rank;
  final double height;
  final TextStyle numeralStyle;

  const RankPlate({
    super.key,
    required this.rank,
    required this.height,
    this.numeralStyle = AgoraTokens.numeral52,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      height: height,
      constraints: const BoxConstraints(minWidth: 72),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AgoraTokens.r16),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: Text(
        latinInt(rank),
        maxLines: 1,
        textDirection: TextDirection.ltr,
        style: AgoraTokens.numerals(numeralStyle)
            .copyWith(color: colorScheme.primary),
      ),
    );
  }
}

/// The redesign's rank pill (`.ma-pill--rank`): primary tint, primary text.
/// It replaces the old gold and silver tier fills.
class RankPill extends StatelessWidget {
  final String label;

  const RankPill({super.key, required this.label});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(AgoraTokens.pill),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AgoraTokens.localized(context, AgoraTokens.label12).copyWith(
          color: colorScheme.onPrimaryContainer,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

/// "#1 in Pets" for a category board, or the tier word on the 'All' board,
/// where a place is not per category.
String heroRankPillLabel(
  AppLocalizations l10n,
  int rank,
  String? boardCategory,
) {
  final category = normalizeDiscoverCategory(boardCategory);
  if (category == 'All') {
    return rank == 1 ? l10n.rankedGoldTier : l10n.rankedSilverTier;
  }
  return '${l10n.rankedRankHash(latinInt(rank))} '
      '${l10n.searchPromotedRankInCategory(localizedCategoryTitle(l10n, category))}';
}

class _Frontage extends StatelessWidget {
  final RankedStoreWithMovement store;
  final bool isArabic;
  final AppLocalizations l10n;
  final String? boardCategory;

  const _Frontage({
    required this.store,
    required this.isArabic,
    required this.l10n,
    required this.boardCategory,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: AgoraTokens.heroFrontageMobile,
      width: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          StorefrontFrontage(
            imageUrl: store.photoUrl,
            category: store.category,
            // The frontage is 172 tall; the category mark scales with it
            // rather than sitting on it as a 24px afterthought.
            iconSize: AgoraTokens.icon24 * 1.5,
          ),
          // No scrim: nothing is printed on the photograph any more. The
          // rank plate and the rank pill each carry their own surface.
          if (store.currentRank == 1)
            PositionedDirectional(
              top: AgoraTokens.s14,
              start: AgoraTokens.s14,
              end: AgoraTokens.s14,
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: RankPill(
                  label: heroRankPillLabel(
                    l10n,
                    store.currentRank,
                    boardCategory,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// The signage band: name, place, score, movement, and what the score is worth.
class _SignageBand extends StatelessWidget {
  final RankedStoreWithMovement store;
  final AppLocalizations l10n;
  final String meta;
  final bool hasRating;
  final double confidence;
  final String confidenceLabel;

  const _SignageBand({
    required this.store,
    required this.l10n,
    required this.meta,
    required this.hasRating,
    required this.confidence,
    required this.confidenceLabel,
  });

  @override
  Widget build(BuildContext context) {
    final isArabic = AgoraTokens.isArabic(context);
    final colorScheme = Theme.of(context).colorScheme;
    final nameStyle =
        AgoraTokens.localized(context, AgoraTokens.title20).copyWith(
      color: colorScheme.onSurface,
      letterSpacing: isArabic ? null : -0.2,
    );

    return Padding(
      // Spec 1a: band pad 22 / 16 / 15.
      padding: const EdgeInsetsDirectional.fromSTEB(
        RankedHeroStorefront._bandSidePad,
        RankedHeroStorefront._bandTopPad,
        RankedHeroStorefront._bandSidePad,
        RankedHeroStorefront._bandBottomPad,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            store.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: nameStyle,
          ),
          if (meta.isNotEmpty) ...<Widget>[
            const SizedBox(height: 4),
            Text(
              meta,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AgoraTokens.localized(context, AgoraTokens.body125)
                  .copyWith(color: colorScheme.onSurfaceVariant),
            ),
          ],
          const SizedBox(height: AgoraTokens.s14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              if (hasRating) ...<Widget>[
                Icon(
                  Icons.star_rounded,
                  size: AgoraTokens.icon22,
                  color: colorScheme.tertiary,
                ),
                const SizedBox(width: 4),
              ],
              Text(
                hasRating ? latinScore(store.averageRating) : '—',
                maxLines: 1,
                style: AgoraTokens.numerals(AgoraTokens.numeral30).copyWith(
                  color: hasRating
                      ? colorScheme.primary
                      : colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(width: 12),
              Flexible(
                child: hasRating
                    ? HeroMovementLine(store: store, l10n: l10n)
                    : Text(
                        l10n.rankedNotRatedYet,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AgoraTokens.localized(
                          context,
                          AgoraTokens.label115,
                        ).copyWith(color: colorScheme.onSurfaceVariant),
                      ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _ConfidenceBar(value: confidence),
          const SizedBox(height: 8),
          // Two flexible children and nothing rigid: the label takes what it
          // needs up to four sixths of the band, the count up to two, and
          // spaceBetween pushes them to the two edges. Neither can overflow
          // the other at any width or text scale — they ellipsise instead.
          // 4:2 rather than 3:2 because "Rating counts at full strength" needs
          // about 160px and a 320-wide frame only offers 252 in the band.
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Flexible(
                flex: 4,
                child: Text(
                  confidenceLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AgoraTokens.localized(context, AgoraTokens.label115)
                      .copyWith(color: colorScheme.onSurfaceVariant),
                ),
              ),
              if (store.reviewCount > 0) ...<Widget>[
                const SizedBox(width: AgoraTokens.s10),
                Flexible(
                  flex: 2,
                  child: Text(
                    l10n.rankedReviewCount(
                      store.reviewCount,
                      localeInt(context, store.reviewCount),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.end,
                    style: AgoraTokens.localized(context, AgoraTokens.label115)
                        .copyWith(color: colorScheme.onSurface),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

/// Today's movement — when there is any.
///
/// `rankDelta` is computed inside `rankingStreamProvider` against the previous
/// emission of the same session, so a non-zero delta genuinely means the store
/// moved while the board was open. There is no persisted daily snapshot to
/// call it "today", so it is not called that. Zero movement is the ordinary
/// state of this board and reads as a held position, not as missing data.
class HeroMovementLine extends StatelessWidget {
  final RankedStoreWithMovement store;
  final AppLocalizations l10n;

  const HeroMovementLine({
    super.key,
    required this.store,
    required this.l10n,
  });

  @override
  Widget build(BuildContext context) {
    final labelStyle = AgoraTokens.localized(context, AgoraTokens.label115)
        .copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant);

    if (store.rankDelta == 0) {
      return Text(
        l10n.rankedHoldingPosition,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: labelStyle,
      );
    }

    final climbed = store.rankDelta > 0;
    // The themed movement ink: the dark-signage mint and pink measure about
    // 1.9:1 on a white card.
    final color = movementInk(context, climbing: climbed);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        // Vertical arrows carry no reading direction, so they do not mirror.
        Icon(
          climbed ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded,
          size: AgoraTokens.icon15,
          color: color,
        ),
        const SizedBox(width: 2),
        Text(
          latinInt(store.rankDelta.abs()),
          maxLines: 1,
          style: AgoraTokens.numerals(AgoraTokens.numeral17)
              .copyWith(color: color),
        ),
        const SizedBox(width: 7),
        Flexible(
          child: Text(
            l10n.rankedJustMoved,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: labelStyle,
          ),
        ),
      ],
    );
  }
}

/// How much the ranking maths trusts this rating: 5h, radius half its height.
/// Outline-variant track, primary fill (redesign `.ma-bar`).
class _ConfidenceBar extends StatelessWidget {
  final double value;

  const _ConfidenceBar({required this.value});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(AgoraTokens.bar5 / 2),
      child: Container(
        height: AgoraTokens.bar5,
        width: double.infinity,
        color: Theme.of(context).colorScheme.outlineVariant,
        child: FractionallySizedBox(
          alignment: AlignmentDirectional.centerStart,
          widthFactor: value.clamp(0.0, 1.0),
          child: ColoredBox(color: Theme.of(context).colorScheme.primary),
        ),
      ),
    );
  }
}
