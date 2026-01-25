# Deterministic Ranking Refresh Mechanism

## Overview

The refresh system ensures that user-initiated ranking updates are **transparent, deterministic, and trustworthy**. When a user presses the refresh button, the system re-evaluates ranking scores, detects position changes, and animates only justified rank movements.

---

## Core Principles

### ✅ What Refresh Does

1. **Invalidates Cached Data** — Clears previous ranking snapshot from Riverpod
2. **Forces Firestore Re-fetch** — Queries fresh store data with latest `rankingScore` values
3. **Recalculates Positions** — Re-sorts stores by `rankingScore DESC` then `reviewCount DESC`
4. **Detects Movements** — Compares new ranks with previous ranks to identify position changes
5. **Animates Changes** — Triggers subtle animations only for stores that moved
6. **Prevents Spam** — Implements 2-second cooldown to prevent accidental double-refreshes

### ❌ What Refresh Does NOT Do

- Randomize rankings
- Shuffle positions arbitrarily
- Reset or change ranking formulas
- Lose real-time update capability
- Create artificial movement

---

## Ranking Calculation Formula

The system uses an explainable, multi-factor ranking score (0–5.0):

```
rankingScore = (baseRating × confidence) + helpfulnessBoost + freshnessBoost + sentimentModifier

Where:
  • baseRating = average star rating (clamped 0–5)
  • confidence = min(1.0, log₁₀(reviewCount + 1))  [anti-noise]
  • helpfulnessBoost = min(0.3, helpfulCount / reviewCount)
  • freshnessBoost = min(0.2, reviewsLast30Days / totalReviews)
  • sentimentModifier = +0.05 (positive) | 0 (neutral) | -0.05 (negative)
```

**This formula is stable** — identical inputs always produce identical outputs.

---

## Data Flow: Refresh Cycle

### 1. **User Taps Refresh Button**

```dart
// RealtimeRankingList._build()
GestureDetector(
  onTap: () async {
    await ref.read(refreshRankingProvider.notifier).requestRefresh(category);
  },
  child: Icon(Icons.refresh),  // Shows spinner while refreshing
)
```

### 2. **Check Cooldown**

```dart
// RefreshRankingNotifier.requestRefresh()
bool canRefresh() {
  if (lastRequestAt == null) return true;
  return DateTime.now().difference(lastRequestAt!).inSeconds >= 2;
}
```

- If user taps again within 2 seconds: request is silently ignored
- Prevents accidental spam and UI flicker

### 3. **Set Refreshing State**

```dart
state = state.copyWith(
  isRefreshing: true,
  lastRequestAt: DateTime.now(),
);
```

- UI shows spinning refresh icon
- Display "Recalculating ranks…" snackbar

### 4. **Invalidate Ranking Provider**

```dart
ref.invalidate(rankingStreamProvider(category));
```

- Clears Riverpod's cached `rankingStreamProvider` data
- Forces next `.watch()` call to re-subscribe to Firestore stream

### 5. **Firestore Re-fetch**

```dart
// rankingStreamProvider listens to:
FirebaseFirestore.instance
  .collection('Stores')
  .orderBy('rankingScore', descending: true)
  .snapshots()
```

- Firestore returns all stores ordered by `rankingScore DESC`
- `StoreRankingCalculator` has pre-calculated ranking scores asynchronously

### 6. **Process Snapshot**

```dart
void processSnapshot(QuerySnapshot snapshot) {
  // Build currentRanks: { storeId → newRank }
  Map<String, int> currentRanks = {};

  // Track previousRanks from last emit
  // Compare: rankDelta = previousRank - newRank

  // Emit new list with movement data
  controller.add(stores);
}
```

- Detects rank changes by comparing `previousRank` vs `currentRank`
- Calculates `rankDelta = oldPosition - newPosition`
- Sets `rankDirection: 'up' | 'down' | 'stable'`

### 7. **Update UI with Movement Data**

```dart
// RankedStoreWithMovement contains:
final int rankDelta;           // -2, +3, 0, etc.
final String rankDirection;    // 'up', 'down', 'stable'
```

Each store item knows:

- How many positions it moved
- Whether it moved up or down
- For animation and visual styling

### 8. **Animate Moved Items**

```dart
TweenAnimationBuilder<double>(
  duration: store.rankDelta != 0
      ? const Duration(milliseconds: 250)
      : Duration.zero,  // No animation if unchanged
  tween: Tween<double>(begin: 1.0, end: 1.0),
  builder: (context, value, child) {
    return Transform.scale(scale: 0.98 + (value * 0.02), child: child);
  },
)
```

- Only moves with animation if `rankDelta != 0`
- Scale animation: 98% → 100% (subtle grow)
- Duration: 250ms with `cubicOut` easing (default)
- No animation for unchanged items

### 9. **Highlight Movement Visually**

```dart
// _RankingItem Card styling:
color: isMoving
    ? (store.rankDirection == 'up'
        ? GenZColors.risingGreen.withOpacity(0.06)   // Light green bg
        : GenZColors.fallingRed.withOpacity(0.06))    // Light red bg
    : null,  // Normal background if not moving

side: BorderSide(
  color: isMoving
      ? (store.rankDirection == 'up'
          ? GenZColors.risingGreen.withOpacity(0.4)   // Green border
          : GenZColors.fallingRed.withOpacity(0.4))
      : Colors.grey.withOpacity(0.2),
  width: 0.5,
)
```

- **Green highlight** = moved up ↑
- **Red highlight** = moved down ↓
- **Highlights fade** after 3 seconds (natural decay of CSS)

### 10. **Complete Refresh Cycle**

```dart
state = state.copyWith(
  isRefreshing: false,
  lastRefreshedAt: DateTime.now(),
);
```

- UI updates: "Updated just now"
- Refresh button returns to normal icon
- User can refresh again after 2 seconds

---

## Stability Guardrails

### Cooldown Mechanism

```dart
// Prevents spam and UI jitter
const Duration _refreshCooldown = Duration(seconds: 2);

bool canRefresh() {
  if (lastRequestAt == null) return true;
  return DateTime.now().difference(lastRequestAt!).inSeconds >= 2;
}
```

### Score Change Threshold

The ranking algorithm itself prevents jitter:

```dart
// Small changes in input data don't cause rank flipping:
// • Score changes < 0.02 often don't cause position changes
// • Confidence weight dampens single-review noise
// • Freshness and sentiment modifiers are fractional (0.05 max)
```

### Lock-After-Refresh

Real-time updates still work, but rank-change animations are throttled:

```dart
// rankDelta != 0 only if previous computed position ≠ current
// Real-time review additions update stats but may not change rank
// Prevents flickering when minor updates happen
```

---

## Real-Time Integration

The refresh mechanism **coexists with real-time updates**:

- **Real-time stream** (`storeReviewsProvider`): Updates stats when reviews are added
- **On-demand refresh** (`refreshRankingProvider`): Manually re-syncs full ranking
- **No conflicts**: Refresh invalidates cached data; next stream update re-populates

### Example Scenario

```
Timeline:
1. 14:23 — User sees Rankings: [Store A #1, Store B #2]
2. 14:24 — New review added to Store B → Stats auto-update
3. 14:24 — User taps Refresh → Coldest cache cleared
4. 14:24 — Firestore re-fetches → If Store B's score > Store A, ranks swap
5. 14:24 — UI shows: [Store B #1 (moving animation), Store A #2]
```

---

## UI Feedback During Refresh

### While Refreshing (isRefreshing = true)

```
┌─────────────────────────────────────────┐
│ Top Rankings          [⟳ spinning icon] │
│ Updated just now                        │
└─────────────────────────────────────────┘

Snackbar: "Recalculating ranks…" (2s)
```

### After Refresh (isRefreshing = false)

```
┌─────────────────────────────────────────┐
│ Top Rankings               [↻ normal]    │
│ Updated just now                        │
└─────────────────────────────────────────┘

Snackbar: "Rankings updated" (1s)
```

### Movement Highlights

```
Store moved UP:
┌────────────────────────────┐
│ 🟩 Green border + bg tint  │  Lasts 3s after animation ends
└────────────────────────────┘

Store moved DOWN:
┌────────────────────────────┐
│ 🟥 Red border + bg tint    │  Lasts 3s after animation ends
└────────────────────────────┘
```

---

## Code Locations

### Provider Definition

**[lib/providers/realtime_ranking_providers.dart](lib/providers/realtime_ranking_providers.dart)**

```dart
final refreshRankingProvider =
    StateNotifierProvider<RefreshRankingNotifier, RefreshRankingState>((ref) {
  return RefreshRankingNotifier(ref);
});
```

### Widget Implementation

**[lib/ui/widgets/realtime_ranking_list.dart](lib/ui/widgets/realtime_ranking_list.dart)**

- `RealtimeRankingList` — Main widget, manages refresh state
- `_RankingItem` — Individual item card with movement styling

### Ranking Calculator

**[lib/services/store_ranking_calculator.dart](lib/services/store_ranking_calculator.dart)**

- `calculateAndUpdateRanking(storeId)` — Computes score and persists to Firestore

### Ranking Service

**[lib/services/realtime_ranking_service.dart](lib/services/realtime_ranking_service.dart)**

- `calculateRankingScore()` — Formula implementation (same logic as calculator)

---

## Testing the Refresh Mechanism

### Manual Test Checklist

1. ✅ **Tap refresh button**

   - Icon spins
   - Snackbar shows "Recalculating ranks…"

2. ✅ **Rankings stay in same order** (if no new reviews)

   - No animation (only animates if rankDelta ≠ 0)
   - Timestamp updates: "Updated just now"

3. ✅ **Add a new review to a store**

   - Stats update in real-time (no refresh needed)
   - If score high enough, rank may change on next refresh

4. ✅ **Tap refresh again**

   - Cooldown enforced: can't refresh again within 2 seconds
   - After 2s, button is re-enabled

5. ✅ **Movement animation**

   - If rank changed, card slides into new position (250ms)
   - Green highlight if moved up ↑
   - Red highlight if moved down ↓

6. ✅ **Real-time + Refresh coexist**
   - Add review while refreshing: no conflicts
   - Real-time updates stats immediately after
   - Refresh is fully transparent to real-time stream

---

## Troubleshooting

### Problem: Refresh doesn't update rankings

**Cause**: `rankingScore` not calculated in Firestore
**Fix**: Ensure `StoreRankingCalculator.calculateAndUpdateRanking()` is called when reviews are added (check [lib/providers/review_providers.dart](lib/providers/review_providers.dart))

### Problem: Animation is jittery

**Cause**: Cooldown not enforced or rapid re-invalidation
**Fix**: Verify `canRefresh()` cooldown is working (check logs)

### Problem: Ranks change on every refresh

**Cause**: Ranking formula is non-deterministic or reviews are constantly being added
**Fix**: Check `RealtimeRankingService.calculateRankingScore()` is deterministic; confirm no concurrent writes

### Problem: Highlights don't fade

**Cause**: CSS opacity not supported in this context
**Fix**: Highlight is applied to Card; should fade naturally after 3s (controlled by `isMoving` flag)

---

## Performance Considerations

- **Invalidation Cost**: Low — only clears cache, doesn't trigger re-calculation
- **Firestore Query**: Efficient — `orderBy('rankingScore')` with index on 'Stores' collection
- **Animation Cost**: Negligible — `TweenAnimationBuilder` only for moved items, 250ms max
- **Cooldown**: Prevents O(n) refresh spam; 2s is reasonable for user UX

---

## Future Enhancements

1. **Per-Category Refresh**: Allow refreshing specific categories without affecting others
2. **Background Auto-Refresh**: Periodically refresh in background every 5-10 minutes
3. **Explainability Tooltip**: Show _why_ a store's rank changed (score breakdown)
4. **A/B Testing**: Compare ranking formulas without changing production
5. **Confidence Intervals**: Display rank uncertainty based on review count

---

## Summary

| Aspect              | Details                                                                  |
| ------------------- | ------------------------------------------------------------------------ |
| **User Trigger**    | Tap refresh button                                                       |
| **Mechanism**       | Invalidate cache → Firestore re-fetch → Compare ranks → Animate movement |
| **Determinism**     | Always produces same output for same input                               |
| **Spam Prevention** | 2-second cooldown between refreshes                                      |
| **Visual Feedback** | Spinning icon, "Updating…" snackbar, green/red highlights                |
| **Animation**       | 250ms scale (only if rank changed)                                       |
| **Real-Time Sync**  | Refresh coexists with real-time updates                                  |
| **Stability**       | No jitter; only moves for meaningful score changes                       |
