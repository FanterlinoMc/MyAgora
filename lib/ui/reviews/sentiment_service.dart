import 'package:myagoraz/Models/review.dart';

/// Lexicon-based sentiment analyzer for review text.
///
/// This is a heuristic, not a model. It is deliberately conservative: it scores
/// on whole-word matches from a bilingual (English / Arabic) lexicon and flips
/// polarity when a term is negated. Anything it is unsure about resolves to
/// `neutral` rather than guessing.
///
/// It feeds a bounded ±0.05 modifier on a 0–5 ranking scale (see
/// [RealtimeRankingService.calculateRankingScore]), so a misread on a single
/// review cannot meaningfully move a store's rank. Do not widen its influence
/// without replacing it with a real model — see the caveats below.
///
/// Known limits:
/// - Lexicon coverage only; unknown vocabulary reads as neutral.
/// - Arabic is matched on common surface forms and is not morphology-aware, so
///   recall is lower for Arabic than for English. It is not *biased* against
///   Arabic — unmatched text is neutral for both languages, never negative —
///   but Arabic reviews are likelier to land on neutral.
/// - No sarcasm, comparison ("better than X"), or mixed-aspect handling.
class SentimentService {
  /// Positive terms. Egyptian Arabic colloquial forms are included alongside
  /// Modern Standard Arabic, since reviews are typically written in dialect.
  ///
  /// Raw source lists — these are normalised once into the `_positiveNorm` /
  /// `_negativeNorm` / `_negatorsNorm` sets below. Match against the normalised
  /// sets, never against these, or entries carrying hamza/ta-marbuta (e.g.
  /// 'أنصح', 'وحشة') can never match a normalised token.
  static const _positiveRaw = <String>{
    // English
    'good', 'great', 'excellent', 'love', 'loved', 'lovely', 'nice', 'friendly',
    'fast', 'amazing', 'perfect', 'best', 'awesome', 'delicious', 'clean',
    'helpful', 'recommend', 'recommended', 'quality', 'fresh', 'comfortable',
    'reasonable', 'worth', 'polite', 'quick',
    // Arabic (MSA + Egyptian colloquial)
    'ممتاز', 'رائع', 'جميل', 'حلو', 'تمام', 'كويس', 'جيد', 'نظيف', 'سريع',
    'لذيذ', 'محترم', 'أنصح', 'انصح', 'مميز', 'راقي', 'طيب', 'شكرا', 'شكراً',
    'حبيت', 'يستحق', 'مناسب', 'هايل', 'جامد', 'عسل',
  };

  /// Negative terms.
  static const _negativeRaw = <String>{
    // English
    'bad', 'terrible', 'slow', 'scam', 'fraud', 'rude', 'awful', 'horrible',
    'worst', 'dirty', 'expensive', 'overpriced', 'disappointing', 'disappointed',
    'poor', 'cold', 'stale', 'rotten', 'broken', 'late', 'ignored', 'useless',
    'waste', 'avoid',
    // Arabic (MSA + Egyptian colloquial)
    'سيء', 'سيئ', 'وحش', 'زفت', 'بشع', 'غالي', 'وسخ', 'متسخ', 'بطيء', 'بطيئ',
    'نصب', 'احتيال', 'قليل', 'مقرف', 'زبالة', 'تعبان', 'مايستاهلش', 'وحشة',
    'متأخر', 'بارد', 'خايس',
  };

  /// Terms that invert the polarity of the sentiment word that follows them.
  /// Without this, "not good" and "مش حلو" score positive.
  static const _negatorsRaw = <String>{
    // English
    'not', 'no', 'never', 'nothing', 'without', 'dont', "don't", 'didnt',
    "didn't", 'isnt', "isn't", 'wasnt', "wasn't", 'cant', "can't", 'wont',
    "won't", 'hardly', 'barely', 'neither', 'nor',
    // Arabic
    // 'ما' is deliberately excluded: it is a negator *and* a relative pronoun
    // ("what / that which"), so including it would invert large numbers of
    // ordinary positive sentences.
    'مش', 'ليس', 'لا', 'مو', 'غير', 'بدون', 'ولا', 'مفيش', 'مافيش',
  };

  /// Normalised lookup sets — built once from the raw lists above using the
  /// same [_normalize] applied to incoming tokens, so both sides of every
  /// comparison are in the same form.
  static final Set<String> _positive = _normalizeAll(_positiveRaw);
  static final Set<String> _negative = _normalizeAll(_negativeRaw);
  static final Set<String> _negators = _normalizeAll(_negatorsRaw);

  static Set<String> _normalizeAll(Set<String> raw) =>
      raw.map(_normalize).toSet();

  /// How many tokens after a negator stay inverted.
  static const _negationWindow = 3;

  static const double _positiveWeight = 0.2;
  static const double _negativeWeight = 0.25;

  /// Splits on any non-letter character. Uses Unicode letter ranges so Arabic
  /// script survives tokenisation — a `[a-z]`-based split would drop it
  /// entirely and silently make every Arabic review neutral.
  static final _tokenSplitter = RegExp(r"[^\p{L}\p{N}']+", unicode: true);

  /// Arabic diacritics (tashkeel) and tatweel, stripped before matching so
  /// "مُمتاز" and "ممتاز" compare equal.
  static final _arabicDiacritics = RegExp(r'[ً-ْـ]');

  /// Kept async to preserve the existing call signature (and to leave room for
  /// a real model behind it later); the current implementation is synchronous.
  Future<SentimentResult> analyze(String text) async => analyzeSync(text);

  /// Synchronous core of [analyze]. Exposed so batch callers (the ranking
  /// writer) can score many reviews without allocating a Future each.
  static SentimentResult analyzeSync(String text) {
    final tokens = _tokenize(text);
    if (tokens.isEmpty) {
      return SentimentResult(score: 0.0, label: 'neutral', keyPhrases: const []);
    }

    double score = 0.0;
    final phrases = <String>[];
    var negationCountdown = 0;

    for (final token in tokens) {
      if (_negators.contains(token)) {
        negationCountdown = _negationWindow;
        continue;
      }

      final isPositive = _positive.contains(token);
      final isNegative = _negative.contains(token);

      if (!isPositive && !isNegative) {
        if (negationCountdown > 0) negationCountdown--;
        continue;
      }

      final negated = negationCountdown > 0;
      if (isPositive) {
        score += negated ? -_negativeWeight : _positiveWeight;
      } else {
        score += negated ? _positiveWeight : -_negativeWeight;
      }
      phrases.add(negated ? 'not $token' : token);

      negationCountdown = 0;
    }

    score = score.clamp(-1.0, 1.0);
    final label =
        score > 0.1 ? 'positive' : (score < -0.1 ? 'negative' : 'neutral');
    return SentimentResult(score: score, label: label, keyPhrases: phrases);
  }

  /// Aggregate label across a store's reviews, for the ranking scorer.
  ///
  /// Averages the per-review scores rather than counting labels, so a handful
  /// of strongly negative reviews are not cancelled out by a larger number of
  /// barely-positive ones. Reviews with no lexicon hits contribute 0.0 and
  /// therefore pull the average toward neutral, which is the intended
  /// conservative behaviour.
  ///
  /// Returns `null` when there is nothing to score, so callers can omit the
  /// modifier entirely rather than asserting neutrality.
  static String? overallSentiment(Iterable<String> texts) {
    var count = 0;
    double total = 0.0;

    for (final text in texts) {
      if (text.trim().isEmpty) continue;
      total += analyzeSync(text).score;
      count++;
    }

    if (count == 0) return null;

    final mean = total / count;
    if (mean > 0.1) return 'positive';
    if (mean < -0.1) return 'negative';
    return 'neutral';
  }

  /// Normalised token → the lexicon's own spelling of it, first entry wins.
  ///
  /// Matching folds hamza and ta-marbuta away, so a matched token is a
  /// spelling nobody wrote: "وحشة" comes out as "وحشه", "متأخر" as "متاخر".
  /// Printing that on a chip reads as a typo. Every token in a key phrase is a
  /// lexicon hit by construction, so the lexicon always has the real spelling.
  static final Map<String, String> _displayForms = () {
    final forms = <String, String>{};
    for (final raw in <String>[..._positiveRaw, ..._negativeRaw]) {
      forms.putIfAbsent(_normalize(raw), () => raw);
    }
    return forms;
  }();

  static final _arabicLetter = RegExp(r'[؀-ۿ]');

  /// A key phrase as a person should read it.
  ///
  /// [analyzeSync] marks a negated term as `not <token>` in both languages —
  /// the prefix is a flag, not prose — so an Arabic review's "مش حلو" would
  /// otherwise print as "not حلو". The negator follows the word's script, not
  /// the UI language: the chip quotes what reviewers wrote.
  static String displayPhrase(String phrase) {
    final trimmed = phrase.trim();
    final negated = trimmed.startsWith('not ');
    final token = negated ? trimmed.substring(4).trim() : trimmed;
    final word = _displayForms[token] ?? token;
    if (!negated) return word;
    return _arabicLetter.hasMatch(word) ? 'مش $word' : 'not $word';
  }

  static List<String> _tokenize(String text) {
    final normalized = _normalize(text);
    return normalized
        .split(_tokenSplitter)
        .where((t) => t.isNotEmpty)
        .toList(growable: false);
  }

  /// Lowercases, strips Arabic diacritics, and folds the alef/ya/ta-marbuta
  /// variants that Egyptian users type interchangeably (أ/إ/آ → ا, ى → ي,
  /// ة → ه). Without this folding, "أنصح" and "انصح" are different strings.
  static String _normalize(String text) {
    return text
        .toLowerCase()
        // Fold the curly apostrophe (U+2019) that iOS/Android autocorrect
        // produces into the straight one the tokenizer preserves. Without this
        // every contraction negator ("don't", "didn't", "isn't", "wasn't",
        // "can't", "won't") splits into two tokens and silently stops negating.
        .replaceAll('’', "'")
        .replaceAll(_arabicDiacritics, '')
        .replaceAll(RegExp(r'[أإآ]'), 'ا')
        .replaceAll('ى', 'ي')
        .replaceAll('ة', 'ه');
  }
}
