import '../../helpers/search_text.dart';
import 'sentiment_result.dart';

export 'sentiment_result.dart';

/// Lexicon-based sentiment analyzer for review text, English and Arabic
/// (Modern Standard and Egyptian).
///
/// This is a heuristic, not a model. It scores whole-word matches from a
/// bilingual lexicon, flips polarity when a term is negated, and resolves
/// anything it is unsure about to `neutral` rather than guessing. Pure Dart
/// (no Flutter import): the accuracy harness and the stored-score backfill
/// (`tool/rescore_review_sentiment.dart`) run this file itself.
///
/// It feeds a bounded ±w modifier on a 0–5 ranking scale
/// (`RealtimeRankingService.sentimentWeight`, SQL
/// `ranking_sentiment_weight()`), and the server reads the score this class
/// stored when the review was written. **Change the lexicon or the rules and
/// the stored scores go stale**: re-run the backfill (ranking report
/// 2026-09-17).
///
/// How a review is read, in order:
/// 1. **Normalise** ([_normalize]): curly apostrophe to straight, then
///    `foldForSearch` (lower case; alef forms, ta marbuta, alef maqsura, hamza
///    seats folded; diacritics and tatweel removed), then elongation collapsed
///    ("حلوووو" → "حلو", "goood" → "good").
/// 2. **Phrases first** ([_phrases]), longest first, so an idiom that carries
///    its own negator is not negated again: "ولا أروع من كده", "مش ولا بد",
///    "قليل الذوق", "can't complain". Idioms score but emit no key phrase.
/// 3. **Comparative idiom**: a negator, optionally one filler word, a
///    comparative, then a word starting with من ("مفيش أحسن من كده", "ولا
///    أروع منهم"), or can't/couldn't + comparative ("couldn't be happier"),
///    reads as praise.
/// 4. **Words**: a direct lexicon hit wins. Only when the token is not itself
///    an entry is an Arabic affix stripped (leading و/ف/ب/ل/ال and their
///    combinations; endings ين/ون/ات/ها/هم/ه), and only when what remains is a
///    lexicon word, so stripping can never invent a match. A token ending in
///    the Egyptian negative ش ("ماعجبنيش") whose core is a lexicon word counts
///    as that word negated. English "-ly" adverbs fall back to the adjective.
/// 5. **Negation** flips the next sentiment hit within [_negationWindow]
///    tokens. `ما` is not a general negator (it is also "what"/"that which",
///    and "ما شاء الله" is praise); Egyptian `ما…ش` is caught by step 4 and
///    "عمري ما" is a phrase. A few advice words ("don't waste your money",
///    "don't bother") stay negative when negated.
/// 6. **Mixed reviews** ("X بس Y", "X but Y"): see [_beforeContrastWeight].
/// 7. **Sarcasm**: see [_sarcasmMarkers].
///
/// Known limits: unknown vocabulary is neutral; sarcasm without a marker,
/// comparisons with another shop, and complaints with no evaluative word ("I
/// ordered blue and got green") read neutral in both languages.
class SentimentService {
  /// Positive terms. Normalised once into [_positive]; match against the
  /// normalised sets, never against these.
  static const _positiveRaw = <String>{
    // English
    'good', 'great', 'excellent', 'love', 'loved', 'lovely', 'nice', 'friendly',
    'fast', 'amazing', 'perfect', 'best', 'awesome', 'delicious', 'clean',
    'helpful', 'recommend', 'recommended', 'quality', 'fresh', 'comfortable',
    'reasonable', 'worth', 'polite', 'quick', 'beautiful', 'kind', 'happy',
    'satisfied', 'impressed', 'tasty', 'responsive', 'replied', 'responded',
    'professional', 'wonderful', 'fantastic', 'smooth', 'easy',
    'affordable', 'authentic', 'gorgeous', 'elegant', 'generous',
    // Arabic: adjectives (MSA + Egyptian)
    'ممتاز', 'رائع', 'جميل', 'حلو', 'تمام', 'كويس', 'جيد', 'نظيف', 'نضيف',
    'سريع', 'لذيذ', 'محترم', 'مميز', 'راقي', 'طيب', 'مناسب', 'معقول', 'هايل',
    'جامد', 'عسل', 'تحفة', 'فل', 'مظبوط', 'أحسن', 'أروع', 'أجمل', 'ألذ',
    'أفضل', 'أشيك', 'شيك', 'أنيق', 'فريش', 'طازة', 'طازج', 'أصلي', 'ذوق',
    'محترف', 'احترافي', 'ممتع', 'مريح', 'مرتب', 'رهيب', 'خرافي', 'عظيم',
    'فاخر', 'فخم', 'مبهر', 'لطيف', 'متعاون', 'خدوم', 'أمين', 'مضمون',
    'مبسوط', 'راضي', 'مستوي', 'سخي',
    // Arabic: nouns and verbs that carry a verdict
    'شكرا', 'شكراً', 'أنصح', 'انصح', 'بنصح', 'حبيت', 'حبيته', 'عجبني',
    'عجبتني', 'اتبسطت', 'يستحق', 'يستاهل', 'تستاهل', 'بيستاهل', 'يجنن',
    'بيجنن', 'تجنن', 'سرعة', 'احترام', 'أمانة', 'حلاوة', 'روعة',
    'هكرر', 'أكرر', 'رد', 'ردوا', 'بيرد', 'بيردوا', 'عوض', 'عوضني', 'عوضوني',
  };

  /// Negative terms.
  static const _negativeRaw = <String>{
    // English
    'bad', 'terrible', 'slow', 'scam', 'fraud', 'rude', 'awful', 'horrible',
    'worst', 'dirty', 'expensive', 'overpriced', 'disappointing', 'disappointed',
    'poor', 'cold', 'stale', 'rotten', 'broken', 'late', 'ignored', 'useless',
    'waste', 'avoid', 'lost', 'damaged', 'torn', 'wrong', 'missing', 'fake',
    'shrank', 'faded', 'problem', 'problems', 'issue', 'issues', 'complain',
    'regret', 'waited', 'waiting', 'unprofessional', 'disgusting', 'mess',
    'bother',
    // Arabic: adjectives (MSA + Egyptian)
    'سيء', 'سيئ', 'وحش', 'وحشة', 'زفت', 'بشع', 'غالي', 'وسخ', 'متسخ', 'بطيء',
    'بطيئ', 'قليل', 'مقرف', 'زبالة', 'تعبان', 'خايس', 'متأخر', 'بارد', 'بطال',
    'رديء', 'ردي', 'نصاب', 'حرامي', 'حرامية', 'مضروب', 'مغشوش', 'تقليد',
    'ضعيف', 'باهت', 'غلط', 'ناقص', 'مكسور', 'مقطوع', 'بايظ', 'خربان', 'تالف',
    'بايت', 'مخيب', 'محبط', 'مستفز', 'مهمل', 'مبهدل', 'منتهي', 'فاشل',
    // Arabic: nouns and verbs that carry a verdict
    'نصب', 'احتيال', 'مايستاهلش', 'اتأخر', 'تأخير', 'اتقطع', 'اتكسر', 'باظ',
    'اتلغى', 'اتخذلت', 'خذلوني', 'ندمت', 'خسارة', 'إهمال', 'مشاكل', 'مشكلة',
    'استنيت', 'بطء', 'اتنصب',
  };

  /// Terms that invert the polarity of the next sentiment hit.
  static const _negatorsRaw = <String>{
    // English
    'not', 'no', 'never', 'nothing', 'without', 'dont', "don't", 'didnt',
    "didn't", 'isnt', "isn't", 'wasnt', "wasn't", 'cant', "can't", 'cannot',
    'wont', "won't", 'wouldnt', "wouldn't", 'shouldnt', "shouldn't", 'couldnt',
    "couldn't", 'arent', "aren't", 'werent', "weren't", 'doesnt', "doesn't",
    'havent', "haven't", 'hasnt', "hasn't", 'hadnt', "hadn't", "ain't",
    'hardly', 'barely', 'neither', 'nor', 'none', 'nobody',
    // Arabic. 'ما' is deliberately excluded: see the class comment, step 5.
    'مش', 'ليس', 'ليست', 'لا', 'لم', 'لن', 'مو', 'غير', 'بدون', 'ولا', 'مفيش',
    'مافيش', 'محدش', 'ماحدش', 'مكنش', 'ماكنش', 'مكانش', 'ماكانش', 'مبقاش',
  };

  /// Can't/couldn't + one of these reads as praise ("couldn't be happier").
  static const _englishComparativesRaw = <String>{
    'happier', 'better', 'nicer', 'easier', 'friendlier', 'faster',
  };
  static const _englishCannotRaw = <String>{
    'cant', "can't", 'cannot', 'couldnt', "couldn't",
  };
  static const _englishComparativeFillerRaw = <String>{
    'be', 'have', 'been', 'ask', 'for', 'a', 'any',
  };

  /// A negator followed by one of these and then a word starting with من
  /// reads as praise ("مفيش أحسن من كده": there is nothing better).
  static const _arabicComparativesRaw = <String>{
    'أحسن', 'أروع', 'أجمل', 'ألذ', 'أحلى', 'أنضف', 'أشيك', 'أسرع', 'أفضل',
    'أرخص',
  };

  /// Words that stay negative when negated: "don't waste your money" is a
  /// warning, not praise.
  static const _negationProofRaw = <String>{'waste', 'bother'};

  /// Verbs that are praise only when "again" follows within three tokens
  /// ("هشتري منهم تاني", "will buy again"); negated, they are the reverse
  /// ("مش هتعامل معاهم تاني", "won't be coming back").
  static const _againVerbsRaw = <String>{
    'buy', 'shop', 'come', 'coming', 'return', 'visit', 'ordering',
    'هشتري', 'هطلب', 'هتعامل', 'هجرب', 'هرجع', 'هاجي',
  };
  static const _againFollowersRaw = <String>{
    'again', 'back', 'تاني', 'تانية', 'مرة',
  };

  /// Clause markers for mixed reviews.
  static const _contrastRaw = <String>{
    'but', 'however', 'بس', 'لكن', 'لكنه', 'لكنها', 'لاكن', 'إلا',
  };

  /// Sarcasm markers. They count only when the review also carries negative
  /// evidence (a negative hit, or a waiting time such as "بعد أسبوعين" / "an
  /// hour"); then every positive hit is dropped and the marker scores as one
  /// negative hit. Without evidence the marker scores as written ("يا سلام
  /// على الطعم" is real praise). "برافو" and "wow" are too often sincere to
  /// be markers.
  static const _sarcasmMarkers = <String>[
    'يا سلام', 'oh great', 'just great', 'thanks a lot', 'yeah right',
    'great job', 'well done',
  ];

  /// Waiting-time words: sarcasm evidence only, never scored themselves.
  static const _waitWordsRaw = <String>{
    'أسبوع', 'أسبوعين', 'أسابيع', 'شهر', 'شهرين', 'ساعة', 'ساعتين', 'ساعات',
    'week', 'weeks', 'month', 'months', 'hour', 'hours',
  };

  /// Multi-word expressions: (text, kind). Matched before single words.
  /// - `+` / `-`: fixed polarity, not negated by a preceding negator (the
  ///   idiom carries its own).
  /// - `+n` / `-n`: polarity that a preceding negator flips ("مش زي الصورة").
  /// - `neg`: behaves as a negator ("عمري ما" = never).
  /// - `0`: consumed and not scored, so a word inside it cannot match
  ///   ("والله العظيم" is an oath, not praise).
  static const _phraseRaw = <(String, String)>[
    // Arabic idioms with a built-in negator
    ('مش ولا بد', '-'),
    ('مش قد كده', '-'),
    ('ولا غلطة', '+'),
    ('ما شاء الله', '+'),
    ('على الفاضي', '-'),
    ('خسارة فيهم', '-'),
    ('قليل الذوق', '-'),
    ('قلة ذوق', '-'),
    ('بقلة ذوق', '-'),
    ('قفلوا السكة', '-'),
    ('قفل السكة', '-'),
    ('أول وآخر مرة', '-'),
    ('منتهي الصلاحية', '-'),
    ('السعر مرتفع', '-'),
    ('سعره مرتفع', '-'),
    ('الأسعار مرتفعة', '-'),
    ('عمري ما', 'neg'),
    ('والله العظيم', '0'),
    ('إن شاء الله', '0'),
    ('مش بس', '0'), // not only: neither a negator nor a contrast
    // Arabic, negatable
    ('زي الصورة', '+n'),
    ('آخر مرة', '-n'),
    ('هكرر التجربة', '+n'),
    // English
    ("can't complain", '+'),
    ('cant complain', '+'),
    ('never again', '-'),
    ('not only', '0'),
    ('as described', '+n'),
    ('as pictured', '+n'),
    ('worth it', '+n'),
  ];

  // The again-verbs are positive entries gated by _againFollows.
  static final Set<String> _positive =
      _normalizeAll({..._positiveRaw, ..._againVerbsRaw});
  static final Set<String> _negative = _normalizeAll(_negativeRaw);
  static final Set<String> _negators = _normalizeAll(_negatorsRaw);
  static final Set<String> _negationProof = _normalizeAll(_negationProofRaw);
  static final Set<String> _againVerbs = _normalizeAll(_againVerbsRaw);
  static final Set<String> _againFollowers = _normalizeAll(_againFollowersRaw);
  static final Set<String> _contrast = _normalizeAll(_contrastRaw);
  static final Set<String> _waitWords = _normalizeAll(_waitWordsRaw);
  static final Set<String> _englishComparatives =
      _normalizeAll(_englishComparativesRaw);
  static final Set<String> _englishCannot = _normalizeAll(_englishCannotRaw);
  static final Set<String> _englishComparativeFiller =
      _normalizeAll(_englishComparativeFillerRaw);
  static final Set<String> _arabicComparatives =
      _normalizeAll(_arabicComparativesRaw);

  static final List<_Phrase> _phrases = () {
    final list = <_Phrase>[
      for (final (text, kind) in _phraseRaw)
        _Phrase(_tokenize(text), _PhraseKind.of(kind)),
      for (final text in _sarcasmMarkers)
        _Phrase(_tokenize(text), _PhraseKind.sarcasm),
    ];
    // Longest first, so "أول وآخر مرة" wins over "آخر مرة".
    list.sort((a, b) => b.tokens.length.compareTo(a.tokens.length));
    return list;
  }();

  static Set<String> _normalizeAll(Set<String> raw) =>
      raw.map(_normalize).toSet();

  /// How many tokens after a negator stay inverted.
  static const _negationWindow = 3;

  static const double _positiveWeight = 0.2;
  static const double _negativeWeight = 0.25;

  /// Mixed reviews. In "X بس Y" / "X but Y" the clause before the last
  /// contrast marker is the concession and the clause after it is the verdict
  /// ("slow, but worth it" recommends; "tasty, but dirty" warns). Hits before
  /// the marker count [_beforeContrastWeight], hits after it
  /// [_afterContrastWeight]. Applied only when both clauses carry a hit.
  /// A 1:1 review then leans towards its second clause without being forced
  /// past it: a positive-then-negative pair scores 0.2×0.5 − 0.25×1.25 =
  /// −0.21 (negative), a negative-then-positive pair −0.25×0.5 + 0.2×1.25 =
  /// +0.125 (positive), and two hits against one still follow the majority.
  /// "مش بس" ("not only") is a consumed phrase, and "بس" before "كده"
  /// ("that's all") is not a marker.
  static const double _beforeContrastWeight = 0.5;
  static const double _afterContrastWeight = 1.25;

  /// Splits on any non-letter character. Unicode letter ranges keep Arabic.
  static final _tokenSplitter = RegExp(r"[^\p{L}\p{N}']+", unicode: true);

  /// Three or more of one letter in a row ("حلوووو", "goood").
  static final _elongation = RegExp(r'(\p{L})\1{2,}', unicode: true);

  /// Kept async to preserve the existing call signature (and to leave room for
  /// a real model behind it later); the current implementation is synchronous.
  Future<SentimentResult> analyze(String text) async => analyzeSync(text);

  /// Synchronous core of [analyze]. Exposed so batch callers can score many
  /// reviews without allocating a Future each.
  static SentimentResult analyzeSync(String text) {
    final tokens = _tokenize(text);
    if (tokens.isEmpty) {
      return SentimentResult(score: 0.0, label: 'neutral', keyPhrases: const []);
    }

    final hits = <_Hit>[];
    var negationCountdown = 0;
    int? contrastAt;
    var sarcasmMarker = false;
    var waitEvidence = false;
    var i = 0;

    while (i < tokens.length) {
      final token = tokens[i];

      final phrase = _phraseAt(tokens, i);
      if (phrase != null) {
        final negated = negationCountdown > 0;
        switch (phrase.kind) {
          case _PhraseKind.fixedPositive:
            hits.add(const _Hit(_positiveWeight, null));
            negationCountdown = 0;
          case _PhraseKind.fixedNegative:
            hits.add(const _Hit(-_negativeWeight, null));
            negationCountdown = 0;
          case _PhraseKind.negatablePositive:
            hits.add(_Hit(negated ? -_negativeWeight : _positiveWeight, null));
            negationCountdown = 0;
          case _PhraseKind.negatableNegative:
            hits.add(_Hit(negated ? _positiveWeight : -_negativeWeight, null));
            negationCountdown = 0;
          case _PhraseKind.negator:
            negationCountdown = _negationWindow;
          case _PhraseKind.ignored:
            break;
          case _PhraseKind.sarcasm:
            sarcasmMarker = true;
            // Scored as written unless evidence turns it (see analyzeSync's
            // end): "oh great" / "just great" carry a sincere "great".
            if (phrase.tokens.contains('great')) {
              hits.add(const _Hit(_positiveWeight, null));
            }
            negationCountdown = 0;
        }
        i += phrase.tokens.length;
        continue;
      }

      if (_isNegator(token)) {
        final idiomLength = _comparativeIdiomLength(tokens, i);
        if (idiomLength > 0) {
          hits.add(const _Hit(_positiveWeight, null));
          negationCountdown = 0;
          i += idiomLength;
          continue;
        }
        negationCountdown = _negationWindow;
        i++;
        continue;
      }

      if (_isContrastAt(tokens, i)) {
        if (hits.isNotEmpty) contrastAt = hits.length;
        negationCountdown = 0;
        i++;
        continue;
      }

      if (_waitWords.contains(token) || _waitWords.contains(_stripOnePrefix(token))) {
        waitEvidence = true;
      }

      final lex = _lookup(token);
      if (lex == null ||
          (_againVerbs.contains(lex.key) && !_againFollows(tokens, i))) {
        if (negationCountdown > 0) negationCountdown--;
        i++;
        continue;
      }

      var negated = (negationCountdown > 0) != lex.shNegated;
      if (_negationProof.contains(lex.key)) negated = false;
      final value = lex.positive
          ? (negated ? -_negativeWeight : _positiveWeight)
          : (negated ? _positiveWeight : -_negativeWeight);
      final emit = !_againVerbs.contains(lex.key);
      hits.add(_Hit(value, emit ? (negated ? 'not ${lex.key}' : lex.key) : null));
      negationCountdown = 0;
      i++;
    }

    // Sarcasm: a marker plus negative evidence turns the whole review.
    var scored = hits;
    if (sarcasmMarker && (waitEvidence || hits.any((h) => h.value < 0))) {
      scored = [
        ...hits.where((h) => h.value < 0),
        const _Hit(-_negativeWeight, null),
      ];
      contrastAt = null;
    }

    final applyContrast =
        contrastAt != null && contrastAt > 0 && contrastAt < scored.length;
    double score = 0.0;
    final phrases = <String>[];
    for (var h = 0; h < scored.length; h++) {
      final weight = !applyContrast
          ? 1.0
          : (h < contrastAt ? _beforeContrastWeight : _afterContrastWeight);
      score += scored[h].value * weight;
      final phrase = scored[h].phrase;
      if (phrase != null) phrases.add(phrase);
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
  /// Matching folds hamza and ta-marbuta away, and a stripped affix leaves
  /// the stem, so a matched key is a spelling nobody wrote: "وحشة" comes out
  /// as "وحشه", "محترمين" as "محترم". Every key phrase is a lexicon key by
  /// construction (phrases and idioms emit none), so the lexicon always has a
  /// real spelling to print.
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

  // ── Matching helpers ──────────────────────────────────────────────────────

  static bool _isArabic(String token) => _arabicLetter.hasMatch(token);

  /// Leading clitics, longest first. Only tried when the whole token is not a
  /// lexicon word, and accepted only when the remainder is one.
  static final List<String> _prefixes = <String>[
    'وبال', 'وال', 'فال', 'بال', 'كال', 'لل', 'ال', 'وب', 'ول', 'و', 'ف', 'ب',
    'ل',
  ].map(_normalize).toList(growable: false);

  /// Endings: feminine (ة, folded to ه), plurals, and object pronouns.
  static final List<String> _suffixes = <String>[
    'ين', 'ون', 'ات', 'ها', 'هم', 'ة',
  ].map(_normalize).toList(growable: false);

  static const _minStemLength = 3;

  static bool _isLexiconWord(String s) =>
      _positive.contains(s) || _negative.contains(s);

  /// [token] with one leading و or ف removed, or [token] itself.
  static String _stripOnePrefix(String token) {
    if (token.length > 2 && (token.startsWith('و') || token.startsWith('ف'))) {
      return token.substring(1);
    }
    return token;
  }

  static bool _isNegator(String token) =>
      _negators.contains(token) ||
      (_isArabic(token) && _negators.contains(_stripOnePrefix(token)));

  /// The lexicon key an Arabic [token] reduces to by removing one prefix,
  /// one suffix, or both, or null.
  static String? _arabicStem(String token) {
    String? viaSuffix(String s) {
      for (final suffix in _suffixes) {
        if (s.length - suffix.length >= _minStemLength && s.endsWith(suffix)) {
          final stem = s.substring(0, s.length - suffix.length);
          if (_isLexiconWord(stem)) return stem;
        }
      }
      return null;
    }

    final bySuffix = viaSuffix(token);
    if (bySuffix != null) return bySuffix;
    for (final prefix in _prefixes) {
      if (token.length - prefix.length >= _minStemLength &&
          token.startsWith(prefix)) {
        final rest = token.substring(prefix.length);
        if (_isLexiconWord(rest)) return rest;
        final both = viaSuffix(rest);
        if (both != null) return both;
      }
    }
    return null;
  }

  static _Lexeme? _lookup(String token) {
    if (_positive.contains(token)) return _Lexeme(token, true, false);
    if (_negative.contains(token)) return _Lexeme(token, false, false);

    if (_isArabic(token)) {
      final stem = _arabicStem(token);
      if (stem != null) return _Lexeme(stem, _positive.contains(stem), false);

      // Egyptian negation wraps the verb: ما…ش / م…ش ("ماعجبنيش").
      if (token.endsWith('ش') && token.length > _minStemLength) {
        final core = token.substring(0, token.length - 1);
        final candidates = <String>[
          core,
          if (core.startsWith('ما')) core.substring(2),
          if (core.startsWith('م')) core.substring(1),
        ];
        for (final candidate in candidates) {
          if (candidate.length < _minStemLength) continue;
          if (_isLexiconWord(candidate)) {
            return _Lexeme(candidate, _positive.contains(candidate), true);
          }
          final coreStem = _arabicStem(candidate);
          if (coreStem != null) {
            return _Lexeme(coreStem, _positive.contains(coreStem), true);
          }
        }
      }
      return null;
    }

    // English adverbs: "quickly" → "quick", "politely" → "polite".
    if (token.length > 4 && token.endsWith('ly')) {
      final adjective = token.substring(0, token.length - 2);
      if (_isLexiconWord(adjective)) {
        return _Lexeme(adjective, _positive.contains(adjective), false);
      }
    }
    return null;
  }

  static bool _tokenMatches(String token, String expected) =>
      token == expected || (_isArabic(token) && _stripOnePrefix(token) == expected);

  static _Phrase? _phraseAt(List<String> tokens, int i) {
    for (final phrase in _phrases) {
      final n = phrase.tokens.length;
      if (i + n > tokens.length) continue;
      var match = true;
      for (var j = 0; j < n; j++) {
        if (!_tokenMatches(tokens[i + j], phrase.tokens[j])) {
          match = false;
          break;
        }
      }
      if (match) return phrase;
    }
    return null;
  }

  /// Tokens consumed by a "nothing is better" idiom starting at the negator
  /// at [i], or 0.
  static int _comparativeIdiomLength(List<String> tokens, int i) {
    final negator = tokens[i];
    if (_englishCannot.contains(negator)) {
      for (var j = i + 1; j < tokens.length && j <= i + 4; j++) {
        if (_englishComparatives.contains(tokens[j])) return j - i + 1;
        if (!_englishComparativeFiller.contains(tokens[j])) break;
      }
      return 0;
    }
    if (!_isArabic(negator)) return 0;
    // Negator, at most one filler word, comparative, then من / منه / منهم.
    for (var c = i + 1; c <= i + 2 && c < tokens.length; c++) {
      if (_arabicComparatives.contains(_stripAl(tokens[c]))) {
        final next = c + 1;
        if (next < tokens.length && tokens[next].startsWith('من')) {
          return next - i + 1;
        }
        return 0;
      }
    }
    return 0;
  }

  static String _stripAl(String token) =>
      token.length > 4 && token.startsWith('ال') ? token.substring(2) : token;

  static bool _isContrastAt(List<String> tokens, int i) {
    final token = tokens[i];
    final bare = _isArabic(token) ? _stripOnePrefix(token) : token;
    if (!_contrast.contains(token) && !_contrast.contains(bare)) return false;
    if (bare == 'بس') {
      if (i + 1 < tokens.length && tokens[i + 1] == 'كده') return false;
    }
    return true;
  }

  static bool _againFollows(List<String> tokens, int i) {
    for (var j = i + 1; j < tokens.length && j <= i + 3; j++) {
      if (_againFollowers.contains(tokens[j]) ||
          _againFollowers.contains(_stripOnePrefix(tokens[j]))) {
        return true;
      }
    }
    return false;
  }

  static List<String> _tokenize(String text) {
    final normalized = _normalize(text);
    return normalized
        .split(_tokenSplitter)
        .where((t) => t.isNotEmpty)
        .toList(growable: false);
  }

  /// Curly apostrophe to straight, then `foldForSearch` (lower case, Arabic
  /// letter variants unified, diacritics and tatweel removed, digits Western),
  /// then elongation collapsed: Arabic runs to one letter, Latin runs to two.
  static String _normalize(String text) {
    // The curly apostrophe (U+2019) that iOS/Android autocorrect produces must
    // become the straight one the tokenizer keeps. Without this every
    // contraction negator ("don't", "wouldn't", "isn't") splits into two
    // tokens and silently stops negating. foldForSearch does not touch it.
    final folded = foldForSearch(text.replaceAll('’', "'"));
    return folded.replaceAllMapped(_elongation, (m) {
      final letter = m[1]!;
      return letter.codeUnitAt(0) < 0x0600 ? '$letter$letter' : letter;
    });
  }
}

enum _PhraseKind {
  fixedPositive,
  fixedNegative,
  negatablePositive,
  negatableNegative,
  negator,
  ignored,
  sarcasm;

  static _PhraseKind of(String code) => switch (code) {
        '+' => fixedPositive,
        '-' => fixedNegative,
        '+n' => negatablePositive,
        '-n' => negatableNegative,
        'neg' => negator,
        '0' => ignored,
        _ => throw ArgumentError('unknown phrase kind $code'),
      };
}

class _Phrase {
  final List<String> tokens;
  final _PhraseKind kind;
  const _Phrase(this.tokens, this.kind);
}

class _Hit {
  /// Signed contribution before clause weighting.
  final double value;

  /// Key phrase to emit (`key` or `not key`), or null for idioms.
  final String? phrase;
  const _Hit(this.value, this.phrase);
}

class _Lexeme {
  final String key;
  final bool positive;

  /// Negated by the Egyptian ما…ش wrap inside the token itself.
  final bool shNegated;
  const _Lexeme(this.key, this.positive, this.shNegated);
}
