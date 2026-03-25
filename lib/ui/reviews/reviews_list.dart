import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:myagoraz/Models/review.dart';
import 'package:myagoraz/Models/store.dart';
import 'package:myagoraz/helpers/streams_providers.dart';
import 'package:myagoraz/providers/review_providers.dart';
import 'package:myagoraz/providers/supabase_auth_providers.dart';
import 'package:myagoraz/services/supabase/supabase_client.dart';
import 'package:myagoraz/ui/Notification/realtime_ranking_list.dart';
import 'package:myagoraz/ui/reviews/store_reviews_overview.dart';

import '../../l10n/app_localizations.dart';

class ReviewsListPage extends ConsumerStatefulWidget {
  final String storeId;
  const ReviewsListPage({super.key, required this.storeId});

  @override
  ConsumerState<ReviewsListPage> createState() => _ReviewsListPageState();
}

class _ReviewsListPageState extends ConsumerState<ReviewsListPage> {
  @override
  Widget build(BuildContext context) {
    final reviewsAsync = ref.watch(storeReviewsProvider(widget.storeId));
    final storeAsync = ref.watch(selectedStoreStream(widget.storeId));
    final sort = ref.watch(reviewSortProvider(widget.storeId));
    final filterStar = ref.watch(reviewStarFilterProvider(widget.storeId));
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final l = AppLocalizations.of(context)!;

    return Scaffold(
      backgroundColor: cs.surface,
      body: reviewsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text('${l.errorPrefix}$err')),
        data: (reviewsRaw) {
          // Apply client-side sorting and filtering for star
          Iterable<Review> filtered = reviewsRaw;
          if (filterStar != null) {
            filtered = filtered.where((r) => r.rating == filterStar);
          }

          final reviewsL = filtered.toList();

          // Sorting logic
          if (sort == 'best') {
            reviewsL.sort((a, b) => b.rating.compareTo(a.rating));
          } else if (sort == 'helpful') {
            reviewsL.sort((a, b) => b.helpfulCount.compareTo(a.helpfulCount));
          } else if (sort == 'newest') {
            reviewsL.sort((a, b) => b.createdAt.compareTo(a.createdAt));
          } else if (sort == 'lowest') {
            reviewsL.sort((a, b) => a.rating.compareTo(b.rating));
          }

          return CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              // Use a premium App Bar or stick with the scroll-based overview
              SliverToBoxAdapter(
                child: StoreReviewsOverview(
                  storeId: widget.storeId,
                  onBarTap: _applyFilterByStar,
                ),
              ),

              // Ranking Table Section
              storeAsync.when(
                data: (store) {
                  if (store == null || store.categories.isEmpty) {
                    return const SliverToBoxAdapter(child: SizedBox.shrink());
                  }
                  return SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                      child: Container(
                        decoration: BoxDecoration(
                          color: cs.surfaceContainerHighest.withOpacity(0.32),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: cs.outline.withOpacity(0.1),
                          ),
                        ),
                        child: RealtimeRankingList(
                          category: store.categories.split(',').first.trim(),
                          limit: 3, // Show top 3 in the reviews page context
                          showTop3Highlight: false,
                        ),
                      ),
                    ),
                  );
                },
                loading: () =>
                    const SliverToBoxAdapter(child: SizedBox.shrink()),
                error: (_, __) =>
                    const SliverToBoxAdapter(child: SizedBox.shrink()),
              ),

              SliverToBoxAdapter(child: _buildFilters()),

              if (reviewsRaw.isEmpty)
                const SliverToBoxAdapter(child: SizedBox.shrink())
              else if (reviewsL.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: _buildEmptyState(),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.only(bottom: 24),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) => ReviewCard(
                        review: reviewsL[index],
                        storeId: widget.storeId,
                      ),
                      childCount: reviewsL.length,
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildFilters() {
    final sort = ref.watch(reviewSortProvider(widget.storeId));
    final filterStar = ref.watch(reviewStarFilterProvider(widget.storeId));
    final l = AppLocalizations.of(context)!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (filterStar != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: FilledButton.tonalIcon(
              onPressed: () => ref
                  .read(reviewStarFilterProvider(widget.storeId).notifier)
                  .state = null,
              icon: const Icon(Icons.filter_alt_off_rounded, size: 18),
              label: Text(l.showingStarReviews(filterStar)),
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, 40),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _SortChip(
                  label: l.best,
                  isSelected: sort == 'best',
                  onSelected: () => ref
                      .read(reviewSortProvider(widget.storeId).notifier)
                      .state = 'best',
                ),
                const SizedBox(width: 8),
                _SortChip(
                  label: l.helpful,
                  isSelected: sort == 'helpful',
                  onSelected: () => ref
                      .read(reviewSortProvider(widget.storeId).notifier)
                      .state = 'helpful',
                ),
                const SizedBox(width: 8),
                _SortChip(
                  label: l.newest,
                  isSelected: sort == 'newest',
                  onSelected: () => ref
                      .read(reviewSortProvider(widget.storeId).notifier)
                      .state = 'newest',
                ),
                const SizedBox(width: 8),
                _SortChip(
                  label: l.lowest,
                  isSelected: sort == 'lowest',
                  onSelected: () => ref
                      .read(reviewSortProvider(widget.storeId).notifier)
                      .state = 'lowest',
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  void _applyFilterByStar(int star) {
    final notifier =
        ref.read(reviewStarFilterProvider(widget.storeId).notifier);
    notifier.state = notifier.state == star ? null : star;
  }

  Widget _buildEmptyState() {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final filterStar = ref.watch(reviewStarFilterProvider(widget.storeId));
    final l = AppLocalizations.of(context)!;
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 88,
            height: 88,
            decoration: BoxDecoration(
              color: cs.primary.withOpacity(0.12),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Icon(
              Icons.rate_review_outlined,
              size: 40,
              color: cs.primary,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            l.noReviewsFound,
            style: theme.textTheme.titleLarge?.copyWith(
                  color: cs.onSurface,
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 8),
          if (filterStar != null)
            TextButton.icon(
              onPressed: () => ref
                  .read(reviewStarFilterProvider(widget.storeId).notifier)
                  .state = null,
              icon: const Icon(Icons.close, size: 16),
              label: Text(l.clearStarFilter(filterStar)),
            ),
        ],
      ),
    );
  }
}

class _SortChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onSelected;

  const _SortChip({
    required this.label,
    required this.isSelected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return ActionChip(
      onPressed: onSelected,
      label: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (isSelected) ...[
            const Icon(Icons.check, size: 14),
            const SizedBox(width: 4),
          ],
          Text(label),
        ],
      ),
      labelStyle: TextStyle(
        color: isSelected
            ? cs.onPrimaryContainer
            : cs.onSurface.withOpacity(0.7),
        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
        fontSize: 13,
      ),
      backgroundColor: isSelected
          ? cs.primaryContainer
          : cs.surfaceVariant.withOpacity(0.2),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(25),
        side: BorderSide(
          color: isSelected
              ? cs.primary.withOpacity(0.28)
              : cs.outline.withOpacity(0.12),
        ),
      ),
    );
  }
}

class ReviewCard extends ConsumerStatefulWidget {
  final Review review;
  final String storeId;
  const ReviewCard({super.key, required this.review, required this.storeId});

  @override
  ConsumerState<ReviewCard> createState() => _ReviewCardState();
}

class _ReviewCardState extends ConsumerState<ReviewCard> {
  String? _optimisticType; // 'helpful', 'love', 'funny', 'none', null

  @override
  Widget build(BuildContext context) {
    final reactionsAsync =
        ref.watch(reviewReactionsProvider((widget.storeId, widget.review.id)));
    final l = AppLocalizations.of(context)!;

    return reactionsAsync.maybeWhen(
      orElse: () => const SizedBox.shrink(),
      data: (backendReactions) {
        final Map<String, int> counts = {'helpful': 0, 'love': 0, 'funny': 0};
        String? backendMyType;
        final userId = ref.read(currentUserIdProvider);

        for (final r in backendReactions) {
          counts[r.type] = (counts[r.type] ?? 0) + 1;
          if (userId != null && r.userId == userId) backendMyType = r.type;
        }

        // --- SMOOTH OPTIMISTIC LOGIC ---
        // If we have a pending type that matches backend, we are in sync! Clear it.
        if (_optimisticType != null &&
            _optimisticType == (backendMyType ?? 'none')) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted && _optimisticType != null) {
              setState(() => _optimisticType = null);
            }
          });
        }

        final effectiveMyType = _optimisticType == 'none'
            ? null
            : (_optimisticType ?? backendMyType);
        final effectiveCounts = Map<String, int>.from(counts);

        // Map pending state to visual adjustments if out of sync
        if (_optimisticType != null &&
            _optimisticType != (backendMyType ?? 'none')) {
          if (backendMyType != null) {
            effectiveCounts[backendMyType] =
                (effectiveCounts[backendMyType] ?? 1) - 1;
          }
          if (_optimisticType != 'none') {
            effectiveCounts[_optimisticType!] =
                (effectiveCounts[_optimisticType!] ?? 0) + 1;
          }
        }
        // -------------------------------

        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: Theme.of(context).colorScheme.outline.withOpacity(0.05),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.02),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    _buildAvatar(widget.review.photoUrl),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.review.displayName?.isNotEmpty == true
                                ? widget.review.displayName!
                                : l.user,
                            style: const TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 14),
                          ),
                          const SizedBox(height: 2),
                          Row(
                            children: [
                              ...List.generate(5, (i) {
                                return Icon(
                                  i < widget.review.rating
                                      ? Icons.star_rounded
                                      : Icons.star_outline_rounded,
                                  color: i < widget.review.rating
                                      ? Theme.of(context).colorScheme.primary
                                      : Theme.of(context)
                                          .colorScheme
                                          .outline
                                          .withOpacity(0.4),
                                  size: 16,
                                );
                              }),
                              const SizedBox(width: 8),
                              Text(
                                '${widget.review.createdAt.day}/${widget.review.createdAt.month}/${widget.review.createdAt.year}',
                                style: TextStyle(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurface
                                      .withOpacity(0.55),
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  widget.review.text,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        height: 1.5,
                        color: Theme.of(context)
                            .colorScheme
                            .onSurface
                            .withOpacity(0.8),
                      ),
                ),
                const SizedBox(height: 16),
                Divider(
                  height: 1,
                  thickness: 0.5,
                  color:
                      Theme.of(context).colorScheme.outline.withOpacity(0.16),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _ReactionButton(
                      icon: Icons.lightbulb_outline,
                      activeIcon: Icons.lightbulb,
                      label: l.helpful,
                      count: effectiveCounts['helpful'] ?? 0,
                      isActive: effectiveMyType == 'helpful',
                      onTap: () => _toggleReaction('helpful', backendMyType),
                    ),
                    const SizedBox(width: 24),
                    _ReactionButton(
                      icon: Icons.favorite_border_rounded,
                      activeIcon: Icons.favorite_rounded,
                      label: l.loveReaction,
                      count: effectiveCounts['love'] ?? 0,
                      isActive: effectiveMyType == 'love',
                      onTap: () => _toggleReaction('love', backendMyType),
                    ),
                    const SizedBox(width: 24),
                    _ReactionButton(
                      icon: Icons.sentiment_satisfied_alt_outlined,
                      activeIcon: Icons.sentiment_satisfied_alt_rounded,
                      label: l.funnyReaction,
                      count: effectiveCounts['funny'] ?? 0,
                      isActive: effectiveMyType == 'funny',
                      onTap: () => _toggleReaction('funny', backendMyType),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildAvatar(String? url) {
    final hasUrl = url != null &&
        url.isNotEmpty &&
        (url.startsWith('http') || url.startsWith('https'));

    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        shape: BoxShape.circle,
        image: hasUrl
            ? DecorationImage(
                image: NetworkImage(url),
                fit: BoxFit.cover,
              )
            : null,
      ),
      child: !hasUrl
          ? Icon(
              Icons.person,
              size: 24,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            )
          : null,
    );
  }

  Future<void> _toggleReaction(String type, String? backendMyType) async {
    final userId = ref.read(currentUserIdProvider);
    if (userId == null) return;

    final currentDesired = _optimisticType ?? backendMyType;
    final String nextDesired = currentDesired == type ? 'none' : type;

    setState(() {
      _optimisticType = nextDesired;
    });

    try {
      final repo = ref.read(reviewRepositoryProvider);
      if (backendMyType != null) {
        await repo.removeReaction(widget.storeId, widget.review.id, userId);
      }
      if (nextDesired != 'none') {
        await repo.addReaction(
            widget.storeId, widget.review.id, userId, nextDesired);
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _optimisticType = null;
        });
      }
    }
  }
}

class _ReactionButton extends StatelessWidget {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final int count;
  final bool isActive;
  final VoidCallback onTap;

  const _ReactionButton({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.count,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final activeColor = theme.colorScheme.primary;
    final inactiveColor = theme.colorScheme.onSurface.withOpacity(0.66);

    return Tooltip(
      message: label,
      child: InkWell(
        onTap: () {
          HapticFeedback.lightImpact();
          onTap();
        },
        borderRadius: BorderRadius.circular(20),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
          decoration: BoxDecoration(
            color: isActive
                ? activeColor
                : theme.colorScheme.surfaceContainerHighest.withOpacity(0.45),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                isActive ? activeIcon : icon,
                size: 18,
                color: isActive ? Colors.white : inactiveColor,
              ),
              if (count > 0) ...[
                const SizedBox(width: 8),
                Text(
                  count.toString(),
                  style: TextStyle(
                    fontSize: 13,
                    color: isActive ? Colors.white : inactiveColor,
                    fontWeight:
                        isActive ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
