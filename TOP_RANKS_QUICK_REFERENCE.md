# 🏆 TOP RANKS SYSTEM - QUICK REFERENCE

## 🎯 What Is This?

A **Firestore-backed ranking system** where:

- Rankings are **computed once** and stored in the `top_ranks` collection
- The **UI only streams and animates** (no calculations)
- Rankings update **in real-time** when reviews change
- Position swaps are **smooth and deterministic**

---

## 🔧 For Developers

### Import & Use the Ranking List

```dart
import 'package:myagoraz/ui/widgets/top_ranks_list.dart';
import 'package:myagoraz/providers/top_ranks_providers.dart';

// In your widget:
RealtimeRankingList(
  category: 'Coffee Shops',
  limit: 10,
  showTop3Highlight: true,
)
```

### Access a Store's Current Rank

```dart
final rankAsync = ref.watch(storeCurrentRankProvider(storeId));

rankAsync.when(
  data: (topRank) {
    if (topRank != null) {
      print('Store rank: ${topRank.rank}');
      print('Score: ${topRank.rankingScore}');
    }
  },
  loading: () => CircularProgressIndicator(),
  error: (e, _) => Text('Error loading rank'),
);
```

### Trigger Manual Ranking Refresh

```dart
ref.read(refreshRankingProvider.notifier).requestRefresh('Coffee Shops');
```

### Watch Ranking Changes (Diffs)

```dart
final diffAsync = ref.watch(rankingDiffStreamProvider('Coffee Shops'));

diffAsync.when(
  data: (diff) {
    if (diff.hasChanges) {
      print('${diff.swaps.length} stores moved position');
      for (final swap in diff.swaps) {
        print('${swap.storeId}: rank ${swap.fromRank} → ${swap.toRank}');
      }
    }
  },
  // ...
);
```

---

## 📱 UI Components

### RealtimeRankingList Widget

Main widget for displaying rankings.

**Parameters:**

- `category` (String, required) - Category to rank (e.g., "Coffee Shops")
- `limit` (int?, optional) - Limit to top N stores (default: all)
- `showTop3Highlight` (bool, default: true) - Highlight top 3 with special styling
- `onStoreTap` (VoidCallback?, optional) - Callback when store card is tapped

**Example:**

```dart
RealtimeRankingList(
  category: category,
  limit: 10,
  showTop3Highlight: true,
  onStoreTap: () => print('Store tapped'),
)
```

---

## 🧠 Data Flow

```
Review Created/Updated
    ↓
Cloud Function: onReviewCreated
    ↓
computeStoreStats() → get all reviews
    ↓
calculateRankingScore() → compute score
    ↓
recalculateRankingsForCategory() → re-sort & assign ranks
    ↓
Update Firestore: top_ranks collection
    ↓
Firestore Stream: Push to listeners
    ↓
Riverpod: topRanksStreamProvider emits new list
    ↓
rankingDiffStreamProvider: Detect changes
    ↓
UI: _AnimatedRankingListView animates position swaps
    ↓
✨ Smooth rank animation complete
```

---

## 📊 Firestore Schema

### Collection: top_ranks

Document ID format: `{category}_{storeId}`

Example: `Coffee Shops_store_abc123`

**Fields:**

| Field            | Type        | Description                           |
| ---------------- | ----------- | ------------------------------------- |
| `storeId`        | string      | Reference to store                    |
| `storeName`      | string      | Store display name                    |
| `storePhotoUrl`  | string      | Store image URL                       |
| `category`       | string      | Category this ranking is for          |
| `rank`           | int         | Current rank (1 = top)                |
| `lastRank`       | int \| null | Previous rank                         |
| `rankingScore`   | double      | Computed score (0-5)                  |
| `ratingAvg`      | double      | Average star rating                   |
| `reviewCount`    | int         | Total reviews                         |
| `helpfulCount`   | int         | Total helpful reactions               |
| `sentimentScore` | double      | Sentiment (-1 to +1)                  |
| `rankDelta`      | int         | Rank change (for animation indicator) |
| `updatedAt`      | timestamp   | Last update                           |
| `createdAt`      | timestamp   | First ranking creation                |

---

## 🔢 Ranking Formula

```
rankingScore = (ratingAvg × 0.45) +
               (log₁₀(reviewCount + 1) × 0.25) +
               (helpfulCount / reviewCount × 0.15) +
               (sentimentScore × 0.10) +
               (recencyBoost × 0.05)
```

**Weights:**

- 45% - Star rating (most important)
- 25% - Review volume (logarithmic)
- 15% - Helpful reactions
- 10% - Sentiment
- 5% - Recency

---

## 🎬 Animation Details

When a store's rank changes:

1. Old rank & new rank are compared
2. Position delta is calculated: `oldRank - newRank`
3. Offset is computed: `delta × itemHeight`
4. SlideTransition animates from offset → 0
5. Duration: 450ms, Curve: easeOut
6. Movement badge (↑/↓) appears for 3 seconds

---

## ⚙️ Cloud Functions

### Exported Functions

#### onReviewCreated

Triggers on: `Stores/{storeId}/reviews/{reviewId}` creation

Auto-recalculates rankings for all affected categories.

#### onReviewDeleted

Triggers on: `Stores/{storeId}/reviews/{reviewId}` deletion

Auto-recalculates rankings.

#### manualRecalculateRankings

Callable function. Usage:

```dart
final result = await FirebaseFunctions.instance
    .httpsCallable('manualRecalculateRankings')
    .call({'category': 'Coffee Shops'});
```

---

## 🧪 Testing

### Local Testing (Emulator)

```bash
firebase emulators:start
```

Then in Flutter, use emulator config.

### Production Testing

1. Add a review to a store
2. Open Firestore Console → top_ranks collection
3. Verify document updated with new rank
4. Check UI for smooth animation

### Debug Logging

Enable in Cloud Functions [functions/index.js](functions/index.js):

```javascript
console.log("Updating rankings for category:", category);
```

View logs in Firebase Console → Cloud Functions → Logs.

---

## 🔐 Security

- ✅ `top_ranks` is public read-only
- ✅ Only Cloud Functions can write (admin SDK)
- ✅ No authentication required to view rankings
- ✅ Protected by Firestore rules

See [firestore.rules](firestore.rules) for details.

---

## 📍 File Locations

| File                                     | Purpose                         |
| ---------------------------------------- | ------------------------------- |
| `lib/models/top_rank.dart`               | TopRank data model              |
| `lib/providers/top_ranks_providers.dart` | Riverpod providers & diff logic |
| `lib/ui/widgets/top_ranks_list.dart`     | Main UI component               |
| `functions/ranking-calculator.js`        | Ranking formula & calculation   |
| `functions/index.js`                     | Cloud Function triggers         |
| `firestore.rules`                        | Security rules                  |

---

## 🚀 Deployment

```bash
# Deploy Cloud Functions
cd functions && npm install && firebase deploy --only functions

# Deploy Firestore Rules
firebase deploy --only firestore:rules

# Deploy both
firebase deploy --only functions,firestore:rules
```

---

## 🐛 Troubleshooting

### Rankings not updating?

1. Check Cloud Function logs: Firebase Console → Functions → Logs
2. Verify Firestore rules allow cloud function writes
3. Ensure review has required fields: `rating`, `createdAt`, `userId`

### Animations not smooth?

1. Check if `rankingDiffStreamProvider` is detecting swaps
2. Verify `animationController.forward()` is called
3. Try increasing `Duration(milliseconds: 450)` to 600ms

### Rankings showing old data?

1. Clear app cache and restart
2. Manually call `manualRecalculateRankings`
3. Check Firestore for stale documents

---

## 💡 Tips & Tricks

**Show only top 5 stores:**

```dart
RealtimeRankingList(category: 'Coffee Shops', limit: 5)
```

**Hide top 3 highlighting:**

```dart
RealtimeRankingList(showTop3Highlight: false)
```

**Refresh with cooldown:**

```dart
// Built-in 3-second cooldown to prevent spam
ref.read(refreshRankingProvider.notifier).requestRefresh(category);
```

**Get a store's rank:**

```dart
final rank = ref.watch(storeCurrentRankProvider(storeId));
```

---

## 📞 Support

For issues:

1. Check [TOP_RANKS_IMPLEMENTATION.md](TOP_RANKS_IMPLEMENTATION.md) for detailed docs
2. Review Cloud Function logs
3. Verify Firestore data structure
4. Check console for Dart/Flutter errors

---

**Last Updated**: January 15, 2026
**Version**: 1.0 (Clean Architecture Release)
