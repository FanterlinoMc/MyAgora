// The three KPI tiles — spec 2h, "KPI tiles pad 12 r15 gap 9 · numerals 24/900".
//
// THESIS: Rank leads, because it is the number the rest of this screen is
//   about and the only one that compares the owner to anybody else. Score and
//   orders follow as the two things that move it and the one thing that pays
//   for it.
// HONESTY: There is no "#—". A store with no ranking row gets no rank tile —
//   which, per the brief's known gap, is the ordinary case on a production web
//   build, because nothing writes ranking rows there. A store with no reviews
//   gets an em dash rather than a 0.0 that reads as a verdict.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../Widgets/design_tokens.dart';
import '../../../helpers/localization_helper.dart';
import '../../../l10n/app_localizations.dart';
import '../../pages/StoerViews/components/store_profile_data.dart';
import '../../pages/explore/category_theme.dart' show localizedCategoryTitle;
import 'dashboard_data.dart';

/// Spec 2h: "KPI tiles pad 12 r15 gap 9". Screen-local, like screen 2b's
/// "pad 11/12 gap 9" — a tile's own padding is not a system rhythm.
const double _tilePad = 12;
const double _tileGap = 9;

/// YOUR RANK · SCORE · ORDERS.
class DashboardKpis extends ConsumerWidget {
  /// The board this store is on, and where it sits, or null when it is not on
  /// one. Resolved by the page so the climb panel below can title itself with
  /// the same rank without watching the ranking stream twice.
  final StoreRankStanding? standing;

  /// Month-over-month movement on that board: positive climbed, negative fell.
  final int delta;

  /// True while the ranking stream is still opening.
  final bool rankLoading;

  final AsyncValue<DashboardStanding> score;
  final AsyncValue<int> ordersToday;

  const DashboardKpis({
    super.key,
    required this.standing,
    required this.delta,
    required this.rankLoading,
    required this.score,
    required this.ordersToday,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;

    final tiles = <Widget>[
      // The rank tile holds its place while the stream opens, then either
      // fills in or leaves entirely — appearing late would re-flow the two
      // tiles beside it after the row had already settled.
      if (rankLoading)
        _KpiTile(
          eyebrow: l10n.dashboardRankEyebrow,
          value: const _ValueSkeleton(),
        )
      else if (standing != null)
        _RankKpi(standing: standing!, delta: delta),
      _ScoreKpi(score: score),
      _OrdersKpi(ordersToday: ordersToday),
    ];

    // Tiles carry captions of different lengths — "in Fashion" against "today"
    // — so they are equalised to the tallest rather than each sizing itself
    // and leaving a ragged row.
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          for (var i = 0; i < tiles.length; i++) ...<Widget>[
            if (i > 0) const SizedBox(width: _tileGap),
            Expanded(child: tiles[i]),
          ],
        ],
      ),
    );
  }
}

/// The tile shell: an eyebrow, a 24/900 value, and the line that says what the
/// value rests on.
class _KpiTile extends ConsumerWidget {
  final String eyebrow;
  final Widget value;
  final String? caption;

  /// Spoken instead of the tile's own text where the visual form is terser
  /// than the claim it makes — the rank tile's movement arrow.
  final String? semanticLabel;

  const _KpiTile({
    required this.eyebrow,
    required this.value,
    this.caption,
    this.semanticLabel,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    // Redesign `.oi-kpi`: the quiet inset fill (surface-2 →
    // `surfaceContainer`) with a 1px line, and a sentence-case label.
    final tile = Container(
      padding: const EdgeInsetsDirectional.all(_tilePad),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(AgoraTokens.r15),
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
            eyebrow,
            // Exactly one line. `IntrinsicHeight` measures each tile at
            // unbounded width, where every eyebrow is one line; one that
            // wrapped to two at 65px would overflow the height the row was
            // sized to.
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: ref.localizedStyle(AgoraTokens.label12).copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w500,
                ),
          ),
          const SizedBox(height: 7),
          value,
          if (caption != null) ...<Widget>[
            const SizedBox(height: 4),
            Text(
              caption!,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: ref.localizedStyle(AgoraTokens.label115).copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
            ),
          ],
        ],
      ),
    );

    if (semanticLabel == null) return tile;
    return Semantics(
      label: semanticLabel,
      excludeSemantics: true,
      child: tile,
    );
  }
}

/// "#3 ▲2" over "in Fashion".
class _RankKpi extends ConsumerWidget {
  final StoreRankStanding standing;
  final int delta;

  const _RankKpi({required this.standing, required this.delta});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    final board = standing.category == null
        ? l10n.dashboardRankedOverall
        // Rendered through `localizedCategoryTitle`; `standing.category`
        // itself stays the database's spelling.
        : l10n.dashboardRankedIn(
            localizedCategoryTitle(l10n, standing.category!),
          );

    final spokenMovement = delta == 0
        ? ''
        : ' ${l10n.storeMovedThisMonth(delta, localeInt(context, delta.abs()))}';

    return _KpiTile(
      eyebrow: l10n.dashboardRankEyebrow,
      caption: board,
      semanticLabel:
          '${l10n.dashboardRankEyebrow} ${standing.rank}, $board.$spokenMovement',
      value: _ValueRow(
        children: <Widget>[
          Text(
            '#${dashboardCount(standing.rank)}',
            // A rank is written left-to-right in both languages: "#3", never
            // "3#".
            textDirection: TextDirection.ltr,
            maxLines: 1,
            style: AgoraTokens.numerals(AgoraTokens.numeral24)
                .copyWith(color: theme.colorScheme.onSurface),
          ),
          if (delta != 0) ...<Widget>[
            const SizedBox(width: 6),
            _MovementBadge(delta: delta),
          ],
        ],
      ),
    );
  }
}

/// "4.1" over "of 5.0".
///
/// The plain mean of the store's own reviews, which is what screen 2b's score
/// tile and screen 2c's overview both show. Not the ranking score — that is a
/// different number on the same 0–5 range, and the climb panel below is where
/// it is taken apart.
class _ScoreKpi extends ConsumerWidget {
  final AsyncValue<DashboardStanding> score;

  const _ScoreKpi({required this.score});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final value = score.valueOrNull;

    if (value == null) {
      return _KpiTile(
        eyebrow: l10n.dashboardScoreEyebrow,
        caption: score.hasError ? l10n.notAvailableShort : null,
        // A stream that failed is not a store without reviews.
        value: score.hasError ? const _DashValue() : const _ValueSkeleton(),
      );
    }

    if (!value.hasReviews) {
      return _KpiTile(
        eyebrow: l10n.dashboardScoreEyebrow,
        caption: l10n.noReviewsYet,
        value: const _DashValue(),
      );
    }

    return _KpiTile(
      eyebrow: l10n.dashboardScoreEyebrow,
      caption: l10n.dashboardOutOfFive,
      value: _ValueRow(
        children: <Widget>[
          Text(
            dashboardScore(value.averageRating),
            textDirection: TextDirection.ltr,
            maxLines: 1,
            style: AgoraTokens.numerals(AgoraTokens.numeral24)
                .copyWith(color: Theme.of(context).colorScheme.primary),
          ),
        ],
      ),
    );
  }
}

/// "7" over "today".
///
/// Counted from the store's own order rows against a *local* midnight, not
/// read from `AnalyticsData.todayOrders` — see `dashboardOrdersToday`.
class _OrdersKpi extends ConsumerWidget {
  final AsyncValue<int> ordersToday;

  const _OrdersKpi({required this.ordersToday});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final value = ordersToday.valueOrNull;

    if (value == null) {
      return _KpiTile(
        eyebrow: l10n.dashboardOrdersEyebrow,
        caption: ordersToday.hasError ? l10n.notAvailableShort : null,
        // Nought orders and "we could not count them" are different answers,
        // and only one of them is a zero.
        value:
            ordersToday.hasError ? const _DashValue() : const _ValueSkeleton(),
      );
    }

    return _KpiTile(
      eyebrow: l10n.dashboardOrdersEyebrow,
      caption: l10n.dashboardToday,
      value: _ValueRow(
        children: <Widget>[
          Text(
            dashboardCount(value),
            textDirection: TextDirection.ltr,
            maxLines: 1,
            style: AgoraTokens.numerals(AgoraTokens.numeral24)
                .copyWith(color: theme.colorScheme.onSurface),
          ),
        ],
      ),
    );
  }
}

/// A tile's value line.
///
/// Two protections covering different failures, the pair every numeral plate
/// in this design carries. `withNoTextScaling` keeps a 24/900 plate from
/// bursting a 12-padded tile at 1.3×. `FittedBox` covers what text scale
/// cannot: at a 320-wide frame each of three tiles has about 64px of inner
/// width, and "#12 ▲2" needs more than that at any scale.
class _ValueRow extends StatelessWidget {
  final List<Widget> children;

  const _ValueRow({required this.children});

  @override
  Widget build(BuildContext context) {
    return MediaQuery.withNoTextScaling(
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: children,
          ),
        ),
      ),
    );
  }
}

/// Month-over-month movement. Vertical arrows carry no reading direction, so
/// they do not mirror in Arabic.
class _MovementBadge extends StatelessWidget {
  final int delta;

  const _MovementBadge({required this.delta});

  @override
  Widget build(BuildContext context) {
    final climbed = delta > 0;
    // Redesign `--success` / `--danger`, which the schemes carry as
    // `secondary` / `error` in both themes.
    final colorScheme = Theme.of(context).colorScheme;
    final color = climbed ? colorScheme.secondary : colorScheme.error;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Icon(
          climbed ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded,
          size: AgoraTokens.icon15,
          color: color,
        ),
        const SizedBox(width: 1),
        Text(
          dashboardCount(delta.abs()),
          textDirection: TextDirection.ltr,
          maxLines: 1,
          style: AgoraTokens.numerals(AgoraTokens.numeral19)
              .copyWith(color: color),
        ),
      ],
    );
  }
}

/// The em dash a tile wears when there is nothing to put in it.
class _DashValue extends StatelessWidget {
  const _DashValue();

  @override
  Widget build(BuildContext context) {
    return _ValueRow(
      children: <Widget>[
        Text(
          '—',
          maxLines: 1,
          style: AgoraTokens.numerals(AgoraTokens.numeral24).copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

/// A value's shape while its source is in flight — the same height as the
/// numeral it replaces, so nothing shifts when the real one lands.
class _ValueSkeleton extends StatelessWidget {
  const _ValueSkeleton();

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Container(
        width: 44,
        height: AgoraTokens.numeral24.fontSize,
        decoration: BoxDecoration(
          color: Theme.of(context)
              .colorScheme
              .surfaceContainerHighest
              .withOpacity(0.9),
          borderRadius: BorderRadius.circular(AgoraTokens.r5),
        ),
      ),
    );
  }
}
