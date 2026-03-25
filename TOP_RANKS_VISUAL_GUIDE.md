# 🏆 TOP RANKS VISUAL GUIDE

## System Overview

```
╔════════════════════════════════════════════════════════════════╗
║                    myagoraz RANKING SYSTEM                  ║
║                  Firestore-Backed • Real-Time                   ║
╚════════════════════════════════════════════════════════════════╝

                          USER ACTIONS
                               │
                    ┌──────────┼──────────┐
                    │          │          │
            Add Review  Edit Review  Delete Review
                    │          │          │
                    └──────────┼──────────┘
                               │
                               ↓
                  ┌─────────────────────────┐
                  │  Firestore Trigger       │
                  │  onReviewCreated/        │
                  │  onReviewDeleted         │
                  └────────────┬────────────┘
                               │
                               ↓
                  ┌─────────────────────────┐
                  │  Cloud Function          │
                  │  Recalculate Ranking     │
                  │  - Fetch reviews         │
                  │  - Compute score         │
                  │  - Re-sort stores        │
                  │  - Assign new ranks      │
                  │  - Write to top_ranks    │
                  └────────────┬────────────┘
                               │
                               ↓
                  ┌─────────────────────────┐
                  │  Firestore               │
                  │  top_ranks Collection    │
                  │  (Source of Truth)       │
                  └────────────┬────────────┘
                               │
                               ↓
                  ┌─────────────────────────┐
                  │  Firestore Stream        │
                  │  Push to all listeners   │
                  └────────────┬────────────┘
                               │
                               ↓
                  ┌─────────────────────────┐
                  │  Riverpod Provider       │
                  │  topRanksStreamProvider  │
                  │  rankingDiffStreamProvider
                  └────────────┬────────────┘
                               │
                               ↓
                  ┌─────────────────────────┐
                  │  Flutter UI              │
                  │  RealtimeRankingList     │
                  │  - Animate swaps         │
                  │  - Show movement badges  │
                  │  - Display rankings      │
                  └─────────────────────────┘
```

---

## Firestore Data Model

### Collection: top_ranks

```
📦 top_ranks (Collection)
│
├─ 📄 Coffee Shops_store_001
│  ├─ storeId: "store_001"
│  ├─ storeName: "Coffee Corner" ☕
│  ├─ rank: 1 👑
│  ├─ lastRank: 2
│  ├─ rankDelta: +1 ↑ (moved up 1)
│  ├─ rankingScore: 4.83
│  ├─ ratingAvg: 4.7 ⭐
│  ├─ reviewCount: 128 💬
│  ├─ helpfulCount: 92 👍
│  ├─ sentimentScore: 0.81 😊
│  ├─ updatedAt: 2026-01-15T10:30:00Z
│  └─ createdAt: 2025-12-01T09:00:00Z
│
├─ 📄 Coffee Shops_store_002
│  ├─ storeId: "store_002"
│  ├─ storeName: "Brew Haven" ☕
│  ├─ rank: 2 🥈
│  ├─ lastRank: 1
│  ├─ rankDelta: -1 ↓ (moved down 1)
│  ├─ rankingScore: 4.79
│  ├─ ratingAvg: 4.6 ⭐
│  ├─ reviewCount: 145 💬
│  ├─ helpfulCount: 88 👍
│  ├─ sentimentScore: 0.78 😊
│  └─ ...
│
└─ 📄 Coffee Shops_store_003
   ├─ storeId: "store_003"
   ├─ storeName: "Espresso Lab" ☕
   ├─ rank: 3 🥉
   ├─ lastRank: 3
   ├─ rankDelta: 0 ⚫ (stable)
   ├─ rankingScore: 4.71
   └─ ...
```

---

## Ranking Formula Visualization

```
RANKING SCORE CALCULATION
═══════════════════════════

Input: Review Data from store
  • ratingAvg: 4.7/5.0
  • reviewCount: 128
  • helpfulCount: 92
  • sentimentScore: 0.81 (range: -1 to +1)
  • daysOldest: 30 days

Formula Components:
┌─────────────────────────────────────────┐
│ 1. Base Rating (45%)                    │
│    4.7 × 0.45 = 2.115                   │ 🌟
│    ↳ Most important: star rating         │
└─────────────────────────────────────────┘

┌─────────────────────────────────────────┐
│ 2. Review Volume (25%)                  │
│    log₁₀(128+1) × 0.25 = 0.525           │ 📊
│    ↳ Prevents 1-review ranking #1        │
└─────────────────────────────────────────┘

┌─────────────────────────────────────────┐
│ 3. Helpful Reactions (15%)              │
│    (92/128) × 0.15 = 0.108               │ 👍
│    ↳ Community validation signal         │
└─────────────────────────────────────────┘

┌─────────────────────────────────────────┐
│ 4. Sentiment Score (10%)                │
│    0.81 × 0.10 = 0.081                   │ 😊
│    ↳ Quality of reviews                  │
└─────────────────────────────────────────┘

┌─────────────────────────────────────────┐
│ 5. Recency Bonus (5%)                   │
│    0.05 (max bonus)                      │ ⏱️
│    ↳ Freshness incentive                 │
└─────────────────────────────────────────┘

TOTAL SCORE:
═════════════════════════════════════════
2.115 + 0.525 + 0.108 + 0.081 + 0.05 = 2.879

Displayed: 2.88 / 5.0 = 57.6% quality score
```

---

## Real-Time Animation Flow

### Before vs After

```
BEFORE: Store A ranked #3
╔══════════════════════╗
║ 3️⃣  Store A       ║
║    4.7⭐ (128 reviews) ║
║                      ║
║    [Card at Y+150px] ║
╚══════════════════════╝

USER ADDS 5-STAR REVIEW TO STORE A...

CALCULATION (1-2 seconds)
  → Cloud Function triggered
  → All reviews fetched
  → Score recalculated
  → Category re-sorted
  → Store A now ranked #1

DURING ANIMATION (450ms)
╔══════════════════════╗
║ 1️⃣  Store A       ║ ← Sliding up
║    4.7⭐ (129 reviews) ║
║  ↑                   ║
║  [Card animates] ←───┘
║                      ║
║    [Y position]      ║
╚══════════════════════╝

AFTER ANIMATION
╔══════════════════════╗
║ 👑 Store A         ║
║    4.7⭐ (129 reviews) ║
║  ↑ 2 (moved up 2)  ║ ← Badge fades after 3s
╚══════════════════════╝
```

---

## Cloud Function Workflow

```
TRIGGER: Review added to Stores/store_001/reviews/review_123

┌─ Cloud Function: onReviewCreated
│
├─ Step 1: Identify Store & Category
│  └─ Get store_001 metadata
│     └─ Extract category: "Coffee Shops"
│
├─ Step 2: Fetch All Reviews for Store
│  └─ Query: Stores/store_001/reviews
│     └─ Result: [review_001, review_002, ..., review_123]
│
├─ Step 3: Compute Store Statistics
│  ├─ ratingAvg = 4.7 (average of all ratings)
│  ├─ reviewCount = 129 (total reviews)
│  ├─ helpfulCount = 92 (sum of helpful reactions)
│  └─ sentimentScore = 0.81 (average sentiment)
│
├─ Step 4: Calculate Ranking Score
│  └─ rankingScore = (4.7×0.45) + (log(129)×0.25) + ...
│     └─ Result: 4.83
│
├─ Step 5: Fetch All Stores in Category
│  └─ Query: Stores where category="Coffee Shops"
│     └─ Result: [store_001, store_002, store_003, ...]
│
├─ Step 6: Compute Scores for All Stores
│  ├─ store_001: 4.83 ← Updated
│  ├─ store_002: 4.79
│  └─ store_003: 4.71
│
├─ Step 7: Sort by Score (DESC)
│  └─ Rankings:
│     ├─ #1: store_001 (4.83) ← Moved up from #3
│     ├─ #2: store_002 (4.79) ← Moved down from #1
│     └─ #3: store_003 (4.71) ← Stable
│
├─ Step 8: Compute Rank Deltas
│  ├─ store_001: lastRank=3, newRank=1, delta=+2 ↑
│  ├─ store_002: lastRank=1, newRank=2, delta=-1 ↓
│  └─ store_003: lastRank=3, newRank=3, delta=0 ⚫
│
├─ Step 9: Batch Update Firestore
│  └─ Collection: top_ranks
│     ├─ Doc: Coffee Shops_store_001
│     │  ├─ rank: 1
│     │  ├─ lastRank: 3
│     │  ├─ rankDelta: 2
│     │  └─ updatedAt: NOW
│     ├─ Doc: Coffee Shops_store_002
│     │  ├─ rank: 2
│     │  ├─ lastRank: 1
│     │  ├─ rankDelta: -1
│     │  └─ updatedAt: NOW
│     └─ Doc: Coffee Shops_store_003
│        ├─ rank: 3
│        ├─ lastRank: 3
│        ├─ rankDelta: 0
│        └─ updatedAt: NOW
│
└─ ✅ Complete (typically 1-2 seconds total)
```

---

## UI Animation Sequence

```
TIME 0ms: Firestore emits new rankings
─────────────────────────────────────────
#1 👑 Store A (was #3)
#2 🥈 Store B (was #1)
#3 🥉 Store C (was #3)

Diff Detected:
  Store A: rank 3→1 (moved up 2 positions) ✓ SWAP
  Store B: rank 1→2 (moved down 1 position) ✓ SWAP
  Store C: rank 3→3 (no change) ✗ NO SWAP

Animation Parameters:
  Store A:
    ├─ positionDelta = 3 - 1 = 2
    ├─ offset = 2 × 75px = 150px (downward from final position)
    └─ Animate: (0, -150px) → (0, 0)

  Store B:
    ├─ positionDelta = 1 - 2 = -1
    ├─ offset = -1 × 75px = -75px (upward from final position)
    └─ Animate: (0, +75px) → (0, 0)


TIME 0-450ms: Animation running
─────────────────────────────────────────

Animation Progress: 0% → 100%

Frame 1 (0ms):
  #1 👑 Store A [Offset: 0, -150px] ← FAR BELOW
     │
  #2 🥈 Store B [Offset: 0, +75px]  ← ABOVE
     │
  #3 🥉 Store C [Offset: 0, 0]      ← STABLE

Frame 2 (225ms - halfway):
  #1 👑 Store A [Offset: 0, -75px]  ← COMING UP
     │ ↑ 2 (movement badge)
  #2 🥈 Store B [Offset: 0, +37px]  ← SLIDING DOWN
     │ ↓ 1 (movement badge)
  #3 🥉 Store C [Offset: 0, 0]      ← STABLE

Frame 3 (450ms - complete):
  #1 👑 Store A [Offset: 0, 0]      ← IN FINAL POSITION
     │ ↑ 2 (fades after 3 seconds)
  #2 🥈 Store B [Offset: 0, 0]      ← IN FINAL POSITION
     │ ↓ 1 (fades after 3 seconds)
  #3 🥉 Store C [Offset: 0, 0]      ← UNCHANGED


TIME 450-3000ms: Badges visible
─────────────────────────────────────────
#1 👑 Store A [✓ IN POSITION]
   ↑ 2 (movement indicator visible)

#2 🥈 Store B [✓ IN POSITION]
   ↓ 1 (movement indicator visible)

#3 🥉 Store C [✓ STABLE]
   (no badge)


TIME 3000ms+: Badges fade
─────────────────────────────────────────
#1 👑 Store A [✓ FINAL STATE]
   (no badge, returned to normal)

#2 🥈 Store B [✓ FINAL STATE]
   (no badge, returned to normal)

#3 🥉 Store C [✓ STABLE]
   (no badge)
```

---

## Component Architecture

```
┌───────────────────────────────────────────────────────┐
│            RealtimeRankingList                        │
│                                                       │
│  ├─ Watches: topRanksStreamProvider(category)        │
│  ├─ Watches: rankingDiffStreamProvider(category)     │
│  ├─ Watches: refreshRankingProvider                  │
│  │                                                   │
│  ├─ Header                                           │
│  │  ├─ Title: "Top Rankings"                         │
│  │  ├─ Refresh Button                                │
│  │  │  ├─ Icon: refresh                              │
│  │  │  ├─ OnTap: requestRefresh()                    │
│  │  │  └─ Disabled if: within cooldown               │
│  │  └─ Status: "Updated 2m ago"                      │
│  │                                                   │
│  └─ _AnimatedRankingListView                         │
│     │  (Orchestrates animation)                      │
│     │                                                │
│     └─ ListView.builder                              │
│        │  (Builds rank cards)                        │
│        │                                              │
│        └─ For each TopRank:                          │
│           │                                           │
│           └─ _RankingItemCard                        │
│              │  (Individual rank card)                │
│              │                                        │
│              ├─ SlideTransition                       │
│              │  ├─ Begin offset: positionDelta×height│
│              │  ├─ End offset: (0, 0)                │
│              │  ├─ Duration: 450ms                   │
│              │  └─ Curve: easeOut                    │
│              │                                        │
│              └─ Card Content                         │
│                 ├─ Rank Badge (#1, #2, #3, etc)    │
│                 │  ├─ Circle with rank              │
│                 │  ├─ Color: Gold/Silver/Bronze     │
│                 │  └─ Icon: 👑 for #1               │
│                 │                                    │
│                 ├─ Store Info                       │
│                 │  ├─ Name: "Coffee Corner"         │
│                 │  ├─ Rating: "4.7⭐ (128 reviews"   │
│                 │  └─ Border: Green/Red if moving   │
│                 │                                    │
│                 └─ _MovementBadge (if moving)       │
│                    ├─ Icon: ↑ or ↓                  │
│                    ├─ Text: "+2" or "-1"            │
│                    ├─ Color: Green (up) / Red (down)│
│                    └─ Auto-hide: after 3s           │
│                                                      │
└───────────────────────────────────────────────────────┘
```

---

## State Transitions

```
PROVIDER STATE MACHINE
═════════════════════

[Initial Load]
  │
  ├─ Loading ⏳
  │  └─ Show: CircularProgressIndicator
  │
  └─ Data Loaded ✓
     └─ List of TopRank objects

[Rank Change Detected]
  │
  ├─ Calculate Diff
  │  └─ oldRank vs newRank for each store
  │
  ├─ Animation Triggered 🎬
  │  ├─ Reset animationController
  │  ├─ Forward() to play
  │  └─ SlideTransition runs
  │
  └─ Animation Complete ✓
     └─ Show final ranking state

[User Taps Refresh]
  │
  ├─ Check Cooldown ⏱️
  │  ├─ Within 3s? → Do nothing
  │  └─ Past 3s? → Continue
  │
  ├─ Show Loading ⏳
  │
  ├─ Invalidate Provider
  │  └─ Force Firestore re-fetch
  │
  ├─ New Data Received ✓
  │  └─ diff detects changes
  │
  └─ Hide Loading ✓
     └─ Animations play
```

---

## Color Scheme

```
Rank Badges:
  #1 🥇 Gold     #FFD700 (FFBF00)
  #2 🥈 Silver   #C0C0C0 (C0C0C0)
  #3 🥉 Bronze   #CD7F32 (CD7F32)
  #4+ Gray       #A0A0A0 (A0A0A0)

Movement Indicators:
  ↑ Up   Neon Green  #3AFF75
  ↓ Down Red         #FF5A5F
  ⚫ Stable Gray     #808080

Card Borders (when moving):
  If ↑ moving up   → Green with 0.4 opacity
  If ↓ moving down → Red with 0.4 opacity
  If highlight     → Gold with 0.3 opacity

Card Background (when moving):
  If ↑ moving up   → Green with 0.06 opacity (light tint)
  If ↓ moving down → Red with 0.06 opacity (light tint)
```

---

## File Structure

```
myagoraz/
├─ lib/
│  ├─ models/
│  │  └─ top_rank.dart ..................... Data model
│  │
│  ├─ providers/
│  │  └─ top_ranks_providers.dart .......... Riverpod providers
│  │
│  └─ ui/
│     └─ widgets/
│        └─ top_ranks_list.dart ........... Main UI widget
│
├─ functions/
│  ├─ ranking-calculator.js ............... Ranking formula & calculation
│  └─ index.js ............................. Trigger functions
│
├─ firestore.rules ........................ Security rules
│
└─ TOP_RANKS_*.md ......................... Documentation (4 files)
   ├─ TOP_RANKS_SUMMARY.md
   ├─ TOP_RANKS_IMPLEMENTATION.md
   ├─ TOP_RANKS_QUICK_REFERENCE.md
   └─ TOP_RANKS_ARCHITECTURE.md
```

---

## Performance Timeline

```
USER ACTION: Add 5-star review
│
├─ T+0ms: Review document created in Firestore
│
├─ T+50ms: Cloud Function trigger fired
│
├─ T+100ms: Function begins execution
│         ├─ Fetch all reviews: ~300ms
│         ├─ Compute scores: ~500ms
│         ├─ Re-sort: ~100ms
│         └─ Batch write: ~400ms
│
├─ T+1500ms: Firestore update complete
│
├─ T+1600ms: Firestore stream broadcasts change
│
├─ T+1650ms: Riverpod providers notified
│
├─ T+1700ms: UI rebuild started
│
├─ T+1750ms: Diff calculation complete
│
├─ T+1800ms: Animation starts
│
├─ T+2250ms: Animation complete (450ms duration)
│
└─ T+5250ms: Movement badges fade (auto-hide)
│
TOTAL USER VISIBLE TIME: 1.8s - 5.3s
```

---

## Conclusion

This visual guide shows:

- ✅ How data flows through the system
- ✅ How rankings are calculated
- ✅ How animations are timed
- ✅ How UI components connect
- ✅ How state transitions work
- ✅ Performance characteristics

For more details, see the comprehensive documentation files.

---
