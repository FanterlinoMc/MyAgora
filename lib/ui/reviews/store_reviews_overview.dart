// DIRECTION CONTRACT — the score anatomy (spec 2c)
//
// THESIS: "Reviews explain the score instead of just averaging it." A single
//   4.1 is not an explanation, so this card shows what the 4.1 is made of: the
//   distribution behind it, how much of it is recent, and the words people
//   keep using. Every one of those is a term the ranking actually reads.
// SOURCED: the 30-day line is the ranking's own freshness term —
//   min(0.2, reviewsLast30Days / reviewCount) in
//   `RealtimeRankingService.calculateRankingScore` — so "freshness bonus
//   earned" appears exactly when that term is above zero, and not otherwise.
// HONESTY: the spec draws two-word mention chips ("fast delivery 9").
//   `SentimentService.analyzeSync` emits single lexicon words, never bigrams
//   (idioms such as "ولا أروع من كده" score but emit nothing), so two-word
//   phrases are not sourceable and single-word mentions with real
//   counts are what ships. A phrase counts once per review, not once per
//   occurrence: "fast 9" means nine people said it, which is the only reading
//   that makes the number worth printing.
// HONESTY: sentiment is stored on new reviews (`metadata.sentiment`) and
//   absent on older rows. Rather than showing a partial picture, rows without
//   it are scored here with the same `analyzeSync` that produced the stored
//   ones — which is also what makes the spec's "read from review wording in
//   English and Arabic" true rather than aspirational.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../Widgets/design_tokens.dart';
import '../../helpers/localization_helper.dart';
import '../../l10n/app_localizations.dart';
import '../pages/explore/components/ranked_formatting.dart';
import 'review_aggregates.dart';

export 'review_aggregates.dart';

/// Spec 2c: "sentiment chips 5×10 r8" — the same chips on both surfaces.
const double _chipPadVertical = 5;
const double _chipPadHorizontal = 10;

/// The dimensions that differ between the 424 card (2c) and the 396 column
/// (4g). One struct rather than a `wide` flag threaded through the tree, so
/// each surface's numbers read together and the mobile ones stay exactly what
/// 2c shipped.
class ReviewsOverviewMetrics {
  /// Around the card. The desktop column is already placed by its page.
  final EdgeInsetsGeometry outerPadding;
  final double cardPad;
  final double cardRadius;
  final TextStyle average;

  /// Tracking is applied unconditionally because the average is a numeral and
  /// stays Latin in both languages — the Arabic caveat that applies to
  /// `ranked_masthead`'s title does not reach it.
  final double averageTracking;
  final double starSize;
  final double barHeight;
  final double barRadius;
  final double barGap;

  /// 4g heads the chips "What people mention" and says what they are and how
  /// much they weigh; 2c's frame has room for neither.
  final bool explainsMentions;

  const ReviewsOverviewMetrics._({
    required this.outerPadding,
    required this.cardPad,
    required this.cardRadius,
    required this.average,
    required this.averageTracking,
    required this.starSize,
    required this.barHeight,
    required this.barRadius,
    required this.barGap,
    required this.explainsMentions,
  });

  /// Spec 2c: "Overview card pad 18 r18 · average 44/900 (−2.5px) · stars 19 ·
  /// breakdown bars 10 h r5 gap 9".
  static const ReviewsOverviewMetrics mobile = ReviewsOverviewMetrics._(
    outerPadding: EdgeInsetsDirectional.fromSTEB(
      AgoraTokens.mobilePageInset,
      AgoraTokens.s10,
      AgoraTokens.mobilePageInset,
      AgoraTokens.s16,
    ),
    cardPad: AgoraTokens.s18,
    cardRadius: AgoraTokens.r16,
    average: AgoraTokens.numeral44,
    averageTracking: -2.5,
    starSize: AgoraTokens.icon19,
    barHeight: AgoraTokens.bar10,
    barRadius: AgoraTokens.r5,
    barGap: 9,
    explainsMentions: false,
  );

  /// Spec 4g: "card pad 22 r20 · Average 52/900 (−3px) · stars 22px ·
  /// Breakdown bars 11 h r6 gap 10".
  static const ReviewsOverviewMetrics desktop = ReviewsOverviewMetrics._(
    outerPadding: EdgeInsetsDirectional.zero,
    cardPad: AgoraTokens.s22,
    cardRadius: AgoraTokens.r16,
    average: AgoraTokens.numeral52,
    averageTracking: -3,
    starSize: AgoraTokens.icon22,
    barHeight: AgoraTokens.bar11,
    barRadius: AgoraTokens.r6,
    barGap: AgoraTokens.s10,
    explainsMentions: true,
  );
}

/// The score anatomy: what the score is made of. The card at the top of 2c,
/// and the fixed column of 4g.
class StoreReviewsOverview extends ConsumerWidget {
  final ReviewAggregates aggregates;

  final ReviewsOverviewMetrics metrics;

  /// Placed between the breakdown and the mentions — where 4g docks "Write a
  /// review". Null on 2c, whose CTA floats over the list instead.
  final Widget? action;

  /// Whose reviews these are. Omitted while the store lookup is still open —
  /// the card leads with the score either way.
  final String? storeName;

  /// The star row a reader tapped, if any, so the bars can show which one is
  /// filtering the list.
  final int? activeStar;

  final void Function(int star)? onBarTap;

  const StoreReviewsOverview({
    super.key,
    required this.aggregates,
    this.metrics = ReviewsOverviewMetrics.mobile,
    this.action,
    this.storeName,
    this.activeStar,
    this.onBarTap,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    return Padding(
      padding: metrics.outerPadding,
      child: Container(
        padding: EdgeInsetsDirectional.all(metrics.cardPad),
        // Redesign card: the card surface (white on paper) with one 1px
        // outlineVariant rule, flat — no tint, no shadow.
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(metrics.cardRadius),
          border: Border.all(
            color: theme.colorScheme.outlineVariant,
            width: AgoraTokens.hairlineWidth,
          ),
        ),
        child: aggregates.count == 0 && action == null
            ? const _EmptyOverview()
            : aggregates.count == 0
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  const _EmptyOverview(),
                  if (action != null) ...<Widget>[
                    const SizedBox(height: AgoraTokens.s18),
                    action!,
                  ],
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  if ((storeName ?? '').trim().isNotEmpty) ...<Widget>[
                    Text(
                      storeName!.trim(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ref.localizedStyle(AgoraTokens.title17).copyWith(
                            color: theme.colorScheme.onSurface,
                          ),
                    ),
                    const SizedBox(height: AgoraTokens.s10),
                  ],
                  _Headline(aggregates: aggregates, metrics: metrics),
                  const SizedBox(height: AgoraTokens.s16),
                  _Breakdown(
                    aggregates: aggregates,
                    metrics: metrics,
                    activeStar: activeStar,
                    onBarTap: onBarTap,
                  ),
                  if (action != null) ...<Widget>[
                    const SizedBox(height: AgoraTokens.s18),
                    action!,
                  ],
                  if (aggregates.mentions.isNotEmpty) ...<Widget>[
                    const SizedBox(height: AgoraTokens.s16),
                    Divider(
                      height: AgoraTokens.hairlineWidth,
                      thickness: AgoraTokens.hairlineWidth,
                      color: theme.colorScheme.outlineVariant,
                    ),
                    const SizedBox(height: AgoraTokens.s14),
                    if (metrics.explainsMentions) ...<Widget>[
                      Text(
                        AppLocalizations.of(context)!.reviewsWhatPeopleMention,
                        style: ref.localizedStyle(AgoraTokens.title14).copyWith(
                              color: theme.colorScheme.onSurface,
                            ),
                      ),
                      const SizedBox(height: AgoraTokens.s10),
                    ],
                    _Mentions(
                      mentions: aggregates.mentions,
                      gap: metrics.barGap,
                    ),
                    if (metrics.explainsMentions) ...<Widget>[
                      const SizedBox(height: AgoraTokens.s10),
                      // The sentiment term's real weight, stated where the
                      // words that feed it are shown — so four chips are not
                      // read as four pillars of the score.
                      Text(
                        AppLocalizations.of(context)!.reviewsMentionsNote,
                        style: ref
                            .localizedStyle(AgoraTokens.label115)
                            .copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                              fontWeight: FontWeight.w400,
                            ),
                      ),
                    ],
                  ],
                ],
              ),
      ),
    );
  }
}

/// The average, its stars, and the two lines that say what stands behind it.
class _Headline extends ConsumerWidget {
  final ReviewAggregates aggregates;
  final ReviewsOverviewMetrics metrics;

  const _Headline({required this.aggregates, required this.metrics});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final muted = theme.colorScheme.onSurfaceVariant;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(
          // One decimal, Western digits, in both languages.
          latinScore(aggregates.average),
          maxLines: 1,
          style: AgoraTokens.numerals(metrics.average).copyWith(
            color: theme.colorScheme.onSurface,
            letterSpacing: metrics.averageTracking,
          ),
        ),
        const SizedBox(height: 6),
        _AverageStars(average: aggregates.average, size: metrics.starSize),
        const SizedBox(height: AgoraTokens.s10),
        Text(
          l10n.rankedReviewCount(
            aggregates.count,
            localeInt(context, aggregates.count),
          ),
          style: ref.localizedStyle(AgoraTokens.label13).copyWith(color: muted),
        ),
        if (aggregates.last30Days > 0) ...<Widget>[
          const SizedBox(height: 4),
          Text(
            l10n.reviewsInLastThirtyDays(
              localeInt(context, aggregates.last30Days),
            ),
            style:
                ref.localizedStyle(AgoraTokens.label115).copyWith(color: muted),
          ),
        ],
        if (aggregates.earnsFreshnessBonus) ...<Widget>[
          const SizedBox(height: 4),
          const _FreshnessNote(),
        ],
      ],
    );
  }
}

/// Five stars against the average (19px on 2c, 22px on 4g), half-filled where
/// the average lands mid-star — rounding 4.1 up to five whole stars would
/// overstate it.
class _AverageStars extends StatelessWidget {
  final double average;
  final double size;

  const _AverageStars({required this.average, required this.size});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // The theme's star role (`tertiary`, the redesign's `--star`).
    final filled = theme.colorScheme.tertiary;
    final empty = theme.colorScheme.outline.withOpacity(0.55);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        for (var i = 0; i < 5; i++)
          Icon(
            average >= i + 1
                ? Icons.star_rounded
                : (average >= i + 0.5
                    ? Icons.star_half_rounded
                    : Icons.star_outline_rounded),
            size: size,
            color: average >= i + 0.5 ? filled : empty,
          ),
      ],
    );
  }
}

/// "→ freshness bonus earned".
///
/// The arrow is horizontal prose, so unlike the rank-movement arrows it does
/// mirror: it points at the consequence, and in Arabic the consequence is to
/// the left.
///
/// The icon does that by itself: `arrow_forward_rounded` is declared with
/// `matchTextDirection: true`. Picking `arrow_back_rounded` for RTL — as this
/// did — mirrors it a second time, and the arrow pointed away from the text.
class _FreshnessNote extends ConsumerWidget {
  const _FreshnessNote();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    // Redesign `.rv-fresh`: primary ink, medium weight.
    final accent = Theme.of(context).colorScheme.primary;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Icon(
          Icons.arrow_forward_rounded,
          size: AgoraTokens.icon13,
          color: accent,
        ),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            l10n.reviewsFreshnessBonusEarned,
            style: ref
                .localizedStyle(AgoraTokens.label115)
                .copyWith(color: accent, fontWeight: FontWeight.w500),
          ),
        ),
      ],
    );
  }
}

/// Five rows of "star · bar · count", each one a filter.
class _Breakdown extends ConsumerWidget {
  final ReviewAggregates aggregates;
  final ReviewsOverviewMetrics metrics;
  final int? activeStar;
  final void Function(int star)? onBarTap;

  const _Breakdown({
    required this.aggregates,
    required this.metrics,
    required this.activeStar,
    required this.onBarTap,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        for (var star = 5; star >= 1; star--) ...<Widget>[
          if (star < 5) SizedBox(height: metrics.barGap),
          Semantics(
            button: onBarTap != null,
            selected: activeStar == star,
            label: l10n.reviewsStarBreakdown(
              latinInt(star),
              localeInt(context, aggregates.breakdown[star] ?? 0),
            ),
            child: InkWell(
              onTap: onBarTap == null ? null : () => onBarTap!(star),
              borderRadius: BorderRadius.circular(metrics.barRadius),
              child: Row(
                children: <Widget>[
                  SizedBox(
                    // A rating value, so Western digits — the same class of
                    // numeral as the 4.1 above it.
                    width: 12,
                    child: Text(
                      latinInt(star),
                      style: AgoraTokens.numerals(AgoraTokens.label12).copyWith(
                        color: activeStar == star
                            ? theme.colorScheme.primary
                            : theme.colorScheme.onSurface,
                      ),
                    ),
                  ),
                  const SizedBox(width: _rowInset),
                  Expanded(
                    child: _Bar(
                      fraction: aggregates.count == 0
                          ? 0
                          : (aggregates.breakdown[star] ?? 0) /
                              aggregates.count,
                      emphasised: activeStar == null || activeStar == star,
                      height: metrics.barHeight,
                      radius: metrics.barRadius,
                    ),
                  ),
                  const SizedBox(width: _rowInset),
                  SizedBox(
                    // Three digits of headroom, right-aligned so the column
                    // stays a column as counts grow.
                    width: 30,
                    child: Text(
                      latinInt(aggregates.breakdown[star] ?? 0),
                      textAlign: TextAlign.end,
                      style: AgoraTokens.numerals(AgoraTokens.label12).copyWith(
                        // `.ma-breakdown__count`: muted, and primary on the
                        // row that is filtering the list.
                        color: activeStar == star
                            ? theme.colorScheme.primary
                            : theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

const double _rowInset = AgoraTokens.s10;

/// "breakdown bars 10 h r5" (2c), "11 h r6" (4g) — radius about half the
/// height, so it reads as a lozenge rather than a rectangle.
class _Bar extends StatelessWidget {
  final double fraction;
  final bool emphasised;
  final double height;
  final double radius;

  const _Bar({
    required this.fraction,
    required this.emphasised,
    required this.height,
    required this.radius,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      // Redesign `.ma-bar`: an inset rail with a 1px line, filled in the
      // primary; rows a filter has set aside fade to 35%.
      child: Container(
        height: height,
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainer,
          borderRadius: BorderRadius.circular(radius),
          border: Border.all(
            color: theme.colorScheme.outlineVariant,
            width: AgoraTokens.hairlineWidth,
          ),
        ),
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          child: FractionallySizedBox(
            widthFactor: fraction.clamp(0.0, 1.0),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: theme.colorScheme.primary
                    .withOpacity(emphasised ? 1 : 0.35),
                borderRadius: BorderRadius.circular(radius),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The words people keep using, with how many reviews used each.
///
/// A [Wrap] and not a [Row]: three chips do not fit 284, and the spec's own
/// desktop frame wraps to a fourth.
class _Mentions extends ConsumerWidget {
  final List<ReviewMention> mentions;
  final double gap;

  const _Mentions({required this.mentions, required this.gap});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;

    return Wrap(
      spacing: gap,
      runSpacing: gap,
      children: <Widget>[
        for (final mention in mentions)
          Semantics(
            label: l10n.reviewsMentionedIn(
              mention.label,
              localeInt(context, mention.reviews),
            ),
            child: ExcludeSemantics(
              child: Container(
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: _chipPadHorizontal,
                  vertical: _chipPadVertical,
                ),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainer,
                  borderRadius: BorderRadius.circular(AgoraTokens.r6),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      mention.label,
                      style: ref
                          .localizedStyle(AgoraTokens.label115)
                          .copyWith(color: theme.colorScheme.onSurface),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      latinInt(mention.reviews),
                      style:
                          AgoraTokens.numerals(AgoraTokens.label115).copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// What the card says before anyone has written anything. No zero, no empty
/// bars — a distribution of nothing is not an explanation.
class _EmptyOverview extends ConsumerWidget {
  const _EmptyOverview();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Icon(
          Icons.rate_review_outlined,
          size: AgoraTokens.icon24,
          color: theme.colorScheme.onSurfaceVariant,
        ),
        const SizedBox(height: AgoraTokens.s10),
        Text(
          l10n.noReviewsYet,
          style: ref.localizedStyle(AgoraTokens.title17).copyWith(
                color: theme.colorScheme.onSurface,
              ),
        ),
        const SizedBox(height: 4),
        Text(
          l10n.reviewsBeTheFirst,
          style: ref.localizedStyle(AgoraTokens.body135).copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
        ),
      ],
    );
  }
}
