# Enhanced Ranking System - Implementation Examples

## Example 1: Basic Top-10 Display

```dart
class TopTenExample extends ConsumerWidget {
  final String category;

  const TopTenExample(this.category);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final topStoresAsync = ref.watch(topTenByCategoryReviewsProvider(category));

    return topStoresAsync.when(
      data: (stores) {
        if (stores.isEmpty) {
          return Center(
            child: Text('No eligible stores in $category'),
          );
        }

        return ListView.builder(
          itemCount: stores.length,
          itemBuilder: (context, index) {
            final store = stores[index];
            final rank = index + 1;

            return ListTile(
              leading: CircleAvatar(
                child: Text('#$rank'),
              ),
              title: Text(store['storeName']),
              subtitle: Text(
                'Score: ${store['rankingScore'].toStringAsFixed(1)}/100',
              ),
              trailing: Text(
                '⭐ ${store['averageRating'].toStringAsFixed(1)}',
              ),
            );
          },
        );
      },
      loading: () => Center(
        child: CircularProgressIndicator(),
      ),
      error: (error, stack) => Center(
        child: Text('Error loading stores'),
      ),
    );
  }
}
```

## Example 2: Weekly Movers Display

```dart
class WeeklyMoversExample extends ConsumerWidget {
  final String category;

  const WeeklyMoversExample(this.category);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final moversAsync = ref.watch(weeklyMoversProvider(category));

    return moversAsync.when(
      data: (movers) {
        if (movers.isEmpty) {
          return SizedBox(
            height: 100,
            child: Center(
              child: Text('No significant movements this week'),
            ),
          );
        }

        return Column(
          children: movers.map((mover) {
            final isUp = (mover['rankChange'] as int) > 0;
            final color = isUp ? Colors.green : Colors.red;
            final icon = isUp ? Icons.trending_up : Icons.trending_down;

            return Card(
              child: ListTile(
                leading: Icon(icon, color: color),
                title: Text(mover['storeName']),
                subtitle: Text(
                  'Now #${mover['currentRank']} | '
                  'Was #${mover['previousRank']}',
                ),
                trailing: Container(
                  padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    '${isUp ? '+' : ''}${mover['rankChange']}',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: color,
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        );
      },
      loading: () => CircularProgressIndicator(),
      error: (_, __) => SizedBox.shrink(),
    );
  }
}
```

## Example 3: Score Breakdown Widget

```dart
class ScoreBreakdownWidget extends StatelessWidget {
  final Map<String, dynamic> store;

  const ScoreBreakdownWidget(this.store);

  @override
  Widget build(BuildContext context) {
    final rating = store['averageRating'] as double;
    final count = store['reviewCount'] as int;
    final verified = store['verifiedRatio'] as double;
    final recency = store['recencyScore'] as double;

    // Calculate component scores
    final ratingScore = (rating / 5.0) * 60;
    final volumeScore = (count.clamp(0, 100) / 100) * 20;
    final recencyScore = recency * 15;
    final verifiedScore = verified * 5;
    final totalScore = store['rankingScore'] as double;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Ranking Score Breakdown',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        SizedBox(height: 12),
        _buildScoreBar(
          label: 'Rating',
          value: ratingScore,
          weight: '60%',
          color: Colors.blue,
        ),
        _buildScoreBar(
          label: 'Volume',
          value: volumeScore,
          weight: '20%',
          color: Colors.green,
        ),
        _buildScoreBar(
          label: 'Recency',
          value: recencyScore,
          weight: '15%',
          color: Colors.orange,
        ),
        _buildScoreBar(
          label: 'Verified',
          value: verifiedScore,
          weight: '5%',
          color: Colors.purple,
        ),
        Divider(height: 16),
        Padding(
          padding: EdgeInsets.symmetric(vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Total Score'),
              Text(
                '${totalScore.toStringAsFixed(1)}/100',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildScoreBar({
    required String label,
    required double value,
    required String weight,
    required Color color,
  }) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(label),
              Text(
                '${value.toStringAsFixed(1)} ($weight)',
                style: TextStyle(fontSize: 12, color: Colors.grey),
              ),
            ],
          ),
          SizedBox(height: 4),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: value / 100,
              minHeight: 8,
              backgroundColor: color.withOpacity(0.2),
              valueColor: AlwaysStoppedAnimation(color),
            ),
          ),
        ],
      ),
    );
  }
}
```

## Example 4: Custom Ranking Configuration

```dart
// Custom scoring weights for specific category
class CategoryRankingWeights {
  final double ratingWeight;
  final double volumeWeight;
  final double recencyWeight;
  final double verifiedWeight;

  const CategoryRankingWeights({
    this.ratingWeight = 0.60,
    this.volumeWeight = 0.20,
    this.recencyWeight = 0.15,
    this.verifiedWeight = 0.05,
  });

  // Get weights for specific category
  factory CategoryRankingWeights.forCategory(String category) {
    switch (category) {
      case 'Restaurants':
        // For restaurants, verified purchases matter more
        return CategoryRankingWeights(
          ratingWeight: 0.55,
          volumeWeight: 0.15,
          recencyWeight: 0.15,
          verifiedWeight: 0.15,
        );
      case 'Electronics':
        // For electronics, volume matters more (more reviews = better)
        return CategoryRankingWeights(
          ratingWeight: 0.50,
          volumeWeight: 0.30,
          recencyWeight: 0.10,
          verifiedWeight: 0.10,
        );
      default:
        // Default weights
        return CategoryRankingWeights();
    }
  }

  double calculateScore(double rating, int reviewCount,
      double verifiedRatio, double recencyScore) {
    double score = 0.0;

    score += (rating / 5.0) * ratingWeight * 100;
    score += (reviewCount.clamp(0.0, 100.0) / 100) * volumeWeight * 100;
    score += recencyScore * recencyWeight * 100;
    score += verifiedRatio * verifiedWeight * 100;

    return score.clamp(0.0, 100.0);
  }
}
```

## Example 5: Filtering Stores by Score Range

```dart
extension RankingFilter on List<Map<String, dynamic>> {
  /// Filter stores by minimum ranking score
  List<Map<String, dynamic>> withMinimumScore(double minScore) {
    return where((store) {
      final score = store['rankingScore'] as double;
      return score >= minScore;
    }).toList();
  }

  /// Filter premium stores (above 75 score)
  List<Map<String, dynamic>> getPremiumStores() {
    return withMinimumScore(75.0);
  }

  /// Filter rising stars (high recency score)
  List<Map<String, dynamic>> getRisingStars() {
    return where((store) {
      final recency = store['recencyScore'] as double;
      final reviews = store['reviewCount'] as int;
      return recency >= 0.8 && reviews >= 5;
    }).toList();
  }

  /// Filter verified-heavy stores
  List<Map<String, dynamic>> getVerifiedStores() {
    return where((store) {
      final verified = store['verifiedRatio'] as double;
      return verified >= 0.5;
    }).toList();
  }
}

// Usage:
final premiumStores = topStores.getPremiumStores();
final risingStars = topStores.getRisingStars();
```

## Example 6: Monitoring Ranking Changes

```dart
class RankingChangeMonitor extends ConsumerStatefulWidget {
  final String category;

  const RankingChangeMonitor(this.category);

  @override
  ConsumerState<RankingChangeMonitor> createState() =>
      _RankingChangeMonitorState();
}

class _RankingChangeMonitorState
    extends ConsumerState<RankingChangeMonitor> {
  late List<Map<String, dynamic>> _previousRanking;
  late DateTime _lastCheck;

  @override
  void initState() {
    super.initState();
    _lastCheck = DateTime.now();
  }

  @override
  Widget build(BuildContext context) {
    final currentAsync =
        ref.watch(topTenByCategoryReviewsProvider(widget.category));
    final moversAsync =
        ref.watch(weeklyMoversProvider(widget.category));

    return currentAsync.when(
      data: (current) {
        final timeElapsed =
            DateTime.now().difference(_lastCheck).inMinutes;

        return Column(
          children: [
            Text(
              'Last updated ${timeElapsed}m ago',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            SizedBox(height: 12),
            moversAsync.when(
              data: (movers) {
                final moversUp = movers
                    .where((m) => (m['rankChange'] as int) > 0)
                    .length;
                final moversDown = movers
                    .where((m) => (m['rankChange'] as int) < 0)
                    .length;

                return Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildMovementStat(
                      icon: Icons.trending_up,
                      label: 'Rising',
                      count: moversUp,
                      color: Colors.green,
                    ),
                    _buildMovementStat(
                      icon: Icons.trending_down,
                      label: 'Falling',
                      count: moversDown,
                      color: Colors.red,
                    ),
                  ],
                );
              },
              loading: () => SizedBox.shrink(),
              error: (_, __) => SizedBox.shrink(),
            ),
          ],
        );
      },
      loading: () => CircularProgressIndicator(),
      error: (_, __) => SizedBox.shrink(),
    );
  }

  Widget _buildMovementStat({
    required IconData icon,
    required String label,
    required int count,
    required Color color,
  }) {
    return Column(
      children: [
        Icon(icon, color: color),
        SizedBox(height: 4),
        Text(
          '$count',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
            color: color,
          ),
        ),
        Text(label, style: TextStyle(fontSize: 12)),
      ],
    );
  }
}
```

## Example 7: Eligibility Checker

```dart
class StoreEligibilityChecker {
  static String getEligibilityStatus({
    required int reviewCount,
    required double verifiedRatio,
    required DateTime? lastReviewDate,
  }) {
    final issues = <String>[];

    if (reviewCount < 5) {
      issues.add('Needs ${5 - reviewCount} more review(s)');
    }

    if (verifiedRatio < 0.3) {
      final needed = ((0.3 - verifiedRatio) * 100).toStringAsFixed(1);
      issues.add('Needs $needed% more verified purchases');
    }

    if (lastReviewDate == null) {
      issues.add('Needs at least 1 review');
    } else {
      final daysSince =
          DateTime.now().difference(lastReviewDate).inDays;
      if (daysSince > 90) {
        issues.add('Last review is ${daysSince - 90} days too old');
      }
    }

    if (issues.isEmpty) {
      return '✅ Store is ranked';
    }

    return '⚠️ Not ranked:\n' + issues.join('\n');
  }
}

// Usage:
final status = StoreEligibilityChecker.getEligibilityStatus(
  reviewCount: 4,
  verifiedRatio: 0.25,
  lastReviewDate: DateTime.now().subtract(Duration(days: 100)),
);
print(status);
// Output: ⚠️ Not ranked:
//         Needs 1 more review(s)
//         Needs 5.0% more verified purchases
//         Last review is 10 days too old
```

## Example 8: Animated Score Card

```dart
class AnimatedScoreCard extends StatefulWidget {
  final Map<String, dynamic> store;
  final int rank;

  const AnimatedScoreCard({
    required this.store,
    required this.rank,
  });

  @override
  State<AnimatedScoreCard> createState() => _AnimatedScoreCardState();
}

class _AnimatedScoreCardState extends State<AnimatedScoreCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scoreAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: Duration(milliseconds: 500),
      vsync: this,
    );

    final finalScore = widget.store['rankingScore'] as double;
    _scoreAnimation = Tween<double>(begin: 0, end: finalScore).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOut),
    );

    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Row(
          children: [
            // Rank Badge
            CircleAvatar(
              backgroundColor: Colors.blue,
              child: Text(
                '#${widget.rank}',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            SizedBox(width: 16),
            // Store Info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(widget.store['storeName'] as String),
                  SizedBox(height: 8),
                  AnimatedBuilder(
                    animation: _scoreAnimation,
                    builder: (context, child) {
                      return Text(
                        'Score: ${_scoreAnimation.value.toStringAsFixed(1)}/100',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
```

## Tips & Best Practices

1. **Always cache results** - Use Riverpod's built-in caching
2. **Handle loading states** - Show skeletons or spinners
3. **Handle errors gracefully** - Fallback UI or retry buttons
4. **Animate transitions** - Makes UI feel responsive
5. **Test with edge cases** - Empty lists, all same score, etc.
6. **Monitor performance** - Large store lists may be slow
7. **Update weights carefully** - Small changes can impact rankings significantly

---

**Last Updated:** 2024
