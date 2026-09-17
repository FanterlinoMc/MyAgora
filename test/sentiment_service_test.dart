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

    // 2026-09-17 lexicon pass (ranking report). Every case below was checked
    // with `dart run` against this file's analyser; `flutter test` cannot load
    // in the repo checkout.
    String label(String text) => SentimentService.analyzeSync(text).label;

    test('Arabic affixes reduce to a lexicon word, never invent one', () {
      expect(label('تجربة جميلة والناس محترمين'), 'positive');
      expect(label('الأسعار معقولة والجودة كويسة'), 'positive');
      expect(label('نصابين'), 'negative');
      expect(
          SentimentService.analyzeSync('محترمين').keyPhrases, ['محترم']);
      expect(label('المتجر في الشارع'), 'neutral');
    });

    test('Egyptian idioms and negation', () {
      expect(label('ولا أروع من كده'), 'positive');
      expect(label('مفيش أحسن من كده'), 'positive');
      expect(label('مش بطال'), 'positive');
      expect(label('مش ولا بد'), 'negative');
      expect(label('ماعجبنيش الطعم خالص'), 'negative');
      expect(label('ما شاء الله على الجودة'), 'positive');
    });

    test('contraction negators and advice words', () {
      expect(label("I wouldn't recommend this place"), 'negative');
      expect(label('wouldn’t recommend'), 'negative');
      expect(label("Couldn't be happier with my order"), 'positive');
      expect(label("You shouldn't waste your money here"), 'negative');
    });

    test('mixed reviews lean to the clause after the contrast word', () {
      expect(label('التوصيل اتأخر شوية بس المنتج يستاهل'), 'positive');
      expect(label('الشنطة شكلها حلو بس الخامة ضعيفة'), 'negative');
      expect(label('Terrible at first, but they fixed everything quickly'),
          'positive');
    });

    test('sarcasm needs a marker and negative evidence', () {
      expect(label('يا سلام على السرعة، طلبي وصل بعد أسبوعين'), 'negative');
      expect(label('Oh great, another order that showed up three days late'),
          'negative');
    });
  });
}
