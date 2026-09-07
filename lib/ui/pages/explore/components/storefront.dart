import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../Widgets/text_styles.dart';
import '../../../../providers/realtime_ranking_providers.dart';
import '../category_theme.dart';

/// A store rendered as a shopfront rather than a database row.
///
/// Anatomy, top to bottom:
///   - the frontage: the store's own image, full-bleed, doing the identifying;
///   - the hanging plate: the live rank, overlaid on the frontage;
///   - the signage band: a quiet neutral field carrying the name, the
///     category mark, the place, and the score in the brand accent.
///
/// No category colour appears at size anywhere on the tile: a street of these
/// reads as MyAgoraz, not as a colour chart. The category is a small mark, and
/// the only accent is the brand blue on the score.
class StorefrontTile extends ConsumerWidget {
  final RankedStoreWithMovement store;

  /// Shown on the hanging plate. Null hides the plate entirely, which is how
  /// unranked stores appear on a category street.
  final int? rank;

  final double width;
  final double height;

  const StorefrontTile({
    super.key,
    required this.store,
    required this.width,
    required this.height,
    this.rank,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final isLight = Theme.of(context).brightness == Brightness.light;
    final categoryTheme = ref.watch(categoryThemeProvider(store.category));

    // The band used to be filled with the store's category colour, which put a
    // different loud pastel under every shopfront and read as a colour chart
    // rather than as MyAgoraz. It is now a quiet neutral field; the only accent
    // on the tile is the brand blue on the score.
    final bandColor = isLight
        ? colorScheme.surfaceContainerLow
        : colorScheme.surfaceContainerHighest;

    // Brand blue #0185cc itself only reaches ~3.4:1 on these bands, so the
    // score uses the same hue shifted to a shade that clears 4.5:1 in each
    // theme: measured 5.6 on light, 6.1 on dark.
    final scoreColor =
        isLight ? const Color(0xFF0166A0) : const Color(0xFF4FB8F0);

    // The band is sized to its two lines of text and nothing more, so the
    // frontage — the thing that actually identifies the shop — gets the rest.
    // 0.32 leaves ~67px of band at the mobile tile height against ~53px of
    // content, and hands the image back six points of the tile.
    final bandHeight = height * 0.32;

    return SizedBox(
      width: width,
      height: height,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => _openStorefront(context, store.profileId),
          child: Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              color: colorScheme.surface,
              // Elevation declared once: a hairline border, no shadow.
              border: Border.all(
                color:
                    colorScheme.outlineVariant.withOpacity(isLight ? 0.9 : 0.4),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Expanded(
                  child: Stack(
                    fit: StackFit.expand,
                    children: <Widget>[
                      _Frontage(
                        imageUrl: store.photoUrl,
                        fallbackColor: accentColor,
                        icon: categoryTheme.icon,
                      ),
                      if (rank != null)
                        PositionedDirectional(
                          top: 0,
                          start: 12,
                          child: _HangingPlate(
                            rank: rank!,
                            direction: store.rankDirection,
                            delta: store.rankDelta,
                          ),
                        ),
                    ],
                  ),
                ),
                Container(
                  height: bandHeight,
                  width: double.infinity,
                  color: bandColor,
                  padding: const EdgeInsets.fromLTRB(12, 7, 12, 7),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          // The category survives as a small mark, not as a
                          // field of colour.
                          Icon(
                            categoryTheme.icon,
                            size: 13,
                            color: colorScheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              store.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleSmall
                                  ?.copyWith(
                                    color: colorScheme.onSurface,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: -0.2,
                                  ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Row(
                        children: <Widget>[
                          Flexible(
                            child: Text(
                              _place(store),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                            ),
                          ),
                          if (_score(store) != null) ...<Widget>[
                            Text(
                              ' · ',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                            ),
                            Text(
                              _score(store)!,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(
                                    // The one accent on the tile, and it is
                                    // the brand's, not the category's.
                                    color: scoreColor,
                                    fontWeight: FontWeight.w700,
                                  ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static String _place(RankedStoreWithMovement store) {
    final city = (store.city ?? '').trim();
    if (city.isNotEmpty) return city;
    return store.rankingScore > 0 ? 'Ranked' : 'Not scored yet';
  }

  static String? _score(RankedStoreWithMovement store) {
    if (store.rankingScore <= 0) return null;
    return 'Score ${store.rankingScore.toStringAsFixed(1)}';
  }
}

void _openStorefront(BuildContext context, String profileId) {
  if (profileId.isEmpty) return;
  context.pushNamed(
    'profile_direct',
    pathParameters: <String, String>{'userId': profileId},
  );
}

class _Frontage extends StatelessWidget {
  final String? imageUrl;
  final Color fallbackColor;
  final IconData icon;

  const _Frontage({
    required this.imageUrl,
    required this.fallbackColor,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final url = (imageUrl ?? '').trim();
    // A shop with no photo still gets a frontage: its category colour, muted,
    // with the category mark. Never an empty grey rectangle.
    final placeholder = Container(
      color: Color.alphaBlend(
        fallbackColor.withOpacity(0.16),
        Theme.of(context).colorScheme.surfaceContainerHighest,
      ),
      alignment: Alignment.center,
      child: Icon(icon, size: 30, color: fallbackColor.withOpacity(0.75)),
    );

    if (url.isEmpty) return placeholder;

    return CachedNetworkImage(
      imageUrl: url,
      fit: BoxFit.cover,
      placeholder: (_, __) => placeholder,
      errorWidget: (_, __, ___) => placeholder,
    );
  }
}

/// The rank, hung off the top of the frontage like a shop sign.
class _HangingPlate extends StatelessWidget {
  final int rank;
  final String direction;
  final int delta;

  const _HangingPlate({
    required this.rank,
    required this.direction,
    required this.delta,
  });

  @override
  Widget build(BuildContext context) {
    final moved = direction == 'up' || direction == 'down';
    final up = direction == 'up';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFF0D2136),
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(12),
          bottomRight: Radius.circular(12),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            '#$rank',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
              fontSize: 13,
              height: 1,
            ),
          ),
          if (moved) ...<Widget>[
            const SizedBox(width: 5),
            Icon(
              up ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded,
              size: 11,
              color: up ? const Color(0xFF56D364) : const Color(0xFFFF7B72),
            ),
            Text(
              '${delta.abs()}',
              style: TextStyle(
                color: up ? const Color(0xFF56D364) : const Color(0xFFFF7B72),
                fontWeight: FontWeight.w700,
                fontSize: 11,
                height: 1,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// A horizontally scrolling run of storefronts, with its own sign above it.
class Street extends StatelessWidget {
  final String title;
  final String? subtitle;
  final List<Widget> storefronts;
  final double height;
  final VoidCallback? onSeeAll;

  const Street({
    super.key,
    required this.title,
    required this.storefronts,
    required this.height,
    this.subtitle,
    this.onSeeAll,
  });

  @override
  Widget build(BuildContext context) {
    if (storefronts.isEmpty) return const SizedBox.shrink();
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      title,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.3,
                          ),
                    ),
                    if (subtitle != null) ...<Widget>[
                      const SizedBox(height: 2),
                      Text(
                        subtitle!,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                      ),
                    ],
                  ],
                ),
              ),
              if (onSeeAll != null)
                TextButton(
                  onPressed: onSeeAll,
                  style: TextButton.styleFrom(
                    foregroundColor: colorScheme.primary,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    minimumSize: const Size(0, 32),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: const Text('See all'),
                ),
            ],
          ),
        ),
        SizedBox(
          height: height,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: storefronts.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (context, index) => storefronts[index],
          ),
        ),
      ],
    );
  }
}

/// The page's lead street: the live Top 10 as shopfronts, in rank order.
///
/// This is where the product's signature feature lives. It leads the page
/// rather than sitting in a section below the fold, and each storefront wears
/// its rank and this week's movement on a plate hung off its frontage.
class RankedStreet extends ConsumerWidget {
  final String category;

  const RankedStreet({super.key, required this.category});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rankingAsync = ref.watch(rankingStreamProvider(category));
    final width = MediaQuery.of(context).size.width;

    // Mobile shows one and a half storefronts so the next one is visibly
    // there; desktop shows a genuine run of them.
    final tileWidth = width < 520
        ? (width - 32) * 0.62
        : width < 900
            ? 220.0
            : 240.0;
    final tileHeight = width < 520 ? 208.0 : 226.0;

    return rankingAsync.when(
      loading: () => _StreetSkeleton(
        height: tileHeight,
        tileWidth: tileWidth,
      ),
      error: (_, __) => const SizedBox.shrink(),
      data: (stores) {
        if (stores.isEmpty) return const SizedBox.shrink();
        final ranked = stores.take(10).toList(growable: false);

        return Street(
          title: category == 'All' ? 'Top 10 this week' : 'Top in $category',
          subtitle: 'Ranked live from real activity',
          height: tileHeight,
          storefronts: <Widget>[
            for (final store in ranked)
              StorefrontTile(
                store: store,
                rank: store.currentRank,
                width: tileWidth,
                height: tileHeight,
              ),
          ],
        );
      },
    );
  }
}

class _StreetSkeleton extends StatelessWidget {
  final double height;
  final double tileWidth;

  const _StreetSkeleton({required this.height, required this.tileWidth});

  @override
  Widget build(BuildContext context) {
    final block = Theme.of(context).colorScheme.surfaceContainerHighest;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
          child: Container(
            height: 18,
            width: 170,
            decoration: BoxDecoration(
              color: block,
              borderRadius: BorderRadius.circular(6),
            ),
          ),
        ),
        SizedBox(
          height: height,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const NeverScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: 3,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (context, _) => Container(
              width: tileWidth,
              decoration: BoxDecoration(
                color: block,
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
