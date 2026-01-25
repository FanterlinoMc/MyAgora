# Top-10 Ranking Implementation - Reviews Collection Based

## Overview

This document describes the complete implementation of a **Category-Based Top-10 Ranking System** using actual review data from the Firestore Reviews collection in the More page.

## Architecture

### 1. **Provider Layer** (`lib/providers/top_stores_provider.dart`)

#### New Provider: `topTenByCategoryReviewsProvider`

```dart
final topTenByCategoryReviewsProvider = FutureProvider.family<
    List<Map<String, dynamic>>,
    String>((ref, category) async {
  // Takes category as parameter
  // Returns top 10 stores ranked by review ratings
})
```

**How It Works:**

1. Watches `storeMapFiltered` to get all stores in the category
2. For each store, fetches `storeRatingStatsProvider(storeId)`
3. Filters stores with minimum 5 reviews
4. Calculates ranking score: `rating * (1 + log(reviewCount + 1) / 10)`
5. Sorts by score descending, then by review count descending
6. Returns top 10 stores

**Data Structure Returned:**

```dart
{
  'id': String,                      // Store ID
  'storeName': String,               // Store name
  'photoUrl': String,                // Store image URL
  'averageRating': double,           // Average rating from reviews (1-5)
  'reviewCount': int,                // Total review count
  'score': double,                   // Calculated ranking score
}
```

### 2. **UI Layer** (`lib/ui/pages/more.dart`)

#### Page Integration

The Top-10 section is inserted in `CustomScrollView` after the store count header:

```dart
SliverToBoxAdapter(
  child: Consumer(
    builder: (context, ref2, _) {
      final selected = ref.watch(selectedCategoryProvider) ?? 'All';
      final categoryTheme = _getCategoryTheme(selected);
      return _buildTopTenSection(context, ref2, selected, categoryTheme);
    },
  ),
),
```

#### Widget: `_buildTopTenSection()`

**Features:**

- Collapsible ExpansionTile (saves screen space)
- Animated entry using `_fadeAnimation` and `_slideAnimation`
- Responsive to category changes
- Shows loading state during fetch
- Handles empty states gracefully

**Visual Design:**

- Icon: Leaderboard emoji/icon
- Title: "Top 10 [Category] Stores"
- Subtitle: "Ranked by customer ratings"
- Background: Surface variant with opacity

**States Handled:**

- ✅ **Data**: Displays ranked list of stores
- ⏳ **Loading**: Shows centered spinner
- ❌ **Error**: Renders nothing (graceful degradation)
- 📭 **Empty**: Shows "No stores with enough reviews yet"

#### Widget: `_buildTopTenListItem()`

**Design Elements:**

1. **Rank Badge** (Left)

   - Gold for #1 (Colors.amber)
   - Silver for #2 (Colors.grey.shade400)
   - Bronze for #3 (Colors.orange.shade700)
   - Primary color for #4-10
   - Displays: `#1`, `#2`, etc.
   - Size: 40x40 with rounded corners

2. **Left Border** (Visual Accent)

   - Colored bar matching badge color
   - Width: 4px
   - Provides visual hierarchy

3. **Store Info** (Center)

   - **Title**: Store name (bold, 14px)
   - **Rating**: Star icon + decimal rating (e.g., "4.8")
   - **Review Count**: "(25 reviews)" in muted color

4. **View Button** (Right)
   - Primary color background
   - White text
   - Size: Compact, height 34px
   - Click handler: Routes to store profile

**Container Styling:**

- Background: White/surface color
- Border: Left border with badge color
- Border radius: 10px
- Padding: 12px symmetric vertical, 16px horizontal

**Spacing:**

- Vertical padding: 4px between items
- Horizontal margin: 16px
- Gap between elements: 12px

## Ranking Algorithm

### Score Calculation

```
score = averageRating * (1 + log(reviewCount + 1) / 10)
```

**Rationale:**

- **Base**: Uses average rating from reviews (most important)
- **Multiplier**: Logarithmic boost based on review count
- **Log scaling**: Prevents too much weight on volume alone
- **Formula outcome**:
  - 5-star store with 5 reviews: ~5.0 × 1.07 = 5.35
  - 5-star store with 100 reviews: ~5.0 × 1.24 = 6.20
  - 4-star store with 1000 reviews: ~4.0 × 1.42 = 5.68

### Sort Order

1. **Primary**: By calculated `score` (descending)
2. **Secondary**: By `reviewCount` (descending, breaks ties)

### Eligibility Criteria

- **Minimum reviews**: 5 reviews required
- **Valid rating**: Must have `averageRating` from reviews collection
- **Category match**: Must belong to selected category

## Data Flow

```
Store Category Selection
         ↓
topTenByCategoryReviewsProvider
         ↓
┌─────────────────────────────┐
│ storeMapFiltered            │ (All stores)
│ + Category Filter           │
└────────────┬────────────────┘
             ↓
  For each store: Fetch storeRatingStatsProvider
             ↓
┌─────────────────────────────┐
│ Filter: reviewCount >= 5    │
│ Calculate: ranking score    │
└────────────┬────────────────┘
             ↓
  Sort by score, then reviewCount
             ↓
  Take top 10
             ↓
  _buildTopTenSection renders
  _buildTopTenListItem for each store
             ↓
User sees ranked list with animations
```

## Integration with Existing Code

### No Breaking Changes

- ✅ Grid layout unchanged
- ✅ Existing providers untouched (except one new provider added)
- ✅ Category theming reused (`_getCategoryTheme()`)
- ✅ Navigation handler reused (`_handleStoreTap()`)
- ✅ Animations reused (`_fadeAnimation`, `_slideAnimation`)

### Existing Dependencies Used

- `selectedCategoryProvider`: Category selection
- `storeMapFiltered`: All stores for category
- `storeRatingStatsProvider`: Review aggregation
- `cacheState`: User location/navigation
- `_getCategoryTheme()`: Color scheme per category

## Performance Considerations

### Optimizations

1. **Lazy Loading**: Top-10 only renders when ExpansionTile is expanded
2. **Caching**: Riverpod caches rating stats per store
3. **Parallel Fetching**: Async/await handles multiple review fetches efficiently
4. **Graceful Degradation**: Errors don't break the page

### Potential Bottlenecks

1. **Initial Load**: If many stores have few reviews, filtering could take time
2. **Firestore Reads**: Fetching reviews for 20+ stores uses multiple reads
3. **Calculation**: Logarithm calculation is negligible

### Future Optimizations

1. Server-side ranking via Cloud Functions
2. Pre-calculated rankings updated daily
3. Bulk review stat fetching in single query
4. Caching with TTL invalidation

## Customization Points

### Minimum Review Threshold

In `topTenByCategoryReviewsProvider`:

```dart
if (reviewCount >= 5) {  // Change this value
```

### Ranking Formula

```dart
final scoreMultiplier = 1.0 + (log(reviewCount.toDouble() + 1) / 10.0);
```

Adjust divisor (currently 10) to change log weight.

### Visual Styling

- Badge colors: `_buildTopTenListItem()` constructor
- Container decoration: `BorderRadius`, `BoxDecoration`
- Button colors: `primaryColor` from theme
- Typography: `TextStyle` properties

### Animation

```dart
FadeTransition(opacity: _fadeAnimation, ...)
SlideTransition(position: _slideAnimation, ...)
```

Uses existing animation controllers from `initState`.

## Testing Checklist

- [ ] Top-10 section appears below store count header
- [ ] Section is collapsible (not expanded by default)
- [ ] Clicking expand shows loading spinner
- [ ] Correct stores appear with correct rankings
- [ ] Average ratings match reviews collection data
- [ ] Review counts are accurate
- [ ] Stores with <5 reviews are filtered out
- [ ] Clicking "View" navigates to store profile
- [ ] Different categories show different Top-10 lists
- [ ] Visual styling matches category theme
- [ ] Animations work smoothly
- [ ] Empty state shows when no stores qualify
- [ ] Error state handled gracefully

## Troubleshooting

### Problem: Blank Top-10 Section

**Cause**: No stores have 5+ reviews in category
**Solution**: Lower minimum review threshold or add reviews in Firestore

### Problem: Incorrect Ratings

**Cause**: Review collection not properly formatted
**Solution**: Verify Reviews collection path: `Reviews/{storeId}/Reviews/`

### Problem: Slow Loading

**Cause**: Many stores with many reviews
**Solution**: Consider pre-calculation or pagination

### Problem: Rankings Not Updating

**Cause**: Cached provider results
**Solution**: Use `ref.refresh(topTenByCategoryReviewsProvider(category))` to invalidate

## Future Enhancements

1. **Week-over-Week Ranking Changes**: Show if store moved up/down
2. **Trending Tab**: Hot stores with most recent reviews
3. **Share Rankings**: Allow users to share Top-10 lists
4. **Personalized Ranking**: Rank by stores near user location
5. **Time-based Filters**: "Top 10 This Month" vs "All Time"
6. **Search Integration**: Quick link to find store in Top-10
7. **Analytics**: Track which Top-10 stores users click on

## File Changes Summary

**Files Modified:**

1. `lib/providers/top_stores_provider.dart`

   - Added `topTenByCategoryReviewsProvider`
   - Added imports: `log`, `streams_providers`

2. `lib/ui/pages/more.dart`
   - Added `_buildTopTenSection()` widget
   - Added `_buildTopTenListItem()` widget
   - Inserted Top-10 section in CustomScrollView
   - No changes to existing grid layout

**Files NOT Modified:**

- All other providers
- All other UI pages
- Repository layer
- Navigation/routing

## Code Quality

- ✅ Follows existing naming conventions
- ✅ Consistent with Riverpod patterns
- ✅ Proper null safety and error handling
- ✅ Comprehensive animations
- ✅ Responsive design
- ✅ Accessibility considerations (semantic icons)
- ✅ No breaking changes
- ✅ Matches existing code style
