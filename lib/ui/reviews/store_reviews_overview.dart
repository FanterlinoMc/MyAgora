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
//   `SentimentService.analyzeSync` emits single lexicon tokens, never bigrams,
//   so two-word phrases are not sourceable and single-word mentions with real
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

import '../../Models/review.dart';
import '../../Widgets/design_tokens.dart';
import '../../helpers/localization_helper.dart';
import '../../l10n/app_localizations.dart';
import '../pages/explore/components/ranked_formatting.dart';
import 'sentiment_service.dart';

/// Spec 2c: "Overview card pad 18 r18 · breakdown bars 10 h r5 gap 9 ·
/// sentiment chips 5×10 r8".
const double _cardPad = AgoraTokens.s18;
const double _barGap = 9;
const double _chipPadVertical = 5;
const double _chipPadHorizontal = 10;

/// The spec's "average 44/900 (−2.5px)". Tracking is applied unconditionally
/// because the average is a numeral and stays Latin in both languages — the
/// Arabic caveat that applies to `ranked_masthead`'s title does not reach it.
const double _averageTracking = -2.5;

/// How many mention chips the card will show. 4g wraps to a fourth; the mobile
/// frame draws three and has the width for a fourth at 424.
const int _maxMentions = 4;

/// The window the ranking's freshness term measures.
const int _freshnessWindowDays = 30;

/// Everything the card states, derived once so the page is not analysing
/// review text again on every rebuild.
class ReviewAggregates {
  final double average;
  final int count;

  /// star (1–5) → how many reviews gave it.
  final Map<int, int> breakdown;

  /// Reviews written inside the freshness window.
  final int last30Days;

  /// Words people keep using, most-mentioned first, with the number of
  /// *reviews* that used each.
  final List<ReviewMention> mentions;

  const ReviewAggregates({
    required this.average,
    required this.count,
    required this.breakdown,
    required this.last30Days,
    required this.mentions,
  });

  /// True when the ranking's freshness term is contributing anything at all.
  bool get earnsFreshnessBonus => count > 0 && last30Days > 0;
}

/// One word people keep using, and how many reviews used it.
class ReviewMention {
  final String phrase;
  final int reviews;

  const ReviewMention({required this.phrase, required this.reviews});
}

/// Derives [ReviewAggregates] from the store's reviews.
///
/// Pure, and computed by the list page rather than by the card: the card then
/// renders what it is handed instead of watching the provider and running the
/// sentiment pass a second time over the same bodies. The pass is a tokenize
/// per review — cheap at review-list sizes, but not something to do twice.
ReviewAggregates computeReviewAggregates(List<Review> reviews) {
  final breakdown = <int, int>{1: 0, 2: 0, 3: 0, 4: 0, 5: 0};
  if (reviews.isEmpty) {
    return ReviewAggregates(
      average: 0,
      count: 0,
      breakdown: breakdown,
      last30Days: 0,
      mentions: const <ReviewMention>[],
    );
  }

  final cutoff =
      DateTime.now().subtract(const Duration(days: _freshnessWindowDays));
  var sum = 0;
  var last30 = 0;
  final mentionCounts = <String, int>{};

  for (final review in reviews) {
    sum += review.rating;
    if (breakdown.containsKey(review.rating)) {
      breakdown[review.rating] = breakdown[review.rating]! + 1;
    }
    if (review.createdAt.isAfter(cutoff)) last30++;

    // Stored sentiment where the row has it, the same analysis where it does
    // not. Older rows predate the write that persists it, and that is normal.
    final phrases = review.sentiment?.keyPhrases ??
        (review.text.trim().isEmpty
            ? const <String>[]
            : SentimentService.analyzeSync(review.text).keyPhrases);

    // Counted per review, not per occurrence: saying "fast" twice is still one
    // person who found it fast.
    for (final phrase in phrases.toSet()) {
      final normalised = phrase.trim();
      if (normalised.isEmpty) continue;
      mentionCounts[normalised] = (mentionCounts[normalised] ?? 0) + 1;
    }
  }

  final mentions = mentionCounts.entries
      .map((e) => ReviewMention(phrase: e.key, reviews: e.value))
      .toList()
    ..sort((a, b) {
      final byCount = b.reviews.compareTo(a.reviews);
      // Ties resolve alphabetically so the row does not reshuffle itself
      // between rebuilds on equal counts.
      return byCount != 0 ? byCount : a.phrase.compareTo(b.phrase);
    });

  return ReviewAggregates(
    average: sum / reviews.length,
    count: reviews.length,
    breakdown: breakdown,
    last30Days: last30,
    mentions: mentions.take(_maxMentions).toList(growable: false),
  );
}

/// The card at the top of screen 2c: what the score is made of.
class StoreReviewsOverview extends ConsumerWidget {
  final ReviewAggregates aggregates;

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
    this.storeName,
    this.activeStar,
    this.onBarTap,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AgoraTokens.mobilePageInset,
        AgoraTokens.s10,
        AgoraTokens.mobilePageInset,
        AgoraTokens.s16,
      ),
      child: Container(
        padding: const EdgeInsetsDirectional.all(_cardPad),
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerHighest.withOpacity(0.35),
          borderRadius: BorderRadius.circular(AgoraTokens.r18),
          border: Border.all(
            color: AgoraTokens.hairlineOn(context),
            width: AgoraTokens.hairlineWidth,
          ),
        ),
        child: aggregates.count == 0
            ? const _EmptyOverview()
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
                  _Headline(aggregates: aggregates),
                  const SizedBox(height: AgoraTokens.s16),
                  _Breakdown(
                    aggregates: aggregates,
                    activeStar: activeStar,
                    onBarTap: onBarTap,
                  ),
                  if (aggregates.mentions.isNotEmpty) ...<Widget>[
                    const SizedBox(height: AgoraTokens.s16),
                    Divider(
                      height: AgoraTokens.hairlineWidth,
                      thickness: AgoraTokens.hairlineWidth,
                      color: AgoraTokens.hairlineOn(context),
                    ),
                    const SizedBox(height: AgoraTokens.s14),
                    _Mentions(mentions: aggregates.mentions),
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

  const _Headline({required this.aggregates});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final muted = theme.colorScheme.onSurface.withOpacity(0.66);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(
          // One decimal, Western digits, in both languages.
          latinScore(aggregates.average),
          maxLines: 1,
          style: AgoraTokens.numerals(AgoraTokens.numeral44).copyWith(
            color: theme.colorScheme.onSurface,
            letterSpacing: _averageTracking,
          ),
        ),
        const SizedBox(height: 6),
        _AverageStars(average: aggregates.average),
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

/// Five 19px stars against the average, half-filled where the average lands
/// mid-star — rounding 4.1 up to five whole stars would overstate it.
class _AverageStars extends StatelessWidget {
  final double average;

  const _AverageStars({required this.average});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final filled = AgoraTokens.accentOn(context);
    final empty = theme.colorScheme.onSurface.withOpacity(0.2);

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
            size: AgoraTokens.icon19,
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
class _FreshnessNote extends ConsumerWidget {
  const _FreshnessNote();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final accent = AgoraTokens.accentOn(context);
    final isRtl = Directionality.of(context) == TextDirection.rtl;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Icon(
          isRtl ? Icons.arrow_back_rounded : Icons.arrow_forward_rounded,
          size: AgoraTokens.icon13,
          color: accent,
        ),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            l10n.reviewsFreshnessBonusEarned,
            style: ref
                .localizedStyle(AgoraTokens.label115)
                .copyWith(color: accent),
          ),
        ),
      ],
    );
  }
}

/// Five rows of "star · bar · count", each one a filter.
class _Breakdown extends ConsumerWidget {
  final ReviewAggregates aggregates;
  final int? activeStar;
  final void Function(int star)? onBarTap;

  const _Breakdown({
    required this.aggregates,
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
          if (star < 5) const SizedBox(height: _barGap),
          Semantics(
            button: onBarTap != null,
            selected: activeStar == star,
            label: l10n.reviewsStarBreakdown(
              latinInt(star),
              localeInt(context, aggregates.breakdown[star] ?? 0),
            ),
            child: InkWell(
              onTap: onBarTap == null ? null : () => onBarTap!(star),
              borderRadius: BorderRadius.circular(AgoraTokens.r5),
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
                            ? AgoraTokens.accentOn(context)
                            : theme.colorScheme.onSurface.withOpacity(0.7),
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
                        color: theme.colorScheme.onSurface.withOpacity(0.6),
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

/// "breakdown bars 10 h r5" — radius half the height, so it reads as a
/// lozenge rather than a rectangle.
class _Bar extends StatelessWidget {
  final double fraction;
  final bool emphasised;

  const _Bar({required this.fraction, required this.emphasised});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ClipRRect(
      borderRadius: BorderRadius.circular(AgoraTokens.r5),
      child: Container(
        height: AgoraTokens.bar10,
        color: theme.colorScheme.onSurface.withOpacity(0.08),
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          child: FractionallySizedBox(
            widthFactor: fraction.clamp(0.0, 1.0),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: AgoraTokens.accentOn(context)
                    .withOpacity(emphasised ? 0.9 : 0.35),
                borderRadius: BorderRadius.circular(AgoraTokens.r5),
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

  const _Mentions({required this.mentions});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;

    return Wrap(
      spacing: _barGap,
      runSpacing: _barGap,
      children: <Widget>[
        for (final mention in mentions)
          Semantics(
            label: l10n.reviewsMentionedIn(
              mention.phrase,
              localeInt(context, mention.reviews),
            ),
            child: ExcludeSemantics(
              child: Container(
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: _chipPadHorizontal,
                  vertical: _chipPadVertical,
                ),
                decoration: BoxDecoration(
                  color: theme.colorScheme.onSurface.withOpacity(0.06),
                  borderRadius: BorderRadius.circular(AgoraTokens.r8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      mention.phrase,
                      style: ref
                          .localizedStyle(AgoraTokens.label115)
                          .copyWith(color: theme.colorScheme.onSurface),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      latinInt(mention.reviews),
                      style:
                          AgoraTokens.numerals(AgoraTokens.label115).copyWith(
                        color: theme.colorScheme.onSurface.withOpacity(0.55),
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
          color: theme.colorScheme.onSurface.withOpacity(0.35),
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
                color: theme.colorScheme.onSurface.withOpacity(0.66),
              ),
        ),
      ],
    );
  }
}
