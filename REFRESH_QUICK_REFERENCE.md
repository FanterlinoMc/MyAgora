# 🔄 Deterministic Refresh — Quick Reference

## What It Does ✅

When user taps **Refresh**:

1. ✅ Fetches fresh ranking data from Firestore
2. ✅ Recalculates positions using same deterministic formula
3. ✅ Detects rank changes (rankDelta ≠ 0 only)
4. ✅ Animates moved items (250ms slide + scale)
5. ✅ Highlights movement (🟩 green up, 🟥 red down)
6. ✅ Updates timestamp ("Updated just now")

## What It Does NOT Do ❌

- ❌ Randomize rankings
- ❌ Shuffle positions arbitrarily
- ❌ Allow spam tapping (2s cooldown)
- ❌ Break real-time updates
- ❌ Lose user confidence

---

## How to Use (User Perspective)

```
1. Open app → See rankings
2. Tap [↻] button in Top Rankings header
3. Icon spins → "Recalculating ranks…" shows
4. Rankings re-evaluate
5. Moved items slide + highlight (green ↑ or red ↓)
6. Timestamp updates to "Updated just now"
7. Can refresh again after 2 seconds
```

---

## How to Use (Developer Perspective)

### Trigger Refresh Programmatically

```dart
ref.read(refreshRankingProvider.notifier).requestRefresh(category);
```

### Monitor Refresh State

```dart
final refreshState = ref.watch(refreshRankingProvider);

if (refreshState.isRefreshing) {
  // Show loading state
}

// Get timestamp
final timestamp = refreshState.lastRefreshedAt;
```

### Listen to Ranking Changes

```dart
final rankingAsync = ref.watch(rankingStreamProvider(category));

rankingAsync.when(
  data: (rankedStores) {
    // Check rankDelta for each store
    for (final store in rankedStores) {
      if (store.rankDelta != 0) {
        print('${store.name} moved ${store.rankDirection}');
      }
    }
  },
)
```

---

## Key Files

| File                                            | Purpose                                            |
| ----------------------------------------------- | -------------------------------------------------- |
| `lib/providers/realtime_ranking_providers.dart` | `RefreshRankingNotifier`, `refreshRankingProvider` |
| `lib/ui/widgets/realtime_ranking_list.dart`     | Refresh button, animations, highlights             |
| `lib/services/store_ranking_calculator.dart`    | Ranking formula (unchanged)                        |

---

## Ranking Formula (Deterministic)

```
rankingScore = (avgRating × confidence) + helpful + fresh + sentiment

confidence = log₁₀(reviewCount + 1)     [anti-noise]
helpful = min(0.3, helpfulCount / reviews)
fresh = min(0.2, recentReviews / totalReviews)
sentiment = +0.05 (positive) | 0 (neutral) | -0.05 (negative)
```

**Same formula always = Same output always = Deterministic** ✅

---

## Visual Indicators

| State      | Icon             | Color            | Duration                  |
| ---------- | ---------------- | ---------------- | ------------------------- |
| Idle       | ↻ (normal)       | Green (#3AFF75)  | —                         |
| Refreshing | ⟳ (spinner)      | Green (rotating) | 300-500ms                 |
| Moved Up   | (card highlight) | 🟩 Light green   | 250ms animation + 3s fade |
| Moved Down | (card highlight) | 🟥 Light red     | 250ms animation + 3s fade |
| Complete   | ↻ (normal)       | Green (#3AFF75)  | —                         |

---

## Cooldown Logic

```dart
// User can refresh again after 2 seconds
// Prevents accidental spam and UI flicker

DateTime? lastRequestAt = null;

void onRefreshTap() {
  if (lastRequestAt != null &&
      DateTime.now().difference(lastRequestAt!).inSeconds < 2) {
    // Ignore — still in cooldown
    return;
  }

  lastRequestAt = DateTime.now();
  // Proceed with refresh
}
```

---

## Animation Details

```dart
// Only animate if rank changed
TweenAnimationBuilder<double>(
  duration: store.rankDelta != 0
      ? const Duration(milliseconds: 250)  // Moved → animate
      : Duration.zero,                      // Stable → no animation
  builder: (context, value, child) {
    return Transform.scale(
      scale: 0.98 + (value * 0.02),  // 98% → 100%
      child: child,
    );
  },
)
```

---

## Firestore Query Flow

```
On refresh:
  1. Invalidate cached provider
  2. Trigger new listener
  3. Query: collection('Stores').orderBy('rankingScore', desc: true)
  4. Compare new ranks vs previous ranks
  5. Calculate rankDelta = oldRank - newRank
  6. Set rankDirection = 'up' | 'down' | 'stable'
  7. Emit to UI
```

---

## Real-Time + Refresh Integration

```
Real-time (storeReviewsProvider):
  • Watches individual store reviews
  • Auto-updates stats when new review added
  • No manual trigger needed

Refresh (refreshRankingProvider):
  • Manual user trigger
  • Re-syncs entire ranking order
  • Forces Firestore re-query
  • Coexists peacefully (separate streams)
```

---

## Troubleshooting

| Problem              | Cause                            | Fix                                                        |
| -------------------- | -------------------------------- | ---------------------------------------------------------- |
| Refresh doesn't work | rankingScore not in Firestore    | Ensure `StoreRankingCalculator` is called on review submit |
| Ranks don't change   | Scores identical or cooldown     | Wait 2s, check if actual score difference exists           |
| Animation stutters   | rankDelta changing mid-animation | Ensure snapshot is stable before emitting                  |
| Spam clicks work     | Cooldown broken                  | Check `DateTime.now().difference()` logic                  |
| Real-time breaks     | Cache invalidation too broad     | Only invalidate `rankingStreamProvider`, not whole graph   |

---

## Performance Impact

- **Invalidation**: O(1) — Just clears cache entry
- **Firestore Query**: O(n) where n = store count — Indexed by rankingScore
- **Rank Comparison**: O(n) — Local computation only
- **Animation**: 250ms × moved items — Negligible load
- **Overall**: Minimal overhead, Firestore handles sorting

---

## Summary

✅ **Deterministic** — Same inputs → Same outputs
✅ **Transparent** — Users see exactly what changed and why
✅ **Stable** — No jitter or artificial movement
✅ **Fair** — Positions based on real ranking scores only
✅ **Responsive** — 250ms animation, clear visual feedback
✅ **Safe** — 2-second cooldown prevents spam

**Status**: Production Ready 🚀
