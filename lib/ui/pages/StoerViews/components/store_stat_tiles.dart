// The three stat tiles — spec 2b.
//
// THESIS: These answer the three questions that decide a tap: where the store
//   ranks and which way it is moving, what its score is built on, and how far
//   away it is. Anything that cannot be answered is not asked: an unranked
//   store gets no rank tile, a shopper with no location signal gets no distance
//   tile, and the row divides the width it has between whatever is left.
// HONESTY: There is no "#—". A rank the app cannot source is a rank the page
//   does not claim.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../Models/store.dart';
import '../../../../Widgets/design_tokens.dart';
import '../../../../config/app_config.dart';
import '../../../../helpers/change_notifiiers.dart';
import '../../../../helpers/localization_helper.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../reviews/earned_page.dart' show openEarned;
import '../../explore/category_theme.dart';
import 'store_profile_data.dart';

/// Spec 2b: "Stat tiles pad 11/12 r14 gap 9".
const double _tilePadVertical = AgoraTokens.listRowPadMin; // 11
const double _tilePadHorizontal = 12;
const double _tileGap = 9;

/// Rank · Score · Distance, each present only when it can be sourced.
class StoreStatTiles extends ConsumerWidget {
  final StoreModel store;

  const StoreStatTiles({super.key, required this.store});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final category = storePrimaryCategory(store);

    final standing = ref.watch(
      storeRankStandingProvider((storeId: store.id, category: category)),
    );
    final resolved = standing.valueOrNull;

    // Movement is asked of the board the rank actually came from, not of the
    // store's raw category. A store that is only globally ranked has its
    // snapshot rows under category 'All'; asking `get_monthly_movers` for
    // 'Fashion' would return nothing and the arrow would be silently dead on
    // that path — while the rank beside it said "ranked overall".
    //
    // Behind `AppConfig.showMonthlyRankMovement` (off, founder decision M-15):
    // with it off the provider is never watched and delta is 0, which is the
    // tile's existing no-movement rendering — no badge, nothing spoken.
    final delta = !AppConfig.showMonthlyRankMovement || resolved == null
        ? 0
        : ref
                .watch(storeMonthlyMovementProvider((
              storeId: store.id,
              category: resolved.category ?? 'All',
            )))
                .valueOrNull ??
            0;

    final summary = ref.watch(storeReviewSummaryProvider(store.id));
    final distanceKm =
        storeProfileDistanceKm(store, ref.watch(deliveryFeeNotifierProvider));

    final tiles = <Widget>[
      // The rank tile holds its place while the ranking stream opens, then
      // either fills in or leaves entirely. Appearing late would re-flow the
      // two tiles beside it after the page had already settled.
      if (standing.isLoading)
        _StatTile(
          eyebrow: l10n.storeRankEyebrow,
          child: const _ValueSkeleton(),
        )
      else if (resolved != null)
        _RankTile(standing: resolved, delta: delta),
      _ScoreTile(summary: summary),
      if (distanceKm != null)
        _DistanceTile(distanceKm: distanceKm, store: store),
    ];

    return Padding(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: AgoraTokens.mobilePageInset,
      ),
      // Tiles carry different amounts of text — "23 reviews" against "in Local
      // & Flavor, live" — so they are equalised to the tallest rather than each
      // sizing itself and leaving a ragged row.
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            for (var i = 0; i < tiles.length; i++) ...<Widget>[
              if (i > 0) const SizedBox(width: _tileGap),
              Expanded(child: tiles[i]),
            ],
          ],
        ),
      ),
    );
  }
}

/// "How it earned its place", next to the rank: ranking's breakdown of this
/// store (`openEarned`). Drawn exactly when the rank is (the same standing the
/// rank tile and 4b's rank pill read): a link explaining a place the store
/// does not hold would be a false claim, the rule the feed's link follows.
/// Nothing at all, padding included, otherwise. Shared by 2b and 4b.
class StoreEarnedLink extends ConsumerWidget {
  final StoreModel store;
  final EdgeInsetsGeometry padding;

  const StoreEarnedLink({
    super.key,
    required this.store,
    this.padding = EdgeInsetsDirectional.zero,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = store.id.trim();
    if (id.isEmpty) return const SizedBox.shrink();

    final ranked = ref
            .watch(
              storeRankStandingProvider(
                (storeId: store.id, category: storePrimaryCategory(store)),
              ),
            )
            .valueOrNull !=
        null;
    if (!ranked) return const SizedBox.shrink();

    final primary = Theme.of(context).colorScheme.primary;
    final label = ref.l((l) => l.feedHowEarned);
    void open() => openEarned(context, storeId: id);

    return Padding(
      padding: padding,
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: Semantics(
          link: true,
          label: label,
          excludeSemantics: true,
          onTap: open,
          child: InkWell(
            onTap: open,
            borderRadius: BorderRadius.circular(AgoraTokens.r8),
            child: ConstrainedBox(
              // The 44 tap target, without growing the text.
              constraints: const BoxConstraints(minHeight: 44),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ref.localizedStyle(AgoraTokens.label13).copyWith(
                            color: primary,
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                  ),
                  const SizedBox(width: 2),
                  // `chevron_right` declares matchTextDirection.
                  Icon(
                    Icons.chevron_right_rounded,
                    size: AgoraTokens.icon17,
                    color: primary,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The tile shell: eyebrow, a 22/900 value, and a line saying what the value
/// rests on.
class _StatTile extends ConsumerWidget {
  final String eyebrow;
  final Widget child;
  final String? footnote;

  /// Spoken instead of the tile's own text, when the visual form is terser
  /// than the claim it makes (the rank tile's movement badge).
  final String? semanticLabel;

  const _StatTile({
    required this.eyebrow,
    required this.child,
    this.footnote,
    this.semanticLabel,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    final tile = Container(
      padding: const EdgeInsetsDirectional.fromSTEB(
        _tilePadHorizontal,
        _tilePadVertical,
        _tilePadHorizontal,
        _tilePadVertical,
      ),
      decoration: BoxDecoration(
        // The redesign's inset fill (`--surface-2`) with a 1px `--line`
        // border: flat, no shadow.
        color: theme.colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(AgoraTokens.r14),
        border: Border.all(
          color: theme.colorScheme.outlineVariant,
          width: AgoraTokens.hairlineWidth,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          // The redesign labels tiles in sentence case ("Rank", "Score"),
          // small and medium weight, not a tracked capital eyebrow.
          Text(
            eyebrow,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: ref.localizedStyle(AgoraTokens.label12).copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w500,
                ),
          ),
          const SizedBox(height: 7),
          child,
          if (footnote != null) ...<Widget>[
            const SizedBox(height: 5),
            Text(
              footnote!,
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

/// "#3 ▲2" over "in Fashion, live".
class _RankTile extends ConsumerWidget {
  final StoreRankStanding standing;

  /// Month-over-month change: positive climbed, negative fell, zero held.
  final int delta;

  const _RankTile({required this.standing, required this.delta});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    // The category is interpolated into an Arabic sentence, so it has to be
    // the Arabic name — "في الأزياء، مباشر", not "في Fashion، مباشر".
    final board = standing.category == null
        ? l10n.storeRankedOverallLive
        : l10n.storeRankedInLive(
            localizedCategoryTitle(l10n, standing.category!),
          );

    final spokenMovement = delta == 0
        ? ''
        : ' ${l10n.storeMovedThisMonth(delta, localeInt(context, delta.abs()))}';

    return _StatTile(
      eyebrow: l10n.storeRankEyebrow,
      footnote: board,
      // The badge is a glyph and a digit; the sentence it stands for is only
      // available to a reader who can see the arrow. Assistive tech gets it
      // spelled out.
      semanticLabel:
          '${l10n.storeRankEyebrow} ${standing.rank}, $board.$spokenMovement',
      child: _ValueRow(
        children: <Widget>[
          Text(
            '#${latinInt(standing.rank)}',
            // A rank is written left-to-right in both languages: "#3", never
            // "3#".
            textDirection: TextDirection.ltr,
            maxLines: 1,
            style: AgoraTokens.numerals(AgoraTokens.numeral22)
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

/// "4.1" over "23 reviews", or an em dash over "No reviews yet".
class _ScoreTile extends ConsumerWidget {
  final AsyncValue<StoreReviewSummary> summary;

  const _ScoreTile({required this.summary});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    final value = summary.valueOrNull;
    if (value == null) {
      return _StatTile(
        eyebrow: l10n.storeScoreEyebrow,
        footnote: summary.hasError ? l10n.notAvailableShort : null,
        // A stream that failed is not a store without reviews.
        child: summary.hasError
            ? _DashValue(color: theme.colorScheme.onSurfaceVariant)
            : const _ValueSkeleton(),
      );
    }

    if (!value.hasRating) {
      return _StatTile(
        eyebrow: l10n.storeScoreEyebrow,
        footnote: l10n.noReviewsYet,
        child: _DashValue(color: theme.colorScheme.onSurfaceVariant),
      );
    }

    return _StatTile(
      eyebrow: l10n.storeScoreEyebrow,
      footnote: l10n.rankedReviewCount(
        value.count,
        localeInt(context, value.count),
      ),
      child: _ValueRow(
        children: <Widget>[
          Text(
            latinScore(value.average),
            textDirection: TextDirection.ltr,
            maxLines: 1,
            style: AgoraTokens.numerals(AgoraTokens.numeral22)
                .copyWith(color: theme.colorScheme.primary),
          ),
        ],
      ),
    );
  }
}

/// "2.1 km" over what the store does with an order.
class _DistanceTile extends ConsumerWidget {
  final double distanceKm;
  final StoreModel store;

  const _DistanceTile({required this.distanceKm, required this.store});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    return _StatTile(
      eyebrow: l10n.storeDistanceEyebrow,
      footnote: storeServiceLabel(l10n, store),
      child: _ValueRow(
        children: <Widget>[
          Text(
            latinScore(distanceKm),
            textDirection: TextDirection.ltr,
            maxLines: 1,
            style: AgoraTokens.numerals(AgoraTokens.numeral22)
                .copyWith(color: theme.colorScheme.onSurface),
          ),
          const SizedBox(width: 4),
          // The unit is a word, not a numeral, so it keeps the locale's
          // typeface and its Arabic size adjustment.
          Padding(
            padding: const EdgeInsetsDirectional.only(bottom: 2),
            child: Text(
              l10n.storeKmUnit,
              maxLines: 1,
              style: ref.localizedStyle(AgoraTokens.label12).copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The value line of a tile.
///
/// Two protections, and they cover different failures. `withNoTextScaling`
/// keeps a 22/900 plate from bursting an 11-high tile at 1.3× — the same
/// exemption the 96/900 rank plate on screen 1a takes. `FittedBox` covers the
/// case text scale cannot: at a 320-wide frame each tile has about 65px of
/// inner width, and "#12" beside a two-digit movement badge needs more than
/// that at any scale.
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
    // Success / danger roles; the movement constants are dark-page values.
    final scheme = Theme.of(context).colorScheme;
    final color = climbed ? scheme.secondary : scheme.error;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Icon(
          climbed ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded,
          size: AgoraTokens.icon13,
          color: color,
        ),
        const SizedBox(width: 1),
        Text(
          latinInt(delta.abs()),
          textDirection: TextDirection.ltr,
          maxLines: 1,
          style: AgoraTokens.numerals(AgoraTokens.numeral17)
              .copyWith(fontSize: 13, color: color),
        ),
      ],
    );
  }
}

/// The em dash a score wears when there is nothing to average.
class _DashValue extends StatelessWidget {
  final Color color;

  const _DashValue({required this.color});

  @override
  Widget build(BuildContext context) {
    return _ValueRow(
      children: <Widget>[
        Text(
          '—',
          maxLines: 1,
          style: AgoraTokens.numerals(AgoraTokens.numeral22)
              .copyWith(color: color),
        ),
      ],
    );
  }
}

/// A value's shape while its source is still in flight — same height as the
/// numeral it replaces, so nothing shifts when the real one lands.
class _ValueSkeleton extends StatelessWidget {
  const _ValueSkeleton();

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Container(
        width: 46,
        height: AgoraTokens.numeral22.fontSize,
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
