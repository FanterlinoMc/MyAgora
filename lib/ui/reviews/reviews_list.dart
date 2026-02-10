import 'package:Myagoraz/Widgets/card.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../Models/review.dart';
import '../../providers/review_providers.dart';
// Removed: top_stores_provider.dart (undefined file)
import 'store_reviews_overview.dart';

class ReviewsListPage extends ConsumerStatefulWidget {
  final String storeId;
  const ReviewsListPage({super.key, required this.storeId});

  @override
  ConsumerState<ReviewsListPage> createState() => _ReviewsListPageState();
}

class _ReviewsListPageState extends ConsumerState<ReviewsListPage> {
  String sort = 'best';
  String? filterStar;

  @override
  Widget build(BuildContext context) {
    final reviewsAsync = ref.watch(storeReviewsProvider(widget.storeId));

    return reviewsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => Center(child: Text('Error: $err')),
      data: (reviewsRaw) {
        // Apply client-side sorting and filtering for star
        Iterable<Review> filtered = reviewsRaw;
        if (filterStar != null) {
          filtered =
              filtered.where((r) => r.rating == int.tryParse(filterStar!));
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
            SliverToBoxAdapter(
              child: StoreReviewsOverview(
                storeId: widget.storeId,
                onBarTap: _applyFilterByStar,
              ),
            ),
            SliverToBoxAdapter(child: _buildFilters()),
            if (reviewsL.isEmpty)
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
    );
  }

  Widget _buildFilters() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _SortChip(
                  label: 'Best',
                  isSelected: sort == 'best',
                  onSelected: () => setState(() => sort = 'best'),
                ),
                const SizedBox(width: 8),
                _SortChip(
                  label: 'Helpful',
                  isSelected: sort == 'helpful',
                  onSelected: () => setState(() => sort = 'helpful'),
                ),
                const SizedBox(width: 8),
                _SortChip(
                  label: 'Newest',
                  isSelected: sort == 'newest',
                  onSelected: () => setState(() => sort = 'newest'),
                ),
                const SizedBox(width: 8),
                _SortChip(
                  label: 'Lowest',
                  isSelected: sort == 'lowest',
                  onSelected: () => setState(() => sort = 'lowest'),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  void _applyFilterByStar(int star) {
    setState(() {
      if (filterStar == star.toString()) {
        filterStar = null;
      } else {
        filterStar = star.toString();
      }
    });
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.rate_review_outlined,
              size: 64, color: Colors.grey.shade300),
          const SizedBox(height: 16),
          Text(
            'No reviews found',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: Colors.grey.shade400,
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 8),
          if (filterStar != null)
            TextButton.icon(
              onPressed: () => setState(() => filterStar = null),
              icon: const Icon(Icons.close, size: 16),
              label: Text('Clear $filterStar star filter'),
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
            ? theme.colorScheme.onSurface
            : theme.colorScheme.onSurface.withOpacity(0.7),
        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
        fontSize: 13,
      ),
      backgroundColor: isSelected
          ? theme.colorScheme.onSurface.withOpacity(0.05)
          : Colors.transparent,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(25),
        side: BorderSide(
          color: isSelected
              ? theme.colorScheme.onSurface.withOpacity(0.4)
              : theme.colorScheme.outline.withOpacity(0.08),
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

    return reactionsAsync.maybeWhen(
      orElse: () => const SizedBox.shrink(),
      data: (backendReactions) {
        final Map<String, int> counts = {'helpful': 0, 'love': 0, 'funny': 0};
        String? backendMyType;
        final user = FirebaseAuth.instance.currentUser;

        for (final r in backendReactions) {
          counts[r.type] = (counts[r.type] ?? 0) + 1;
          if (user != null && r.userId == user.uid) backendMyType = r.type;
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
            borderRadius: BorderRadius.circular(20),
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
                                : 'User',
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
                                      ? const Color(0xFF64B5F6)
                                      : Colors.grey.shade300,
                                  size: 16,
                                );
                              }),
                              const SizedBox(width: 8),
                              Text(
                                '${widget.review.createdAt.day}/${widget.review.createdAt.month}/${widget.review.createdAt.year}',
                                style: const TextStyle(
                                    color: Colors.grey, fontSize: 11),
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
                const Divider(height: 1, thickness: 0.5),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _ReactionButton(
                      icon: Icons.lightbulb_outline,
                      activeIcon: Icons.lightbulb,
                      label: 'Helpful',
                      count: effectiveCounts['helpful'] ?? 0,
                      isActive: effectiveMyType == 'helpful',
                      onTap: () => _toggleReaction('helpful', backendMyType),
                    ),
                    const SizedBox(width: 24),
                    _ReactionButton(
                      icon: Icons.favorite_border_rounded,
                      activeIcon: Icons.favorite_rounded,
                      label: 'Love',
                      count: effectiveCounts['love'] ?? 0,
                      isActive: effectiveMyType == 'love',
                      onTap: () => _toggleReaction('love', backendMyType),
                    ),
                    const SizedBox(width: 24),
                    _ReactionButton(
                      icon: Icons.sentiment_satisfied_alt_outlined,
                      activeIcon: Icons.sentiment_satisfied_alt_rounded,
                      label: 'Funny',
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
        color: Colors.grey.shade100,
        shape: BoxShape.circle,
        image: hasUrl
            ? DecorationImage(
                image: NetworkImage(url),
                fit: BoxFit.cover,
              )
            : null,
      ),
      child: !hasUrl
          ? Icon(Icons.person, size: 24, color: Colors.grey.shade400)
          : null,
    );
  }

  Future<void> _toggleReaction(String type, String? backendMyType) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final currentDesired = _optimisticType ?? backendMyType;
    final String nextDesired = currentDesired == type ? 'none' : type;

    setState(() {
      _optimisticType = nextDesired;
    });

    try {
      final repo = ref.read(reviewRepositoryProvider);
      if (backendMyType != null) {
        await repo.removeReaction(widget.storeId, widget.review.id, user.uid);
      }
      if (nextDesired != 'none') {
        await repo.addReaction(
            widget.storeId, widget.review.id, user.uid, nextDesired);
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
    const activeColor = Color(0xFF64B5F6);
    final inactiveColor = Colors.grey.shade600;

    return InkWell(
      onTap: () {
        HapticFeedback.lightImpact();
        onTap();
      },
      borderRadius: BorderRadius.circular(20),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
        decoration: BoxDecoration(
          color: isActive ? activeColor : Colors.grey.withOpacity(0.08),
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
                  fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
