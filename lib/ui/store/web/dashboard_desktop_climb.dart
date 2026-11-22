// The score breakdown — spec 3c, "Score bars 6 h r3 · note pad 13/14 r12".
//
// THESIS: 2h's climb panel with room to breathe. Same terms, same arithmetic,
//   same closing advice — `dashboardStandingProvider` over the store's own
//   review rows, through `RealtimeRankingService.calculateExplainability` —
//   so an owner who opens the dashboard on a phone and then on a laptop reads
//   one set of numbers.
// HONESTY — where this departs from the drawing:
//   · Three bars, not four. The spec's "Review wording, tiebreaker +0.03 of
//     0.05" is the `sentimentModifier`. The server's `public.ranking_score`
//     has the term wired, but its weight is 0 (`ranking_sentiment_weight()`,
//     `RealtimeRankingService.sentimentWeight`; ranking report 2026-09-16), so
//     it adds nothing to any store's score. A bar reading "+0.00 of 0.05" would
//     advertise headroom nobody can claim. Draw it only if the weight is raised.
//   · The helpful-review bonus is drawn from `reviews.likes_count`, wired by
//     `20260910_wire_review_helpful.sql` (applied 2026-09-12). It is a real
//     term of the server's score, so "+0.00 of 0.30" on a store nobody has
//     marked helpful is a true reading, not an invented one.
//   · The rating-weight row stays on the panel at full strength, as the
//     desktop drawing has it ("maxed at 23 reviews · full strength"). 2h drops
//     it at that point to save a row on a phone; desktop has the row to spare.
//   · The closing note is chosen by `dashboardBiggestGain` from the owner's own
//     numbers, not transcribed from the spec's paragraph.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../Widgets/design_tokens.dart';
import '../../../helpers/localization_helper.dart';
import '../../../l10n/app_localizations.dart';
import '../../pages/StoerViews/components/store_profile_data.dart';
import '../../pages/explore/web/ranked_desktop_kit.dart';
import '../components/dashboard_data.dart';
import 'dashboard_desktop_data.dart';

/// Spec 3c: "note pad 13/14 r12" — 13 vertical, 14 horizontal.
const double _notePadVertical = 13;
const double _notePadHorizontal = AgoraTokens.s14;

/// The widest a term's figure may grow. "+0.18 of 0.20" is about 100px at
/// 17/900; 160 leaves room for Arabic's "من" and for "full strength". At the
/// split floor the panel is 440 and a term row 404 inside it, so even a figure
/// at the cap leaves the label 230 — and a typical one leaves it 290.
const double _valueMaxWidth = 160;

class DashboardDesktopClimb extends ConsumerWidget {
  /// Where the store sits, or null when it is not on a board. The panel still
  /// renders: the terms come from reviews alone, and an unranked owner is the
  /// one who most needs to know how ranking works.
  final StoreRankStanding? standing;

  final AsyncValue<DashboardStanding> score;

  const DashboardDesktopClimb({
    super.key,
    required this.standing,
    required this.score,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final value = score.valueOrNull;

    final title = standing == null
        ? l10n.dashboardClimbTitleUnranked
        : l10n.dashboardClimbTitle(dashboardCount(standing!.rank));

    // Nothing to take apart until the reviews are in — three empty bars
    // filling a beat later would animate the store from failing to fine.
    if (value == null) {
      return RankedPanel(
        title: title,
        child: score.hasError
            ? Text(
                l10n.notAvailableShort,
                style: ref
                    .localizedStyle(AgoraTokens.body135)
                    .copyWith(color: theme.colorScheme.onSurfaceVariant),
              )
            : const SizedBox(height: AgoraTokens.s26),
      );
    }

    final note = dashboardClosingNote(context, l10n, value);

    return RankedPanel(
      title: title,
      eyebrow: l10n.dashboardLiveBreakdown,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (value.hasReviews) ...<Widget>[
            _ratingWeight(context, l10n, value),
            const SizedBox(height: AgoraTokens.s16),
            _TermRow(
              label: l10n.dashboardFreshnessTerm,
              value: dashboardBonus(value.freshnessBoost),
              cap: dashboardCap(DashboardStanding.freshnessCap),
              fill: dashboardBarFill(
                value.freshnessBoost,
                DashboardStanding.freshnessCap,
              ),
            ),
            const SizedBox(height: AgoraTokens.s16),
            _TermRow(
              label: l10n.dashboardHelpfulnessTerm,
              value: dashboardBonus(value.helpfulnessBoost),
              cap: dashboardCap(DashboardStanding.helpfulnessCap),
              fill: dashboardBarFill(
                value.helpfulnessBoost,
                DashboardStanding.helpfulnessCap,
              ),
            ),
          ] else
            Text(
              l10n.dashboardNoReviewsBody,
              style: ref
                  .localizedStyle(AgoraTokens.body135)
                  .copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
          if (note.isNotEmpty) ...<Widget>[
            const SizedBox(height: AgoraTokens.s18),
            _Note(text: note),
          ],
        ],
      ),
    );
  }

  Widget _ratingWeight(
    BuildContext context,
    AppLocalizations l10n,
    DashboardStanding value,
  ) {
    if (value.ratingAtFullStrength) {
      return _TermRow(
        label: l10n.dashboardRatingWeightMaxed(
          localeInt(context, value.reviewCount),
        ),
        // A word, not a figure: the weight is a multiplier that has reached
        // 1, and "1.00 of 1.00" would be a second scale on a panel already
        // carrying two.
        word: l10n.dashboardFullStrength,
        fill: 1,
      );
    }

    return _TermRow(
      label: l10n.dashboardRatingWeightTerm,
      // Not a bonus, so no "+" — the rating itself at the weight the maths
      // currently gives it, the same reading 2h prints.
      value: dashboardScore(value.weightedRating),
      bonus: false,
      cap: dashboardScore(DashboardStanding.ratingCap),
      fill: dashboardBarFill(value.weightedRating, DashboardStanding.ratingCap),
      note: l10n.dashboardRatingWeightNote(
        localeInt(context, value.reviewsToFullStrength),
        dashboardScore(value.averageRating),
      ),
    );
  }
}

/// One term: its name, "+0.18 of 0.20" (or a word), and a 6px bar.
class _TermRow extends ConsumerWidget {
  final String label;
  final String? value;
  final String? cap;

  /// Printed instead of "value of cap" when the term is better said in words.
  final String? word;

  /// 0–1.
  final double fill;
  final String? note;

  /// A bonus figure ("+0.18") wears the success role, as the redesign's
  /// `.oi-term__value`; the rating itself stays in the text colour.
  final bool bonus;

  const _TermRow({
    required this.label,
    required this.fill,
    this.value,
    this.cap,
    this.word,
    this.note,
    this.bonus = true,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    final spoken = word ?? l10n.dashboardOfCap(value ?? '', cap ?? '');

    return Semantics(
      label: '$label, $spoken${note == null ? '' : '. $note'}',
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: <Widget>[
              Expanded(
                child: Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: ref.localizedStyle(AgoraTokens.body13).copyWith(
                        color: theme.colorScheme.onSurface,
                      ),
                ),
              ),
              const SizedBox(width: AgoraTokens.s14),
              // Capped rather than Flexible: a Flexible beside an Expanded
              // would halve the row and leave the label wrapping beside empty
              // space. The cap is what stops a long Arabic word or a raised
              // text scale pushing the label to nothing.
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: _valueMaxWidth),
                child: word != null
                    ? Text(
                        word!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.end,
                        style:
                            ref.localizedStyle(AgoraTokens.label125).copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                      )
                    : MediaQuery.withNoTextScaling(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: AlignmentDirectional.centerEnd,
                          child: Text.rich(
                            TextSpan(
                              children: <InlineSpan>[
                                TextSpan(
                                  text: value,
                                  style: AgoraTokens.numerals(
                                    AgoraTokens.numeral17,
                                  ).copyWith(
                                    color: bonus
                                        ? theme.colorScheme.secondary
                                        : theme.colorScheme.onSurface,
                                  ),
                                ),
                                TextSpan(
                                  text: ' ${l10n.dashboardOfWord} ',
                                  style: ref
                                      .localizedStyle(AgoraTokens.label115)
                                      .copyWith(
                                        color:
                                            theme.colorScheme.onSurfaceVariant,
                                      ),
                                ),
                                TextSpan(
                                  text: cap,
                                  style: AgoraTokens.numerals(
                                    AgoraTokens.numeral17,
                                  ).copyWith(
                                    fontSize: AgoraTokens.label13.fontSize,
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                            // "+0.18 of 0.20" in both languages, never
                            // "0.20 of 0.18+".
                            textDirection: TextDirection.ltr,
                            maxLines: 1,
                          ),
                        ),
                      ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _Bar(fill: fill),
          if (note != null) ...<Widget>[
            const SizedBox(height: 6),
            Text(
              note!,
              style: ref.localizedStyle(AgoraTokens.footnote115).copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Spec 3c: "Score bars 6 h r3" — radius half the height, a lozenge.
class _Bar extends StatelessWidget {
  final double fill;

  const _Bar({required this.fill});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ClipRRect(
      borderRadius: BorderRadius.circular(AgoraTokens.r3),
      child: SizedBox(
        height: AgoraTokens.bar6,
        child: Stack(
          children: <Widget>[
            Positioned.fill(
              // Redesign `.ma-bar`: the quiet inset as the track, plum fill.
              child: ColoredBox(
                color: theme.colorScheme.surfaceContainer,
              ),
            ),
            // Laid out from the reading edge, so a part-full bar starts at the
            // right in Arabic.
            Positioned.fill(
              child: FractionallySizedBox(
                alignment: AlignmentDirectional.centerStart,
                widthFactor: fill.clamp(0.0, 1.0),
                child: ColoredBox(color: theme.colorScheme.primary),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The sentence the panel exists to deliver, set apart as the spec draws it.
class _Note extends ConsumerWidget {
  final String text;

  const _Note({required this.text});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsetsDirectional.symmetric(
        vertical: _notePadVertical,
        horizontal: _notePadHorizontal,
      ),
      decoration: BoxDecoration(
        // The plum tint, not a fill: the text on it is body copy in the
        // theme's own ink (redesign `--primary-tint`).
        color: theme.colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(AgoraTokens.r12),
      ),
      child: Text(
        text,
        style: ref
            .localizedStyle(AgoraTokens.body13)
            .copyWith(color: theme.colorScheme.onSurface),
      ),
    );
  }
}
