// The chase, at desktop width (spec 3a).
//
// Same ladder as 1a with the row opened up: "Ladder row 13 pad · thumb 48 r12
// · name col 220". The extra width does not go to the name — it goes to
// putting the score and the delta in the same place on every row, so the
// column reads down as a column rather than as ten independently-aligned rows.

import 'package:flutter/material.dart';

import '../../../../Widgets/design_tokens.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../providers/realtime_ranking_providers.dart';
import '../components/ranked_formatting.dart';
import '../components/storefront.dart';
import 'ranked_desktop_kit.dart';

/// How many chasers the board shows before "See all".
const int _collapsedChasers = 9;

class RankedDesktopLadder extends StatefulWidget {
  /// Everyone below the hero, already in rank order.
  final List<RankedStoreWithMovement> chasers;

  /// Every ranked store, hero included. The "See all" control reports this
  /// number, which is the only count the board can actually back.
  final int totalRanked;

  /// The board's category (stored spelling), for the #2 and #3 rank pills.
  final String? boardCategory;

  const RankedDesktopLadder({
    super.key,
    required this.chasers,
    required this.totalRanked,
    this.boardCategory,
  });

  @override
  State<RankedDesktopLadder> createState() => _RankedDesktopLadderState();
}

class _RankedDesktopLadderState extends State<RankedDesktopLadder> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;
    final isArabic = AgoraTokens.isArabic(context);

    final visible = _expanded
        ? widget.chasers
        : widget.chasers.take(_collapsedChasers).toList(growable: false);

    // "See all 42" only appears when there is something more to see. With ten
    // ranked stores and nine shown it would be a control that reveals nothing.
    final hasMore = widget.chasers.length > _collapsedChasers;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.only(bottom: AgoraTokens.s10),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  isArabic
                      ? l10n.rankedChasingTopSpot
                      : l10n.rankedChasingTopSpot.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AgoraTokens.localized(context, AgoraTokens.eyebrow11)
                      .copyWith(color: colorScheme.onSurfaceVariant),
                ),
              ),
              if (hasMore) ...<Widget>[
                const SizedBox(width: AgoraTokens.s10),
                // Expands in place rather than linking out. The board ranks
                // client-side (tie-break: reviewCount) while the SQL surfaces
                // rank with ROW_NUMBER (tie-break: store_id); on equal scores
                // the two disagree, and sending the reader somewhere that
                // numbers the same stores differently is the defect
                // `monthly_movers_section.dart` already refuses to ship.
                _SeeAllButton(
                  label: _expanded
                      ? l10n.rankedShowTop(
                          latinInt(_collapsedChasers + 1),
                        )
                      : l10n.rankedSeeAll(latinInt(widget.totalRanked)),
                  onTap: () => setState(() => _expanded = !_expanded),
                ),
              ],
            ],
          ),
        ),
        if (visible.isEmpty)
          _NoChallengers(l10n: l10n)
        else
          // One flat card of rows (redesign `.rk-rowlist`).
          Material(
            color: colorScheme.surfaceContainerLow,
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AgoraTokens.r16),
              side: BorderSide(color: colorScheme.outlineVariant),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                for (var i = 0; i < visible.length; i++) ...<Widget>[
                  if (i > 0)
                    Divider(
                      height: AgoraTokens.hairlineWidth,
                      thickness: AgoraTokens.hairlineWidth,
                      color: colorScheme.outlineVariant,
                    ),
                  _DesktopLadderRow(
                    store: visible[i],
                    l10n: l10n,
                    boardCategory: widget.boardCategory,
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

class _SeeAllButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _SeeAllButton({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(AgoraTokens.r9),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AgoraTokens.localized(context, AgoraTokens.label125)
                .copyWith(color: Theme.of(context).colorScheme.primary),
          ),
        ),
      ),
    );
  }
}

class _DesktopLadderRow extends StatelessWidget {
  final RankedStoreWithMovement store;
  final AppLocalizations l10n;
  final String? boardCategory;

  const _DesktopLadderRow({
    required this.store,
    required this.l10n,
    required this.boardCategory,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    final hasRating = store.reviewCount > 0 && store.averageRating > 0;
    final atFullStrength = ratingIsAtFullStrength(store.reviewCount);
    final meta = storeMetaLine(context, store);

    // The rest of the podium carries a rank pill; rank 1 is the hero and
    // carries its own. Below third there is no pill.
    final silver = store.currentRank == 2 || store.currentRank == 3;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => openStorefront(context, store.profileId),
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            AgoraTokens.s10,
            AgoraTokens.listRowPadSheet,
            AgoraTokens.s18,
            AgoraTokens.listRowPadSheet,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              SizedBox(
                width: 34,
                child: Text(
                  latinInt(store.currentRank),
                  maxLines: 1,
                  textAlign: TextAlign.center,
                  style: AgoraTokens.numerals(AgoraTokens.numeral19)
                      .copyWith(color: colorScheme.onSurfaceVariant),
                ),
              ),
              const SizedBox(width: AgoraTokens.s10),
              ClipRRect(
                borderRadius: BorderRadius.circular(AgoraTokens.r12),
                child: SizedBox(
                  width: AgoraTokens.logoTile48,
                  height: AgoraTokens.logoTile48,
                  child: StorefrontFrontage(
                    imageUrl: store.photoUrl,
                    category: store.category,
                    iconSize: AgoraTokens.icon21,
                  ),
                ),
              ),
              const SizedBox(width: AgoraTokens.s14),
              // The name column caps at the spec's 220 and the surplus width
              // becomes the gutter before the score — which is what holds the
              // score and delta columns to one position down the ladder.
              // `Expanded` underneath means it shrinks below 220 rather than
              // overflowing on a narrow board.
              Expanded(
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: AgoraTokens.webLadderNameColumn,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Text(
                          store.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AgoraTokens.localized(
                            context,
                            AgoraTokens.title15,
                          ).copyWith(color: colorScheme.onSurface),
                        ),
                        const SizedBox(height: 3),
                        _MetaLine(
                          meta: meta,
                          silver: silver,
                          atFullStrength: atFullStrength,
                          store: store,
                          l10n: l10n,
                          boardCategory: boardCategory,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AgoraTokens.s10),
              SizedBox(
                width: 52,
                child: Text(
                  hasRating ? latinScore(store.averageRating) : '—',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.end,
                  style: AgoraTokens.numerals(AgoraTokens.numeral19).copyWith(
                    color: hasRating
                        ? colorScheme.primary
                        : colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              const SizedBox(width: AgoraTokens.s14),
              SizedBox(
                width: 58,
                child: _RowMovement(delta: store.rankDelta),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "Coffee · Maadi" with the tier chip beside it, or the trust line for a
/// store whose rating does not carry full weight yet.
class _MetaLine extends StatelessWidget {
  final String meta;
  final bool silver;
  final bool atFullStrength;
  final RankedStoreWithMovement store;
  final AppLocalizations l10n;
  final String? boardCategory;

  const _MetaLine({
    required this.meta,
    required this.silver,
    required this.atFullStrength,
    required this.store,
    required this.l10n,
    required this.boardCategory,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    // A store still gathering reviews reads as *explained* rather than as
    // less rendered — the spec's own fourth row carries "7 REVIEWS · BUILDING
    // TRUST" and a 2.7. On a board with three stores that is the ordinary
    // case, not the edge case.
    if (!atFullStrength) {
      final trust = store.reviewCount == 0
          ? l10n.noReviewsYet
          : '${l10n.rankedReviewCount(store.reviewCount, localeInt(context, store.reviewCount))} · ${l10n.rankedBuildingTrust}';

      return Text(
        meta.isEmpty ? trust : '$meta · $trust',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AgoraTokens.localized(context, AgoraTokens.eyebrow95)
            .copyWith(color: colorScheme.onSurfaceVariant),
      );
    }

    final label = Text(
      meta,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: AgoraTokens.localized(context, AgoraTokens.label115)
          .copyWith(color: colorScheme.onSurfaceVariant),
    );

    if (!silver) return label;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Flexible(child: label),
        const SizedBox(width: 7),
        Flexible(
          child: RankPill(
            label: heroRankPillLabel(l10n, store.currentRank, boardCategory),
          ),
        ),
      ],
    );
  }
}

/// Movement since the last board update, or an em dash for the stores — most
/// of them — that held their position.
class _RowMovement extends StatelessWidget {
  final int delta;

  const _RowMovement({required this.delta});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    if (delta == 0) {
      return Text(
        '—',
        maxLines: 1,
        textAlign: TextAlign.end,
        style: AgoraTokens.localized(context, AgoraTokens.label115)
            .copyWith(color: colorScheme.onSurfaceVariant),
      );
    }

    final climbed = delta > 0;
    final color = movementInk(context, climbing: climbed);

    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.end,
      children: <Widget>[
        // Vertical arrows carry no reading direction, so they do not mirror.
        Icon(
          climbed ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded,
          size: AgoraTokens.icon15,
          color: color,
        ),
        const SizedBox(width: 2),
        Flexible(
          child: Text(
            latinInt(delta.abs()),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style:
                AgoraTokens.numerals(AgoraTokens.label13).copyWith(color: color),
          ),
        ),
      ],
    );
  }
}

/// One ranked store and no ladder is a real state on this board, not a bug.
class _NoChallengers extends StatelessWidget {
  final AppLocalizations l10n;

  const _NoChallengers({required this.l10n});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AgoraTokens.s10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            l10n.rankedNoChallengersYet,
            style: AgoraTokens.localized(context, AgoraTokens.title15)
                .copyWith(color: colorScheme.onSurface),
          ),
          const SizedBox(height: 4),
          Text(
            l10n.rankedNoChallengersBody,
            style: AgoraTokens.localized(context, AgoraTokens.body13)
                .copyWith(color: colorScheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}
