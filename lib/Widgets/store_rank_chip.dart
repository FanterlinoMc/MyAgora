import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/feed_providers.dart';
import 'design_tokens.dart';

/// The store's rank, travelling with a post: `#3 FASHION`.
///
/// Spec 2a puts this on every feed card so the feed keeps feeding the ranking
/// story rather than being a separate, rank-free surface.
///
/// Renders **nothing** when the store has no ranking row. There is no "#—"
/// placeholder: an unranked store is a fact about the data, and a chip that
/// shows a blank rank is a chip that lies about having one.
///
/// The category label comes from the ranking row, never from the post. A post's
/// `category` and the category its store is *ranked in* are different fields
/// that can disagree, and labelling a Fashion rank "COFFEE" would be worse than
/// showing no label.
class StoreRankChip extends ConsumerWidget {
  final String storeId;

  /// The 1c variant: "rank badge 3×7 r6, 10/700", worn on a product's
  /// photograph in the search grid rather than beside a store name on a card.
  ///
  /// Two things change with it, both forced by the surface. The fill goes
  /// **opaque accent** — 2a's 16% tint is legible over a themed card and
  /// invisible over an arbitrary product shot — and with a filled accent
  /// surface the content becomes navy, never white (`AgoraTokens.onAccent`).
  /// The category label also loses its 72px cap: the grid column is 135 wide
  /// at 320dp, so the badge ellipsises against the column instead.
  final bool dense;

  const StoreRankChip({
    super.key,
    required this.storeId,
    this.dense = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (storeId.trim().isEmpty) return const SizedBox.shrink();

    final data = ref.watch(
      storeRankIndexProvider.select(
        (async) => async.value?[storeId],
      ),
    );
    if (data == null) return const SizedBox.shrink();

    final theme = Theme.of(context);
    final onSurface = theme.colorScheme.onSurface;
    final ink = dense ? AgoraTokens.onAccent : onSurface;
    final category = data.category;

    final rank = Text(
      '#${data.rank}',
      textDirection: TextDirection.ltr,
      style: dense
          ? AgoraTokens.numerals(AgoraTokens.eyebrow10)
              .copyWith(color: ink, letterSpacing: 0)
          : AgoraTokens.numeral17.copyWith(fontSize: 12.5, color: ink),
    );

    final label = category == null
        ? null
        : Text(
            category.toUpperCase(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AgoraTokens.localized(context, AgoraTokens.eyebrow10)
                .copyWith(
              color: dense ? ink : ink.withOpacity(0.7),
            ),
          );

    return Container(
      decoration: BoxDecoration(
        // Accent-tinted rather than accent-filled: spec 2a reserves the one
        // filled surface on the card for "Shop this post". The dense badge
        // has no such card under it and must hold up over a photograph.
        color:
            dense ? AgoraTokens.accent : AgoraTokens.accent.withOpacity(0.16),
        borderRadius:
            BorderRadius.circular(dense ? AgoraTokens.r6 : AgoraTokens.r9),
      ),
      padding: EdgeInsetsDirectional.symmetric(
        horizontal: dense ? 7 : 12,
        vertical: dense ? 3 : 6,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          // Western digits in weight 900, per the spec: rank numerals do not
          // localise, in either language.
          rank,
          if (label != null) ...<Widget>[
            SizedBox(width: dense ? 4 : 5),
            // Constrained so a long category name ellipsizes rather than
            // pushing the store name out of the header at 360dp. The dense
            // badge is already inside a grid column and takes its bound from
            // there.
            if (dense)
              Flexible(child: label)
            else
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 72),
                child: label,
              ),
          ],
        ],
      ),
    );
  }
}
