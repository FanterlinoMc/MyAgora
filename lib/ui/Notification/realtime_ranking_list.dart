import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../config/app_config.dart';
import '../../providers/realtime_ranking_providers.dart';
import '../../providers/review_providers.dart';

/// Soft neon color palette for Gen-Z premium UI
class GenZColors {
  static const Color risingGreen = Color(0xFF3AFF75);
  static const Color fallingRed = Color(0xFFFF5A5F);
  static const Color stableGray = Color(0xFF808080);
  static const Color goldGradientStart = Color(0xFFFFD700);
  static const Color goldGradientEnd = Color(0xFFFFA500);
}

/// Real-time ranking list widget - compact, minimal design with deterministic refresh
class RealtimeRankingList extends ConsumerWidget {
  final String category;
  final int? limit;
  final bool showTop3Highlight;
  final VoidCallback? onStoreTap;

  const RealtimeRankingList({
    super.key,
    required this.category,
    this.limit,
    this.showTop3Highlight = true,
    this.onStoreTap,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Use the diff stream as the primary source so UI always reflects computed diffs
    final diffAsync = ref.watch(rankingDiffStreamProvider(category));
    final refreshState = ref.watch(refreshRankingProvider);
    final isMobile = MediaQuery.of(context).size.width < 600;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Header with status and refresh
        Padding(
          padding: EdgeInsets.symmetric(
            horizontal: isMobile ? 10 : 12,
            vertical: isMobile ? 6 : 8,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Top Rankings',
                      style: TextStyle(
                        fontSize: isMobile ? 14 : 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (refreshState.lastRefreshedAt != null)
                      Text(
                        _formatRefreshTime(refreshState.lastRefreshedAt!),
                        style: TextStyle(
                          fontSize: isMobile ? 8 : 9,
                          color: Colors.grey.shade600,
                        ),
                      ),
                  ],
                ),
              ),
              GestureDetector(
                onTap: refreshState.isRefreshing
                    ? null
                    : () async {
                        // Trigger deterministic refresh
                        await ref
                            .read(refreshRankingProvider.notifier)
                            .requestRefresh(category);

                        if (context.mounted) {
                          final canRefresh =
                              ref.read(refreshRankingProvider).canRefresh();
                          ScaffoldMessenger.of(context).clearSnackBars();
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                refreshState.isRefreshing
                                    ? 'Recalculating ranks…'
                                    : 'Rankings updated',
                              ),
                              duration: Duration(
                                seconds: refreshState.isRefreshing ? 2 : 1,
                              ),
                              backgroundColor: Colors.black87,
                              behavior: SnackBarBehavior.floating,
                              width: 160,
                            ),
                          );
                        }
                      },
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: refreshState.isRefreshing
                      ? SizedBox(
                          width: isMobile ? 16 : 18,
                          height: isMobile ? 16 : 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation(
                              GenZColors.risingGreen,
                            ),
                          ),
                        )
                      : Icon(
                          Icons.refresh,
                          size: isMobile ? 16 : 18,
                          color: GenZColors.risingGreen,
                        ),
                ),
              ),
            ],
          ),
        ),
        // Rankings list with animated transitions driven by diffs
        diffAsync.when(
          data: (diff) {
            final storesToShow = limit != null
                ? diff.currentList.take(limit!).toList()
                : diff.currentList;

            if (storesToShow.isEmpty) {
              return Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  'No ranked stores',
                  style: TextStyle(
                    fontSize: isMobile ? 12 : 13,
                    color: Colors.grey,
                  ),
                ),
              );
            }

            return _AnimatedRankingList(
              stores: storesToShow,
              diff: diff,
              isMobile: isMobile,
              showTop3Highlight: showTop3Highlight,
            );
          },
          loading: () => Padding(
            padding: const EdgeInsets.all(16),
            child: SizedBox(
              height: 20,
              width: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          ),
          error: (e, _) => Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              'Error loading rankings',
              style: const TextStyle(
                fontSize: 11,
                color: Colors.red,
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// Format refresh time for display
  String _formatRefreshTime(DateTime time) {
    final now = DateTime.now();
    final diff = now.difference(time);

    if (diff.inSeconds < 60) {
      return 'Updated just now';
    } else if (diff.inMinutes < 60) {
      return 'Updated ${diff.inMinutes}m ago';
    } else if (diff.inHours < 24) {
      return 'Updated ${diff.inHours}h ago';
    } else {
      return 'Updated ${diff.inDays}d ago';
    }
  }
}

/// Individual ranking item with real-time stats
class _RankingItem extends ConsumerWidget {
  final String storeId;
  final RankedStoreWithMovement store;
  final int rank;
  final bool isTop3;
  final bool isMobile;
  final bool isMoving;
  final PositionSwapEvent? swap;
  final bool showMovementIndicator;

  const _RankingItem({
    required this.storeId,
    required this.store,
    required this.rank,
    required this.isTop3,
    required this.isMobile,
    required this.isMoving,
    this.swap,
    this.showMovementIndicator = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Watch real-time reviews - this triggers updates when reviews change
    final reviewsAsync = ref.watch(storeReviewsProvider(storeId));

    return reviewsAsync.when(
      data: (reviews) {
        // Compute live stats from reviews
        final liveRating = reviews.isEmpty
            ? store.averageRating
            : reviews.map((r) => r.rating).reduce((a, b) => a + b) /
                reviews.length;
        final liveReviews = reviews.length;
        final isGold = rank == 1;

        return Card(
          margin:
              EdgeInsets.symmetric(horizontal: isMobile ? 2 : 3, vertical: 2),
          elevation: isTop3 ? 1 : 0.5,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
            side: isTop3 || isMoving
                ? BorderSide(
                    color: isMoving
                        ? (store.rankDirection == 'up'
                            ? GenZColors.risingGreen.withOpacity(0.4)
                            : GenZColors.fallingRed.withOpacity(0.4))
                        : (isGold
                            ? GenZColors.goldGradientStart.withOpacity(0.3)
                            : Colors.grey.withOpacity(0.2)),
                    width: 0.5,
                  )
                : BorderSide.none,
          ),
          color: isMoving
              ? (store.rankDirection == 'up'
                  ? GenZColors.risingGreen.withOpacity(0.06)
                  : GenZColors.fallingRed.withOpacity(0.06))
              : null,
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: isMobile ? 8 : 10,
              vertical: isMobile ? 6 : 8,
            ),
            child: Row(
              children: [
                // Rank badge
                Container(
                  width: isMobile ? 30 : 34,
                  height: isMobile ? 30 : 34,
                  decoration: BoxDecoration(
                    color: isGold
                        ? GenZColors.goldGradientStart.withOpacity(0.1)
                        : Colors.grey.withOpacity(0.08),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isGold
                          ? GenZColors.goldGradientStart.withOpacity(0.3)
                          : Colors.grey.withOpacity(0.2),
                      width: 0.5,
                    ),
                  ),
                  child: Center(
                    child: Text(
                      isGold ? '👑' : '#$rank',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: isMobile ? 11 : 12,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                // Store photo
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: Container(
                    width: isMobile ? 36 : 40,
                    height: isMobile ? 36 : 40,
                    color: Colors.grey.withOpacity(0.1),
                    child: store.photoUrl != null && store.photoUrl!.isNotEmpty
                        ? Image.network(
                            store.photoUrl!,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Center(
                              child: Icon(
                                Icons.store,
                                size: isMobile ? 18 : 20,
                                color: Colors.grey.shade400,
                              ),
                            ),
                          )
                        : Center(
                            child: Icon(
                              Icons.store,
                              size: isMobile ? 18 : 20,
                              color: Colors.grey.shade400,
                            ),
                          ),
                  ),
                ),
                const SizedBox(width: 10),
                // Store info and live stats
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        store.name,
                        style: TextStyle(
                          fontWeight:
                              isTop3 ? FontWeight.w700 : FontWeight.w600,
                          fontSize: isMobile ? 11 : 12,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Icon(Icons.star,
                              size: isMobile ? 10 : 11, color: Colors.amber),
                          const SizedBox(width: 3),
                          Text(
                            liveRating.toStringAsFixed(1),
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: isMobile ? 9 : 10,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 4, vertical: 1),
                            decoration: BoxDecoration(
                              color: GenZColors.risingGreen.withOpacity(0.12),
                              borderRadius: BorderRadius.circular(3),
                            ),
                            child: Text(
                              '$liveReviews',
                              style: TextStyle(
                                fontSize: isMobile ? 8 : 9,
                                color: GenZColors.risingGreen,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                      // Debug labels (store id, score, updatedAt) when enabled
                      if (AppConfig.enableRankingDebugLabels)
                        Padding(
                          padding: const EdgeInsets.only(top: 4.0),
                          child: Text(
                            '${store.id} · ${store.rankingScore.toStringAsFixed(3)} · ${store.updatedAt?.toIso8601String() ?? 'N/A'}',
                            style: TextStyle(
                              fontSize: isMobile ? 8 : 9,
                              color: Colors.grey.shade500,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                  ),
                ),
                // Movement indicator
                if (showMovementIndicator && swap != null)
                  Padding(
                    padding: const EdgeInsets.only(left: 6),
                    child: _MovementIndicator(
                      swap: swap!,
                      isMobile: isMobile,
                    ),
                  ),
              ],
            ),
          ),
        );
      },
      loading: () => _buildLoadingCard(),
      error: (_, __) => _buildErrorCard(),
    );
  }

  Widget _buildMovementBadge() {
    final isUp = store.rankDirection == 'up';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 2),
      decoration: BoxDecoration(
        color: isUp
            ? GenZColors.risingGreen.withOpacity(0.12)
            : GenZColors.fallingRed.withOpacity(0.12),
        borderRadius: BorderRadius.circular(3),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isUp ? Icons.arrow_upward : Icons.arrow_downward,
            size: 9,
            color: isUp ? GenZColors.risingGreen : GenZColors.fallingRed,
          ),
          const SizedBox(width: 1),
          Text(
            '${store.rankDelta.abs()}',
            style: TextStyle(
              fontSize: 8,
              fontWeight: FontWeight.bold,
              color: isUp ? GenZColors.risingGreen : GenZColors.fallingRed,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingCard() {
    return Card(
      margin: EdgeInsets.symmetric(horizontal: isMobile ? 2 : 3, vertical: 2),
      elevation: 0.5,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: isMobile ? 8 : 10,
          vertical: isMobile ? 6 : 8,
        ),
        child: Row(
          children: [
            Container(
              width: isMobile ? 30 : 34,
              height: isMobile ? 30 : 34,
              decoration: BoxDecoration(
                color: Colors.grey.withOpacity(0.15),
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Container(
                height: 10,
                color: Colors.grey.withOpacity(0.15),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorCard() {
    return Card(
      margin: EdgeInsets.symmetric(horizontal: isMobile ? 2 : 3, vertical: 2),
      elevation: 0.5,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: isMobile ? 8 : 10,
          vertical: isMobile ? 6 : 8,
        ),
        child: Text(
          store.name,
          style: TextStyle(fontSize: isMobile ? 11 : 12),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
    );
  }
}

/// Animated ranking list with true position swaps
class _AnimatedRankingList extends StatefulWidget {
  final List<RankedStoreWithMovement> stores;
  final RankingListDiff diff;
  final bool isMobile;
  final bool showTop3Highlight;

  const _AnimatedRankingList({
    required this.stores,
    required this.diff,
    required this.isMobile,
    required this.showTop3Highlight,
  });

  @override
  State<_AnimatedRankingList> createState() => _AnimatedRankingListState();
}

class _AnimatedRankingListState extends State<_AnimatedRankingList>
    with TickerProviderStateMixin {
  late List<RankedStoreWithMovement> displayList;
  late AnimationController swapAnimationController;
  final Map<String, AnimationController> movementIndicatorControllers = {};
  final Map<String, Animation<Offset>> slideAnimations = {};

  @override
  void initState() {
    super.initState();
    displayList = List.from(widget.stores);
    swapAnimationController = AnimationController(
      duration: const Duration(milliseconds: 350),
      vsync: this,
    );
  }

  @override
  void didUpdateWidget(_AnimatedRankingList oldWidget) {
    super.didUpdateWidget(oldWidget);

    // Check if stores actually changed
    final storesChanged = widget.stores.length != oldWidget.stores.length ||
        (widget.stores.isNotEmpty &&
            widget.stores.first.id !=
                (oldWidget.stores.isNotEmpty ? oldWidget.stores.first.id : ''));

    // Only animate if there are actual swaps or store list changed
    if (widget.diff.hasChanges && storesChanged) {
      // Reset and start the animation
      swapAnimationController.reset();

      // Clear previous animations
      slideAnimations.clear();

      // Perform sequential swaps with animation
      _performSequentialSwaps();

      // Start movement indicator animations
      _startMovementIndicators();

      // Forward the animation to trigger the transition
      swapAnimationController.forward();
    } else if (storesChanged) {
      // Stores changed but no swaps detected, just update display
      displayList = List.from(widget.stores);
      slideAnimations.clear();
    }
  }

  /// Execute position swaps based on diff - compares consecutive stores
  void _performSequentialSwaps() {
    // Start with previous state
    displayList = List.from(widget.diff.previousList.isNotEmpty
        ? widget.diff.previousList
        : widget.stores);

    // Apply swaps sequentially, comparing each store to the next
    for (final swap in widget.diff.swaps.toList()
      ..sort((a, b) {
        // Sort by direction to process upward moves first
        if (a.direction != b.direction) {
          return a.direction == 'up' ? -1 : 1;
        }
        return a.fromIndex.compareTo(b.fromIndex);
      })) {
      _swapAtIndices(swap.fromIndex, swap.toIndex);
    }

    // Update final display to match target state
    displayList = List.from(widget.stores);
  }

  /// Swap items at specific indices with visual effect
  void _swapAtIndices(int fromIndex, int toIndex) {
    if (fromIndex >= 0 &&
        fromIndex < displayList.length &&
        toIndex >= 0 &&
        toIndex < displayList.length) {
      // Create slide animation for this swap
      final storeId = displayList[fromIndex].id;
      final estimatedItemHeight = widget.isMobile ? 60.0 : 70.0;
      final positionDelta = (toIndex - fromIndex).toDouble();

      slideAnimations[storeId] = Tween<Offset>(
        begin: Offset(0.0, -positionDelta * estimatedItemHeight),
        end: const Offset(0.0, 0.0),
      ).animate(
        CurvedAnimation(
          parent: swapAnimationController,
          curve: Curves.easeOut,
        ),
      );

      // Physically swap in the list
      final temp = displayList[fromIndex];
      displayList[fromIndex] = displayList[toIndex];
      displayList[toIndex] = temp;
    }
  }

  /// Start movement indicator animations for moved items
  void _startMovementIndicators() {
    for (final swap in widget.diff.swaps) {
      // Create controller if doesn't exist
      if (!movementIndicatorControllers.containsKey(swap.storeId)) {
        movementIndicatorControllers[swap.storeId] = AnimationController(
          duration: const Duration(milliseconds: 2500),
          vsync: this,
        );
      }

      final controller = movementIndicatorControllers[swap.storeId]!;
      controller.forward(from: 0.0).then((_) {
        // Auto-hide after animation
        if (mounted) {
          setState(() {
            movementIndicatorControllers.remove(swap.storeId);
            controller.dispose();
          });
        }
      });
    }
  }

  @override
  void dispose() {
    swapAnimationController.dispose();
    for (final controller in movementIndicatorControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.symmetric(
        horizontal: widget.isMobile ? 4 : 6,
        vertical: 2,
      ),
      itemCount: displayList.length,
      itemBuilder: (context, index) {
        final store = displayList[index];
        final swap = widget.diff.getSwapForStore(store.id);
        final isMoving = swap != null;

        // Detect if movement indicator should show
        final showMovementIndicator =
            movementIndicatorControllers.containsKey(store.id);

        // Get pre-calculated slide animation or create default
        Offset animationOffset = const Offset(0.0, 0.0);
        if (isMoving && slideAnimations.containsKey(store.id)) {
          // Use pre-calculated animation
          return SlideTransition(
            position: slideAnimations[store.id]!,
            child: _RankingItem(
              storeId: store.id,
              store: store,
              rank: index + 1,
              isTop3: widget.showTop3Highlight && index < 3,
              isMobile: widget.isMobile,
              isMoving: isMoving,
              swap: swap,
              showMovementIndicator: showMovementIndicator,
            ),
          );
        }

        // Calculate offset for items that moved
        if (isMoving) {
          final estimatedItemHeight = widget.isMobile ? 60.0 : 70.0;
          final positionDelta = (swap.toIndex - swap.fromIndex).toDouble();
          animationOffset = Offset(0.0, -positionDelta * estimatedItemHeight);
        }

        return SlideTransition(
          position: Tween<Offset>(
            begin: animationOffset,
            end: const Offset(0.0, 0.0),
          ).animate(
            CurvedAnimation(
                parent: swapAnimationController, curve: Curves.easeOut),
          ),
          child: _RankingItem(
            storeId: store.id,
            store: store,
            rank: index + 1,
            isTop3: widget.showTop3Highlight && index < 3,
            isMobile: widget.isMobile,
            isMoving: isMoving,
            swap: swap,
            showMovementIndicator: showMovementIndicator,
          ),
        );
      },
    );
  }
}

/// Movement indicator that auto-hides after 2.5 seconds
class _MovementIndicator extends StatelessWidget {
  final PositionSwapEvent swap;
  final bool isMobile;

  const _MovementIndicator({
    required this.swap,
    required this.isMobile,
  });

  @override
  Widget build(BuildContext context) {
    final isUp = swap.direction == 'up';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      decoration: BoxDecoration(
        color: isUp
            ? GenZColors.risingGreen.withOpacity(0.15)
            : GenZColors.fallingRed.withOpacity(0.15),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(
          color: isUp
              ? GenZColors.risingGreen.withOpacity(0.3)
              : GenZColors.fallingRed.withOpacity(0.3),
          width: 0.5,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isUp ? Icons.arrow_upward : Icons.arrow_downward,
            size: isMobile ? 10 : 11,
            color: isUp ? GenZColors.risingGreen : GenZColors.fallingRed,
          ),
          const SizedBox(width: 2),
          Text(
            '+${swap.steps}',
            style: TextStyle(
              fontSize: isMobile ? 8 : 9,
              fontWeight: FontWeight.bold,
              color: isUp ? GenZColors.risingGreen : GenZColors.fallingRed,
            ),
          ),
        ],
      ),
    );
  }
}
