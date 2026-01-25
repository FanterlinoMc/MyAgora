# Rating Display Architecture - Reviews Collection Integration

## Overview

This guide documents the new architecture for fetching and displaying store ratings directly from the Firestore Reviews collection instead of relying on store document fields.

## Architecture

### 1. Provider Layer (`lib/providers/top_stores_provider.dart`)

**New Provider Added:**

```dart
// Provider to fetch only aggregated rating stats (average rating + review count)
final storeRatingStatsProvider =
    FutureProvider.family<Map<String, dynamic>, String>((ref, storeId) async {
  final repo = ref.read(topStoresRepositoryProvider);
  final result = await repo.fetchStoreReviewsAndStatsForDisplay(storeId);
  final stats = result['stats'] as Map<String, dynamic>?;
  if (stats == null) {
    return {'averageRating': 0.0, 'reviewCount': 0};
  }
  return {
    'averageRating': stats['averageRating'] ?? 0.0,
    'reviewCount': stats['reviewCount'] ?? 0,
  };
});
```

**What it does:**

- Takes a `storeId` as parameter
- Fetches aggregated review statistics from the Reviews collection
- Returns: `{'averageRating': double, 'reviewCount': int}`
- Handles null/missing data gracefully with defaults

### 2. Repository Layer (`lib/repositories/top_stores_repository.dart`)

**New Method Added:**

```dart
Future<Map<String, dynamic>> fetchStoreReviewsAndStatsForDisplay(
    String storeId) async {
  // Fetches all reviews for a store from Reviews collection
  // Calculates average rating and review count
  // Returns aggregated stats as a map
}
```

**Features:**

- Queries `Reviews` > `storeId` > `Reviews` subcollection
- Calculates average rating from all review documents
- Counts total reviews
- Counts verified purchases
- Aggregates helpful reactions

### 3. UI Layer (`lib/ui/pages/more.dart`)

#### Reusable Widget: `_buildRatingDisplay()`

A centralized widget that handles all rating display logic:

```dart
Widget _buildRatingDisplay({
  required BuildContext context,
  required WidgetRef ref,
  required String storeId,
  double? existingRating,
  int? existingReviewCount,
  double iconSize = 14,
  double fontSize = 12,
})
```

**Features:**

- Shows existing rating immediately if available (from store doc)
- Falls back to fetching from Reviews collection if rating is 0/null
- Displays loading state while fetching
- Shows error state gracefully
- Fully customizable (icon size, font size)
- Returns a `Row` widget for easy embedding in any card layout

**States Handled:**

- ✅ **Data**: Shows star icon + rating + review count
- ⏳ **Loading**: Shows loading spinner + "Loading..." text
- ❌ **Error**: Shows default star + "0.0" + "No reviews"

#### Alternative Inline Pattern (for custom layouts)

For cards that need special styling (like cinematic or restaurant), you can use the provider directly:

```dart
Consumer(builder: (ctx, ref2, _) {
  final ratingAsync = ref2.watch(storeRatingStatsProvider(store.id));
  return ratingAsync.when(
    data: (stats) {
      final displayRating = (stats['averageRating'] ?? 0.0) as double;
      final displayCount = (stats['reviewCount'] ?? 0) as int;
      // Custom UI based on card type
      return Row(...);
    },
    loading: () => /* Loading UI */,
    error: (_, __) => /* Error UI */,
  );
})
```

## Implementation Examples

### Example 1: Standard Card (Using `_buildRatingDisplay`)

```dart
Row(
  children: [
    Expanded(
      child: _buildRatingDisplay(
        context: context,
        ref: ref,
        storeId: store.id,
        existingRating: storeRating > 0 ? storeRating : null,
        existingReviewCount: (storeData['reviewCount'] ?? 0) as int? ?? 0,
        iconSize: 14,
        fontSize: 12,
      ),
    ),
    const SizedBox(width: 10),
    if (storeAddress.isNotEmpty) ...[
      Icon(Icons.location_on_outlined, size: 14),
      // ... address display
    ],
  ],
)
```

### Example 2: Restaurant Card (Star Bar Display)

```dart
Consumer(builder: (ctx, ref2, _) {
  final ratingAsync = ref2.watch(storeRatingStatsProvider(store.id));
  return ratingAsync.when(
    data: (stats) {
      final displayRating = (stats['averageRating'] ?? 0.0) as double;
      return Row(
        children: [
          ...List.generate(5, (index) {
            return Icon(
              index < displayRating.floor()
                  ? Icons.star
                  : index < displayRating
                      ? Icons.star_half
                      : Icons.star_border,
              color: Colors.amber,
              size: 14,
            );
          }),
          const SizedBox(width: 4),
          Text(displayRating.toStringAsFixed(1)),
        ],
      );
    },
    loading: () => CircularProgressIndicator.adaptive(),
    error: (_, __) => Text('No rating'),
  );
})
```

### Example 3: Cinematic Card (Centered Display)

```dart
Row(
  mainAxisAlignment: MainAxisAlignment.center,
  children: [
    Consumer(builder: (ctx, ref2, _) {
      final ratingAsync = ref2.watch(storeRatingStatsProvider(store.id));
      return ratingAsync.when(
        data: (stats) {
          final displayRating = (stats['averageRating'] ?? 0.0) as double;
          return Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.star, color: Colors.amber, size: 14),
              const SizedBox(width: 6),
              Text(displayRating.toStringAsFixed(1)),
            ],
          );
        },
        loading: () => SizedBox(
          width: 40,
          child: Center(
            child: SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator.adaptive(strokeWidth: 1),
            ),
          ),
        ),
        error: (_, __) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.star, color: Colors.amber, size: 14),
            const SizedBox(width: 6),
            Text('0.0'),
          ],
        ),
      );
    }),
  ],
)
```

## Data Flow

```
┌─────────────────┐
│  Store Document │ (Has storeRating/rating field)
└────────┬────────┘
         │
         ├─→ If rating > 0: Display from store doc (fast path)
         │
         └─→ If rating == 0/null: Fetch from Reviews collection
                 │
                 ▼
         ┌──────────────────┐
         │ Reviews Collection
         │ └─→ Reviews subcoll
         │    └─→ Calculate avg
         │
         ▼
   Display to User
```

## Firestore Structure Assumed

```
Reviews/
  ├── {storeId}/
  │   └── Reviews/
  │       ├── {reviewId}
  │       │   ├── rating: number (1-5)
  │       │   ├── createdAt: timestamp
  │       │   ├── verifiedPurchase: boolean
  │       │   └── helpfulCount: number
  │       └── ...
  └── ...
```

## Performance Considerations

1. **Caching**: The provider uses Riverpod's built-in caching; same store ID requested multiple times in same render will only query once

2. **Lazy Loading**: Ratings only fetch if accessed (no bulk pre-fetching)

3. **Fallback Strategy**: If store doc has rating field populated, that's displayed immediately without Reviews collection query

4. **Data Recency**: Reviews collection always reflects current state (no server-side caching)

## Migrating All Card Types

### Cards Already Updated ✅

- Standard Card (`_buildStandardStoreCard`)
- Action Card (`_buildActionStoreCard`) - Hero layout
- Cinematic Card (`_buildCinematicStoreCard`)
- Restaurant Card (`_buildRestaurantStoreCard`)

### Cards to Update (Pattern: Replace hardcoded rating fields)

Each of these 9 remaining cards follows similar pattern in their rating display:

1. **Poster Card** (`_buildPosterStoreCard`)
2. **Elegant Card** (`_buildElegantStoreCard`)
3. **Magazine Card** (`_buildMagazineStoreCard`)
4. **Professional Card** (`_buildProfessionalStoreCard`)
5. **Service Card** (`_buildServiceStoreCard`)
6. **Luxury Card** (`_buildLuxuryStoreCard`)
7. **Friendly Card** (`_buildFriendlyStoreCard`)
8. **Futuristic Card** (`_buildFuturisticStoreCard`)
9. **Adaptive Card** (`_buildAdaptiveStoreCard`)

### Migration Steps for Each Card

**Step 1:** Find the rating display section (usually has `storeRating.toStringAsFixed(1)`)

**Step 2:** Replace with either:

- **Simple cards** (not heavily styled): Use `_buildRatingDisplay()` widget
- **Complex cards** (custom styling): Use inline `Consumer` with `storeRatingStatsProvider`

**Step 3:** Test loading and error states

## Top-10 Section Integration

The Top-10 section (in `build()` method) already has partial integration:

```dart
// Existing code already watches storeReviewsAndStatsProvider for fallback
if (rating > 0 && (reviewCount ?? 0) > 0) {
  // Show from store doc
} else {
  // Fetch from Reviews collection
}
```

This is compatible with the new `storeRatingStatsProvider` - no changes needed.

## Testing Checklist

- [ ] Store with rating in doc displays immediately
- [ ] Store without rating fetches from Reviews collection
- [ ] Loading state shows spinner while fetching
- [ ] Error state displays gracefully
- [ ] Multiple stores on same screen don't cause duplicate queries
- [ ] Refresh invalidates provider cache
- [ ] Works across all 12+ card layouts

## Troubleshooting

**Problem:** Ratings not showing at all

- Check Firestore Reviews collection structure matches expected path
- Verify `storeId` matches between stores and reviews collections
- Check provider is being watched with `ref.watch(storeRatingStatsProvider(storeId))`

**Problem:** Always showing loading state

- Check Firestore permissions allow reading Reviews collection
- Verify network is working
- Check browser console for errors

**Problem:** Incorrect ratings

- Verify aggregation logic in `_fetchReviewStatsForStore()`
- Check for missing/null rating fields in review documents
- Confirm timestamp logic for filtering 24h+ old reviews

## Future Enhancements

1. **Caching Strategy**: Implement TTL-based cache invalidation for ratings
2. **Subscriptions**: Switch to StreamProvider for real-time rating updates
3. **Bulk Fetching**: Optimize by batch-fetching stats for multiple stores at once
4. **Analytics**: Track rating display performance and latency
5. **Ratings Widget Package**: Extract reusable rating component into separate package
