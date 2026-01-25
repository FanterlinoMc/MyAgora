import 'package:Myagoraz/Widgets/card.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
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
  final Map<String, Review> _optimisticReviews = {};
  final Map<String, Map<String, int>> _optimisticReactionDeltas = {};
  final Map<String, String?> _optimisticMyReaction = {};

  @override
  Widget build(BuildContext context) {
    final reviewsRaw =
        ref.watch(storeReviewsProvider(widget.storeId)).value ?? [];
    // apply client-side sorting
    final reviews = List.of(reviewsRaw);
    if (sort == 'best') {
      reviews.sort((a, b) => b.rating.compareTo(a.rating));
    } else if (sort == 'helpful') {
      reviews.sort((a, b) => b.helpfulCount.compareTo(a.helpfulCount));
    } else if (sort == 'newest') {
      reviews.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    } else if (sort == 'lowest') {
      reviews.sort((a, b) => a.rating.compareTo(b.rating));
    }

    // Empty state
    if (reviews.isEmpty) {
      return Center(
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(Icons.rate_review, size: 64, color: Colors.grey.shade300),
          const SizedBox(height: 16),
          Text('No reviews yet',
              style: Theme.of(context)
                  .textTheme
                  .titleLarge!
                  .copyWith(fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Text('Be the first to share your experience',
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium!
                  .copyWith(color: Colors.grey.shade600))
        ]),
      );
    }

    return CustomScrollView(slivers: [
      SliverToBoxAdapter(
          child: StoreReviewsOverview(
              storeId: widget.storeId, onBarTap: (s) => _applyFilterByStar(s))),
      SliverToBoxAdapter(child: _buildSortTabs()),
      SliverList(
        delegate: SliverChildBuilderDelegate((context, index) {
          final r = reviews[index];
          final displayed = _optimisticReviews[r.id] ?? r;

          return Consumer(builder: (context, ref, _) {
            final reactionsAsync = ref
                .watch(reviewReactionsProvider((widget.storeId, displayed.id)));
            final backendList = reactionsAsync.maybeWhen(
                data: (d) => d, orElse: () => <dynamic>[]);
            final Map<String, int> counts = {
              'helpful': 0,
              'love': 0,
              'angry': 0,
              'confusing': 0,
            };
            String? myType;
            for (final rep in backendList) {
              counts[rep.type] = (counts[rep.type] ?? 0) + 1;
              final user = FirebaseAuth.instance.currentUser;
              if (user != null && rep.userId == user.uid) myType = rep.type;
            }

            // apply optimistic deltas per-review
            final localDeltas = _optimisticReactionDeltas[displayed.id] ?? {};
            final effectiveCounts = Map<String, int>.from(counts);
            localDeltas.forEach((k, v) {
              effectiveCounts[k] = (effectiveCounts[k] ?? 0) + v;
              if (effectiveCounts[k]! < 0) effectiveCounts[k] = 0;
            });

            return Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8),
              child: CloudCard(
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              CircleAvatar(
                                radius: 20,
                                backgroundColor: Colors.grey.shade200,
                                backgroundImage: (displayed.photoUrl != null &&
                                        displayed.photoUrl!.isNotEmpty)
                                    ? NetworkImage(displayed.photoUrl!)
                                    : null,
                                child: (displayed.photoUrl == null ||
                                        displayed.photoUrl!.isEmpty)
                                    ? Icon(Icons.person,
                                        color: Colors.grey.shade600)
                                    : null,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Expanded(
                                          child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                    displayed.displayName ??
                                                        displayed.userId ??
                                                        'Anonymous',
                                                    style: Theme.of(context)
                                                        .textTheme
                                                        .titleMedium!
                                                        .copyWith(
                                                            fontWeight:
                                                                FontWeight
                                                                    .w700),
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis),
                                              ]),
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          '${displayed.createdAt.month}/${displayed.createdAt.day}/${displayed.createdAt.year}',
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodySmall!
                                              .copyWith(color: Colors.grey),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    Row(
                                        children: List.generate(5, (i) {
                                      return Icon(
                                        i < displayed.rating
                                            ? Icons.star
                                            : Icons.star_border,
                                        color: i < displayed.rating
                                            ? Colors.red
                                            : Colors.grey.shade300,
                                        size: 16,
                                      );
                                    })),
                                  ],
                                ),
                              ),
                            ]),
                        const SizedBox(height: 12),
                        Text(displayed.text ?? '',
                            style: Theme.of(context).textTheme.bodyMedium,
                            maxLines: 4,
                            overflow: TextOverflow.ellipsis),
                        const SizedBox(height: 12),
                        Divider(height: 1, color: Colors.grey.shade200),
                        const SizedBox(height: 8),
                        Wrap(spacing: 12, runSpacing: 8, children: [
                          _reactionButton(
                              icon: Icons.lightbulb_outline,
                              label: 'Helpful',
                              count: effectiveCounts['helpful'] ?? 0,
                              onTap: () =>
                                  _onReact(ref, displayed, 'helpful', myType)),
                          _reactionButton(
                              icon: Icons.favorite_border,
                              label: 'Love',
                              count: effectiveCounts['love'] ?? 0,
                              onTap: () =>
                                  _onReact(ref, displayed, 'love', myType)),
                          _reactionButton(
                              icon: Icons.sentiment_dissatisfied,
                              label: 'Oh no',
                              count: effectiveCounts['confusing'] ?? 0,
                              onTap: () => _onReact(
                                  ref, displayed, 'confusing', myType)),
                        ])
                      ]),
                ),
              ),
            );
          });
        }, childCount: reviews.length),
      )
    ]);
  }

  Widget _buildSortTabs() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12.0, horizontal: 12),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(children: [
          SegmentedButton<String>(
            segments: const <ButtonSegment<String>>[
              ButtonSegment<String>(value: 'best', label: Text('Best')),
              ButtonSegment<String>(value: 'helpful', label: Text('Helpful')),
              ButtonSegment<String>(value: 'newest', label: Text('Newest')),
              ButtonSegment<String>(value: 'lowest', label: Text('Lowest')),
            ],
            selected: <String>{sort},
            onSelectionChanged: (Set<String> newSelection) {
              setState(() => sort = newSelection.first);
            },
          )
        ]),
      ),
    );
  }

  Widget _tab(String label, String unusedKey) {
    // Deprecated: use SegmentedButton instead
    return const SizedBox.shrink();
  }

  void _applyFilterByStar(int star) {
    // UI-only: visual filter state (not touching providers)
    // Could pass to provider in the future
    ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Filter by $star stars (UI-only)')));
  }

  void _onHelpful(Review r) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Sign in to mark helpful')));
      return;
    }
    // optimistic update: increment locally and revert on failure
    final prev = _optimisticReviews[r.id] ?? r;
    final optimistic = prev.copyWith(helpfulCount: prev.helpfulCount + 1);
    setState(() => _optimisticReviews[r.id] = optimistic);
    ref
        .read(reviewActionProvider.notifier)
        .likeReview(r.storeId, r.id, user.uid)
        .then((_) {
      // Invalidate rankings for this store's categories
      _invalidateRankingForStore(r.storeId);
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Marked helpful')));
    }).catchError((e) {
      setState(() => _optimisticReviews[r.id] = prev);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Failed to mark helpful: $e')));
    });
  }

  Future<void> _onReact(
      WidgetRef ref, Review r, String type, String? backendMyType) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Sign in to react')));
      return;
    }
    if (_optimisticReactionDeltas[r.id] == null)
      _optimisticReactionDeltas[r.id] = {};
    final localDeltas = _optimisticReactionDeltas[r.id]!;
    final prev = _optimisticMyReaction[r.id] ?? backendMyType;

    setState(() {
      // optimistic move: decrement prev (if any) and increment new
      if (prev != null && prev != type) {
        localDeltas[prev] = (localDeltas[prev] ?? 0) - 1;
      }
      if (prev == type) {
        // toggle off
        localDeltas[type] = (localDeltas[type] ?? 0) - 1;
        _optimisticMyReaction[r.id] = null;
      } else {
        localDeltas[type] = (localDeltas[type] ?? 0) + 1;
        _optimisticMyReaction[r.id] = type;
      }
    });

    try {
      // perform replace flow: if prev exists and different, remove then add
      final repo = ref.read(reviewRepositoryProvider);
      if (prev != null && prev != type) {
        try {
          await repo.removeReaction(r.storeId, r.id, user.uid);
        } catch (_) {}
        try {
          await repo.addReaction(r.storeId, r.id, user.uid, type);
        } catch (_) {}
      } else if (prev == type) {
        try {
          await ref
              .read(reviewRepositoryProvider)
              .removeReaction(r.storeId, r.id, user.uid);
        } catch (_) {}
      } else {
        try {
          await repo.addReaction(r.storeId, r.id, user.uid, type);
        } catch (_) {}
      }
    } finally {
      // clear local optimistic deltas so upstream provider data shows
      setState(() {
        _optimisticReactionDeltas.remove(r.id);
        _optimisticMyReaction.remove(r.id);
      });
      // Invalidate rankings after reactions
      _invalidateRankingForStore(r.storeId);
    }
  }

  Future<void> _invalidateRankingForStore(String storeId) async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('stores')
          .doc(storeId)
          .get();
      if (!doc.exists) {
        // Ranking invalidation removed - undefined providers
        // ref.read(topStoresRepositoryProvider).invalidateCategory('All');
        // ref.invalidate(topStoresByCategoryProvider('All'));
        return;
      }
      // Ranking invalidation removed - undefined providers
      /*
      final data = doc.data() ?? {};
      final primary = (data['storeCategory'] ?? data['primaryCategory'] ?? '') as String;
      final categories = List.from(data['categories'] ?? []);
      final toInvalidate = <String>{'All'};
      if (primary.isNotEmpty) toInvalidate.add(primary);
      for (final c in categories) {
        if (c is String && c.isNotEmpty) toInvalidate.add(c);
      }
      final repo = ref.read(topStoresRepositoryProvider);
      for (final c in toInvalidate) {
        try {
          repo.invalidateCategory(c);
          ref.invalidate(topStoresByCategoryProvider(c));
        } catch (_) {}
      }
      */
    } catch (_) {}
  }

  Widget _reactionButton(
      {required IconData icon,
      required String label,
      required int count,
      required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      child: Row(children: [
        Icon(icon, size: 18, color: Colors.grey.shade600),
        const SizedBox(width: 6),
        Text('$count',
            style: Theme.of(context)
                .textTheme
                .bodySmall!
                .copyWith(color: Colors.grey)),
      ]),
    );
  }
}
