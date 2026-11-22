// DIRECTION CONTRACT — the #1 storefront, turned on its side (spec 3a)
//
// THESIS: Same shopfront as 1a, rotated. "The #1 storefront becomes a
//   horizontal card so the hero and the ladder are visible in the same
//   viewport" — the frontage stops being a lid on the card and becomes its
//   left-hand wall, which buys back the vertical space the ladder needs.
// OWN-WORLD (redesign 2026-11-22, BRIEF Part 1d): the same flat themed card
//   as on mobile, 1px outline-variant edge, no navy band and no gold fill.
//   The rank sits on a surface plate in primary digits; the #1 badge is the
//   rank pill. One filled primary button (Open store); Reviews is outlined.
// STORY: The width desktop has spare goes to *why* this store is first. The
//   spec spends it on three stat tiles — review count, activity bonus,
//   helpful bonus — which are the ranking's own terms, not decoration.
// HONESTY: Every tile is sourced from `RankedStoreWithMovement`. The two
//   bonuses are recomputed here with the same capped ratios
//   `RealtimeRankingService.calculateRankingScore` uses, so a tile can never
//   disagree with the score beside it. A term worth nothing prints "+0.00",
//   which is what 2h's dashboard does with the same numbers — it is a real
//   reading, not a placeholder.

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../Widgets/design_tokens.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../providers/realtime_ranking_providers.dart';
import '../components/ranked_formatting.dart';
import '../components/storefront.dart';
import 'ranked_desktop_kit.dart';

/// Below this the card cannot hold a 300px frontage beside readable text, so
/// the frontage goes back on top and the card becomes 1a's vertical hero at
/// desktop scale.
///
/// 300 (frontage) + 260 leaves the band its two padded edges and about 228 of
/// text — roughly where a store name plus a three-part meta line stops fitting
/// on two lines. The split page only ever hands this card 600 or more (see
/// `ranked_desktop_page.dart`), so the vertical form is reached through the
/// single-column layout and through browser zoom, not through the canvas.
const double heroHorizontalMin = 560;

/// The ranking's helpfulness term for this store: `min(0.3, helpful/reviews)`.
///
/// Duplicated from `RealtimeRankingService` rather than imported because that
/// method computes the whole score at once; these are the two terms the hero
/// prints, and they are computed from the same fields with the same caps.
double helpfulnessBoostOf(RankedStoreWithMovement store) =>
    math.min(0.3, store.helpfulCount / math.max(1, store.reviewCount));

/// The ranking's freshness term: `min(0.2, last30Days/reviews)`.
double freshnessBoostOf(RankedStoreWithMovement store) =>
    math.min(0.2, store.reviewsLast30Days / math.max(1, store.reviewCount));

/// The #1 store as a horizontal storefront card (spec 3a).
class RankedDesktopHero extends ConsumerWidget {
  final RankedStoreWithMovement store;

  /// Straight-line distance to the shopper, or null when there is no location
  /// signal or the store never recorded coordinates. Null drops the distance
  /// from the meta line rather than drawing a placeholder for it.
  final double? distanceKm;

  /// The board's category (stored spelling), for the rank pill.
  final String? boardCategory;

  const RankedDesktopHero({
    super.key,
    required this.store,
    this.distanceKm,
    this.boardCategory,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;

    return MergeSemantics(
      child: Material(
        color: colorScheme.surfaceContainerLow,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          // Spec 3a: "Hero card r20" — a step up from mobile's r18, because
          // the card is wider and the corner has to stay visible against it.
          borderRadius: BorderRadius.circular(AgoraTokens.r20),
          side: BorderSide(color: colorScheme.outlineVariant),
        ),
        child: InkWell(
          onTap: () => openStorefront(context, store.profileId),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final horizontal = constraints.maxWidth >= heroHorizontalMin;

              final band = _SignageBand(
                store: store,
                l10n: l10n,
                distanceKm: distanceKm,
              );

              if (!horizontal) {
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    SizedBox(
                      height: AgoraTokens.heroFrontageWebMin,
                      child: _Frontage(
                        store: store,
                        l10n: l10n,
                        boardCategory: boardCategory,
                      ),
                    ),
                    band,
                  ],
                );
              }

              // The band is the only unpositioned child, so it alone sizes the
              // Stack, and the frontage is stretched to whatever height that
              // turns out to be. This is the same arrangement 1a's hero uses,
              // and it is deliberately not `IntrinsicHeight` + a stretched
              // Row: intrinsics would have to re-measure a Column of wrapping
              // text on every layout to answer a question the band can just
              // be asked directly.
              return Stack(
                children: <Widget>[
                  PositionedDirectional(
                    start: 0,
                    top: 0,
                    bottom: 0,
                    width: AgoraTokens.heroFrontageWebWidth,
                    child: _Frontage(
                      store: store,
                      l10n: l10n,
                      boardCategory: boardCategory,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsetsDirectional.only(
                      start: AgoraTokens.heroFrontageWebWidth,
                    ),
                    child: ConstrainedBox(
                      // Keeps the card at the spec's 216 when the band has
                      // less to say than the picture is tall.
                      constraints: const BoxConstraints(
                        minHeight: AgoraTokens.heroFrontageWebMin,
                      ),
                      child: band,
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// The frontage, the rank pill, and the rank plate.
class _Frontage extends StatelessWidget {
  final RankedStoreWithMovement store;
  final AppLocalizations l10n;
  final String? boardCategory;

  const _Frontage({
    required this.store,
    required this.l10n,
    required this.boardCategory,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        StorefrontFrontage(
          imageUrl: store.photoUrl,
          category: store.category,
          iconSize: AgoraTokens.icon24 * 1.75,
        ),
        // No scrim: the pill and the plate carry their own surfaces.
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
        // The plate sits on the building: bottom-start of the frontage. The
        // band is beside the picture here, so there is no seam to hang off.
        PositionedDirectional(
          start: AgoraTokens.s16,
          bottom: AgoraTokens.s16,
          // The display numeral is exempt from text scaling so the fixed
          // plate always holds it. Every other string scales normally.
          child: MediaQuery.withNoTextScaling(
            child: RankPlate(rank: store.currentRank, height: 76),
          ),
        ),
      ],
    );
  }
}

/// Name, place, score, movement, what the score is made of, and the two ways
/// out of the card.
class _SignageBand extends StatelessWidget {
  final RankedStoreWithMovement store;
  final AppLocalizations l10n;
  final double? distanceKm;

  const _SignageBand({
    required this.store,
    required this.l10n,
    required this.distanceKm,
  });

  @override
  Widget build(BuildContext context) {
    final isArabic = AgoraTokens.isArabic(context);
    final colorScheme = Theme.of(context).colorScheme;
    final hasRating = store.reviewCount > 0 && store.averageRating > 0;
    final meta = storeMetaLine(context, store, distanceKm: distanceKm);

    return Padding(
      // The mobile band's 22/16/15 opens up on desktop: the card is wider, so
      // the text needs a wider gutter to stop reading as edge-to-edge.
      padding: const EdgeInsetsDirectional.fromSTEB(
        AgoraTokens.s22,
        AgoraTokens.s18,
        AgoraTokens.s22,
        AgoraTokens.s18,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          Text(
            store.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AgoraTokens.localized(context, AgoraTokens.title22).copyWith(
              color: colorScheme.onSurface,
              letterSpacing: isArabic ? null : -0.2,
            ),
          ),
          if (meta.isNotEmpty) ...<Widget>[
            const SizedBox(height: 5),
            Text(
              meta,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AgoraTokens.localized(context, AgoraTokens.body125)
                  .copyWith(color: colorScheme.onSurfaceVariant),
            ),
          ],
          const SizedBox(height: AgoraTokens.s14),
          // Score and movement. `Flexible` on the movement line and a
          // `maxLines` on every string means this row ellipsises rather than
          // overflowing at any band width.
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
          const SizedBox(height: AgoraTokens.s14),
          _ScoreTerms(store: store, l10n: l10n),
          const SizedBox(height: AgoraTokens.s16),
          _BandActions(store: store, l10n: l10n),
        ],
      ),
    );
  }
}

/// The spec's three tiles: "86 reviews · +0.18 activity bonus · +0.27 helpful
/// bonus".
///
/// A [Wrap] rather than a [Row] of [Expanded]s: three tiles across a 650-wide
/// band is the canvas case, but the same card renders into a 300-wide band on
/// a single-column board, and tiles that wrap to a second line are correct
/// where tiles squeezed to 90px are not.
class _ScoreTerms extends StatelessWidget {
  final RankedStoreWithMovement store;
  final AppLocalizations l10n;

  const _ScoreTerms({required this.store, required this.l10n});

  @override
  Widget build(BuildContext context) {
    // No reviews means no rating, no bonuses and nothing to break down. The
    // band already says "Not rated yet" above; three "+0.00" tiles under it
    // would be arithmetic about a store that has none.
    if (store.reviewCount == 0) return const SizedBox.shrink();

    return Wrap(
      spacing: AgoraTokens.s10,
      runSpacing: AgoraTokens.s10,
      children: <Widget>[
        // Themed tiles (no longer on a navy sign). A bonus reads in the
        // success role, as the prototype's `.rk-term__v.is-bonus`.
        RankedStatTile(
          value: latinInt(store.reviewCount),
          label: l10n.rankedReviewsTileLabel,
        ),
        RankedStatTile(
          value: bonusTerm(freshnessBoostOf(store)),
          label: l10n.rankedActivityBonus,
          valueColor: movementInk(context, climbing: true),
        ),
        RankedStatTile(
          value: bonusTerm(helpfulnessBoostOf(store)),
          label: l10n.rankedHelpfulBonus,
          valueColor: movementInk(context, climbing: true),
        ),
      ],
    );
  }
}

/// "Reviews" and "Open store".
///
/// Both are real destinations: `storeReviews` is screen 2c keyed on the store
/// id, `profile_direct` is the storefront keyed on the owner's profile. The
/// card itself already opens the store, so "Open store" restates the card's
/// own tap rather than adding a second meaning to it.
class _BandActions extends StatelessWidget {
  final RankedStoreWithMovement store;
  final AppLocalizations l10n;

  const _BandActions({required this.store, required this.l10n});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AgoraTokens.s10,
      runSpacing: AgoraTokens.s10,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: <Widget>[
        _BandButton(
          label: l10n.rankedReviewsAction,
          filled: false,
          onTap: store.id.isEmpty
              ? null
              : () => context.pushNamed(
                    'storeReviews',
                    pathParameters: <String, String>{'storeId': store.id},
                  ),
        ),
        _BandButton(
          label: l10n.rankedOpenStore,
          filled: true,
          onTap: store.profileId.isEmpty
              ? null
              : () => openStorefront(context, store.profileId),
        ),
      ],
    );
  }
}

class _BandButton extends StatelessWidget {
  final String label;
  final bool filled;

  /// Null disables the button — which happens only when the store row arrived
  /// without the id that route needs. A control that looks live and does
  /// nothing is the defect this codebase keeps finding.
  final VoidCallback? onTap;

  const _BandButton({
    required this.label,
    required this.filled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    final colorScheme = Theme.of(context).colorScheme;

    // The screen's one filled primary action is "Open store"; "Reviews" is
    // the quiet outlined one.
    final foreground = filled
        ? colorScheme.onPrimary
        : (enabled
            ? colorScheme.primary
            : colorScheme.onSurface.withOpacity(0.38));

    return Material(
      color: filled
          ? (enabled
              ? colorScheme.primary
              : colorScheme.onSurface.withOpacity(0.12))
          : Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AgoraTokens.r11),
        side: BorderSide(
          color: filled ? Colors.transparent : colorScheme.outline,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          // The spec's secondary-action height. Height is a minimum rather
          // than a fixed box so a long Arabic label can take a second line
          // instead of being clipped.
          constraints: const BoxConstraints(
            minHeight: AgoraTokens.secondaryButtonMin,
            minWidth: 118,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AgoraTokens.s18,
              vertical: AgoraTokens.s10,
            ),
            child: Center(
              widthFactor: 1,
              child: Text(
                label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: AgoraTokens.localized(context, AgoraTokens.title14)
                    .copyWith(color: foreground),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
