import 'dart:math';

/// The ranking formula, in Dart.
///
/// The number the board shows is computed on the server
/// (`public.ranking_score` in
/// `supabase/migrations/20260916_live_ranking_trigger.sql`, run by the review
/// trigger and the `*/15` `refresh_top_ranks` job). The board reads it from
/// `top_ranks` and does not call this class. This copy feeds the score
/// breakdowns (merchant dashboard, onboarding's "nine reviews"), so it must
/// stay term for term identical to the SQL. Change both in one batch.
class RealtimeRankingService {
  /// Weight of the review-wording term. Mirror of
  /// `public.ranking_sentiment_weight()`.
  ///
  /// 0.0 on purpose (2026-09-16): the lexicon reads Arabic reviews as neutral
  /// far more often than English ones (reports/ranking.md), so at 0.05 an
  /// Arabic-reviewed store would forgo a bonus an equal English-reviewed store
  /// earns. Raise it only together with the SQL function.
  static const double sentimentWeight = 0.0;

  /// Mean thresholds for a store's wording to read positive or negative.
  /// The same as `SentimentService.overallSentiment` and
  /// `public.ranking_sentiment_modifier`.
  static const double sentimentThreshold = 0.1;

  /// Calculate ranking score (0-5).
  ///
  /// rankingScore = (baseRating * confidence) + helpfulnessBoost
  ///                + freshnessBoost + sentimentModifier, clamped 0..5
  ///
  /// - baseRating: average of star ratings, clamped 0..5
  /// - confidence: min(1, log10(reviewCount + 1))
  /// - helpfulnessBoost: min(0.3, helpfulCount / max(1, reviewCount))
  /// - freshnessBoost: min(0.2, reviewsLast30Days / max(1, reviewCount))
  /// - sentimentModifier: [sentimentModifierFor] of [overallSentiment]
  static double calculateRankingScore({
    required double averageRating,
    required int reviewCount,
    required int helpfulCount,
    required int reviewsLast30Days,
    String? overallSentiment, // 'positive', 'neutral', 'negative' or null
  }) {
    return (calculateExplainability(
      averageRating: averageRating,
      reviewCount: reviewCount,
      helpfulCount: helpfulCount,
      reviewsLast30Days: reviewsLast30Days,
      overallSentiment: overallSentiment,
    )['rankingScore'] as double);
  }

  /// +[sentimentWeight] for 'positive', -[sentimentWeight] for 'negative',
  /// 0 for 'neutral', null or anything else.
  static double sentimentModifierFor(String? overallSentiment) {
    switch (overallSentiment?.toLowerCase()) {
      case 'positive':
        return sentimentWeight;
      case 'negative':
        return -sentimentWeight;
      default:
        return 0.0;
    }
  }

  /// A store's wording label the way the server derives it, from the score
  /// each review stored at write time (`reviews.metadata.sentiment.score`,
  /// `Review.sentiment?.score`).
  ///
  /// Reviews with blank [text] are left out. A review with text but no stored
  /// score (written before 2026-09-07) counts 0. Each score is clamped to
  /// -1..1. The mean is compared with [sentimentThreshold]. Returns null when
  /// no review has text, which [sentimentModifierFor] reads as 0.
  ///
  /// This differs from `SentimentService.overallSentiment`, which re-analyses
  /// every text: the server does not run the lexicon, so an old review without
  /// a stored score is 0 here even if its words would read positive.
  static String? overallSentimentFromStored(
    Iterable<({String text, double? storedScore})> reviews,
  ) {
    var count = 0;
    var total = 0.0;
    for (final review in reviews) {
      if (review.text.trim().isEmpty) continue;
      final score = review.storedScore;
      total += (score == null || score.isNaN) ? 0.0 : score.clamp(-1.0, 1.0);
      count++;
    }
    if (count == 0) return null;
    final mean = total / count;
    if (mean > sentimentThreshold) return 'positive';
    if (mean < -sentimentThreshold) return 'negative';
    return 'neutral';
  }

  /// Every term of [calculateRankingScore], for a breakdown screen.
  static Map<String, dynamic> calculateExplainability({
    required double averageRating,
    required int reviewCount,
    required int helpfulCount,
    required int reviewsLast30Days,
    String? overallSentiment,
  }) {
    final baseRating = averageRating.clamp(0.0, 5.0).toDouble();
    final count = max(0, reviewCount);
    final confidence = min(1.0, log(count + 1) / ln10);
    final helpfulnessBoost = min(0.3, max(0, helpfulCount) / max(1, count));
    final freshnessBoost =
        min(0.2, max(0, reviewsLast30Days) / max(1, count));
    final sentimentModifier = sentimentModifierFor(overallSentiment);

    final weightedRating = baseRating * confidence;
    final rankingScore = (weightedRating +
            helpfulnessBoost +
            freshnessBoost +
            sentimentModifier)
        .clamp(0.0, 5.0)
        .toDouble();

    return {
      'baseRating': baseRating,
      'confidence': confidence,
      'weightedRating': weightedRating,
      'helpfulnessBoost': helpfulnessBoost,
      'freshnessBoost': freshnessBoost,
      'sentimentModifier': sentimentModifier,
      'rankingScore': rankingScore,
      'reviewCount': reviewCount,
      'helpfulCount': helpfulCount,
      'reviewsLast30Days': reviewsLast30Days,
    };
  }

  /// Calculate rank direction from previous and current positions
  static String calculateRankDirection(int? previousRank, int currentRank) {
    if (previousRank == null) return 'stable';
    if (currentRank < previousRank) return 'up';
    if (currentRank > previousRank) return 'down';
    return 'stable';
  }
}
