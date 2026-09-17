// What a store's reviews add up to — the numbers behind the score anatomy.
//
// Pulled out of `store_reviews_overview.dart` for screen 4g so that the mobile
// card (2c), the desktop column (4g) and any later surface that explains a
// store's score (4b's desktop store profile) derive the same figures from the
// same pass instead of each re-deriving them. Pure: no widgets, no providers.
//
// HONESTY: the mentions are real extraction, not a list. Each is a lexicon
//   word `SentimentService.analyzeSync` actually matched in a review's text,
//   in English or Arabic, with the same normalisation the ranking's sentiment
//   term uses (an Arabic match is keyed by its stem, so "محترمين" and
//   "محترمة" both count as "محترم"; idioms emit nothing), and each count is
//   the number of *reviews* that used it. The
//   spec's two-word phrases ("fast delivery 9") are not sourceable — the
//   analyser matches single tokens — so single words with true counts ship.

import '../../Models/review.dart';
import 'sentiment_service.dart';

/// How many mention chips a surface is handed. The spec's desktop frame draws
/// four ("fast delivery · good quality · sizing off · packaging").
const int kMaxReviewMentions = 4;

/// The window the ranking's freshness term measures.
const int _freshnessWindowDays = 30;

/// Everything the score anatomy states, derived once so the page is not
/// analysing review text again on every rebuild.
class ReviewAggregates {
  final double average;
  final int count;

  /// star (1–5) → how many reviews gave it.
  final Map<int, int> breakdown;

  /// Reviews written inside the freshness window.
  final int last30Days;

  /// Sum of the stored helpful counts — the ranking's `helpfulCount` input.
  final int helpfulVotes;

  /// Words people keep using, most-mentioned first, with the number of
  /// *reviews* that used each.
  final List<ReviewMention> mentions;

  const ReviewAggregates({
    required this.average,
    required this.count,
    required this.breakdown,
    required this.last30Days,
    required this.mentions,
    this.helpfulVotes = 0,
  });

  /// True when the ranking's freshness term is contributing anything at all.
  bool get earnsFreshnessBonus => count > 0 && last30Days > 0;

  /// True when the ranking's helpfulness term is contributing anything at all
  /// for this store — the gate on "Helpful votes lift this store's rank".
  ///
  /// `helpfulCount` is parsed from `reviews.likes_count`, which nothing writes
  /// until `20260910_wire_review_helpful.sql` derives it from helpful
  /// reactions. So a nonzero sum is exactly the condition under which the
  /// sentence is true: before the migration it is always false and the
  /// sentence stays hidden, and after it the sentence appears for stores whose
  /// votes are actually being counted. Same rule as [earnsFreshnessBonus].
  bool get earnsHelpfulBonus => count > 0 && helpfulVotes > 0;
}

/// One word people keep using, and how many reviews used it.
class ReviewMention {
  /// As the analyser emitted it — normalised, and `not `-prefixed when the
  /// word was negated. Display through [label], not this.
  final String phrase;
  final int reviews;

  const ReviewMention({required this.phrase, required this.reviews});

  /// The phrase as a chip should print it. See
  /// [SentimentService.displayPhrase].
  String get label => SentimentService.displayPhrase(phrase);
}

/// Derives [ReviewAggregates] from a store's reviews.
///
/// Computed by the page rather than by the card: the card renders what it is
/// handed instead of watching the provider and running the sentiment pass a
/// second time over the same bodies. The pass is a tokenize per review —
/// cheap at review-list sizes, but not something to do twice.
ReviewAggregates computeReviewAggregates(
  List<Review> reviews, {
  DateTime? now,
  int maxMentions = kMaxReviewMentions,
}) {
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

  final cutoff = (now ?? DateTime.now())
      .subtract(const Duration(days: _freshnessWindowDays));
  var sum = 0;
  var last30 = 0;
  var helpful = 0;
  final mentionCounts = <String, int>{};

  for (final review in reviews) {
    sum += review.rating;
    if (breakdown.containsKey(review.rating)) {
      breakdown[review.rating] = breakdown[review.rating]! + 1;
    }
    if (review.createdAt.isAfter(cutoff)) last30++;
    if (review.helpfulCount > 0) helpful += review.helpfulCount;

    // Stored sentiment where the row has it, the same analysis where it does
    // not. Older rows predate the write that persists it, and that is normal.
    final phrases = review.sentiment?.keyPhrases ??
        (review.text.trim().isEmpty
            ? const <String>[]
            : SentimentService.analyzeSync(review.text).keyPhrases);

    countMentionsInto(mentionCounts, phrases);
  }

  return ReviewAggregates(
    average: sum / reviews.length,
    count: reviews.length,
    breakdown: breakdown,
    last30Days: last30,
    helpfulVotes: helpful,
    mentions: rankMentions(mentionCounts, maxMentions),
  );
}

/// Adds one review's phrases to [counts], once per phrase per review: saying
/// "fast" twice is still one person who found it fast, and "fast 9" only means
/// something if it means nine people said it.
void countMentionsInto(
  Map<String, int> counts,
  Iterable<String> phrases,
) {
  final seen = <String>{};
  for (final phrase in phrases) {
    final normalised = phrase.trim();
    if (normalised.isEmpty || !seen.add(normalised)) continue;
    counts[normalised] = (counts[normalised] ?? 0) + 1;
  }
}

/// Most-mentioned first, [limit] at most.
///
/// Ties resolve alphabetically so the row does not reshuffle itself between
/// rebuilds on equal counts.
List<ReviewMention> rankMentions(Map<String, int> counts, int limit) {
  final mentions = counts.entries
      .map((e) => ReviewMention(phrase: e.key, reviews: e.value))
      .toList()
    ..sort((a, b) {
      final byCount = b.reviews.compareTo(a.reviews);
      return byCount != 0 ? byCount : a.phrase.compareTo(b.phrase);
    });
  return mentions.take(limit).toList(growable: false);
}
