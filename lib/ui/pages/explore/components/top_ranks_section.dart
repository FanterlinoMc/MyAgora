import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../providers/realtime_ranking_providers.dart';
import '../../../../providers/unified_favorites_provider.dart';
import '../../../../ui/Notification/commerce_ui.dart';
import '../discover_providers.dart';

class TopRanksSection extends ConsumerWidget {
  final int limit;

  const TopRanksSection({
    super.key,
    this.limit = 10,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final category = ref.watch(selectedDiscoverCategoryProvider);
    final rankingsAsync = ref.watch(rankingStreamProvider(category));

    return rankingsAsync.when(
      data: (stores) {
        if (stores.isEmpty) {
          return EmptyStateWidget(
            icon: Icons.leaderboard_rounded,
            title: 'No live ranking yet',
            message: category == 'All'
                ? 'As soon as stores receive enough activity, the Top 10 will appear here.'
                : 'This category does not have enough ranked stores yet. Try another category or come back soon.',
            actionLabel: 'Refresh',
            onAction: () => ref.invalidate(rankingStreamProvider(category)),
            padding: const EdgeInsets.symmetric(vertical: 20),
          );
        }

        final ranking = stores.take(limit).toList(growable: false);
        final topStore = ranking.first;
        final featured = ranking.take(3).toList(growable: false);
        final rest = ranking.skip(3).toList(growable: false);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            _RankingHeader(
              category: category,
              topStore: topStore,
              onViewAll: () => _showFullTopTen(context, ranking),
            ),
            const SizedBox(height: 18),
            TopRankPodiumSection(stores: featured),
            if (rest.isNotEmpty) ...<Widget>[
              const SizedBox(height: 18),
              Align(
                alignment: Alignment.centerLeft,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 800),
                  child: Container(
                    decoration: BoxDecoration(
                      color: Theme.of(context)
                          .colorScheme
                          .surface
                          .withOpacity(0.78),
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(
                        color: Theme.of(context)
                            .colorScheme
                            .outline
                            .withOpacity(0.1),
                      ),
                    ),
                    child: Column(
                      children: List<Widget>.generate(rest.length, (index) {
                        final store = rest[index];
                        return Column(
                          children: <Widget>[
                            _CompactRankTile(
                              rank: index + 4,
                              store: store,
                            ),
                            if (index != rest.length - 1)
                              Divider(
                                indent: 16,
                                endIndent: 16,
                                height: 1,
                                color: Theme.of(context)
                                    .colorScheme
                                    .outline
                                    .withOpacity(0.12),
                              ),
                          ],
                        );
                      }),
                    ),
                  ),
                ),
              ),
            ],
          ],
        );
      },
      loading: () => const _TopRanksLoadingState(),
      error: (_, __) => EmptyStateWidget(
        icon: Icons.wifi_tethering_error_rounded,
        title: 'Could not load the live ranking',
        message:
            'Try again to refresh the Top 10 and ranking insights for this category.',
        actionLabel: 'Retry',
        onAction: () => ref.invalidate(rankingStreamProvider(category)),
        padding: const EdgeInsets.symmetric(vertical: 20),
      ),
    );
  }

  void _showFullTopTen(
    BuildContext context,
    List<RankedStoreWithMovement> ranking,
  ) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            child: Column(
              children: <Widget>[
                Container(
                  width: 56,
                  height: 5,
                  decoration: BoxDecoration(
                    color:
                        Theme.of(context).colorScheme.outline.withOpacity(0.24),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        'Top 10 ranking',
                        style:
                            Theme.of(context).textTheme.headlineSmall?.copyWith(
                                  fontWeight: FontWeight.w900,
                                ),
                      ),
                    ),
                    TextButton(
                      onPressed: () => Navigator.of(sheetContext).pop(),
                      child: const Text('Close'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: ListView.separated(
                    physics: const BouncingScrollPhysics(),
                    itemCount: ranking.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      return _ExpandedRankCard(
                        store: ranking[index],
                        rank: index + 1,
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class TopRankPodiumSection extends StatelessWidget {
  final List<RankedStoreWithMovement> stores;

  const TopRankPodiumSection({
    super.key,
    required this.stores,
  });

  @override
  Widget build(BuildContext context) {
    if (stores.isEmpty) {
      return const SizedBox.shrink();
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final isBigScreen = width >= 980;

        // Unified height and responsive widths
        final cardHeight = isBigScreen ? 320.0 : (width < 450 ? 300.0 : 310.0);

        return SizedBox(
          height: cardHeight,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemCount: stores.length,
            padding: EdgeInsets.symmetric(
              horizontal: isBigScreen ? 2.0 : 0.0,
            ),
            separatorBuilder: (_, __) => SizedBox(width: isBigScreen ? 20 : 12),
            itemBuilder: (context, index) {
              final rank = index + 1;
              // Card width logic: wider for rank 1, and wider on big screens
              final cardWidth = isBigScreen
                  ? (rank == 1 ? 400.0 : 360.0)
                  : (rank == 1
                      ? (width < 460 ? 280.0 : 320.0)
                      : (width < 460 ? 260.0 : 280.0));

              return SizedBox(
                width: cardWidth,
                child: TopRankSpecialCard(
                  store: stores[index],
                  rank: rank,
                  variant: rank == 1
                      ? TopRankCardVariant.secondary
                      : TopRankCardVariant.compact,
                ),
              );
            },
          ),
        );
      },
    );
  }
}

enum TopRankCardVariant {
  primary,
  secondary,
  compact,
}

class TopRankSpecialCard extends ConsumerStatefulWidget {
  final RankedStoreWithMovement store;
  final int rank;
  final TopRankCardVariant variant;

  const TopRankSpecialCard({
    super.key,
    required this.store,
    required this.rank,
    required this.variant,
  });

  @override
  ConsumerState<TopRankSpecialCard> createState() => _TopRankSpecialCardState();
}

class _TopRankSpecialCardState extends ConsumerState<TopRankSpecialCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final style = _rankStyle(widget.rank);
    final isFavorite = ref.watch(isStoreFavoritedProvider(widget.store.id));
    final isPending =
        ref.watch(isStoreFavoritePendingProvider(widget.store.id));
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isLight = theme.brightness == Brightness.light;
    final secondaryTextColor =
        colorScheme.onSurface.withOpacity(isLight ? 0.78 : 0.68);
    final bodyTextColor =
        colorScheme.onSurface.withOpacity(isLight ? 0.88 : 0.76);
    final viewportWidth = MediaQuery.of(context).size.width;
    final isCompact =
        widget.variant == TopRankCardVariant.compact || viewportWidth < 420;
    final isVeryNarrow = viewportWidth < 360;
    final cardPadding = isVeryNarrow ? 8.0 : (isCompact ? 10.0 : 12.0);
    final imageSize = isVeryNarrow ? 48.0 : (isCompact ? 56.0 : 64.0);
    final reasons =
        _rankingReasons(widget.store).take(1).toList(growable: false);
    final tags = _rankingTags(widget.store).take(2).toList(growable: false);
    final showMovement =
        widget.store.rankDirection != 'stable' || widget.store.rankDelta != 0;
    final location = _bestLocation(widget.store);
    final ratingLabel = widget.store.averageRating > 0
        ? '${widget.store.averageRating.toStringAsFixed(1)}'
            '${widget.store.reviewCount > 0 ? ' · ${_formatCompactCount(widget.store.reviewCount)} reviews' : ''}'
        : '';
    final compactMeta = <String>[
      if ((widget.store.category ?? '').trim().isNotEmpty)
        widget.store.category!,
      if (location.isNotEmpty) location,
    ].join(' • ');

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedScale(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        scale: _hovered && kIsWeb ? 1.01 : 1.0,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          transform: Matrix4.translationValues(
            0,
            _hovered && kIsWeb ? -3 : 0,
            0,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: (isLight ? theme.shadowColor : style.shadow).withOpacity(
                  _hovered ? (isLight ? 0.12 : 0.22) : (isLight ? 0.08 : 0.16),
                ),
                blurRadius: _hovered ? (isLight ? 18 : 24) : (isLight ? 12 : 18),
                offset: Offset(0, _hovered ? 14 : 10),
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => _openStore(context, widget.store.profileId),
              child: Ink(
                padding: EdgeInsets.all(cardPadding),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: _cardGradientColors(
                      colorScheme: colorScheme,
                      style: style,
                      rank: widget.rank,
                      isLight: isLight,
                    ),
                    stops: const <double>[0.0, 0.55, 1.0],
                  ),
                  border: Border.all(
                    color: style.edge.withOpacity(
                      isLight
                          ? (widget.rank == 1 ? 0.34 : 0.24)
                          : (widget.rank == 1 ? 0.28 : 0.2),
                    ),
                    width: 1.0,
                  ),
                ),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: isVeryNarrow ? 170 : (isCompact ? 188 : 208),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          _StoreLogo(
                            imageUrl: widget.store.photoUrl,
                            size: imageSize,
                            radius: 15,
                          ),
                          RankMedalBadge(
                            rank: widget.rank,
                            label: style.label,
                            accent: style.edge,
                            icon: style.icon,
                            compact: true,
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        widget.store.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: (isCompact
                                ? theme.textTheme.titleSmall
                                : theme.textTheme.titleMedium)
                            ?.copyWith(
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.15,
                        ),
                      ),
                      if (compactMeta.isNotEmpty) ...<Widget>[
                        const SizedBox(height: 4),
                        Text(
                          compactMeta,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: secondaryTextColor,
                            fontWeight: FontWeight.w600,
                            height: 1.1,
                          ),
                        ),
                      ],
                      const SizedBox(height: 14),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: <Widget>[
                          if (ratingLabel.isNotEmpty)
                            _MetricChip(
                              icon: Icons.star_rounded,
                              label: ratingLabel,
                              accent: style.edge,
                              dense: true,
                            ),
                          _MetricChip(
                            icon: Icons.speed_rounded,
                            label: _scoreLabel(widget.store.rankingScore),
                            accent: style.edge,
                            emphasized: true,
                            dense: true,
                          ),
                        ],
                      ),
                      if (tags.isNotEmpty || showMovement) ...<Widget>[
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 5,
                          runSpacing: 5,
                          children: <Widget>[
                            if (showMovement)
                              RankMovementChip(
                                direction: widget.store.rankDirection,
                                delta: widget.store.rankDelta,
                                accent: style.edge,
                                compact: true,
                              ),
                            ...List<Widget>.generate(
                              tags.take(2).length,
                              (index) {
                                return _TopRankTagChip(
                                  label: tags[index],
                                  accent: style.edge,
                                );
                              },
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 10),
                      Text(
                        reasons.isNotEmpty
                            ? reasons.first
                            : _rankReason(widget.store),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: bodyTextColor,
                          fontWeight: FontWeight.w600,
                          height: 1.3,
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.tonal(
                          onPressed: () =>
                              _openStore(context, widget.store.profileId),
                          style: FilledButton.styleFrom(
                            backgroundColor: _buttonBackground(
                              accent: style.edge,
                              isLight: isLight,
                            ),
                            foregroundColor: _buttonForeground(
                              accent: style.edge,
                              isLight: isLight,
                            ),
                            side: BorderSide(
                              color: style.edge.withOpacity(isLight ? 0.24 : 0.18),
                            ),
                            textStyle: theme.textTheme.labelLarge?.copyWith(
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.1,
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 11,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: Text(
                            widget.rank == 1 ? 'Explore Store' : 'View Store',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _toggleFavorite(
    BuildContext context,
    RankedStoreWithMovement store,
  ) async {
    final result =
        await ref.read(unifiedFavoritesProvider.notifier).toggleStore(
              storeId: store.id,
              storeName: store.name,
            );

    if (!context.mounted || result.message.isEmpty) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(result.message)),
    );
  }
}

class _PrimaryCardCopy extends StatelessWidget {
  final RankedStoreWithMovement store;
  final String ratingLabel;
  final _RankStyle style;

  const _PrimaryCardCopy({
    required this.store,
    required this.ratingLabel,
    required this.style,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final location = _bestLocation(store);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          store.name,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w900,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          <String>[
            if ((store.category ?? '').trim().isNotEmpty) store.category!,
            if (location.isNotEmpty) location,
          ].join(' • '),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: colorScheme.onSurface.withOpacity(0.68),
            height: 1.35,
          ),
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: <Widget>[
            if (ratingLabel.isNotEmpty)
              _MetricChip(
                icon: Icons.star_rounded,
                label: ratingLabel,
                accent: style.edge,
              ),
            _MetricChip(
              icon: Icons.speed_rounded,
              label: _scoreLabel(store.rankingScore),
              accent: style.edge,
              emphasized: true,
            ),
          ],
        ),
      ],
    );
  }
}

class RankMedalBadge extends StatelessWidget {
  final int rank;
  final String label;
  final Color accent;
  final IconData icon;
  final bool compact;

  const RankMedalBadge({
    super.key,
    required this.rank,
    required this.label,
    required this.accent,
    required this.icon,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final tierLabel = '$label tier';
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isLight = theme.brightness == Brightness.light;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 6 : 8,
        vertical: compact ? 5 : 7,
      ),
      decoration: BoxDecoration(
        color: Color.alphaBlend(
          accent.withOpacity(isLight ? 0.08 : 0.12),
          isLight
              ? colorScheme.surface
              : colorScheme.surfaceContainerHighest,
        ),
        borderRadius: BorderRadius.circular(5),
        border: Border.all(
          color: accent.withOpacity(isLight ? 0.18 : 0.24),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: compact ? 20 : 24,
            height: compact ? 20 : 24,
            decoration: BoxDecoration(
              color: Color.alphaBlend(
                accent.withOpacity(isLight ? 0.12 : 0.18),
                isLight
                    ? colorScheme.surfaceContainerLow
                    : colorScheme.surfaceContainerHigh,
              ),
              shape: BoxShape.rectangle,
              borderRadius: BorderRadius.circular(5),
            ),
            alignment: Alignment.center,
            child: Icon(icon, size: compact ? 12 : 15, color: accent),
          ),
          SizedBox(width: compact ? 6 : 8),
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              SizedBox(height: compact ? 1 : 2),
              Text(
                compact ? label : tierLabel,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: accent.withOpacity(isLight ? 0.9 : 0.96),
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.2,
                    ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class RankMovementChip extends StatelessWidget {
  final String direction;
  final int delta;
  final Color accent;
  final bool compact;

  const RankMovementChip({
    super.key,
    required this.direction,
    required this.delta,
    required this.accent,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final icon = _directionIcon(direction);
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isLight = theme.brightness == Brightness.light;
    final text = switch (direction) {
      'up' => '+${delta.abs()}',
      'down' => '-${delta.abs()}',
      _ => 'Stable',
    };

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 9,
        vertical: compact ? 6 : 8,
      ),
      decoration: BoxDecoration(
        color: Color.alphaBlend(
          accent.withOpacity(isLight ? 0.07 : 0.11),
          isLight ? colorScheme.surface : colorScheme.surfaceContainerHigh,
        ),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: accent.withOpacity(isLight ? 0.16 : 0.22),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 13, color: accent),
          SizedBox(width: compact ? 4 : 5),
          Text(
            text,
            style: (compact
                    ? Theme.of(context).textTheme.labelSmall
                    : Theme.of(context).textTheme.labelMedium)
                ?.copyWith(
              color: accent,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.1,
            ),
          ),
        ],
      ),
    );
  }
}

List<Color> _cardGradientColors({
  required ColorScheme colorScheme,
  required _RankStyle style,
  required int rank,
  required bool isLight,
}) {
  if (isLight) {
    return <Color>[
      Color.alphaBlend(
        style.edge.withOpacity(rank == 1 ? 0.07 : 0.04),
        colorScheme.surface,
      ),
      colorScheme.surface.withOpacity(0.995),
      colorScheme.surfaceContainerLow.withOpacity(0.98),
    ];
  }

  return <Color>[
    Color.alphaBlend(
      style.edge.withOpacity(rank == 1 ? 0.12 : 0.08),
      colorScheme.surface,
    ),
    colorScheme.surface.withOpacity(0.98),
    colorScheme.surfaceContainerHigh.withOpacity(0.96),
  ];
}

Color _buttonBackground({
  required Color accent,
  required bool isLight,
}) {
  return isLight ? accent.withOpacity(0.10) : accent.withOpacity(0.14);
}

Color _buttonForeground({
  required Color accent,
  required bool isLight,
}) {
  return isLight ? accent.withOpacity(0.9) : accent.withOpacity(0.96);
}

enum StoreReasonPillsVariant {
  tag,
  reason,
}

class StoreReasonPills extends StatelessWidget {
  final List<String> labels;
  final Color accent;
  final StoreReasonPillsVariant variant;

  const StoreReasonPills({
    super.key,
    required this.labels,
    required this.accent,
    required this.variant,
  });

  @override
  Widget build(BuildContext context) {
    if (labels.isEmpty) {
      return const SizedBox.shrink();
    }

    final colorScheme = Theme.of(context).colorScheme;
    final isLight = Theme.of(context).brightness == Brightness.light;
    final isTag = variant == StoreReasonPillsVariant.tag;

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: labels.map((label) {
        return Container(
          constraints: const BoxConstraints(maxWidth: 220),
          padding: EdgeInsets.symmetric(
            horizontal: isTag ? 10 : 12,
            vertical: isTag ? 8 : 9,
          ),
          decoration: BoxDecoration(
            color: isTag
                ? Color.alphaBlend(
                    accent.withOpacity(isLight ? 0.07 : 0.11),
                    isLight
                        ? colorScheme.surface
                        : colorScheme.surfaceContainerHigh,
                  )
                : isLight
                    ? colorScheme.surfaceContainerLow.withOpacity(0.96)
                    : colorScheme.surfaceVariant.withOpacity(0.3),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: isTag
                  ? accent.withOpacity(isLight ? 0.16 : 0.2)
                  : colorScheme.outline.withOpacity(isLight ? 0.14 : 0.12),
            ),
          ),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color:
                      isTag ? accent : colorScheme.onSurface.withOpacity(0.78),
                  fontWeight: FontWeight.w700,
                ),
          ),
        );
      }).toList(growable: false),
    );
  }
}

class _TopRankTagChip extends StatelessWidget {
  final String label;
  final Color accent;

  const _TopRankTagChip({
    required this.label,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isLight = Theme.of(context).brightness == Brightness.light;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 5),
      decoration: BoxDecoration(
        color: Color.alphaBlend(
          accent.withOpacity(isLight ? 0.07 : 0.11),
          isLight ? colorScheme.surface : colorScheme.surfaceContainerHigh,
        ),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: accent.withOpacity(isLight ? 0.16 : 0.2),
          width: 0.8,
        ),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 130),
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: accent,
                fontWeight: FontWeight.w700,
                fontSize: 11,
              ),
        ),
      ),
    );
  }
}

class _StoreLogo extends StatelessWidget {
  final String? imageUrl;
  final double size;
  final double radius;

  const _StoreLogo({
    required this.imageUrl,
    required this.size,
    required this.radius,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: AdaptiveRemoteImage(
        imageUrl: imageUrl ?? '',
        borderRadius: BorderRadius.circular(radius),
        placeholderIcon: Icons.storefront_rounded,
        errorIcon: Icons.storefront_rounded,
      ),
    );
  }
}

class _MetricChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color accent;
  final bool emphasized;
  final bool dense;

  const _MetricChip({
    required this.icon,
    required this.label,
    required this.accent,
    this.emphasized = false,
    this.dense = false,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isLight = Theme.of(context).brightness == Brightness.light;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: dense ? 8 : 10,
        vertical: dense ? 6 : 8,
      ),
      decoration: BoxDecoration(
        color: emphasized
            ? Color.alphaBlend(
                accent.withOpacity(isLight ? 0.08 : 0.12),
                isLight
                    ? colorScheme.surface
                    : colorScheme.surfaceContainerHigh,
              )
            : isLight
                ? colorScheme.surfaceContainerLow.withOpacity(0.96)
                : colorScheme.surfaceVariant.withOpacity(0.32),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: emphasized
              ? accent.withOpacity(isLight ? 0.16 : 0.2)
              : colorScheme.outline.withOpacity(isLight ? 0.16 : 0.12),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(
            icon,
            size: dense ? 12 : 14,
            color:
                emphasized
                    ? accent
                    : colorScheme.onSurface.withOpacity(isLight ? 0.84 : 0.72),
          ),
          SizedBox(width: dense ? 4 : 6),
          Flexible(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: dense ? 140 : 180),
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: (dense
                        ? Theme.of(context).textTheme.labelSmall
                        : Theme.of(context).textTheme.bodySmall)
                    ?.copyWith(
                  color: emphasized
                      ? accent
                      : colorScheme.onSurface.withOpacity(isLight ? 0.92 : 0.8),
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RankingHeader extends StatelessWidget {
  final String category;
  final RankedStoreWithMovement topStore;
  final VoidCallback onViewAll;

  const _RankingHeader({
    required this.category,
    required this.topStore,
    required this.onViewAll,
  });

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.of(context).size.width < 420;
    final veryNarrow = MediaQuery.of(context).size.width < 340;

    return Wrap(
      spacing: veryNarrow ? 8 : 12,
      runSpacing: veryNarrow ? 8 : 12,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: <Widget>[
        ConstrainedBox(
          constraints: BoxConstraints(
              maxWidth: veryNarrow ? 220 : (compact ? 280 : 460)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color:
                      Theme.of(context).colorScheme.primary.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.primary,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Live ranking',
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                            color: Theme.of(context).colorScheme.primary,
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Text(
                category == 'All' ? 'Top 10 stores' : 'Top 10 in $category',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.5,
                    ),
              ),
              const SizedBox(height: 6),
              Text(
                compact
                    ? 'Start with ${topStore.name}.'
                    : 'Start with ${topStore.name}, then compare the rest.',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context)
                          .colorScheme
                          .onSurface
                          .withOpacity(0.72),
                      height: 1.35,
                    ),
              ),
            ],
          ),
        ),
        FilledButton.tonalIcon(
          onPressed: onViewAll,
          icon: const Icon(Icons.arrow_forward_rounded, size: 18),
          label: Text(compact ? 'All' : 'View all'),
        ),
      ],
    );
  }
}

class _CompactRankTile extends StatelessWidget {
  final int rank;
  final RankedStoreWithMovement store;

  const _CompactRankTile({
    required this.rank,
    required this.store,
  });

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.of(context).size.width < 420;
    final accent = _rankAccent(rank);

    return InkWell(
      borderRadius: BorderRadius.circular(22),
      onTap: () => _openStore(context, store.profileId),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 12 : 14,
          vertical: compact ? 12 : 13,
        ),
        child: Row(
          children: <Widget>[
            _CompactRankBadge(rank: rank),
            const SizedBox(width: 10),
            SizedBox(
              width: compact ? 46 : 50,
              height: compact ? 46 : 50,
              child: AdaptiveRemoteImage(
                imageUrl: store.photoUrl ?? '',
                borderRadius: BorderRadius.circular(14),
                placeholderIcon: Icons.storefront_outlined,
                errorIcon: Icons.storefront_outlined,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    store.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    compact
                        ? _bestLocation(store).isNotEmpty
                            ? _bestLocation(store)
                            : _rankReason(store)
                        : _compactRankMeta(store),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context)
                              .colorScheme
                              .onSurface
                              .withOpacity(0.66),
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: <Widget>[
                _CompactScorePill(
                  label: _scoreLabel(store.rankingScore),
                ),
                const SizedBox(height: 6),
                Text(
                  store.averageRating > 0
                      ? store.averageRating.toStringAsFixed(1)
                      : _rankReason(store),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: accent,
                        fontWeight: FontWeight.w800,
                      ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

String _compactRankMeta(RankedStoreWithMovement store) {
  final parts = <String>[
    if (_bestLocation(store).isNotEmpty) _bestLocation(store),
    if (store.averageRating > 0) '${store.averageRating.toStringAsFixed(1)}★',
  ];

  if (parts.isEmpty) {
    return _rankReason(store);
  }

  return parts.join(' • ');
}

class _ExpandedRankCard extends StatelessWidget {
  final RankedStoreWithMovement store;
  final int rank;

  const _ExpandedRankCard({
    required this.store,
    required this.rank,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface.withOpacity(0.96),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: Theme.of(context).colorScheme.outline.withOpacity(0.14),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: <Color>[
                  _rankAccent(rank).withOpacity(0.94),
                  _rankAccent(rank).withOpacity(0.7),
                ],
              ),
              borderRadius: BorderRadius.circular(14),
            ),
            alignment: Alignment.center,
            child: Text(
              '#$rank',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(width: 14),
          SizedBox(
            width: 76,
            height: 76,
            child: AdaptiveRemoteImage(
              imageUrl: store.photoUrl ?? '',
              borderRadius: BorderRadius.circular(20),
              placeholderIcon: Icons.storefront_rounded,
              errorIcon: Icons.storefront_rounded,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  store.name,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w900,
                      ),
                ),
                const SizedBox(height: 6),
                Text(
                  _summaryLine(store),
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context)
                            .colorScheme
                            .onSurface
                            .withOpacity(0.72),
                        height: 1.35,
                      ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: <Widget>[
                    _InfoChip(
                      icon: Icons.bolt_rounded,
                      label: _rankReason(store),
                      tint: Theme.of(context).colorScheme.primary,
                    ),
                    if ((store.category ?? '').trim().isNotEmpty)
                      _InfoChip(
                        icon: Icons.sell_rounded,
                        label: store.category!,
                      ),
                    if (_bestLocation(store).isNotEmpty)
                      _InfoChip(
                        icon: Icons.place_outlined,
                        label: _bestLocation(store),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: <Widget>[
                    if (store.averageRating > 0)
                      RatingBadge(
                        rating: store.averageRating,
                        label:
                            '${store.averageRating.toStringAsFixed(1)} · ${store.reviewCount} reviews',
                      ),
                    const SizedBox(width: 10),
                    Text(
                      _scoreLabel(store.rankingScore),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Theme.of(context)
                                .colorScheme
                                .onSurface
                                .withOpacity(0.58),
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color? tint;

  const _InfoChip({
    required this.icon,
    required this.label,
    this.tint,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final accent = tint ?? colorScheme.onSurface.withOpacity(0.76);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: tint != null
            ? tint!.withOpacity(0.14)
            : colorScheme.surfaceVariant.withOpacity(0.34),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: tint != null
              ? tint!.withOpacity(0.2)
              : colorScheme.outline.withOpacity(0.12),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 14, color: accent),
          const SizedBox(width: 6),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 180),
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: accent,
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TopRanksLoadingState extends StatelessWidget {
  const _TopRanksLoadingState();

  @override
  Widget build(BuildContext context) {
    final color =
        Theme.of(context).colorScheme.surfaceVariant.withOpacity(0.45);
    final compact = MediaQuery.of(context).size.width < 720;

    Widget block({
      required double height,
      required double width,
      BorderRadius? radius,
    }) {
      return Container(
        height: height,
        width: width,
        decoration: BoxDecoration(
          color: color,
          borderRadius: radius ?? BorderRadius.circular(18),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        block(height: 16, width: 120, radius: BorderRadius.circular(999)),
        const SizedBox(height: 10),
        block(height: 28, width: 260),
        const SizedBox(height: 8),
        block(height: 14, width: 320),
        const SizedBox(height: 18),
        if (compact) ...<Widget>[
          block(
            height: 320,
            width: double.infinity,
            radius: BorderRadius.circular(20),
          ),
          const SizedBox(height: 14),
          Row(
            children: <Widget>[
              Expanded(
                child: block(
                  height: 236,
                  width: 200,
                  radius: BorderRadius.circular(18),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: block(
                  height: 236,
                  width: 200,
                  radius: BorderRadius.circular(18),
                ),
              ),
            ],
          ),
        ] else
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: block(
                    height: 236,
                    width: 240,
                    radius: BorderRadius.circular(18),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: block(
                  height: 320,
                  width: 280,
                  radius: BorderRadius.circular(20),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: block(
                    height: 236,
                    width: 240,
                    radius: BorderRadius.circular(18),
                  ),
                ),
              ),
            ],
          ),
      ],
    );
  }
}

class _CompactRankBadge extends StatelessWidget {
  final int rank;

  const _CompactRankBadge({
    required this.rank,
  });

  @override
  Widget build(BuildContext context) {
    final accent = _rankAccent(rank);

    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        color: accent.withOpacity(rank <= 3 ? 0.18 : 0.12),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: accent.withOpacity(0.2),
        ),
      ),
      alignment: Alignment.center,
      child: Text(
        '#$rank',
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
              color: accent,
              fontWeight: FontWeight.w900,
            ),
      ),
    );
  }
}

class _CompactScorePill extends StatelessWidget {
  final String label;

  const _CompactScorePill({
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceVariant.withOpacity(0.34),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
              fontWeight: FontWeight.w800,
              color: Theme.of(context).colorScheme.onSurface.withOpacity(0.76),
            ),
      ),
    );
  }
}

class _MetaLine extends StatelessWidget {
  final IconData icon;
  final String text;

  const _MetaLine({
    required this.icon,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Icon(
          icon,
          size: 14,
          color: Theme.of(context).colorScheme.onSurface.withOpacity(0.58),
        ),
        const SizedBox(width: 4),
        ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: MediaQuery.of(context).size.width < 420 ? 96 : 140,
          ),
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color:
                      Theme.of(context).colorScheme.onSurface.withOpacity(0.62),
                  fontWeight: FontWeight.w600,
                ),
          ),
        ),
      ],
    );
  }
}

class _RankStyle {
  final String label;
  final Color edge;
  final Color tint;
  final Color shadow;
  final IconData icon;

  const _RankStyle({
    required this.label,
    required this.edge,
    required this.tint,
    required this.shadow,
    required this.icon,
  });
}

void _openStore(BuildContext context, String profileId) {
  if (profileId.isEmpty) {
    return;
  }

  context.pushNamed(
    'profile_direct',
    pathParameters: <String, String>{'userId': profileId},
  );
}

List<String> _rankingTags(RankedStoreWithMovement store) {
  final tags = <String>[
    if ((store.category ?? '').trim().isNotEmpty) store.category!,
    if (_serviceLabel(store.productType).isNotEmpty)
      _serviceLabel(store.productType),
    if (_isVerified(store)) 'Verified',
  ];
  return tags.toSet().toList(growable: false);
}

List<String> _rankingReasons(RankedStoreWithMovement store) {
  final reasons = <String>[
    if (store.averageRating > 0 && store.reviewCount > 0)
      'Highly rated by ${_formatCompactCount(store.reviewCount)} users',
    if (store.rankDelta > 0)
      'Climbed ${store.rankDelta.abs()} place${store.rankDelta.abs() == 1 ? '' : 's'} this cycle',
    if (_serviceLabel(store.productType).isNotEmpty)
      '${_serviceLabel(store.productType)} available for quick ordering',
    if (store.reviewCount >= 20 && store.averageRating >= 4.6)
      'Most loved in this category',
    if (store.createdAt != null &&
        DateTime.now().difference(store.createdAt!).inDays <= 30)
      'Strong review growth this month',
    if (_bestLocation(store).isNotEmpty)
      'Popular around ${_bestLocation(store)}',
  ];

  if (reasons.isEmpty) {
    return const <String>['Strong ranking momentum right now'];
  }

  return reasons.toSet().toList(growable: false);
}

String _rankReason(RankedStoreWithMovement store) {
  if (store.rankDelta > 0) {
    return 'Fast rising';
  }
  if (store.reviewCount >= 25 && store.averageRating >= 4.6) {
    return 'Most loved';
  }
  if (store.reviewCount >= 15) {
    return 'Best reviews';
  }
  if (store.createdAt != null &&
      DateTime.now().difference(store.createdAt!).inDays <= 30) {
    return 'Fresh pick';
  }
  return 'Top rated';
}

String _bestLocation(RankedStoreWithMovement store) {
  final city = (store.city ?? '').trim();
  if (city.isNotEmpty) {
    return city;
  }
  return (store.address ?? '').trim();
}

String _serviceLabel(String? productType) {
  final normalized = (productType ?? '').trim().toUpperCase();
  switch (normalized) {
    case 'DELIVERY':
      return 'Delivery';
    case 'IN_STORE':
      return 'In-store';
    default:
      return '';
  }
}

bool _isVerified(RankedStoreWithMovement store) {
  return store.averageRating >= 4.7 && store.reviewCount >= 20;
}

String _summaryLine(RankedStoreWithMovement store) {
  if ((store.description ?? '').trim().isNotEmpty) {
    return store.description!;
  }

  final parts = <String>[
    if (store.averageRating > 0)
      '${store.averageRating.toStringAsFixed(1)} stars',
    if (store.reviewCount > 0) '${store.reviewCount} reviews',
    if (_bestLocation(store).isNotEmpty) _bestLocation(store),
    if (_serviceLabel(store.productType).isNotEmpty)
      _serviceLabel(store.productType),
  ];

  if (parts.isEmpty) {
    return 'Strong marketplace momentum and live ranking activity keep this store near the top.';
  }

  return 'Ranked highly for ${parts.join(' • ')}.';
}

String _scoreLabel(double score) => 'Score ${score.toStringAsFixed(1)}';

String _formatCompactCount(int count) {
  if (count >= 1000) {
    return '${(count / 1000).toStringAsFixed(count >= 10000 ? 0 : 1)}k';
  }
  return count.toString();
}

IconData _directionIcon(String direction) {
  switch (direction) {
    case 'up':
      return Icons.arrow_upward_rounded;
    case 'down':
      return Icons.arrow_downward_rounded;
    default:
      return Icons.remove_rounded;
  }
}

_RankStyle _rankStyle(int rank) {
  switch (rank) {
    case 1:
      return const _RankStyle(
        label: 'Gold',
        edge: Color(0xFF4C7CF6),
        tint: Color(0xFF1E315F),
        shadow: Color(0x334C7CF6),
        icon: Icons.workspace_premium_rounded,
      );
    case 2:
      return const _RankStyle(
        label: 'Silver',
        edge: Color(0xFF5C8FA8),
        tint: Color(0xFF203845),
        shadow: Color(0x335C8FA8),
        icon: Icons.verified_rounded,
      );
    case 3:
      return const _RankStyle(
        label: 'Bronze',
        edge: Color(0xFF8C72B8),
        tint: Color(0xFF31264A),
        shadow: Color(0x338C72B8),
        icon: Icons.military_tech_rounded,
      );
    default:
      return const _RankStyle(
        label: 'Ranked',
        edge: Color(0xFF7683A0),
        tint: Color(0xFF283245),
        shadow: Color(0x337683A0),
        icon: Icons.leaderboard_rounded,
      );
  }
}

Color _rankAccent(int rank) {
  switch (rank) {
    case 1:
      return const Color(0xFFF4C35C);
    case 2:
      return const Color(0xFFB8C7DA);
    case 3:
      return const Color(0xFFC98A5B);
    default:
      return const Color(0xFF8B9AF8);
  }
}
