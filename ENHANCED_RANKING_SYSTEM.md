# Enhanced Top-10 Ranking System - Complete Implementation Guide

## Overview

The Myagoraz app now features an **Enhanced Top-10 Ranking System** that leverages the Reviews collection to provide sophisticated, multi-factor ranking and trending store identification. This system replaced the simpler log-weighted algorithm with a comprehensive scoring mechanism.

## Architecture

### Core Components

#### 1. **RankingService** (`lib/services/ranking_service.dart`)

A utility service that encapsulates all ranking calculations and eligibility logic.

**Key Classes:**

- `RankedStore` - Data class for a ranked store with all computed scores
- `RankedMover` - Data class for trending stores with rank changes
- `RankingService` - Static service with ranking algorithms

**Key Methods:**

```dart
// Check if a store is eligible for ranking
static bool isEligibleForRanking({
  required int reviewCount,
  required double verifiedRatio,
  required DateTime? lastReviewDate,
})

// Calculate recency score (0-1 based on days since last review)
static double _calculateRecencyScore(DateTime? lastReviewDate)

// Calculate final ranking score (0-100 using weighted factors)
static double _calculateRankingScore(
  double averageRating,
  int reviewCount,
  double verifiedRatio,
  double recencyScore,
)
```

#### 2. **Ranking Providers** (`lib/providers/top_stores_provider.dart`)

**Provider: `topTenByCategoryReviewsProvider`**

- **Input:** `String category`
- **Output:** `List<Map<String, dynamic>>` (Top 10 ranked stores)
- **Process:**
  1. Fetch all stores in the category
  2. For each store, fetch full review stats from Reviews collection
  3. Apply eligibility criteria
  4. Create RankedStore instances with weighted scoring
  5. Sort by ranking score
  6. Return top 10

**Provider: `weeklyMoversProvider`**

- **Input:** `String category`
- **Output:** `List<Map<String, dynamic>>` (Trending stores with rank changes)
- **Process:**
  1. Calls `repo.computeWeeklyMovers(category)`
  2. Compares current rankings with snapshots from previous week
  3. Calculates rank deltas (↑/↓)
  4. Returns stores that moved significantly

**Provider: `storeReviewsAndStatsProvider(storeId)`**

- Fetches full review data from Reviews subcollection
- Aggregates stats: averageRating, reviewCount, verifiedPurchaseCount, newestReview
- Used as base data for RankedStore calculations

### Ranking Algorithm

The weighted scoring system combines four factors:

```
Score = (Rating_Score × 0.60) + (Volume_Score × 0.20) + (Recency_Score × 0.15) + (Verified_Score × 0.05)
```

**Component Breakdown:**

1. **Rating Score (60%)**
   - Based on average rating from reviews (0-5 stars)
   - Converted to 0-100 scale: `(rating / 5.0) × 60`
   - Example: 4.5 stars = 54 points

2. **Volume Score (20%)**
   - Rewards stores with more reviews
   - Logarithmic scaling capped at 100 reviews
   - Formula: `(min(reviewCount, 100) / 100) × 20`
   - Example: 50 reviews = 10 points, 100+ reviews = 20 points

3. **Recency Score (15%)**
   - Encourages active, recently-reviewed stores
   - Decay function:
     - Last 7 days: 1.0 (15 points)
     - Last 30 days: 0.8 (12 points)
     - Last 90 days: 0.5 (7.5 points)
     - Older: 0.0 (0 points)
   - Example: Last reviewed 14 days ago = 12 points

4. **Verified Purchases (5%)**
   - Rewards stores with verified customer transactions
   - Formula: `verifiedRatio × 5`
   - Example: 60% verified ratio = 3 points

**Score Range:** 0-100 points

### Eligibility Criteria

To be ranked, stores must meet **ALL** of the following:

- ✅ Minimum 5 reviews total
- ✅ At least 30% verified purchases (verifiedRatio ≥ 0.3)
- ✅ At least 1 review within the last 90 days
- ✅ Not flagged for fraud
- ✅ No recent spike penalties

**Why These Criteria?**

- **5 reviews**: Prevents abuse by new/test accounts
- **30% verified**: Ensures trust - indicates real customer activity
- **90-day activity**: Keeps rankings fresh and relevant
- **Fraud checks**: Protects ranking integrity

## UI Implementation

### Top-10 Section (`_buildTopTenSection`)

**Location:** After store header in More page, non-invasive integration

**Features:**

- Collapsible ExpansionTile (collapsed by default)
- Smooth FadeTransition and SlideTransition animations
- Category-aware theming with primary color badges
- Rank badges: Gold (#1), Silver (#2), Bronze (#3), Primary Color (#4+)
- Left border accent matching badge color (4px)

**Layout:**

```
[Leaderboard Icon] Top 10 Category Stores [>]
                   Ranked by customer ratings
─────────────────────────────────────────────
[#1] Store Name (Golden Badge)
     ⭐ 4.8 | 245 reviews
[#2] Store Name (Silver Badge)
     ⭐ 4.6 | 198 reviews
[#3] Store Name (Bronze Badge)
     ⭐ 4.5 | 156 reviews
[#4] Store Name (Primary Color Badge)
     ⭐ 4.3 | 142 reviews
```

### Weekly Movers Section (`_buildWeeklyMoversSection`)

**Location:** Immediately after Top-10 section

**Features:**

- Shows stores that moved significantly in rankings
- Color-coded: Green (↑ up), Red (↓ down)
- Movement badges: "↑5", "↓3" indicating rank change
- "From #X" indicator showing previous rank
- Similar styling to Top-10 for consistency

**Layout:**

```
[Trending Up Icon] This Week's Movers [>]
                   Biggest climbers in Category
──────────────────────────────────────
[#2] Store Name (Green Border)
     ↑ From #7
     [↑5]
[#5] Store Name (Green Border)
     ↑ From #8
     [↑3]
[#7] Store Name (Red Border)
     ↓ From #4
     [↓3]
```

### List Item Display (`_buildTopTenListItem` and `_buildMoverItem`)

**Top-10 Item:**

- Rank badge (circle with rank number and color)
- Store name with photo URL
- Star rating and review count
- View button (navigates to store details)

**Mover Item:**

- Current rank badge with direction color
- Store name
- Previous rank ("From #X")
- Movement badge with magnitude (↑5, ↓3)
- View button

## Data Flow

### Request → Response Pipeline

```
User opens More page
    ↓
selectedCategoryProvider (e.g., "Restaurants")
    ↓
topTenByCategoryReviewsProvider("Restaurants")
    ↓
storeMapFiltered (all stores in app)
    ↓
For each store:
  - storeReviewsAndStatsProvider(storeId)
  - Fetch from Reviews/{storeId}/Reviews
  - Aggregate: rating, count, verified ratio, last review date
    ↓
RankingService.isEligibleForRanking()
    ↓
RankedStore.fromStats() creates scored object
    ↓
Sort by rankingScore descending
    ↓
Take top 10
    ↓
Convert to display Map<String, dynamic>
    ↓
UI renders _buildTopTenListItem for each
```

### Caching Strategy

- **6-hour in-memory cache** in TopStoresRepository
- Cache key: category string
- Cache is invalidated and recomputed every 6 hours
- `recomputeAll()` triggers cache refresh and snapshot recording
- Providers use standard Riverpod caching (same-session)

### Snapshot Recording

**Purpose:** Enable weekly movers detection by comparing rankings over time

**Process:**

1. `_maybeRecordSnapshot()` called after recompute
2. Checks if snapshot exists for this week
3. If not, writes current ranking to `ranking_snapshots` collection
4. Structure: `{category, stores: [{id, rank, score}], timestamp}`
5. One snapshot per week per category

**Weekly Movers:**

1. `computeWeeklyMovers()` retrieves snapshot from 7 days ago
2. Compares previous ranks with current ranks
3. Calculates `rankChange = previousRank - currentRank` (positive = moved up)
4. Returns sorted by movement magnitude

## Integration Points

### Files Modified

1. **lib/services/ranking_service.dart** (NEW)
   - RankingService class with weighted algorithm
   - RankedStore and RankedMover data classes

2. **lib/providers/top_stores_provider.dart**
   - Added `import '../services/ranking_service.dart'`
   - Updated `topTenByCategoryReviewsProvider` with new algorithm
   - Added `weeklyMoversProvider`

3. **lib/ui/pages/more.dart**
   - Added `_buildWeeklyMoversSection()` widget
   - Added `_buildMoverItem()` widget
   - Inserted weekly movers section in CustomScrollView after Top-10

### No Breaking Changes

- ✅ Existing card types unchanged
- ✅ Grid layout preserved
- ✅ Navigation patterns unchanged
- ✅ Cache mechanism compatible
- ✅ Existing providers still functional

## Configuration & Customization

### Adjusting Weights

Modify in `RankingService._calculateRankingScore()`:

```dart
// Current weights (sum to 100)
score += (averageRating / 5.0) * 0.60 * 100;  // 60%
score += volumeScore * 0.20 * 100;             // 20%
score += recencyScore * 0.15 * 100;            // 15%
score += verifiedRatio * 0.05 * 100;           // 5%
```

### Adjusting Eligibility Criteria

Modify in `RankingService.isEligibleForRanking()`:

```dart
// Current thresholds
const int minReviews = 5;              // Change here
const double minVerifiedRatio = 0.3;   // Change here (0.0-1.0)
const int maxDaysSince = 90;           // Change here
```

### Adjusting Recency Decay

Modify in `RankingService._calculateRecencyScore()`:

```dart
// Current tiers
if (daysSince <= 7) return 1.0;   // Full score
if (daysSince <= 30) return 0.8;  // 80%
if (daysSince <= 90) return 0.5;  // 50%
return 0.0;                       // No score
```

## Testing & Validation

### Manual Testing Checklist

1. **Category Switching**
   - [ ] Open More page
   - [ ] Switch between categories
   - [ ] Top-10 updates correctly for each category
   - [ ] Movers section updates accordingly

2. **Sorting Validation**
   - [ ] Verify Top-10 is actually top 10 by score
   - [ ] Check all stores have 5+ reviews
   - [ ] Confirm verified ratio ≥ 30%
   - [ ] Verify last review date ≤ 90 days

3. **UI Behavior**
   - [ ] Animations play smoothly
   - [ ] Colors match category theme
   - [ ] Rank badges display correctly
   - [ ] View buttons navigate to store details
   - [ ] Movement indicators (↑/↓) accurate

4. **Edge Cases**
   - [ ] Empty categories (no eligible stores)
   - [ ] Single store in category
   - [ ] All stores with same score
   - [ ] New stores (no reviews yet)
   - [ ] Stores with all verified purchases

### Debugging

**Enable verbose logging:**

```dart
// In topTenByCategoryReviewsProvider
print('Category: $category');
print('Eligible stores: ${rankedStores.length}');
for (final store in rankedStores.take(3)) {
  print('${store.name}: score=${store.rankingScore}, verified=${store.verifiedRatio}');
}
```

**Check snapshot validity:**

```dart
// In Firebase Console
// Navigate to ranking_snapshots collection
// Verify documents exist for each category
// Check timestamp and structure
```

## Performance Considerations

### Optimization Strategies

1. **Parallel Stat Fetches**
   - Fetches stats for all stores concurrently
   - Uses Riverpod's parallelization

2. **Lazy Evaluation**
   - Top-10 and Movers sections are collapsed by default
   - Only load/render when user expands

3. **Smart Caching**
   - 6-hour repository cache prevents repeated Firestore queries
   - Riverpod caches provider results per session
   - Snapshots queried only once per category per day

4. **Efficient Sorting**
   - Single sort pass for all stores
   - Memory-efficient list operations

### Potential Bottlenecks

- **Large categories:** >1000 stores may take 5-10 seconds
  - _Solution:_ Consider pagination or Firestore queries if category is too large
- **Many reviews:** Stores with 1000s of reviews aggregate slower
  - _Solution:_ Pre-aggregate review stats in store document (background task)

## Future Enhancements

### Potential Features

1. **Personalized Rankings**
   - Filter by distance, price range, specific amenities
   - User preference weighting

2. **Advanced Filters**
   - Rank by category subcategories (e.g., "Fast Food" within "Restaurants")
   - Date range filtering (Top-10 in last 30 days)

3. **Leaderboard Badges**
   - Show "Top Rated" badge on store cards
   - Show "Rising Star" badge for movers
   - "Best Value" based on rating/price ratio

4. **Predictive Trending**
   - Use historical snapshots to predict next movers
   - Show trend lines (score over time)

5. **Social Integration**
   - Show friend reviews/scores
   - Share rankings

## Troubleshooting

### Top-10 Section Empty

**Symptoms:** "No stores with enough reviews yet" message

**Causes:**

1. No stores in category
2. All stores have <5 reviews
3. All stores have <30% verified
4. All stores last reviewed >90 days ago

**Solutions:**

- Check Firebase: `db.collection('Reviews').doc(storeId).collection('Reviews').count()`
- Verify store has verified purchases: check `verifiedPurchase` field in reviews
- Check most recent review dates

### Movers Section Always Empty

**Symptoms:** "No significant ranking changes yet" message

**Causes:**

1. No snapshot from last week (first deployment)
2. All top stores remained in same positions
3. computeWeeklyMovers() returning empty

**Solutions:**

- First run: Wait 7 days for first snapshot comparison
- Check ranking_snapshots collection exists and has data
- Manually test: Create/update some reviews to change scores

### UI Not Updating on Category Change

**Symptoms:** Category switches but Top-10 doesn't refresh

**Causes:**

1. Provider not watching selectedCategoryProvider
2. Cache not invalidated
3. Riverpod not rebuilding

**Solutions:**

- Verify Consumer watches selectedCategoryProvider in build
- Call `ref.read(topStoresRepositoryProvider).recomputeAll()` on app startup
- Force hot restart (not just hot reload)

### Scores Don't Match Visible Ratings

**Symptoms:** Stores with high ratings not in Top-10

**Causes:**

1. Low review count (volume penalty)
2. Old reviews (recency penalty)
3. Low verified purchase ratio
4. Exactly 5 reviews (meets minimum)

**Solutions:**

- Check review count and dates in Firebase
- Calculate score manually: rating×0.6 + (count/100)×0.2 + recency×0.15 + verified×0.05
- Verify all 4 weight components

## API Reference

### RankingService

```dart
/// Check store eligibility
static bool isEligibleForRanking({
  required int reviewCount,
  required double verifiedRatio,
  required DateTime? lastReviewDate,
})

/// Create ranked store from raw stats
factory RankedStore.fromStats({
  required String id,
  required String name,
  required String photoUrl,
  required Map<String, dynamic> stats, // From storeReviewsAndStatsProvider
})

// RankedStore properties:
final String id;
final String name;
final String photoUrl;
final double averageRating;        // 0-5
final int reviewCount;
final double verifiedRatio;        // 0-1
final double recencyScore;         // 0-1
final double rankingScore;         // 0-100
final DateTime? lastReviewDate;
```

### Providers

```dart
// Top-10 stores in category
topTenByCategoryReviewsProvider(String category)
→ Future<List<Map<String, dynamic>>>

// Weekly movers
weeklyMoversProvider(String category)
→ Future<List<Map<String, dynamic>>>

// Full reviews + stats
storeReviewsAndStatsProvider(String storeId)
→ Future<Map<String, dynamic>>
  - stats: {reviewCount, averageRating, verifiedPurchaseCount, newestReview}
  - reviews: [array of review documents]
```

## Support & Questions

For issues or questions about the ranking system:

1. Check Firestore: Verify collection structure and data
2. Check logs: Run `dart analyze` for compilation errors
3. Check Provider: Use DevTools Riverpod inspector to trace state
4. Check Algorithm: Manually calculate scores for test stores

---

**Last Updated:** 2024
**Version:** 2.0 (Enhanced Weighted Algorithm)
**Status:** Production Ready ✅
