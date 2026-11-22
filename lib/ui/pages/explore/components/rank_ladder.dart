import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../Widgets/design_tokens.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../providers/realtime_ranking_providers.dart';
import '../web/ranked_desktop_kit.dart' show movementInk;
import 'ranked_formatting.dart';
import 'storefront.dart';

/// The chase (spec 1a): rank, thumbnail, score bar and delta on one compact
/// row, so ten stores fit without ten cards.
///
/// Rows carry no fixed height. The 44px thumbnail is the only fixed box, and
/// the text beside it sits in an `Expanded`, so the row cannot overflow at any
/// width or text scale — it just gets taller or ellipsises.
class RankLadder extends StatelessWidget {
  /// Everyone below the hero, already in rank order.
  final List<RankedStoreWithMovement> chasers;

  /// How many stores are ranked in total, hero included. The section's count
  /// pill reports this rather than a flat "Top 10": with three stores in the
  /// category, "Top 10" would be a claim the board cannot back.
  final int totalRanked;

  const RankLadder({
    super.key,
    required this.chasers,
    required this.totalRanked,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;
    final isArabic = AgoraTokens.isArabic(context);
    final shown = totalRanked < 10 ? totalRanked : 10;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            AgoraTokens.mobilePageInset,
            0,
            AgoraTokens.mobilePageInset,
            AgoraTokens.s10,
          ),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  isArabic
                      ? l10n.rankedChasingTopSpot
                      : l10n.rankedChasingTopSpot.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AgoraTokens.localized(context, AgoraTokens.eyebrow11)
                      .copyWith(color: colorScheme.onSurfaceVariant),
                ),
              ),
              const SizedBox(width: AgoraTokens.s10),
              _CountPill(label: l10n.rankedTopCount(latinInt(shown))),
            ],
          ),
        ),
        if (chasers.isEmpty)
          _NoChallengers(l10n: l10n)
        else
          // One flat card of rows (redesign `.rk-rowlist`): surface fill,
          // 1px outline-variant edge, dividers between rows.
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AgoraTokens.mobilePageInset,
            ),
            child: Material(
              color: colorScheme.surfaceContainerLow,
              clipBehavior: Clip.antiAlias,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AgoraTokens.r16),
                side: BorderSide(color: colorScheme.outlineVariant),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  for (var i = 0; i < chasers.length; i++) ...<Widget>[
                    if (i > 0)
                      Divider(
                        height: AgoraTokens.hairlineWidth,
                        thickness: AgoraTokens.hairlineWidth,
                        color: colorScheme.outlineVariant,
                      ),
                    _LadderRow(store: chasers[i], l10n: l10n),
                  ],
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// Count pill — the redesign's brand pill (`.ma-pill--brand`): the mint
/// surface with ink.
class _CountPill extends StatelessWidget {
  final String label;

  const _CountPill({required this.label});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: colorScheme.secondaryContainer,
        borderRadius: BorderRadius.circular(AgoraTokens.pill),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AgoraTokens.localized(context, AgoraTokens.label12).copyWith(
          color: colorScheme.onSecondaryContainer,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _LadderRow extends StatelessWidget {
  final RankedStoreWithMovement store;
  final AppLocalizations l10n;

  const _LadderRow({required this.store, required this.l10n});

  /// Spec 1a: thumb 44, r11.
  static const double _thumb = 44;

  /// Spec 1a: score bar 52 × 4.
  static const double _scoreBarWidth = 52;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    // The rank gutter and the trailing score column are the only fixed-width
    // text boxes in the row, so they are the only two that can crowd the name
    // out. Both grow with the user's text scale instead of clipping it, and
    // the name column is an `Expanded` that absorbs whatever is left — at 320
    // as at 424.
    final double scale = math.min(
      1.6,
      math.max(1.0, MediaQuery.textScalerOf(context).scale(14) / 14),
    );
    final double rankWidth = 26 * scale;
    final double trailWidth = 58 * scale;

    final hasRating = store.reviewCount > 0 && store.averageRating > 0;
    final atFullStrength = ratingIsAtFullStrength(store.reviewCount);
    final meta = storeMetaLine(context, store);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => openStorefront(context, store.profileId),
        child: Padding(
          // Inside the card now, so the inset is the card's own padding.
          padding: const EdgeInsetsDirectional.fromSTEB(
            12,
            AgoraTokens.listRowPadMin,
            14,
            AgoraTokens.listRowPadMin,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              SizedBox(
                width: rankWidth,
                child: Text(
                  latinInt(store.currentRank),
                  maxLines: 1,
                  textAlign: TextAlign.center,
                  style: AgoraTokens.numerals(AgoraTokens.numeral19)
                      .copyWith(color: colorScheme.onSurfaceVariant),
                ),
              ),
              const SizedBox(width: AgoraTokens.s10),
              ClipRRect(
                borderRadius: BorderRadius.circular(AgoraTokens.r11),
                child: SizedBox(
                  width: _thumb,
                  height: _thumb,
                  child: StorefrontFrontage(
                    imageUrl: store.photoUrl,
                    category: store.category,
                    iconSize: AgoraTokens.icon19,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      store.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AgoraTokens.localized(context, AgoraTokens.title14)
                          .copyWith(color: colorScheme.onSurface),
                    ),
                    if (meta.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 2),
                      Text(
                        meta,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AgoraTokens.localized(
                          context,
                          AgoraTokens.label115,
                        ).copyWith(color: colorScheme.onSurfaceVariant),
                      ),
                    ],
                    // The bar shows the rating out of 5, and a 2.7 off seven
                    // reviews is a true 2.7 — so any rated store gets it.
                    // What seven reviews does not buy is *weight*, and the
                    // line below says so. The spec's own fourth row carries
                    // both: "7 REVIEWS · BUILDING TRUST" and a 2.7. A store
                    // still gathering reviews therefore reads as more
                    // explained, not as less rendered — which on this board,
                    // with three stores, is the ordinary case.
                    if (hasRating) ...<Widget>[
                      const SizedBox(height: 5),
                      _ScoreBar(
                        value: store.averageRating / 5,
                        width: _scoreBarWidth,
                      ),
                    ],
                    if (!atFullStrength) ...<Widget>[
                      const SizedBox(height: 4),
                      Text(
                        store.reviewCount == 0
                            ? l10n.noReviewsYet
                            : '${l10n.rankedReviewCount(store.reviewCount, localeInt(context, store.reviewCount))} · ${l10n.rankedBuildingTrust}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AgoraTokens.localized(
                          context,
                          AgoraTokens.eyebrow95,
                        ).copyWith(color: colorScheme.onSurfaceVariant),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: AgoraTokens.s10),
              SizedBox(
                width: trailWidth,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      hasRating ? latinScore(store.averageRating) : '—',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style:
                          AgoraTokens.numerals(AgoraTokens.numeral17).copyWith(
                        color: hasRating
                            ? colorScheme.primary
                            : colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 3),
                    _RowMovement(delta: store.rankDelta),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Score bar — spec 1a: 52 × 4, radius half its height.
class _ScoreBar extends StatelessWidget {
  final double value;
  final double width;

  const _ScoreBar({required this.value, required this.width});

  @override
  Widget build(BuildContext context) {
    // A `maxWidth` rather than a fixed width: 52 is what the spec asks for and
    // what it gets at 424 and at 320, but on a viewport narrow enough that the
    // name column drops below 52 the bar shrinks with it instead of
    // overflowing the row.
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: width),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AgoraTokens.bar4 / 2),
        child: SizedBox(
          width: double.infinity,
          height: AgoraTokens.bar4,
          child: ColoredBox(
            color: Theme.of(context).colorScheme.outlineVariant,
            child: FractionallySizedBox(
              alignment: AlignmentDirectional.centerStart,
              widthFactor: value.clamp(0.0, 1.0),
              child: ColoredBox(color: Theme.of(context).colorScheme.primary),
            ),
          ),
        ),
      ),
    );
  }
}

/// A store's movement since the board last updated, or an em dash for the
/// stores — most of them — that have not moved.
class _RowMovement extends StatelessWidget {
  final int delta;

  const _RowMovement({required this.delta});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    if (delta == 0) {
      return Text(
        '—',
        maxLines: 1,
        style: AgoraTokens.localized(context, AgoraTokens.label115)
            .copyWith(color: colorScheme.onSurfaceVariant),
      );
    }

    final climbed = delta > 0;
    final color = movementInk(context, climbing: climbed);

    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.end,
      children: <Widget>[
        // Vertical arrows carry no reading direction, so they do not mirror.
        Icon(
          climbed ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded,
          size: AgoraTokens.icon13,
          color: color,
        ),
        Flexible(
          child: Text(
            latinInt(delta.abs()),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AgoraTokens.numerals(AgoraTokens.label13)
                .copyWith(color: color),
          ),
        ),
      ],
    );
  }
}

/// One ranked store and no ladder is a real state on this board, not a bug.
class _NoChallengers extends StatelessWidget {
  final AppLocalizations l10n;

  const _NoChallengers({required this.l10n});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AgoraTokens.mobilePageInset,
        AgoraTokens.s10,
        AgoraTokens.mobilePageInset,
        AgoraTokens.s10,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            l10n.rankedNoChallengersYet,
            style: AgoraTokens.localized(context, AgoraTokens.title15)
                .copyWith(color: colorScheme.onSurface),
          ),
          const SizedBox(height: 4),
          Text(
            l10n.rankedNoChallengersBody,
            style: AgoraTokens.localized(context, AgoraTokens.body13)
                .copyWith(color: colorScheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}
