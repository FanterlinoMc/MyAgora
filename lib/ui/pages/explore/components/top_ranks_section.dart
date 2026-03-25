import 'dart:async';

import 'package:myagoraz/systems/providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../helpers/media_url_resolver.dart';
import '../../../../l10n/app_localizations.dart';
import '../discover_top_ranks_provider.dart';
import '../../../../providers/realtime_ranking_providers.dart';

// Small helpers for display name and initials when top_ranks lacks store fields
String _readableNameFrom(Map<String, dynamic> data) {
  final raw = (data['business_name'] ??
          data['businessName'] ??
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
    // Use the real-time ranking stream which calculates scores on the fly
    final validCategory = category ?? 'All';
    final rankingsAsync = ref.watch(rankingStreamProvider(validCategory));
    final theme = Theme.of(context);
    final isSmallScreen = MediaQuery.of(context).size.width < 600;
    final l = AppLocalizations.of(context)!;

    return rankingsAsync.when(
      data: (rankedStores) {
        if (rankedStores.isEmpty) {
          return Padding(
            padding: const EdgeInsets.all(5.0),
            child: Center(
              child: Text(l.noRankingsAvailable,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context)
                          .colorScheme
                          .onSurface
                          .withOpacity(0.5))),
            ),
          );
        }

        // Convert domain objects to maps for the existing UI widgets
        final ranks = rankedStores.map((s) => s.toMap()).toList();

        WidgetsBinding.instance.addPostFrameCallback((_) {
          final newScores = <String, double>{};
          final newIndices = <String, int>{};
          bool anyChanges = false;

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
              anyChanges = true;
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
              anyChanges = true;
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

          if (anyChanges && mounted) {
            setState(() {});
          }
        });

        final top3 = ranks.take(3).toList();
        final rest = ranks.skip(3).toList();

        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Text(l.agoraRatings,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            letterSpacing: -0.2,
                          )),
                      const SizedBox(width: 8),
                      // Discrete status indicator
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: theme.colorScheme.primary,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ],
                  ),
                  TextButton(
                    onPressed: () {},
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      visualDensity: VisualDensity.compact,
                    ),
                    child: Text(l.viewAll,
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.bold,
                        )),
                  ),
                ],
              ),
            ),
            // Top 3 featured
            SizedBox(
              height: isSmallScreen ? 140 : 160,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                itemBuilder: (context, index) {
                  final rank = top3[index];
                  final id = (rank['id'] ?? rank['storeId'] ?? rank.hashCode)
                      .toString();
                  return _MovingWrapper(
                    offset: _moveOffsets[id] ?? 0.0,
                    child: _FeaturedCard(
                      key: ValueKey(id),
                      rankData: rank,
                      rank: index + 1,
                    ),
                  );
                },
                separatorBuilder: (_, __) => const SizedBox(width: 12),
                itemCount: top3.length,
              ),
            ),
            const SizedBox(height: 8),
          ],
        );
      },
      loading: () => const SizedBox(
        height: 180,
        child: Center(child: CircularProgressIndicator.adaptive()),
      ),
      error: (err, st) => const SizedBox.shrink(),
    );
  }
}

class _FeaturedCard extends StatelessWidget {
  final Map<String, dynamic> rankData;
  final int rank;

  const _FeaturedCard({
    super.key,
    required this.rankData,
    required this.rank,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isSmallScreen = MediaQuery.of(context).size.width < 600;

    final name = _readableNameFrom(rankData);
    final rankingScore = (rankData['rankingScore'] as num?)?.toDouble() ?? 0.0;
    final photo = resolveMediaUrl(
      rankData['photo_url'] ??
          rankData['photoUrl'] ??
          rankData['profilePhoto'] ??
          rankData['logo'] ??
          '',
      bucketCandidates: storeImageBuckets,
    );
    final category = rankData['category'];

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

    return GestureDetector(
      onTap: () {
        final storeId = (rankData['owner_id'] ??
                rankData['ownerId'] ??
                rankData['id'] ??
                rankData['storeId'] ??
                '')
            .toString();
        if (storeId.isNotEmpty) {
          context.pushNamed(
            'profile_direct',
            pathParameters: {'userId': storeId},
          );
        }
      },
      child: Container(
        width: isSmallScreen ? 200 : 260,
        decoration: BoxDecoration(
          color: colorScheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: outlineColor.withOpacity(0.5), width: 2),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            Row(
              children: [
                // Square image
                if (photo.isNotEmpty)
                  Image.network(
                    photo,
                    width: isSmallScreen ? 80 : 100,
                    height: double.infinity,
                    fit: BoxFit.cover,
                  )
                else
                  Container(
                    width: isSmallScreen ? 80 : 100,
                    color: colorScheme.surfaceVariant,
                    child: Center(
                      child: Text(
                        _initials(name),
                        style: theme.textTheme.headlineSmall,
                      ),
                    ),
                  ),
                // Content
                Expanded(
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          name,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        if (category != null)
                          Text(
                            category.toString(),
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: colorScheme.primary,
                              fontSize: 10,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Icon(Icons.trending_up,
                                color: theme.colorScheme.primary, size: 16),
                            const SizedBox(width: 4),
                            Text(
                              rankingScore.toStringAsFixed(1),
                              style: theme.textTheme.labelMedium?.copyWith(
                                fontWeight: FontWeight.bold,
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
            // Rank Badge
            Positioned(
              top: 4,
              right: 4,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: outlineColor,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  '#$rank',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 10,
                  ),
                ),
              ),
            ),
          ],
        ),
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
    final rating = rankData['rating'] ?? rankData['averageRating'] ?? 0.0;
    final rankingScore = (rankData['rankingScore'] as num?)?.toDouble() ?? 0.0;
    final address =
        (rankData['address'] ?? rankData['storeAddress'] ?? '').toString();

    return InkWell(
      onTap: () {
        final storeId = (rankData['owner_id'] ??
                rankData['ownerId'] ??
                rankData['id'] ??
                rankData['storeId'] ??
                '')
            .toString();
        if (storeId.isNotEmpty) {
          context.pushNamed(
            'profile_direct',
            pathParameters: {'userId': storeId},
          );
        }
      },
      child: Row(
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
                  color:
                      Theme.of(context).colorScheme.onSurface.withOpacity(0.7),
                  fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}

class _MovingWrapper extends StatelessWidget {
  final double offset;
  final Widget child;
  const _MovingWrapper({required this.offset, required this.child});

  @override
  Widget build(BuildContext context) {
    // 1.05 approximates "100% width + gap" for standard cards
    final fraction = (offset.clamp(-3.0, 3.0) * 1.05).toDouble();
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
