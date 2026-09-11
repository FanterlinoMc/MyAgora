// The KPI row — spec 3c, "KPI row 4 cards pad 16 r16 gap 16 · numerals 30/900".
//
// THESIS: The growth signal and the day's work, read in one sweep. Rank and
//   score are what the owner is judged on; orders and reviews are what moves
//   them. Desktop has room for the fourth card mobile could not fit.
// HONESTY:
//   · "#3 ▲ 2 today" is not drawn. There is no daily rank history. Movement
//     is the month-over-month figure from `get_monthly_movers`, the same one
//     2h and 2b show, and it is spoken as "Up 2 since last month" beside the
//     arrow — never as "today". It degrades to no arrow when the RPC or its
//     baseline month is absent, which is the case until
//     `20260907_add_monthly_movers.sql` is applied.
//   · The tier beside YOUR RANK follows 3a's public board: gold for first,
//     silver for second and third, nothing below. The spec draws GOLD beside
//     a #3, which the board itself would contradict.
//   · "of 42 stores in Fashion" is counted from the board the rank came from,
//     not from the store's own category — see `dashboardBoardSizeProvider`.
//   · Score is the plain mean of the store's own reviews, as on 2h, 2b and 2c.
//   · The orders caption counts every order still open, across all days, and
//     says so ("open in the queue"). The spec's "awaiting action" would promise
//     an action the queue can offer only on the rare order still `pending`.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../Widgets/design_tokens.dart';
import '../../../helpers/localization_helper.dart';
import '../../../l10n/app_localizations.dart';
import '../../pages/StoerViews/components/store_profile_data.dart';
import '../../pages/explore/web/ranked_desktop_kit.dart';
import '../components/dashboard_data.dart';
import 'dashboard_desktop_data.dart';

/// Spec 3c: "pad 16 r16 gap 16".
const double _cardPad = AgoraTokens.s16;
const double _cardGap = AgoraTokens.s16;

/// Below this row width the four cards go two-up. At 720 each of four cards
/// is 168 wide, 136 inside its padding — the narrowest a "#12 ▲2" plate at
/// 30/900 fits without `FittedBox` having to shrink it.
const double _fourUpMinWidth = 720;

class DashboardDesktopKpis extends ConsumerWidget {
  final StoreRankStanding? standing;

  /// True while the ranking stream is still opening.
  final bool rankLoading;

  /// Month-over-month movement: positive climbed, negative fell, 0 held.
  final int delta;

  final AsyncValue<DashboardStanding> score;
  final AsyncValue<List<Map<String, dynamic>>> orders;

  const DashboardDesktopKpis({
    super.key,
    required this.standing,
    required this.rankLoading,
    required this.delta,
    required this.score,
    required this.orders,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;

    final cards = <Widget>[
      // Holds its place while the stream opens, then fills in or leaves — the
      // same rule as 2h's rank tile. A store nobody ranked gets no card, not
      // a "#—".
      if (rankLoading)
        _Card(eyebrow: l10n.dashboardRankEyebrow, value: const _Skeleton())
      else if (standing != null)
        _RankCard(standing: standing!, delta: delta),
      _ScoreCard(score: score),
      _OrdersCard(orders: orders),
      _ReviewsCard(score: score),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= _fourUpMinWidth ? 4 : 2;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            for (var start = 0; start < cards.length; start += columns) ...[
              if (start > 0) const SizedBox(height: _cardGap),
              // Each row is equalised to its tallest card — captions differ
              // in length ("of 42 stores in Fashion" against "of 5.0") and a
              // ragged row reads as four unrelated boxes.
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    for (var column = 0; column < columns; column++) ...[
                      if (column > 0) const SizedBox(width: _cardGap),
                      Expanded(
                        child: start + column < cards.length
                            ? cards[start + column]
                            : const SizedBox.shrink(),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

/// The card shell: eyebrow, a 30/900 value, and up to two caption lines.
class _Card extends ConsumerWidget {
  final String eyebrow;
  final Widget value;
  final String? caption;
  final String? secondCaption;
  final Color? secondCaptionColor;
  final String? semanticLabel;

  const _Card({
    required this.eyebrow,
    required this.value,
    this.caption,
    this.secondCaption,
    this.secondCaptionColor,
    this.semanticLabel,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;

    final card = Container(
      padding: const EdgeInsetsDirectional.all(_cardPad),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withOpacity(
          theme.brightness == Brightness.dark ? 0.35 : 0.5,
        ),
        borderRadius: BorderRadius.circular(AgoraTokens.r16),
        border: Border.all(
          color: AgoraTokens.hairlineOn(context),
          width: AgoraTokens.hairlineWidth,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            ref.eyebrow(eyebrow),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: ref.localizedStyle(AgoraTokens.eyebrow10).copyWith(
                  color: muted,
                ),
          ),
          const SizedBox(height: AgoraTokens.s10),
          value,
          if (caption != null) ...<Widget>[
            const SizedBox(height: 6),
            Text(
              caption!,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: ref
                  .localizedStyle(AgoraTokens.label115)
                  .copyWith(color: muted),
            ),
          ],
          if (secondCaption != null) ...<Widget>[
            const SizedBox(height: 2),
            Text(
              secondCaption!,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: ref
                  .localizedStyle(AgoraTokens.label115)
                  .copyWith(color: secondCaptionColor ?? muted),
            ),
          ],
        ],
      ),
    );

    if (semanticLabel == null) return card;
    return Semantics(label: semanticLabel, excludeSemantics: true, child: card);
  }
}

/// "#3 ▲2" over "of 42 stores in Fashion" and "Up 2 since last month".
class _RankCard extends ConsumerWidget {
  final StoreRankStanding standing;
  final int delta;

  const _RankCard({required this.standing, required this.delta});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    final boardSize = ref.watch(dashboardBoardSizeProvider(standing.category));
    final board = dashboardBoardCaption(context, l10n, standing, boardSize);
    final tier = dashboardTierLabel(l10n, standing.rank);
    final eyebrow = tier == null
        ? l10n.dashboardRankEyebrow
        : '${l10n.dashboardRankEyebrow} · $tier';

    final climbed = delta > 0;
    final moved = delta == 0
        ? null
        : l10n.storeMovedThisMonth(delta, localeInt(context, delta.abs()));
    final movementColor = movementInk(context, climbing: climbed);

    return _Card(
      eyebrow: eyebrow,
      caption: board,
      secondCaption: moved,
      secondCaptionColor: movementColor,
      semanticLabel: '$eyebrow ${standing.rank}, $board.'
          '${moved == null ? '' : ' $moved.'}',
      value: _ValueRow(
        children: <Widget>[
          Text(
            '#${dashboardCount(standing.rank)}',
            textDirection: TextDirection.ltr,
            maxLines: 1,
            style: AgoraTokens.numerals(AgoraTokens.numeral30)
                .copyWith(color: theme.colorScheme.onSurface),
          ),
          if (delta != 0) ...<Widget>[
            const SizedBox(width: 8),
            // Vertical arrows carry no reading direction; they do not mirror.
            Icon(
              climbed
                  ? Icons.arrow_upward_rounded
                  : Icons.arrow_downward_rounded,
              size: AgoraTokens.icon17,
              color: movementColor,
            ),
            const SizedBox(width: 1),
            Text(
              dashboardCount(delta.abs()),
              textDirection: TextDirection.ltr,
              maxLines: 1,
              style: AgoraTokens.numerals(AgoraTokens.numeral19)
                  .copyWith(color: movementColor),
            ),
          ],
        ],
      ),
    );
  }
}

/// "4.1" over "of 5.0" — the plain mean of the store's own reviews.
class _ScoreCard extends ConsumerWidget {
  final AsyncValue<DashboardStanding> score;

  const _ScoreCard({required this.score});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final value = score.valueOrNull;

    if (value == null) {
      return _Card(
        eyebrow: l10n.dashboardScoreEyebrow,
        caption: score.hasError ? l10n.notAvailableShort : null,
        value: score.hasError ? const _Dash() : const _Skeleton(),
      );
    }

    if (!value.hasReviews) {
      return _Card(
        eyebrow: l10n.dashboardScoreEyebrow,
        caption: l10n.noReviewsYet,
        value: const _Dash(),
      );
    }

    return _Card(
      eyebrow: l10n.dashboardScoreEyebrow,
      caption: l10n.dashboardOutOfFive,
      value: _ValueRow(
        children: <Widget>[
          Text(
            dashboardScore(value.averageRating),
            textDirection: TextDirection.ltr,
            maxLines: 1,
            style: AgoraTokens.numerals(AgoraTokens.numeral30)
                .copyWith(color: AgoraTokens.accentOn(context)),
          ),
        ],
      ),
    );
  }
}

/// "7" over "3 open in the queue".
///
/// Today is counted against a *local* midnight by `dashboardOrdersToday`, the
/// helper 2h uses, for the reason set out there.
class _OrdersCard extends ConsumerWidget {
  final AsyncValue<List<Map<String, dynamic>>> orders;

  const _OrdersCard({required this.orders});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final rows = orders.valueOrNull;

    if (rows == null) {
      return _Card(
        eyebrow: l10n.dashboardOrdersTodayEyebrow,
        caption: orders.hasError ? l10n.notAvailableShort : null,
        // Nought orders and "we could not count them" are different answers.
        value: orders.hasError ? const _Dash() : const _Skeleton(),
      );
    }

    final open = dashboardOpenOrders(rows);

    return _Card(
      eyebrow: l10n.dashboardOrdersTodayEyebrow,
      caption: open > 0
          ? l10n.dashboardOpenInQueue(localeInt(context, open))
          : l10n.dashboardQueueClear,
      value: _ValueRow(
        children: <Widget>[
          Text(
            dashboardCount(dashboardOrdersToday(rows)),
            textDirection: TextDirection.ltr,
            maxLines: 1,
            style: AgoraTokens.numerals(AgoraTokens.numeral30)
                .copyWith(color: theme.colorScheme.onSurface),
          ),
        ],
      ),
    );
  }
}

/// "23" over "14 in the last 30 days" — the count and the window the
/// freshness bonus is measured over, from the same review rows as the score.
class _ReviewsCard extends ConsumerWidget {
  final AsyncValue<DashboardStanding> score;

  const _ReviewsCard({required this.score});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final value = score.valueOrNull;

    if (value == null) {
      return _Card(
        eyebrow: l10n.reviews,
        caption: score.hasError ? l10n.notAvailableShort : null,
        value: score.hasError ? const _Dash() : const _Skeleton(),
      );
    }

    return _Card(
      eyebrow: l10n.reviews,
      caption: value.hasReviews
          ? l10n.reviewsInLastThirtyDays(
              localeInt(context, value.reviewsLast30Days),
            )
          : l10n.noReviewsYet,
      value: _ValueRow(
        children: <Widget>[
          Text(
            dashboardCount(value.reviewCount),
            textDirection: TextDirection.ltr,
            maxLines: 1,
            style: AgoraTokens.numerals(AgoraTokens.numeral30)
                .copyWith(color: theme.colorScheme.onSurface),
          ),
        ],
      ),
    );
  }
}

/// A card's value line. `withNoTextScaling` keeps a 30/900 plate from bursting
/// its card at 1.3×; `FittedBox` covers the two-up and four-up floors, where
/// "#12 ▲2" is the widest thing the row ever has to hold.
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
            children: children,
          ),
        ),
      ),
    );
  }
}

class _Dash extends StatelessWidget {
  const _Dash();

  @override
  Widget build(BuildContext context) {
    return _ValueRow(
      children: <Widget>[
        Text(
          '—',
          maxLines: 1,
          style: AgoraTokens.numerals(AgoraTokens.numeral30).copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

/// The numeral's shape while its source is in flight — the same height, so
/// nothing shifts when the real one lands.
class _Skeleton extends StatelessWidget {
  const _Skeleton();

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Container(
        width: 56,
        height: AgoraTokens.numeral30.fontSize,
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
