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

  const StoreRankChip({super.key, required this.storeId});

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
    final category = data.category;

    return Container(
      decoration: BoxDecoration(
        // Accent-tinted rather than accent-filled: spec 2a reserves the one
        // filled surface on the card for "Shop this post".
        color: AgoraTokens.accent.withOpacity(0.16),
        borderRadius: BorderRadius.circular(AgoraTokens.r9),
      ),
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: 12,
        vertical: 6,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          // Western digits in weight 900, per the spec: rank numerals do not
          // localise, in either language.
          Text(
            '#${data.rank}',
            textDirection: TextDirection.ltr,
            style: AgoraTokens.numeral17
                .copyWith(fontSize: 12.5, color: onSurface),
          ),
          if (category != null) ...<Widget>[
            const SizedBox(width: 5),
            // Constrained so a long category name ellipsizes rather than
            // pushing the store name out of the header at 360dp.
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 72),
              child: Text(
                category.toUpperCase(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AgoraTokens.eyebrow10.copyWith(
                  color: onSurface.withOpacity(0.7),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
