// The decision column (spec 3a).
//
// "The board keeps the content column and the width goes to a decision
// column: what is moving right now, how a store earns its place, and monthly
// movers." Three panels, each answering a question the board itself raises.
// The third — monthly movers — is behind `AppConfig.showMonthlyRankMovement`,
// off by founder decision M-15 (D-10c) until Phase 3, so the rail ships with
// two.
//
// HONESTY — the window. The spec labels the first panel "last hour". There is
//   no hourly snapshot anywhere in this system: `rankDelta` is computed inside
//   `rankingStreamProvider` by comparing the current emission against the
//   previous one, and `previousRanks` is overwritten on every emit. The only
//   window this data can honestly name is the last update, so that is what the
//   panel says. The same reasoning already stopped 1a's hero from calling its
//   delta "today".

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../Widgets/design_tokens.dart';
import '../../../../config/app_config.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../providers/realtime_ranking_providers.dart';
import '../../../reviews/earned_page.dart' show openEarned;
import '../category_theme.dart' show localizedCategoryTitle;
import '../components/ranked_formatting.dart';
import '../monthly_movers_provider.dart';
import 'ranked_desktop_kit.dart';

/// How many movement rows the "Moving now" panel lists. The spec draws three.
const int _maxMovementRows = 3;

/// The three panels, stacked. [stores] is the same list the board renders, so
/// the rail and the ladder can never disagree about who moved.
class RankedDesktopRail extends StatelessWidget {
  final List<RankedStoreWithMovement> stores;
  final String category;

  const RankedDesktopRail({
    super.key,
    required this.stores,
    required this.category,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        // In-session movement: measured against the previous live update,
        // which the claim ledger permits. Not behind the monthly switch.
        _MovingNowPanel(stores: stores),
        const SizedBox(height: AgoraTokens.s18),
        const _EarnsItsPlacePanel(),
        // Month-over-month movers are off by founder decision M-15 (see
        // `AppConfig.showMonthlyRankMovement`). Off drops the panel and the
        // gap above it, and never watches `monthlyMoversProvider`.
        if (AppConfig.showMonthlyRankMovement) ...<Widget>[
          const SizedBox(height: AgoraTokens.s18),
          _MonthlyMoversPanel(category: category),
        ],
      ],
    );
  }
}

/// What changed on the last board update: how many climbed, how many slid,
/// how many are ranked at all, and the stores behind those counts.
class _MovingNowPanel extends StatelessWidget {
  final List<RankedStoreWithMovement> stores;

  const _MovingNowPanel({required this.stores});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;

    final climbing = stores.where((s) => s.rankDelta > 0).toList();
    final sliding = stores.where((s) => s.rankDelta < 0).toList();

    // Biggest movers first, either direction.
    final movers = <RankedStoreWithMovement>[...climbing, ...sliding]
      ..sort((a, b) => b.rankDelta.abs().compareTo(a.rankDelta.abs()));

    return RankedPanel(
      title: l10n.rankedMovingNow,
      eyebrow: l10n.rankedMovingNowWindow,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          // `stretch` squares the three tiles off when one label wraps and the
          // others do not. It needs a bounded height to stretch *to*, and this
          // panel sits in a scroll view where the incoming maxHeight is
          // infinite — `IntrinsicHeight` is what supplies the bound. Without
          // it the Row asserts on an infinite height constraint.
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Expanded(
                  child: RankedStatTile(
                    value: latinInt(climbing.length),
                    label: l10n.rankedClimbing,
                    glyph: Icons.arrow_upward_rounded,
                    valueColor: climbing.isEmpty
                        ? null
                        : movementInk(context, climbing: true),
                  ),
                ),
                const SizedBox(width: AgoraTokens.s10),
                Expanded(
                  child: RankedStatTile(
                    value: latinInt(sliding.length),
                    label: l10n.rankedSliding,
                    glyph: Icons.arrow_downward_rounded,
                    valueColor: sliding.isEmpty
                        ? null
                        : movementInk(context, climbing: false),
                  ),
                ),
                const SizedBox(width: AgoraTokens.s10),
                Expanded(
                  child: RankedStatTile(
                    value: latinInt(stores.length),
                    label: l10n.rankedRankedTileLabel,
                  ),
                ),
              ],
            ),
          ),
          if (movers.isEmpty) ...<Widget>[
            const SizedBox(height: AgoraTokens.s14),
            Text(
              l10n.rankedNothingMovedBody,
              style: AgoraTokens.localized(context, AgoraTokens.body125)
                  .copyWith(color: colorScheme.onSurfaceVariant),
            ),
          ] else
            for (final store in movers.take(_maxMovementRows)) ...<Widget>[
              const SizedBox(height: AgoraTokens.s14),
              _MovementRow(store: store, l10n: l10n),
            ],
        ],
      ),
    );
  }
}

/// "Store name / Fashion    #7 → #3".
class _MovementRow extends StatelessWidget {
  final RankedStoreWithMovement store;
  final AppLocalizations l10n;

  const _MovementRow({required this.store, required this.l10n});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final climbed = store.rankDelta > 0;
    final color = movementInk(context, climbing: climbed);
    final rawCategory = primaryCategory(store);
    final category =
        rawCategory.isEmpty ? '' : localizedCategoryTitle(l10n, rawCategory);

    // `previousRank` is what the store held on the previous emission — the
    // same source as `rankDelta` and the same window the panel's eyebrow
    // names. Without it there is no "from", so the row does not claim one.
    final previous = store.previousRank;

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(AgoraTokens.r9),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: store.profileId.isEmpty
            ? null
            : () => context.pushNamed(
                  'profile_direct',
                  pathParameters: <String, String>{'userId': store.profileId},
                ),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      store.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AgoraTokens.localized(context, AgoraTokens.title14)
                          .copyWith(color: colorScheme.onSurface),
                    ),
                    if (category.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 2),
                      Text(
                        category,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AgoraTokens.localized(
                          context,
                          AgoraTokens.label115,
                        ).copyWith(color: colorScheme.onSurfaceVariant),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: AgoraTokens.s10),
              if (previous == null)
                // Vertical arrow and a magnitude: honest when the "from" is
                // unknown, which is the case on a store's first emission.
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Icon(
                      climbed
                          ? Icons.arrow_upward_rounded
                          : Icons.arrow_downward_rounded,
                      size: AgoraTokens.icon15,
                      color: color,
                    ),
                    const SizedBox(width: 2),
                    Text(
                      latinInt(store.rankDelta.abs()),
                      maxLines: 1,
                      style: AgoraTokens.numerals(AgoraTokens.label13)
                          .copyWith(color: color),
                    ),
                  ],
                )
              else
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      l10n.rankedRankHash(latinInt(previous)),
                      maxLines: 1,
                      style: AgoraTokens.numerals(AgoraTokens.label13).copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    // This arrow *is* directional — it reads "from, to" — so
                    // it mirrors with the text direction, unlike the vertical
                    // movement arrows everywhere else on this board.
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Icon(
                        Icons.arrow_forward_rounded,
                        size: AgoraTokens.icon13,
                        color: colorScheme.onSurfaceVariant,
                        textDirection: Directionality.of(context),
                      ),
                    ),
                    Text(
                      l10n.rankedRankHash(latinInt(store.currentRank)),
                      maxLines: 1,
                      style: AgoraTokens.numerals(AgoraTokens.label13)
                          .copyWith(color: color),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The formula, in sentences. Every claim here is a term
/// `RealtimeRankingService.calculateRankingScore` actually computes: the
/// log10 confidence weight that saturates around nine reviews, the 0.20
/// freshness cap, and the 0.30 helpfulness cap.
class _EarnsItsPlacePanel extends StatelessWidget {
  const _EarnsItsPlacePanel();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return RankedPanel(
      title: l10n.rankedEarnsTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          _Rule(text: l10n.rankedEarnsRating),
          const SizedBox(height: AgoraTokens.s14),
          _Rule(text: l10n.rankedEarnsActivity),
          const SizedBox(height: AgoraTokens.s14),
          _Rule(text: l10n.rankedEarnsHelpful),
          // The board's one way into the full explanation (ranking's
          // `earned_page.dart`).
          const SizedBox(height: AgoraTokens.s10),
          TextButton(
            onPressed: () => openEarned(context),
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.primary,
              minimumSize: const Size(44, 44),
              padding: const EdgeInsets.symmetric(horizontal: 4),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Flexible(
                  child: Text(
                    l10n.homeHowEarnedLink,
                    style: AgoraTokens.localized(
                      context,
                      AgoraTokens.title14,
                    ).copyWith(color: Theme.of(context).colorScheme.primary),
                  ),
                ),
                const SizedBox(width: 2),
                const Icon(Icons.chevron_right_rounded, size: 20),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Rule extends StatelessWidget {
  final String text;

  const _Rule({required this.text});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        // A dot, not a numbered step: the three terms are added together, not
        // worked through in order.
        Padding(
          padding: const EdgeInsetsDirectional.only(top: 7, end: AgoraTokens.s10),
          child: Container(
            width: 5,
            height: 5,
            decoration: BoxDecoration(
              color: colorScheme.primary,
              shape: BoxShape.circle,
            ),
          ),
        ),
        Expanded(
          child: Text(
            text,
            style: AgoraTokens.localized(context, AgoraTokens.body125)
                .copyWith(color: colorScheme.onSurfaceVariant),
          ),
        ),
      ],
    );
  }
}

/// Month-over-month movement, in the rail's shape rather than the mobile
/// section's horizontal card strip.
///
/// Keeps the mobile section's guard behaviour: an explainer when there is
/// nothing yet, and the same explainer on a read failure — a failed read is
/// indistinguishable to the reader from "no movement yet", and this is a
/// secondary surface with no action to offer either way.
class _MonthlyMoversPanel extends ConsumerWidget {
  final String category;

  const _MonthlyMoversPanel({required this.category});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final moversAsync = ref.watch(monthlyMoversProvider(category));

    return RankedPanel(
      title: l10n.monthlyMovers,
      eyebrow: l10n.rankedThisMonth,
      child: moversAsync.when(
        loading: () => _Explainer(text: l10n.monthlyMoversEmpty, muted: true),
        error: (_, __) => _Explainer(text: l10n.monthlyMoversEmpty),
        data: (movers) {
          if (movers.isEmpty) {
            return _Explainer(text: l10n.monthlyMoversEmpty);
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              for (var i = 0; i < movers.length && i < _maxMovementRows; i++)
                ...<Widget>[
                  if (i > 0) const SizedBox(height: AgoraTokens.s14),
                  _MonthlyMoverRow(mover: movers[i]),
                ],
            ],
          );
        },
      ),
    );
  }
}

class _Explainer extends StatelessWidget {
  final String text;

  /// While the read is still in flight the same sentence is shown a shade
  /// quieter, rather than a skeleton: the panel is one paragraph tall, and a
  /// shimmering block that resolves to the same paragraph is more motion than
  /// the surface earns.
  final bool muted;

  const _Explainer({required this.text, this.muted = false});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Text(
      text,
      style: AgoraTokens.localized(context, AgoraTokens.body125).copyWith(
        color: colorScheme.onSurfaceVariant.withOpacity(muted ? 0.6 : 1),
      ),
    );
  }
}

class _MonthlyMoverRow extends StatelessWidget {
  final MonthlyMover mover;

  const _MonthlyMoverRow({required this.mover});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    final climbing = mover.isClimbing;
    final color = movementInk(context, climbing: climbing);

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(AgoraTokens.r9),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: mover.profileId.isEmpty
            ? null
            : () => context.pushNamed(
                  'profile_direct',
                  pathParameters: <String, String>{'userId': mover.profileId},
                ),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  mover.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AgoraTokens.localized(context, AgoraTokens.title14)
                      .copyWith(color: colorScheme.onSurface),
                ),
              ),
              const SizedBox(width: AgoraTokens.s10),
              // Deliberately no absolute rank: this row's rank comes from SQL
              // ROW_NUMBER (tie-break: store_id) while the board ranks
              // client-side (tie-break: reviewCount), and on equal scores the
              // two disagree. Movement is this row's job; the ladder owns rank.
              Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Icon(
                    climbing
                        ? Icons.arrow_upward_rounded
                        : Icons.arrow_downward_rounded,
                    size: AgoraTokens.icon15,
                    color: color,
                  ),
                  const SizedBox(width: 3),
                  Text(
                    climbing
                        ? l10n.monthlyMoversClimbed(mover.delta.abs())
                        : l10n.monthlyMoversFell(mover.delta.abs()),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AgoraTokens.localized(context, AgoraTokens.label115)
                        .copyWith(color: color),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
