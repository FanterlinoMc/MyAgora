import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../Widgets/design_tokens.dart';
import '../../../../helpers/change_notifiiers.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../providers/realtime_ranking_providers.dart';
import 'rank_ladder.dart';
import 'ranked_formatting.dart';
import 'storefront.dart';

/// The board: #1 as a storefront, then the ladder chasing it (spec 1a).
///
/// One watch of `rankingStreamProvider` feeds both, so the hero and the ladder
/// can never disagree about who is where.
class RankedBoard extends ConsumerWidget {
  final String category;

  const RankedBoard({super.key, required this.category});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final rankingAsync = ref.watch(rankingStreamProvider(category));
    final delivery = ref.watch(deliveryFeeNotifierProvider);

    return rankingAsync.when(
      loading: () => const _BoardSkeleton(),
      error: (_, __) => _BoardMessage(
        title: l10n.rankedBoardUnavailable,
        body: l10n.rankedBoardEmptyBody,
      ),
      data: (stores) {
        if (stores.isEmpty) {
          return _BoardMessage(
            title: l10n.rankedBoardEmptyTitle,
            body: l10n.rankedBoardEmptyBody,
          );
        }

        final hero = stores.first;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            RankedHeroStorefront(
              store: hero,
              distanceKm: storeDistanceKm(hero, delivery),
            ),
            const SizedBox(height: AgoraTokens.s22),
            RankLadder(
              // Ten stores fit on this board: the hero plus nine chasers.
              chasers: stores.skip(1).take(9).toList(growable: false),
              totalRanked: stores.length,
            ),
          ],
        );
      },
    );
  }
}

class _BoardMessage extends StatelessWidget {
  final String title;
  final String body;

  const _BoardMessage({required this.title, required this.body});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AgoraTokens.mobilePageInset,
      ),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(AgoraTokens.s18),
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainerHighest.withOpacity(0.4),
          borderRadius: BorderRadius.circular(AgoraTokens.r16),
          border: Border.all(color: AgoraTokens.hairlineOn(context)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(
              title,
              style: AgoraTokens.localized(context, AgoraTokens.title17)
                  .copyWith(color: colorScheme.onSurface),
            ),
            const SizedBox(height: 6),
            Text(
              body,
              style: AgoraTokens.localized(context, AgoraTokens.body135)
                  .copyWith(color: colorScheme.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}

/// The board's shape while the first frame of the stream is still in flight:
/// the hero's frontage and band, then three ladder rows. Same geometry as the
/// real thing, so nothing jumps when the data lands.
class _BoardSkeleton extends StatelessWidget {
  const _BoardSkeleton();

  @override
  Widget build(BuildContext context) {
    final block =
        Theme.of(context).colorScheme.surfaceContainerHighest.withOpacity(0.6);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AgoraTokens.mobilePageInset,
          ),
          child: Container(
            height: AgoraTokens.heroFrontageMobile + 130,
            decoration: BoxDecoration(
              color: block,
              borderRadius: BorderRadius.circular(AgoraTokens.r18),
            ),
          ),
        ),
        const SizedBox(height: AgoraTokens.s22),
        for (var i = 0; i < 3; i++)
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(
              AgoraTokens.mobilePageInset,
              AgoraTokens.listRowPadMin,
              AgoraTokens.mobilePageInset,
              AgoraTokens.listRowPadMin,
            ),
            child: Row(
              children: <Widget>[
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: block,
                    borderRadius: BorderRadius.circular(AgoraTokens.r11),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Container(
                    height: 14,
                    decoration: BoxDecoration(
                      color: block,
                      borderRadius: BorderRadius.circular(AgoraTokens.r5),
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
