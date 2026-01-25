# Real-Time Rating & Ranking System Implementation

## Overview

A comprehensive real-time ranking system for stores that calculates ranking scores based on quality, volume, freshness, and trust factors. The system provides real-time updates with visual movement indicators and smooth animations.

## Architecture

### 1. Ranking Algorithm (`lib/services/realtime_ranking_service.dart`)

The ranking algorithm follows the formula:

```
rankingScore = (baseRating * confidence) + helpfulnessBoost + freshnessBoost + sentimentModifier
```

**Components:**
- **Base Rating**: Average of star ratings (0-5)
- **Confidence Weight**: `min(1, log10(reviewCount + 1))` - prevents stores with 1 review from ranking #1
- **Helpfulness Boost**: `helpfulCount / max(1, reviewCount)`, capped at 0.3
- **Freshness Boost**: `reviewsLast30Days / totalReviews`, capped at 0.2
- **Sentiment Modifier**: +0.05 (positive), 0 (neutral), -0.05 (negative)

**Final Score**: Clamped between 0 → 5

### 2. Ranking Calculator (`lib/services/store_ranking_calculator.dart`)

Service that:
- Fetches all reviews for a store
- Aggregates metrics (average rating, helpful count, recent reviews, sentiment)
- Calculates ranking score using the algorithm
- Updates store document in Firestore with ranking fields

**Firestore Fields Updated:**
- `rankingScore` (0-5)
- `averageRating`
- `reviewCount`
- `helpfulCount`
- `recentReviewCount`
- `updatedAt`

### 3. Riverpod Providers (`lib/providers/realtime_ranking_providers.dart`)

**Providers:**
- `rankingStreamProvider(category)`: Stream of ranked stores for a category, ordered by `rankingScore DESC`
- `rankingDiffProvider(category)`: Alias for ranking stream with movement tracking
- `storeRankStateProvider(storeId)`: Current rank state for a specific store
- `storeRankingCalculatorProvider`: Service provider for ranking calculator

**Features:**
- Real-time updates via Firestore streams
- Rank movement tracking (up/down/stable)
- Category filtering
- Previous rank comparison

### 4. UI Components (`lib/ui/widgets/realtime_ranking_list.dart`)

**Widgets:**
- `RealtimeRankingList`: Main ranking list widget
- `_RankingListItem`: Individual ranking item with animations

**Features:**
- Smooth animations on rank changes (scale + fade)
- Movement indicators (↑/↓ with delta)
- Top 3 highlighting (Gold/Silver/Bronze)
- Rating display with star icons
- Review count and last updated time
- Store images

## Integration

### Triggering Ranking Recalculation

Ranking recalculation is automatically triggered when:
- Review is added/edited
- Reaction is added/removed
- Review is verified
- Sentiment is updated

**Integration Points:**
- `lib/providers/review_providers.dart` - `ReviewActionNotifier._invalidateForStore()` calls `_triggerRankingRecalculation()`

### Manual Recalculation

```dart
final calculator = ref.read(storeRankingCalculatorProvider);
await calculator.calculateAndUpdateRanking(storeId);
```

### Using the Ranking List Widget

```dart
RealtimeRankingList(
  category: 'Coffee Shops', // or 'All' for all categories
  limit: 10, // Optional: limit number of stores
  showTop3Highlight: true,
  onStoreTap: () {
    // Handle store tap
  },
)
```

### Using Ranking Providers

```dart
// Watch ranking stream for a category
final rankingAsync = ref.watch(rankingStreamProvider('Coffee Shops'));

rankingAsync.when(
  data: (rankedStores) {
    // rankedStores is List<RankedStoreWithMovement>
    // Each store has: id, name, rankingScore, currentRank, rankDelta, rankDirection
  },
  loading: () => CircularProgressIndicator(),
  error: (error, stack) => Text('Error: $error'),
);
```

## Firestore Index Requirements

The ranking system requires a Firestore index for efficient queries:

```
Collection: Stores (or stores)
Fields: rankingScore (DESCENDING)
```

**Create index:**
```bash
firebase firestore:indexes
```

Or add to `firestore.indexes.json`:
```json
{
  "indexes": [
    {
      "collectionGroup": "Stores",
      "queryScope": "COLLECTION",
      "fields": [
        { "fieldPath": "rankingScore", "order": "DESCENDING" }
      ]
    }
  ]
}
```

## Data Flow

1. **Review/Reaction Change** → Triggers `_triggerRankingRecalculation()`
2. **Ranking Calculator** → Fetches reviews, calculates score, updates Firestore
3. **Firestore Update** → Triggers `rankingStreamProvider` stream update
4. **UI Update** → Widget rebuilds with new rankings and animations

## Stability Features

- **Micro-change Filtering**: Changes < 0.02 are ignored (configurable in `RealtimeRankingService.isSignificantChange()`)
- **Debouncing**: Ranking calculation is non-blocking (doesn't delay review submission)
- **Error Handling**: Ranking calculation errors don't block review actions
- **Cache-Friendly**: Ranking scores stored in Firestore for fast queries

## Explainability

Each store's ranking can be explained using:
```dart
final breakdown = RealtimeRankingService.calculateExplainability(
  averageRating: 4.5,
  reviewCount: 100,
  helpfulCount: 80,
  reviewsLast30Days: 20,
  overallSentiment: 'positive',
);
```

Returns:
- `baseRating`: Base rating value
- `confidence`: Confidence weight applied
- `weightedRating`: Base rating * confidence
- `helpfulnessBoost`: Helpfulness contribution
- `freshnessBoost`: Freshness contribution
- `sentimentModifier`: Sentiment contribution
- `rankingScore`: Final calculated score

## Future Enhancements

- Cloud Function for server-side ranking calculation (recommended for production)
- Batch ranking recalculation for multiple stores
- Ranking history/snapshots for trend analysis
- Category-specific ranking weights
- Location-based ranking adjustments

