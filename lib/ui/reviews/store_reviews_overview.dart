import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../Models/review.dart';
import '../../providers/review_providers.dart';
import 'reviews_style.dart';

class StoreReviewsOverview extends ConsumerWidget {
  final String storeId;
  final void Function(int star)? onBarTap;

  const StoreReviewsOverview({super.key, required this.storeId, this.onBarTap});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reviewsAsync = ref.watch(storeReviewsProvider(storeId));

    return reviewsAsync.when(
      loading: () => const Padding(
          padding: EdgeInsets.all(16),
          child: SizedBox(
              height: 120, child: Center(child: CircularProgressIndicator()))),
      error: (e, _) => Padding(
          padding: const EdgeInsets.all(16),
          child: Center(child: Text('Failed to load overview: $e'))),
      data: (reviews) {
        final agg = _computeAggregates(reviews);
        if (reviews.isEmpty) {
          return Container(
              color: ReviewsColors.background,
              padding: const EdgeInsets.all(16),
              child: Center(
                  child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                    Icon(Icons.rate_review,
                        size: 56, color: Colors.grey.shade300),
                    const SizedBox(height: 12),
                    Text('No reviews yet',
                        style: Theme.of(context).textTheme.titleLarge),
                    const SizedBox(height: 4),
                    Text('Be the first to share your experience',
                        style: Theme.of(context).textTheme.bodyMedium)
                  ])));
        }

        // Card-style overview matching design (rounded, elevated, purple accents)
        return Container(
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: Theme.of(context).colorScheme.outline.withOpacity(0.1),
            ),
          ),
          margin: const EdgeInsets.all(12),
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Rating header
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          agg.average.toStringAsFixed(1),
                          style: Theme.of(context)
                              .textTheme
                              .displaySmall
                              ?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: Theme.of(context).colorScheme.onSurface,
                              ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: List.generate(
                            5,
                            (i) => Icon(
                              i < agg.rounded
                                  ? Icons.star_rounded
                                  : Icons.star_outline_rounded,
                              color: Color(
                                  0xFF64B5F6), // Light blue from screenshot
                              size: 24,
                            ),
                          ),
                        ),
                      ],
                    ),
                    Text(
                      '${agg.count} reviews',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: Color(0xFF64B5F6),
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                // Distribution bars
                Column(
                  children: List.generate(5, (i) {
                    final star = 5 - i;
                    final pc = agg.count == 0
                        ? 0.0
                        : (agg.breakdown[star] ?? 0) / agg.count;
                    return GestureDetector(
                      onTap: () => onBarTap?.call(star),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8.0),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 16,
                              child: Text(
                                '$star',
                                style: Theme.of(context)
                                    .textTheme
                                    .bodyMedium
                                    ?.copyWith(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurface,
                                      fontWeight: FontWeight.w500,
                                    ),
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(10),
                                child: Container(
                                  height: 12,
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Stack(
                                    children: [
                                      FractionallySizedBox(
                                        widthFactor: pc,
                                        child: Container(
                                          decoration: BoxDecoration(
                                            color: Color(
                                                0xFF90CAF9), // Lighter blue bar
                                            borderRadius:
                                                BorderRadius.circular(10),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 16),
                            SizedBox(
                              width: 20,
                              child: Text(
                                '${agg.breakdown[star] ?? 0}',
                                textAlign: TextAlign.right,
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurface,
                                    ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  List<Widget> _topChips(List<Review> reviews) {
    final Map<String, int> freq = {};
    for (final r in reviews) {
      final phrases = r.sentiment?.keyPhrases ?? [];
      for (final p in phrases) freq[p] = (freq[p] ?? 0) + 1;
    }
    final sorted = freq.keys.toList()
      ..sort((a, b) => (freq[b] ?? 0).compareTo(freq[a] ?? 0));
    final top = sorted.take(4).toList();
    if (top.isEmpty) return [const SizedBox.shrink()];
    return top
        .map((t) => Chip(
              label: Text(t, style: const TextStyle(fontSize: 12)),
              backgroundColor: Colors.purple.shade50,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            ))
        .toList();
  }

  Color _ratingColor(int star) {
    if (star >= 4) return Colors.green;
    if (star == 3) return Colors.amber;
    return Colors.red;
  }

  _Aggregates _computeAggregates(List<Review> reviews) {
    if (reviews.isEmpty)
      return _Aggregates(average: 0, count: 0, rounded: 0, breakdown: {});
    final count = reviews.length;
    final sum = reviews.map((r) => r.rating).reduce((a, b) => a + b);
    final avg = sum / count;
    final rounded = avg.round();
    final Map<int, int> breakdown = {1: 0, 2: 0, 3: 0, 4: 0, 5: 0};
    for (final r in reviews)
      breakdown[r.rating] = (breakdown[r.rating] ?? 0) + 1;
    return _Aggregates(
        average: avg, count: count, rounded: rounded, breakdown: breakdown);
  }

  String _shortNumber(int v) {
    if (v >= 1000) return '${(v / 1000).toStringAsFixed(v >= 10000 ? 0 : 1)}k';
    return v.toString();
  }
}

class _Aggregates {
  final double average;
  final int count;
  final int rounded;
  final Map<int, int> breakdown;
  _Aggregates(
      {required this.average,
      required this.count,
      required this.rounded,
      required this.breakdown});
}
