// What `SentimentService.analyzeSync` returns, and the shape stored in
// `reviews.metadata.sentiment`.
//
// Pure Dart, no Flutter or Firebase import, so the analyser can be run
// standalone (`dart run`): the accuracy harness and the stored-score backfill
// (`tool/rescore_review_sentiment.dart`) import the shipped analyser itself,
// never a copy. `lib/Models/review.dart` re-exports this class, so code that
// named it through `review.dart` is unchanged.

class SentimentResult {
  final double score; // -1 -> +1
  final String label; // positive/neutral/negative
  final List<String> keyPhrases;

  SentimentResult({
    required this.score,
    required this.label,
    required this.keyPhrases,
  });

  Map<String, dynamic> toMap() => {
        'score': score,
        'label': label,
        'keyPhrases': keyPhrases,
      };

  static SentimentResult fromMap(Map<String, dynamic> m) => SentimentResult(
        score: (m['score'] as num).toDouble(),
        label: m['label'] as String,
        keyPhrases:
            (m['keyPhrases'] as List?)?.map((e) => e.toString()).toList() ?? [],
      );
}
