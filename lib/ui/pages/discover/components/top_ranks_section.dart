import 'dart:async';

import 'package:Myagoraz/systems/providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../discover_top_ranks_provider.dart';

// Small helpers for display name and initials when top_ranks lacks store fields
String _readableNameFrom(Map<String, dynamic> data) {
  final raw = (data['businessName'] ??
          data['storeName'] ??
          data['name'] ??
          data['storeId'] ??
          '')
      .toString();
  if (raw.isEmpty) return 'Store';
  if (raw.contains('_')) {
    final parts = raw.split('_');
    final last = parts.last;
    if (last.length <= 18) return last;
    return '${last.substring(0, 16)}..';
  }
  if (raw.length > 20 && RegExp(r'^[a-zA-Z0-9]+$').hasMatch(raw)) {
    return '${raw.substring(0, 16)}..';
  }
  return raw;
}

String _initials(String name) {
  if (name.isEmpty) return '';
  final parts = name.trim().split(RegExp(r'\s+'));
  if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
  final a = parts[0].substring(0, 1).toUpperCase();
  final b = parts[1].substring(0, 1).toUpperCase();
  return '$a$b';
}

class TopRanksSection extends ConsumerStatefulWidget {
  final int limit;
  const TopRanksSection({this.limit = 10, super.key});

  @override
  ConsumerState<TopRanksSection> createState() => _TopRanksSectionState();
}

class _TopRanksSectionState extends ConsumerState<TopRanksSection>
    with TickerProviderStateMixin {
  final Set<String> _recentlyMoved = {};
  final Set<String> _recentlyUpdated = {};
  Map<String, double> _lastScores = {};
  Map<String, int> _lastIndices = {};
  final Map<String, double> _moveOffsets = {};
  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final category = ref.watch(selectedCategoryProvider);
    final rankingsAsync = ref.watch(topRanksWithStoreProvider(category));
    final reorder = ref.watch(topRanksReorderProvider);
    final localOverride = ref.watch(topRanksLocalProvider(category));

    return rankingsAsync.when(
      data: (rankingState) {
        // Handle all 4 states: loading, data, empty, error
        if (rankingState.isLoading) {
          return Padding(
            padding:
                const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Loading rankings...',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context)
                            .colorScheme
                            .onSurface
                            .withOpacity(0.5))),
                SizedBox(
                  height: 180,
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        CircularProgressIndicator.adaptive(
                            valueColor: AlwaysStoppedAnimation(
                                Theme.of(context).colorScheme.primary)),
                        const SizedBox(height: 12),
                        Text('Fetching top stores...',
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurface
                                        .withOpacity(0.6))),
                      ],
                    ),
                  ),
                )
              ],
            ),
          );
        }

        if (rankingState.isEmpty) {
          return Padding(
            padding: const EdgeInsets.all(5.0),
            child: Center(
              child: Text('No rankings available',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context)
                          .colorScheme
                          .onSurface
                          .withOpacity(0.5))),
            ),
          );
        }

        final ranks = rankingState.items;
        if (ranks.isEmpty) {
          return Padding(
            padding: const EdgeInsets.all(16.0),
            child: Center(
              child: Text('No rankings available',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context)
                          .colorScheme
                          .onSurface
                          .withOpacity(0.5))),
            ),
          );
        }

        WidgetsBinding.instance.addPostFrameCallback((_) {
          final newScores = <String, double>{};
          final newIndices = <String, int>{};

          for (int i = 0; i < ranks.length; i++) {
            final rank = ranks[i];
            final id =
                (rank['id'] ?? rank['storeId'] ?? rank.hashCode).toString();
            final score = (rank['rankingScore'] as num?)?.toDouble() ?? 0.0;
            newScores[id] = score;
            newIndices[id] = i;

            // Check if score changed
            if (_lastScores.containsKey(id) &&
                (_lastScores[id]! - score).abs() > 0.01) {
              _recentlyUpdated.add(id);
              Future.delayed(const Duration(milliseconds: 500), () {
                if (mounted) {
                  setState(() => _recentlyUpdated.remove(id));
                }
              });
            }

            // Check if index changed (position moved)
            if (_lastIndices.containsKey(id) && _lastIndices[id] != i) {
              _recentlyMoved.add(id);
              _moveOffsets[id] = (_lastIndices[id]! - i).toDouble();
              Future.delayed(const Duration(milliseconds: 500), () {
                if (mounted) {
                  setState(() {
                    _recentlyMoved.remove(id);
                    _moveOffsets.remove(id);
                  });
                }
              });
            }
          }

          _lastScores = newScores;
          _lastIndices = newIndices;
        });

        final top3 = ranks.take(3).toList();
        final rest = ranks.skip(3).toList();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: EdgeInsets.symmetric(
                  horizontal:
                      MediaQuery.of(context).size.width < 400 ? 12.0 : 16.0),
              child: Row(
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text('Top Ranked',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleLarge
                                  ?.copyWith(fontWeight: FontWeight.bold)),
                          const SizedBox(width: 8),
                          ScaleTransition(
                            scale: CurvedAnimation(
                                parent: _pulseController,
                                curve: Curves.easeOut),
                            child: Container(
                              width: 10,
                              height: 10,
                              decoration: BoxDecoration(
                                color: Theme.of(context).colorScheme.primary,
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .primary
                                          .withOpacity(0.3),
                                      blurRadius: 8,
                                      spreadRadius: 1)
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text('Live rankings based on customer reviews',
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurface
                                      .withOpacity(0.6))),
                    ],
                  ),
                  //  const Spacer(),
                  Row(
                    children: [
                      Icon(Icons.check_circle,
                          color: Theme.of(context).colorScheme.primary,
                          size: 16),
                      const SizedBox(width: 6),
                      Text('${ranks.length} available',
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurface
                                      .withOpacity(0.7))),
                      const SizedBox(width: 12),
                      GestureDetector(
                        onTap: () async {
                          // Trigger data refresh
                          ref.refresh(topRanksWithStoreProvider(category));
                        },
                        child: Icon(Icons.refresh,
                            color: Theme.of(context).colorScheme.primary,
                            size: 18),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            // Top 3 featured
            SizedBox(
              height: MediaQuery.of(context).size.width < 400 ? 100 : 220,
              child: ListView.separated(
                padding: EdgeInsets.symmetric(
                    horizontal:
                        MediaQuery.of(context).size.width < 400 ? 4 : 8),
                scrollDirection: Axis.horizontal,
                itemBuilder: (context, index) {
                  final rank = top3[index];
                  final id = (rank['id'] ?? rank['storeId'] ?? rank.hashCode)
                      .toString();
                  final updated = _recentlyUpdated.contains(id);
                  final moveOffset = _moveOffsets[id] ?? 0.0;
                  return AnimatedScale(
                    scale: updated ? 1.02 : 1.0,
                    duration: const Duration(milliseconds: 250),
                    curve: Curves.easeOut,
                    child: _MovingWrapper(
                      offset: moveOffset,
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 250),
                        transitionBuilder: (child, anim) =>
                            FadeTransition(opacity: anim, child: child),
                        child: KeyedSubtree(
                          key: ValueKey(id),
                          child: _FeaturedCard(
                            rankData: rank,
                            rank: index + 1,
                            movementOffset: moveOffset,
                          ),
                        ),
                      ),
                    ),
                  );
                },
                separatorBuilder: (_, __) => const SizedBox(width: 12),
                itemCount: top3.length,
              ),
            ),
            const SizedBox(height: 24),
            if (rest.isNotEmpty) ...[
              Padding(
                padding: EdgeInsets.symmetric(
                    horizontal:
                        MediaQuery.of(context).size.width < 400 ? 12.0 : 16.0),
                child: Text('Ranks 4–${Math.min(10, ranks.length)}',
                    style: Theme.of(context)
                        .textTheme
                        .titleSmall
                        ?.copyWith(fontWeight: FontWeight.w700)),
              ),
              const SizedBox(height: 12),
              ListView.builder(
                padding: EdgeInsets.symmetric(
                    horizontal:
                        MediaQuery.of(context).size.width < 400 ? 12.0 : 16.0),
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemBuilder: (context, index) {
                  final rank = rest[index];
                  final id = (rank['id'] ?? rank['storeId'] ?? rank.hashCode)
                      .toString();
                  final updated = _recentlyUpdated.contains(id) ||
                      _recentlyMoved.contains(id);
                  final moveOffset = _moveOffsets[id] ?? 0.0;
                  return AnimatedScale(
                    scale: updated ? 1.02 : 1.0,
                    duration: const Duration(milliseconds: 250),
                    curve: Curves.easeOut,
                    child: _MovingWrapper(
                      offset: moveOffset,
                      child: Column(
                        key: ValueKey(id),
                        children: [
                          _CompactRankRowMap(rank: index + 4, rankData: rank),
                          const Divider(height: 8),
                        ],
                      ),
                    ),
                  );
                },
                itemCount: Math.min(rest.length, 7),
              ),
            ]
          ],
        );
      },
      loading: () => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Loading rankings...',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withOpacity(0.5))),
            const SizedBox(height: 12),
            SizedBox(
              height: 180,
              child: Center(
                child: CircularProgressIndicator.adaptive(
                    valueColor: AlwaysStoppedAnimation(
                        Theme.of(context).colorScheme.primary)),
              ),
            )
          ],
        ),
      ),
      error: (err, st) => Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Error loading rankings',
                style: Theme.of(context)
                    .textTheme
                    .bodySmall
                    ?.copyWith(color: Theme.of(context).colorScheme.error)),
            const SizedBox(height: 8),
            Text(err.toString(),
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withOpacity(0.6)))
          ],
        ),
      ),
    );
  }
}

class _FeaturedCard extends StatelessWidget {
  final Map<String, dynamic> rankData;
  final int rank;
  final double movementOffset;

  const _FeaturedCard({
    required this.rankData,
    required this.rank,
    this.movementOffset = 0.0,
  });

  @override
  Widget build(BuildContext context) {
    final storeId = rankData['storeId']?.toString();
    final rankingScore = (rankData['rankingScore'] as num?)?.toDouble() ?? 0.0;
    final name = _readableNameFrom(rankData);
    final photo = (rankData['photoUrl'] ??
            rankData['profilePhoto'] ??
            rankData['logo'] ??
            '')
        .toString();
    final rating = rankData['averageRating'] ?? 0.0;
    final address =
        (rankData['address'] ?? rankData['storeAddress'] ?? '').toString();
    final category = rankData['category'];

    final isTop = rank == 1;
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobileSmall = screenWidth < 400;
    final isMobileNormal = screenWidth < 600;

    // Responsive sizing
    final cardWidth = isMobileSmall
        ? 240.0 // Compact on very small screens
        : isMobileNormal
            ? 270.0 // Slightly smaller on mobile
            : 300.0; // Standard width on larger screens
    final cardheight = isMobileSmall
        ? screenWidth // Full width minus padding on very small screens
        : isMobileNormal
            ? 130.0 // Slightly smaller on mobile
            : 130.0; // Standard width on larger screens
    final imageHeight = isMobileSmall
        ? 90.0 // More compact on small screens
        : isTop
            ? 130.0
            : 140.0;
    final imageWidth = isMobileSmall
        ? 80.0 // More compact on small screens
        : isTop
            ? 140.0
            : 120.0;
    final movement = movementOffset;

    // Get outline color based on rank
    Color outlineColor;
    switch (rank) {
      case 1:
        outlineColor = const Color(0xFFD7A24A); // Gold
        break;
      case 2:
        outlineColor = const Color(0xFFB8C0C8); // Silver
        break;
      case 3:
        outlineColor = const Color(0xFFB07A49); // Bronze
        break;
      default:
        outlineColor = Colors.transparent;
    }

    return Container(
      width: cardWidth,
      height: cardheight,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        color: Theme.of(context).colorScheme.surface,
        border: rank <= 3
            ? Border.all(
                color: outlineColor,
                width: 2.5,
              )
            : null,
        boxShadow: [
          BoxShadow(
            color: rank <= 3
                ? outlineColor.withOpacity(0.15)
                : Colors.black.withOpacity(0.06),
            blurRadius: rank <= 3 ? 12 : 10,
            offset: const Offset(0, 4),
          )
        ],
      ),
      child: Stack(
        children: [
          if (rank <= 3)
            Positioned(
              top: 20,
              left: 8,
              child: _MedalBadge(rank: rank),
            ),
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(isTop ? 12 : 12),
                    bottomLeft: Radius.circular(isTop ? 12 : 12)),
                child: photo.isNotEmpty
                    ? Image.network(photo,
                        width: imageWidth,
                        height: imageHeight,
                        fit: BoxFit.cover)
                    : Container(
                        width: imageWidth,
                        height: imageHeight,
                        color: Theme.of(context).colorScheme.surfaceVariant,
                        child: Center(
                          child: Text(_initials(name),
                              style: Theme.of(context)
                                  .textTheme
                                  .headlineMedium
                                  ?.copyWith(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurface)),
                        ),
                      ),
              ),
              Flexible(
                child: Padding(
                  padding: EdgeInsets.symmetric(
                      vertical: isMobileSmall ? 5.0 : 8.0,
                      horizontal: isMobileSmall ? 5.0 : 8.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Store Name
                      Row(
                        children: [
                          Expanded(
                            child: Text(name,
                                style: Theme.of(context)
                                    .textTheme
                                    .titleMedium
                                    ?.copyWith(
                                        fontWeight: FontWeight.w800,
                                        fontSize: isMobileSmall ? 13 : 15),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis),
                          ),
                          const SizedBox(width: 6),
                          Column(
                            children: [
                              Container(
                                padding: EdgeInsets.symmetric(
                                    horizontal: isMobileSmall ? 7 : 9,
                                    vertical: isMobileSmall ? 4 : 5),
                                decoration: BoxDecoration(
                                  color: isTop
                                      ? Theme.of(context).colorScheme.primary
                                      : Theme.of(context)
                                          .colorScheme
                                          .surfaceVariant,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text('#$rank',
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelSmall
                                        ?.copyWith(
                                            fontWeight: FontWeight.bold,
                                            fontSize: isMobileSmall ? 11 : 12,
                                            color: isTop
                                                ? Theme.of(context)
                                                    .colorScheme
                                                    .onPrimary
                                                : null)),
                              ),
                              Text(
                                  'Score: ${rankingScore > 0 ? rankingScore.toStringAsFixed(2) : ''}',
                                  style: Theme.of(context)
                                      .textTheme
                                      .labelSmall
                                      ?.copyWith(
                                          color: Theme.of(context)
                                              .colorScheme
                                              .onSurface
                                              .withOpacity(0.6),
                                          fontWeight: FontWeight.w600,
                                          fontSize: 9)),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      // Category
                      if (category != null && category.toString().isNotEmpty)
                        Text(category.toString(),
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(
                                    color:
                                        Theme.of(context).colorScheme.primary,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 10),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis),
                      const SizedBox(height: 4),
                      // Rating & Price
                      Row(
                        children: [
                          Icon(Icons.star,
                              color: Colors.amber[700],
                              size: isMobileSmall ? 12 : 13),
                          const SizedBox(width: 3),
                          Text(rating.toStringAsFixed(1),
                              style: Theme.of(context)
                                  .textTheme
                                  .labelMedium
                                  ?.copyWith(
                                      fontSize: isMobileSmall ? 11 : 12,
                                      fontWeight: FontWeight.w800)),
                          const SizedBox(width: 8),
                          if (movement.abs() > 0.01)
                            AnimatedOpacity(
                              duration: const Duration(milliseconds: 250),
                              opacity: movement.abs() > 0.01 ? 1.0 : 0.0,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 5, vertical: 2),
                                decoration: BoxDecoration(
                                  color: movement > 0
                                      ? Colors.green.withOpacity(0.15)
                                      : Colors.red.withOpacity(0.15),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                        movement > 0
                                            ? Icons.arrow_upward
                                            : Icons.arrow_downward,
                                        size: 8,
                                        color: movement > 0
                                            ? Colors.greenAccent[400]
                                            : Colors.redAccent[200]),
                                    const SizedBox(width: 1),
                                    Text(movement > 0 ? 'U' : 'D',
                                        style: Theme.of(context)
                                            .textTheme
                                            .labelSmall
                                            ?.copyWith(
                                                fontSize: 8,
                                                color: movement > 0
                                                    ? Colors.greenAccent[400]
                                                    : Colors.redAccent[200],
                                                fontWeight: FontWeight.w700)),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CompactRankRowMap extends StatelessWidget {
  final int rank;
  final Map<String, dynamic> rankData;

  const _CompactRankRowMap({
    required this.rank,
    required this.rankData,
  });

  @override
  Widget build(BuildContext context) {
    final name = _readableNameFrom(rankData);
    final rating = rankData['averageRating'] ?? 0.0;
    final rankingScore = (rankData['rankingScore'] as num?)?.toDouble() ?? 0.0;
    final address =
        (rankData['address'] ?? rankData['storeAddress'] ?? '').toString();

    return Row(
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceVariant,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Center(
            child: Text('#$rank',
                style: Theme.of(context)
                    .textTheme
                    .labelLarge
                    ?.copyWith(fontWeight: FontWeight.bold)),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(name,
                  style: Theme.of(context)
                      .textTheme
                      .titleSmall
                      ?.copyWith(fontWeight: FontWeight.w200, fontSize: 13),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis),
              const SizedBox(height: 4),
              Row(
                children: [
                  Icon(Icons.star, color: Colors.amber[700], size: 14),
                  const SizedBox(width: 4),
                  Text(rating.toStringAsFixed(1),
                      style: Theme.of(context)
                          .textTheme
                          .bodySmall
                          ?.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(width: 12),
                  if (address.toString().isNotEmpty)
                    Flexible(
                      child: Text(address.toString(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurface
                                      .withOpacity(0.7))),
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Text(rankingScore > 0 ? rankingScore.toStringAsFixed(2) : '',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurface.withOpacity(0.7),
                fontWeight: FontWeight.w700)),
      ],
    );
  }
}

class _MovingWrapper extends StatelessWidget {
  final double offset;
  final Widget child;
  const _MovingWrapper({required this.offset, required this.child});

  @override
  Widget build(BuildContext context) {
    final fraction = (offset.clamp(-3.0, 3.0) * 0.20).toDouble();
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: fraction, end: 0.0),
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
      builder: (context, value, childWidget) {
        return FractionalTranslation(
          translation: Offset(value, 0),
          child: childWidget,
        );
      },
      child: child,
    );
  }
}

class _MedalBadge extends StatelessWidget {
  final int rank;
  const _MedalBadge({required this.rank});

  @override
  Widget build(BuildContext context) {
    Color primary;
    String label;
    switch (rank) {
      case 1:
        primary = const Color(0xFFD7A24A);
        label = 'Gold Store';
        break;
      case 2:
        primary = const Color(0xFFB8C0C8);
        label = 'Silver Store';
        break;
      default:
        primary = const Color(0xFFB07A49);
        label = 'Bronze Store';
    }

    final bg = primary.withOpacity(0.08);
    final border = primary.withOpacity(0.28);

    return Tooltip(
      message: label,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: border, width: 1.0),
          boxShadow: rank == 1
              ? [
                  BoxShadow(
                      color: primary.withOpacity(0.12),
                      blurRadius: 10,
                      spreadRadius: 1)
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: primary, shape: BoxShape.circle),
            ),
            const SizedBox(width: 8),
            Text(
              rank == 1
                  ? 'Gold'
                  : rank == 2
                      ? 'Silver'
                      : 'Bronze',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: Theme.of(context).colorScheme.onSurface),
            ),
          ],
        ),
      ),
    );
  }
}

// Helper for Math.min
class Math {
  static int min(int a, int b) => a < b ? a : b;
}
