// The climb panel — spec 2h, "Climb panel pad 15/16 r16 · bars 5 h r3".
//
// THESIS: "The dashboard turns the score formula into a growth tool." The
//   formula is knowable and an owner can act on every term of it, so the panel
//   prints the terms with the ceiling each is climbing toward and then says,
//   out loud, which one is worth the owner's next hour.
// HONESTY: Every number here is a real component of the score the board is
//   ordered by — `RealtimeRankingService.calculateExplainability`, reached
//   through `dashboardStandingProvider`, over the store's own review rows.
//   Nothing is scaled for effect. Where a term is already at its cap the bar
//   is full and the sentence says so, rather than inventing headroom to keep
//   the panel motivating.
//
//   The closing sentence is chosen by arithmetic, not written once. Below nine
//   reviews the rating's own weight is the largest available gain by an order
//   of magnitude, and saying "get reviews marked helpful" to a store with two
//   reviews would be advice that does not pay. Above nine it is the truth the
//   spec puts on the page: volume alone will not help any more.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../Widgets/design_tokens.dart';
import '../../../helpers/localization_helper.dart';
import '../../../l10n/app_localizations.dart';
import '../../pages/StoerViews/components/store_profile_data.dart';
import 'dashboard_data.dart';

/// Spec 2h: "Climb panel pad 15/16 r16" — 15 vertical, 16 horizontal, the same
/// vertical/horizontal reading `store_stat_tiles.dart` gives the spec's
/// "pad 11/12". 15 is not on the spacing rhythm (10 · 14 · 16 · 18 · 22 · 26)
/// and is not shared with any other screen, so it stays local rather than
/// widening the system by one step nobody else asked for.
const double _panelPadVertical = 15;
const double _panelPadHorizontal = AgoraTokens.s16;

/// "How to climb from #3", the terms, and the one sentence that matters.
class DashboardClimbPanel extends ConsumerWidget {
  /// Where the store sits, or null when it is not on a board. The panel still
  /// renders without it — the terms are computed from reviews alone, and an
  /// unranked owner is exactly the one who needs to know how ranking works.
  final StoreRankStanding? standing;

  final AsyncValue<DashboardStanding> score;

  const DashboardClimbPanel({
    super.key,
    required this.standing,
    required this.score,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final value = score.valueOrNull;

    // Nothing to take apart until the reviews are in. Rendering three empty
    // bars first and filling them a beat later would animate a store from
    // "failing" to "fine" every time the page opened.
    if (value == null) return const SizedBox.shrink();

    return Container(
      width: double.infinity,
      padding: const EdgeInsetsDirectional.symmetric(
        vertical: _panelPadVertical,
        horizontal: _panelPadHorizontal,
      ),
      // Redesign `.oi-climb`: the quiet inset fill with a 1px line.
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(AgoraTokens.r16),
        border: Border.all(
          color: theme.colorScheme.outlineVariant,
          width: AgoraTokens.hairlineWidth,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            standing == null
                ? l10n.dashboardClimbTitleUnranked
                : l10n.dashboardClimbTitle(dashboardCount(standing!.rank)),
            style: ref
                .localizedStyle(AgoraTokens.title15)
                .copyWith(color: theme.colorScheme.onSurface),
          ),
          const SizedBox(height: AgoraTokens.s14),
          if (value.hasReviews)
            ..._terms(context, ref, l10n, value)
          else
            const _NoReviewsYet(),
          const SizedBox(height: 12),
          _ClosingNote(standing: value),
        ],
      ),
    );
  }

  List<Widget> _terms(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
    DashboardStanding value,
  ) {
    return <Widget>[
      // Only while it can still move. Once the rating carries full weight this
      // row would be a permanent "you are done" occupying the panel's best
      // line; the closing note says the same thing in a sentence that also
      // says what to do instead.
      if (!value.ratingAtFullStrength) ...<Widget>[
        _TermRow(
          label: l10n.dashboardRatingWeightTerm,
          // Not a bonus, so no "+": this is the rating itself, carried at the
          // weight the maths currently gives it, and printing "+3.10" beside
          // a SCORE tile reading 4.1 would look like a contradiction.
          value: dashboardScore(value.weightedRating),
          bonus: false,
          cap: dashboardScore(DashboardStanding.ratingCap),
          fill: dashboardBarFill(
            value.weightedRating,
            DashboardStanding.ratingCap,
          ),
          note: l10n.dashboardRatingWeightNote(
            localeInt(context, value.reviewsToFullStrength),
            dashboardScore(value.averageRating),
          ),
        ),
        const SizedBox(height: 12),
      ],
      _TermRow(
        label: l10n.dashboardFreshnessTerm,
        value: dashboardBonus(value.freshnessBoost),
        cap: dashboardCap(DashboardStanding.freshnessCap),
        fill: dashboardBarFill(
          value.freshnessBoost,
          DashboardStanding.freshnessCap,
        ),
      ),
      const SizedBox(height: 12),
      _TermRow(
        label: l10n.dashboardHelpfulnessTerm,
        value: dashboardBonus(value.helpfulnessBoost),
        cap: dashboardCap(DashboardStanding.helpfulnessCap),
        fill: dashboardBarFill(
          value.helpfulnessBoost,
          DashboardStanding.helpfulnessCap,
        ),
      ),
    ];
  }
}

/// One term: its name, "+0.18 of 0.20", and the bar underneath.
class _TermRow extends ConsumerWidget {
  final String label;
  final String value;
  final String cap;

  /// 0–1.
  final double fill;

  /// An extra line under the bar, for the term that needs one.
  final String? note;

  /// A bonus figure ("+0.18") wears the success role, as the redesign's
  /// `.oi-term__value`; the rating itself stays in the text colour.
  final bool bonus;

  const _TermRow({
    required this.label,
    required this.value,
    required this.cap,
    required this.fill,
    this.note,
    this.bonus = true,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    return Semantics(
      label: '$label, ${l10n.dashboardOfCap(value, cap)}'
          '${note == null ? '' : '. $note'}',
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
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
                  style: ref.localizedStyle(AgoraTokens.body125).copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                ),
              ),
              const SizedBox(width: AgoraTokens.s10),
              // "+0.18 of 0.20". The two figures are numerals and stay Western
              // and Roboto in both languages; the "of" between them is a word
              // and takes the locale's typeface, which is why it is one Text
              // with an inline span rather than three widgets in a row.
              MediaQuery.withNoTextScaling(
                child: Text.rich(
                  TextSpan(
                    children: <InlineSpan>[
                      TextSpan(
                        text: value,
                        style: AgoraTokens.numerals(AgoraTokens.numeral17)
                            .copyWith(
                          color: bonus
                              ? theme.colorScheme.secondary
                              : theme.colorScheme.onSurface,
                        ),
                      ),
                      TextSpan(
                        text: ' ${l10n.dashboardOfWord} ',
                        style: ref
                            .localizedStyle(AgoraTokens.label115)
                            .copyWith(color: theme.colorScheme.onSurfaceVariant),
                      ),
                      TextSpan(
                        text: cap,
                        style: AgoraTokens.numerals(AgoraTokens.numeral17)
                            .copyWith(
                          fontSize: AgoraTokens.label13.fontSize,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                  // The whole figure reads left-to-right in both languages:
                  // "+0.18 of 0.20", never "0.20 of 0.18+".
                  textDirection: TextDirection.ltr,
                  maxLines: 1,
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          _TermBar(fill: fill),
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

/// Spec 2h: "bars 5 h r3". The radius is half the height, so the bar reads as
/// a lozenge rather than a rectangle.
class _TermBar extends StatelessWidget {
  final double fill;

  const _TermBar({required this.fill});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ClipRRect(
      borderRadius: BorderRadius.circular(AgoraTokens.r3),
      child: SizedBox(
        height: AgoraTokens.bar5,
        width: double.infinity,
        child: Stack(
          children: <Widget>[
            Positioned.fill(
              // Redesign `.oi-term .ma-bar`: the card colour as the track
              // inside the inset panel, the plum as the fill.
              child: ColoredBox(
                color: theme.colorScheme.surfaceContainerLow,
              ),
            ),
            // A fraction of the track, laid out from the reading edge, so a
            // 40%-full bar starts at the right in Arabic.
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

/// What the panel says to a store nobody has reviewed.
///
/// Three zeroed bars would be arithmetically correct and read as a verdict.
/// The true message is that the board has not started measuring yet, and that
/// nine reviews is the whole distance to a rating at full weight.
class _NoReviewsYet extends ConsumerWidget {
  const _NoReviewsYet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    return Text(
      l10n.dashboardNoReviewsBody,
      style: ref
          .localizedStyle(AgoraTokens.body135)
          .copyWith(color: theme.colorScheme.onSurfaceVariant),
    );
  }
}

/// The sentence the whole panel exists to deliver.
class _ClosingNote extends ConsumerWidget {
  final DashboardStanding standing;

  const _ClosingNote({required this.standing});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    final text = _text(context, l10n);
    if (text.isEmpty) return const SizedBox.shrink();

    return Text(
      text,
      style: ref
          .localizedStyle(AgoraTokens.body125)
          .copyWith(color: theme.colorScheme.onSurface),
    );
  }

  String _text(BuildContext context, AppLocalizations l10n) {
    if (!standing.hasReviews) return '';

    switch (dashboardBiggestGain(standing)) {
      case DashboardGain.ratingWeight:
        return l10n.dashboardGainRatingWeight(
          localeInt(context, standing.reviewsToFullStrength),
        );
      case DashboardGain.helpfulness:
        // The spec's own sentence, and true: past nine reviews the rating's
        // weight is maxed, so another review of the same rating moves nothing
        // by itself. `reviewCount` rather than nine, because it is the
        // owner's own number and the claim is about their store.
        return l10n.dashboardGainHelpfulness(
          localeInt(context, standing.reviewCount),
        );
      case DashboardGain.freshness:
        return l10n.dashboardGainFreshness(
          localeInt(context, standing.reviewCount),
        );
      case null:
        // Every term at its ceiling. Rare, and the only honest thing left to
        // say is that there is no headroom in the formula — the way up from
        // here is other stores falling, or more reviews at a higher rating.
        return l10n.dashboardGainNone;
    }
  }
}
