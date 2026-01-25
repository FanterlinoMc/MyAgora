import 'package:Myagoraz/Models/review.dart';

/// Lightweight placeholder sentiment analyzer. Replace with cloud/ML API in production.
class SentimentService {
  final _positive = [
    'good',
    'great',
    'excellent',
    'love',
    'nice',
    'friendly',
    'fast'
  ];
  final _negative = [
    'bad',
    'terrible',
    'slow',
    'scam',
    'fraud',
    'rude',
    'never'
  ];

  Future<SentimentResult> analyze(String text) async {
    final lower = text.toLowerCase();
    double score = 0.0;
    final List<String> phrases = [];
    for (final p in _positive) {
      if (lower.contains(p)) {
        score += 0.2;
        phrases.add(p);
      }
    }
    for (final n in _negative) {
      if (lower.contains(n)) {
        score -= 0.25;
        phrases.add(n);
      }
    }
    score = score.clamp(-1.0, 1.0);
    final label =
        score > 0.1 ? 'positive' : (score < -0.1 ? 'negative' : 'neutral');
    return SentimentResult(score: score, label: label, keyPhrases: phrases);
  }
}
