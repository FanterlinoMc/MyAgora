import 'package:flutter_test/flutter_test.dart';
import 'package:myagoraz/ui/reviews/sentiment_service.dart';

void main() {
  group('SentimentService', () {
    test('scores plain positive and negative English', () {
      expect(SentimentService.analyzeSync('great food').label, 'positive');
      expect(SentimentService.analyzeSync('terrible service').label, 'negative');
    });

    test('handles negation (the bug the old substring matcher had)', () {
      expect(SentimentService.analyzeSync('not good').label, 'negative');
      expect(SentimentService.analyzeSync('the food was not bad').label,
          'positive');
    });

    test('does not match substrings inside longer words', () {
      // Old matcher: 'never' matched inside 'nevertheless' and flipped meaning.
      expect(SentimentService.analyzeSync('nevertheless').label, 'neutral');
      // 'cold' inside 'colder' should not fire on a word-boundary matcher.
      expect(SentimentService.analyzeSync('goodness').label, 'neutral');
    });

    test('scores Arabic', () {
      expect(SentimentService.analyzeSync('ممتاز').label, 'positive');
      expect(SentimentService.analyzeSync('سيء جدا').label, 'negative');
    });

    test('normalises Arabic hamza and ta-marbuta forms', () {
      // Both spellings of "I recommend" must match the same lexicon entry.
      expect(SentimentService.analyzeSync('أنصح').label, 'positive');
      expect(SentimentService.analyzeSync('انصح').label, 'positive');
      // ta-marbuta entry 'وحشة' must match after ة -> ه folding.
      expect(SentimentService.analyzeSync('وحشة').label, 'negative');
    });

    test('strips Arabic diacritics before matching', () {
      expect(SentimentService.analyzeSync('مُمتاز').label, 'positive');
    });

    test('handles contraction negators, straight and curly apostrophes', () {
      // Autocorrect on iOS/Android emits U+2019, not U+0027. Before the
      // normalisation fold, the curly forms tokenized as 'don' + 't' and
      // silently stopped negating.
      expect(SentimentService.analyzeSync("don't recommend").label, 'negative');
      expect(SentimentService.analyzeSync('don’t recommend').label,
          'negative');
      expect(SentimentService.analyzeSync("isn't clean").label, 'negative');
      expect(SentimentService.analyzeSync('isn’t clean').label, 'negative');
      expect(SentimentService.analyzeSync('wasn’t bad').label, 'positive');
    });

    test('handles Arabic negation', () {
      expect(SentimentService.analyzeSync('مش حلو').label, 'negative');
    });

    test('unknown vocabulary is neutral, never negative', () {
      expect(SentimentService.analyzeSync('the shop is on the corner').label,
          'neutral');
      expect(SentimentService.analyzeSync('المتجر في الشارع').label, 'neutral');
    });

    test('overallSentiment returns null when nothing is scoreable', () {
      expect(SentimentService.overallSentiment([]), isNull);
      expect(SentimentService.overallSentiment(['', '   ']), isNull);
    });

    test('overallSentiment averages scores across reviews', () {
      expect(
        SentimentService.overallSentiment(['great', 'excellent', 'love it']),
        'positive',
      );
      expect(
        SentimentService.overallSentiment(['terrible', 'awful']),
        'negative',
      );
      // Strong negative is not cancelled out by weak positives.
      expect(
        SentimentService.overallSentiment(['ok place', 'the corner shop']),
        'neutral',
      );
    });
  });
}
