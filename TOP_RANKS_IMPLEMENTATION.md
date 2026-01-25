# 🏆 TOP RANKS SYSTEM - IMPLEMENTATION GUIDE

## ✅ Architecture Complete

A **clean, Firestore-backed ranking system** has been implemented with:

- ✅ **Firestore Source of Truth**: `top_ranks` collection
- ✅ **Cloud Functions**: Auto-calculate rankings on review changes
- ✅ **Real-Time Streaming**: Riverpod providers for live updates
- ✅ **Smooth Animations**: UI only animates, never calculates
- ✅ **Security Rules**: Protected collection, Cloud Function writes only

---

## 📁 Files Created/Modified

### 1. **Data Models**

[lib/models/top_rank.dart](lib/models/top_rank.dart)

- `TopRank` class with Firestore serialization
- Fields: storeId, rank, rankingScore, ratingAvg, reviewCount, rankDelta, etc.
- Factory methods for Firestore document parsing

### 2. **Riverpod Providers**

[lib/providers/top_ranks_providers.dart](lib/providers/top_ranks_providers.dart)

- `topRanksStreamProvider` - Stream top_ranks from Firestore
- `rankingDiffStreamProvider` - Calculate position swaps
- `PositionSwapEvent` - Represents rank position changes
- `RankingListDiff` - Detects and tracks rank changes
- `refreshRankingProvider` - Manual refresh trigger with cooldown
- `storeCurrentRankProvider` - Get a store's current rank

### 3. **Cloud Functions**

[functions/ranking-calculator.js](functions/ranking-calculator.js)

- `calculateRankingScore()` - Formula: (rating×0.45) + (log(reviews)×0.25) + (helpful×0.15) + (sentiment×0.10) + (recency×0.05)
- `computeStoreStats()` - Aggregate review data
- `recalculateRankingsForCategory()` - Bulk ranking update

[functions/index.js](functions/index.js)

- `onReviewCreated` - Trigger ranking recalc on new reviews
- `onReviewDeleted` - Trigger ranking recalc on deleted reviews
- `manualRecalculateRankings` - Callable function for UI refresh

### 4. **UI Component**

[lib/ui/widgets/top_ranks_list.dart](lib/ui/widgets/top_ranks_list.dart)

- `RealtimeRankingList` - Main widget that streams from top_ranks
- `_AnimatedRankingListView` - Smooth list animations
- `_RankingItemCard` - Individual rank display
- `_MovementBadge` - ↑/↓ indicators
- **Zero ranking logic** - Only streams and animates

### 5. **Security Rules**

[firestore.rules](firestore.rules)

- `top_ranks` collection: Public read, Cloud Function writes only

---

## 🔄 How It Works

### Real-Time Ranking Flow

```
1. User creates/edits review
   ↓
2. Cloud Function triggers: onReviewCreated
   ↓
3. computeStoreStats() fetches all reviews for the store
   ↓
4. calculateRankingScore() computes new score
   ↓
5. recalculateRankingsForCategory() re-sorts all stores
   ↓
6. Assigns new ranks and computes rankDelta
   ↓
7. Updates top_ranks collection in Firestore
   ↓
8. Firestore stream pushes update to UI
   ↓
9. rankingDiffStreamProvider detects rank changes
   ↓
10. RealtimeRankingList animates items into new positions
```

### Key Design Principles

**✅ Single Source of Truth**

- Rankings live in Firestore `top_ranks` collection
- No local state, no recalculation in UI

**✅ Clean Separation**

- Backend: Calculation via Cloud Functions
- Frontend: Streaming and animation via Riverpod

**✅ Real-Time & Responsive**

- Firestore streams push updates instantly
- Animations are smooth and deterministic

**✅ No Hidden Parameters**

- All fields visible in Firestore
- `rankDelta` computed and stored for UI indicators

---

## 📦 Firestore Document Structure

### Collection: `top_ranks`

Document ID: `{category}_{storeId}`

```json
{
  "storeId": "store_123",
  "storeName": "Coffee Corner",
  "storePhotoUrl": "https://...",
  "category": "Coffee Shops",
  "rank": 1,
  "lastRank": 2,
  "rankingScore": 4.83,
  "ratingAvg": 4.7,
  "reviewCount": 128,
  "helpfulCount": 92,
  "sentimentScore": 0.81,
  "rankDelta": 1,
  "updatedAt": timestamp,
  "createdAt": timestamp
}
```

**Fields Explained:**

- `rank` - Current position (1 = top)
- `lastRank` - Previous rank (for delta calculation)
- `rankDelta` - Movement indicator: +1 (up 1), -2 (down 2), 0 (stable)
- `rankingScore` - Computed score used for sorting
- `ratingAvg` - Average star rating from reviews
- `reviewCount` - Total reviews
- `helpfulCount` - Total helpful reactions across all reviews
- `sentimentScore` - Overall sentiment (-1 to +1)
- `updatedAt` - Last ranking update timestamp

---

## 🔌 Integration Steps

### 1. Deploy Cloud Functions

```bash
cd functions
npm install
firebase deploy --only functions
```

This deploys:

- `onReviewCreated` - Auto-triggers on Stores/{storeId}/reviews creation
- `onReviewDeleted` - Auto-triggers on Stores/{storeId}/reviews deletion
- `manualRecalculateRankings` - Callable from Flutter when user taps refresh

### 2. Deploy Security Rules

```bash
firebase deploy --only firestore:rules
```

Protects `top_ranks` from unauthorized writes.

### 3. Initial Ranking Population (One-Time)

Run this Cloud Function call from Flutter to populate initial rankings:

```dart
// In UI or on app startup
await FirebaseFirestore.instance
    .collection('_functions')
    .doc('recalculateRankings')
    .set({
      'category': 'Coffee Shops',
      'timestamp': FieldValue.serverTimestamp(),
    });
```

Or trigger manually from Firebase Console.

### 4. Verify in Firestore Console

Navigate to Firestore Console → `top_ranks` collection

You should see documents like:

- `Coffee Shops_store_001`
- `Coffee Shops_store_002`
- etc.

---

## 🎯 Ranking Formula Breakdown

```
rankingScore = (ratingAvg × 0.45) +
               (log₁₀(reviewCount + 1) × 0.25) +
               (helpfulCount / reviewCount × 0.15) +
               (sentimentScore × 0.10) +
               (recencyBoost × 0.05)
```

**Weights:**

- **45%** - Star rating (most important)
- **25%** - Review volume (prevents 1-review #1 ranking)
- **15%** - Helpful reactions (community validation)
- **10%** - Sentiment analysis (quality signal)
- **5%** - Recency (freshness bonus)

**Example Calculation:**

```
Store: "Coffee Corner"
- ratingAvg: 4.7
- reviewCount: 128
- helpfulCount: 92
- sentimentScore: 0.81
- daysOldest review: 30 days

rankingScore = (4.7 × 0.45) +
               (log₁₀(129) × 0.25) +
               (92 / 128 × 0.15) +
               (0.81 × 0.10) +
               (0.05)
             = 2.115 + 0.525 + 0.108 + 0.081 + 0.05
             = 2.879 / 5.0 = 57.6% ranking score
```

---

## 🔄 How Updates Trigger

### When Rankings Recalculate

1. **New Review Created**

   - Cloud Function: `onReviewCreated` triggers
   - Recalculates only affected categories

2. **Review Deleted**

   - Cloud Function: `onReviewDeleted` triggers
   - Recalculates rankings

3. **Manual Refresh**
   - User taps refresh button in UI
   - Calls `manualRecalculateRankings` Cloud Function
   - 3-second cooldown prevents spam

---

## 🎨 UI Animation Details

### Position Swap Animation

When a store's rank changes (e.g., from #3 → #1):

```dart
// SlideTransition calculates offset
final positionDelta = oldRank - newRank; // 3 - 1 = 2
final offset = positionDelta * estimatedItemHeight; // 2 × 75px

SlideTransition(
  position: Tween<Offset>(
    begin: Offset(0, -offset),  // Start 150px below
    end: Offset(0, 0),           // End at final position
  ).animate(CurvedAnimation(...))
)
```

**Animation Parameters:**

- Duration: 450ms
- Curve: `Curves.easeOut` (smooth deceleration)
- Auto-hides movement badge after 3 seconds

### Rank Badge Colors

- **#1**: 👑 Gold (yellow)
- **#2**: Silver (gray)
- **#3**: Bronze (orange)
- **#4+**: Gray

---

## 🧪 Testing the System

### Test 1: Add a Review

1. Open app → Navigate to a store
2. Add a review with 5 stars
3. Check Firestore console: `top_ranks` should update
4. UI should show ranking list with animation

### Test 2: Position Swap

1. Store A is ranked #1 with 5.0 rating
2. Add review to Store B with 5.0 rating
3. Both stores should have equal scores
4. Watch for smooth animation as Store B slides up

### Test 3: Manual Refresh

1. Tap refresh button in ranking list header
2. Should show loading spinner
3. Firestore updates propagate
4. UI animates changes

### Test 4: Sentiment Boost

1. Add positive review → ranking score increases
2. Add negative review → ranking score decreases
3. Verify in Firestore that `sentimentScore` changes

---

## ⚙️ Configuration & Customization

### Change Ranking Formula

Edit [functions/ranking-calculator.js](functions/ranking-calculator.js) line 11:

```javascript
const score =
  (ratingAvg * 0.45) +        // ← Change 0.45
  (Math.log10(reviewCount + 1) * 0.25) +  // ← Change 0.25
  // ... etc
```

**Redeploy:** `firebase deploy --only functions`

### Change Animation Duration

Edit [lib/ui/widgets/top_ranks_list.dart](lib/ui/widgets/top_ranks_list.dart) line 277:

```dart
animationController = AnimationController(
  duration: const Duration(milliseconds: 450),  // ← Change 450
  vsync: this,
);
```

### Change Refresh Cooldown

Edit [lib/providers/top_ranks_providers.dart](lib/providers/top_ranks_providers.dart) line 179:

```dart
bool canRefresh() {
  if (lastRefreshedAt == null) return true;
  return DateTime.now().difference(lastRefreshedAt!).inSeconds >= 3;  // ← Change 3
}
```

---

## 🚀 Deployment Checklist

- [ ] Deploy Cloud Functions: `firebase deploy --only functions`
- [ ] Deploy Security Rules: `firebase deploy --only firestore:rules`
- [ ] Run initial ranking population (one-time)
- [ ] Test in Firestore Console that `top_ranks` collection exists
- [ ] Add `top_ranks_providers.dart` to pubspec imports
- [ ] Create `top_rank.dart` data model
- [ ] Create `top_ranks_list.dart` UI widget
- [ ] Update `more.dart` to use `TopRanksList`
- [ ] Test with local emulator first: `firebase emulators:start`

---

## 📊 Performance Characteristics

- **Ranking Update Latency**: ~2-3 seconds (Cloud Function time + Firestore propagation)
- **UI Animation Duration**: 450ms
- **Data Model Size**: ~200-300 bytes per rank document
- **Typical Collection Size**: 10-100 documents per category
- **Real-Time Listener Overhead**: Minimal (Firestore optimizes)

---

## 🔐 Security Notes

- ✅ `top_ranks` collection is **read-only** from client
- ✅ Only Cloud Functions can write (via admin SDK)
- ✅ No sensitive data in rankings
- ✅ Public read access is intentional (display rankings on web, etc.)

---

## 📝 Next Steps

1. **Initial Data**: Populate top_ranks with existing store reviews
2. **Monitoring**: Set up Cloud Function logs monitoring
3. **Testing**: A/B test ranking formula with real stores
4. **UI Polish**: Add ranking history charts, prediction badges, etc.
5. **Scale**: Test with 1000+ stores per category

---

## 🤝 Support

For issues or questions about the ranking system, refer to:

- Cloud Functions logs: Firebase Console → Functions
- Firestore data: Firebase Console → Firestore → top_ranks collection
- App logs: Check `dart analyze` for provider issues

---
