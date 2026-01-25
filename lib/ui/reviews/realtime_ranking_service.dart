import 'dart:math';

/// Real-time ranking service with explainable algorithm
/// Implements: Quality + Volume + Freshness + Trust
class RealtimeRankingService {
  /// Calculate ranking score (0-5) based on the specified algorithm
  /// 
  /// Formula:
  /// rankingScore = (baseRating * confidence) + helpfulnessBoost + freshnessBoost + sentimentModifier
  /// 
  /// Where:
  /// - baseRating: average of star ratings
  /// - confidence: min(1, log10(reviewCount + 1))
  /// - helpfulnessBoost: helpfulCount / max(1, reviewCount), capped at 0.3
  /// - freshnessBoost: reviewsLast30Days / totalReviews, capped at 0.2
  /// - sentimentModifier: +0.05 (positive), 0 (neutral), -0.05 (negative)
  static double calculateRankingScore({
    required double averageRating, // Base rating (0-5)
    required int reviewCount,
    required int helpfulCount, // Total helpful reactions across all reviews
    required int reviewsLast30Days, // Reviews created in last 30 days
    String? overallSentiment, // 'positive', 'neutral', or 'negative'
  }) {
    // 1. Base rating
    final baseRating = averageRating.clamp(0.0, 5.0);

    // 2. Confidence weight (anti-noise)
    // Prevents stores with 1 review from ranking #1
    final confidence = min(1.0, log(reviewCount + 1) / ln10);

    // 3. Helpfulness boost
    // Ratio of helpful reactions to reviews, capped at 0.3
    final helpfulnessBoost = min(
      0.3,
      helpfulCount / max(1, reviewCount),
    );

    // 4. Freshness boost
    // Ratio of recent reviews to total, capped at 0.2
    final freshnessBoost = min(
      0.2,
      reviewsLast30Days / max(1, reviewCount),
    );

    // 5. Sentiment modifier (optional)
    double sentimentModifier = 0.0;
    if (overallSentiment != null) {
      switch (overallSentiment.toLowerCase()) {
        case 'positive':
          sentimentModifier = 0.05;
          break;
        case 'negative':
          sentimentModifier = -0.05;
          break;
        case 'neutral':
        default:
          sentimentModifier = 0.0;
          break;
      }
    }

    // Final score calculation
    final rankingScore = (baseRating * confidence) +
        helpfulnessBoost +
        freshnessBoost +
        sentimentModifier;

    // Clamp between 0 → 5
    return rankingScore.clamp(0.0, 5.0);
  }

  /// Calculate explainability breakdown for a store
  /// Returns a map explaining why the store has its current rank
  static Map<String, dynamic> calculateExplainability({
    required double averageRating,
    required int reviewCount,
    required int helpfulCount,
    required int reviewsLast30Days,
    String? overallSentiment,
  }) {
    final baseRating = averageRating.clamp(0.0, 5.0);
    final confidence = min(1.0, log(reviewCount + 1) / ln10);
    final helpfulnessBoost = min(0.3, helpfulCount / max(1, reviewCount));
    final freshnessBoost = min(0.2, reviewsLast30Days / max(1, reviewCount));

    double sentimentModifier = 0.0;
    if (overallSentiment != null) {
      switch (overallSentiment.toLowerCase()) {
        case 'positive':
          sentimentModifier = 0.05;
          break;
        case 'negative':
          sentimentModifier = -0.05;
          break;
        default:
          sentimentModifier = 0.0;
      }
    }

    final weightedRating = baseRating * confidence;
    final rankingScore = (weightedRating +
            helpfulnessBoost +
            freshnessBoost +
            sentimentModifier)
        .clamp(0.0, 5.0);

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

  /// Determine if a ranking change is significant enough to update
  /// Ignores micro changes < 0.02 to prevent rank thrashing
  static bool isSignificantChange(double oldScore, double newScore) {
    return (newScore - oldScore).abs() >= 0.02;
  }

  /// Calculate rank direction from previous and current positions
  static String calculateRankDirection(int? previousRank, int currentRank) {
    if (previousRank == null) return 'stable';
    if (currentRank < previousRank) return 'up';
    if (currentRank > previousRank) return 'down';
    return 'stable';
  }
}

