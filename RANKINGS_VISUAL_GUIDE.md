# Rankings List Features - Quick Visual Guide

## Rankings Section Layout

```
┌─────────────────────────────────────────────────────────┐
│ 🏪 Discover Stores                    4 stores available │ ◀─ Click to expand
└─────────────────────────────────────────────────────────┘

[Expanded View]

┌─────────────────────────────────────────────────────────┐
│                                                           │
│  Control Bar (New!)                                      │
│  ┌──────────────────────────────────────────────────────┐│
│  │ [Sort: By Ranking ▼]     [Auto-Refresh: Off] 🟢      ││
│  └──────────────────────────────────────────────────────┘│
│                                                           │
│  📊 Top 10 Ranked by customer ratings                     │
│                                                           │
│  [Ranking Items with Features]                           │
│  ┌──────────────────────────────────────────────────────┐│
│  │ #1  🥇  Coffee Brew Co.     ⬆️ +1                    ││ ◀─ Movement indicator
│  │      4.9★ (256 reviews)  was #2                       ││ ◀─ Previous rank
│  │      👁️ View Button        ❤️ (wishlist button)      ││
│  └──────────────────────────────────────────────────────┘│
│      ↑ Long-press for quick preview                      │
│                                                           │
│  ┌──────────────────────────────────────────────────────┐│
│  │ #2  🥈  The Daily Cafe           (No movement)       ││
│  │      4.8★ (189 reviews)                               ││
│  │      👁️ View Button        ❤️                         ││
│  └──────────────────────────────────────────────────────┘│
│                                                           │
│  ┌──────────────────────────────────────────────────────┐│
│  │ #3  🥉  Artisan Roasters    ⬇️ -1                    ││ ◀─ Moved down 1
│  │      4.7★ (412 reviews)  was #2                       ││
│  │      👁️ View Button        ❤️                         ││
│  └──────────────────────────────────────────────────────┘│
│                                                           │
│  ... more items ...                                       │
│                                                           │
└─────────────────────────────────────────────────────────┘

Swipe down anywhere ↓ (Pull-to-Refresh)
```

---

## Feature 1: Pull-to-Refresh

```
User swipes down ↓
    │
    ▼
┌─────────────┐
│   ⟲ ⟲ ⟲     │  Loading spinner appears
│ Refreshing  │
└─────────────┘
    │
    ▼
Rankings refresh from provider
    │
    ▼
┌─────────────┐
│ Refreshed ✓ │  Spinner disappears
└─────────────┘
```

---

## Feature 2: Auto-Refresh Toggle

### OFF State

```
┌─────────────────────────────────────────┐
│ [Sort: By Ranking ▼] [Auto-Refresh: Off] │  Grey button
└─────────────────────────────────────────┘
      No automatic updates
```

### ON State

```
┌─────────────────────────────────────────┐
│ [Sort: By Ranking ▼] [Auto-Refresh: On]🟢 │  Green button
└─────────────────────────────────────────┘
      ⟲ Timer running (default 30 sec)
```

### Auto-Refresh Cycle

```
Start Timer (30 seconds)
    │
    ├─ Sec 0-29:   Waiting...
    │
    ├─ Sec 30:     🔄 Auto-refresh triggers
    │              │
    │              └─> topTenByCategoryReviewsProvider.refresh()
    │              └─> weeklyMoversProvider.refresh()
    │
    ├─ Sec 30-59:  Displaying new data
    │
    └─ Sec 60:     🔄 Auto-refresh again
         (cycle repeats)
```

---

## Feature 3: Favorites/Wishlist

### Quick Preview Modal (Long-Press)

```
User long-presses ranking item
    │
    ▼
┌─────────────────────────────────────────┐
│                                          │
│   Coffee Brew Co.              ❤️        │  Favorite button
│                                (Heart)   │
│   ⭐ 4.9 (256 reviews)                  │
│   📍 123 Main St, Downtown              │
│   📞 (555) 123-4567                     │
│                                          │
│   [Close]              [View Full →]    │
│                                          │
└─────────────────────────────────────────┘
                │
                ▼
        Heart icon changes:

        ❤️ → ❤️ (favorited, red)
        ❤️ → 🤍 (unfavorited, grey)

        → Saved to SharedPreferences
        → Persists across app restarts
```

---

## Feature 4: Quick Store Preview (Detailed Flow)

```
Long-Press on Ranking Item
    │
    ▼
showModalBottomSheet() opens
    │
    ▼
┌──────────────────────────────────────┐
│ Store Information Modal              │
│ ┌────────────────────────────────────┤
│ │ Name: Coffee Brew Co.        ❤️    │  Can favorite here
│ │ Rating: ⭐ 4.9 (256 reviews)      │
│ │ Address: 📍 123 Main St         │
│ │ Phone: 📞 (555) 123-4567       │
│ │                                 │
│ │ [Close]       [View Full →]    │
│ └────────────────────────────────────┘
│
├─ Close: Dismiss modal
│
└─ View Full: Open full store profile
     + Dismiss modal
     + Navigate to ProfileView
```

---

## Feature 5: Sort Dropdown Options

```
Click Dropdown (Currently: "By Ranking")
    │
    ▼
┌──────────────────────────────┐
│ By Ranking (📊 current)      │  Original order
│ By Rating (⭐)               │  Highest rated first
│ By Reviews (💬)              │  Most reviewed first
│ A-Z (🔤)                     │  Alphabetical
└──────────────────────────────┘
    │ User selects option
    ▼
rankingSortProvider state updates
    │
    ▼
sortRankings() function reorganizes list
    │
    ▼
List rebuilds instantly with new order
```

### Sort Examples

**By Ranking (Default)**

```
#1  Coffee Brew Co.    4.9★ (256 reviews)
#2  The Daily Cafe     4.8★ (189 reviews)
#3  Artisan Roasters   4.7★ (412 reviews)
#4  Brew Haven         4.5★ (156 reviews)
```

**By Rating**

```
#1  Coffee Brew Co.    4.9★ (256 reviews)  ← Highest
#2  The Daily Cafe     4.8★ (189 reviews)
#3  Artisan Roasters   4.7★ (412 reviews)
#4  Brew Haven         4.5★ (156 reviews)  ← Lowest
```

**By Reviews**

```
#1  Artisan Roasters   4.7★ (412 reviews)  ← Most
#2  Coffee Brew Co.    4.9★ (256 reviews)
#3  The Daily Cafe     4.8★ (189 reviews)
#4  Brew Haven         4.5★ (156 reviews)  ← Fewest
```

**A-Z**

```
#1  Artisan Roasters   4.7★ (412 reviews)  ← A
#2  Brew Haven         4.5★ (156 reviews)
#3  Coffee Brew Co.    4.9★ (256 reviews)
#4  The Daily Cafe     4.8★ (189 reviews)  ← T
```

---

## Feature 6: Ranking Change Alerts

### Movement Indicators

```
Store moved UP (Green):
┌────────────────────────────────────┐
│ #5  Coffee Brew Co.     ⬆️ +2      │  Green arrow + number
│      4.8★ (256 reviews)  was #7    │  Shows it moved up 2 spots
└────────────────────────────────────┘

Store moved DOWN (Red):
┌────────────────────────────────────┐
│ #3  Artisan Roasters    ⬇️ -1      │  Red arrow + number
│      4.7★ (412 reviews)  was #2    │  Shows it moved down 1 spot
└────────────────────────────────────┘

No movement:
┌────────────────────────────────────┐
│ #1  Coffee Brew Co.                │  No indicator shown
│      4.9★ (256 reviews)            │  Same position as before
└────────────────────────────────────┘
```

### Data Flow for Movement Detection

```
Previous Rankings    Current Rankings     Movement
(Last Refresh)       (New Data)           Indicator
    │                    │                   │
    ├─ Coffee Co. #3     ├─ Coffee Co. #1    ├─ ⬆️ +2
    ├─ Daily Cafe #2     ├─ Daily Cafe #2    ├─ (none)
    ├─ Artisan #1        ├─ Artisan #3       ├─ ⬇️ -2
    └─ Brew Haven #4     └─ Brew Haven #4    └─ (none)
```

---

## All Features Together - Example Workflow

```
1. User opens "More" page
   │
   ├─ Discover Stores section shows "4 stores available" (collapsed)
   │

2. User clicks to expand
   │
   ├─ Control bar appears
   │  ├─ Sort: By Ranking ▼
   │  └─ Auto-Refresh: Off
   │

3. User selects "By Rating" from sort dropdown
   │
   ├─ List reorganizes by rating
   │

4. User enables Auto-Refresh (clicks toggle)
   │
   ├─ Button changes to green "On"
   ├─ Timer starts (30-second cycle)
   │

5. After 30 seconds, auto-refresh triggers
   │
   ├─ Rankings refresh
   ├─ Movement indicators update (↑/↓)
   │

6. User long-presses a ranking item
   │
   ├─ Quick preview modal appears
   │ ├─ Shows store details
   │ ├─ User clicks heart (favorites it)
   │ └─ Heart turns red
   │

7. User swipes down to pull-to-refresh
   │
   ├─ Spinner shows
   ├─ Rankings refresh immediately
   ├─ Spinner disappears
   │

8. User closes app and reopens later
   │
   ├─ Favorites still there (persisted)
   ├─ Auto-refresh continues (if left enabled)
   ├─ Rankings show latest positions with movement indicators
   │

✓ All features working together seamlessly!
```

---

## Feature Interaction Matrix

| Feature         | Interacts With                | Notes                        |
| --------------- | ----------------------------- | ---------------------------- |
| Pull-to-Refresh | All providers                 | Manual trigger               |
| Auto-Refresh    | Pull-to-Refresh               | Both refresh same providers  |
| Favorites       | Quick Preview, List items     | Independent of ranking       |
| Quick Preview   | Favorites, Store navigation   | Modal overlay                |
| Sort Options    | Rankings display              | Reorganizes without API call |
| Movement Alerts | Auto-Refresh, Pull-to-Refresh | Updates with refresh         |

---

## State Changes Summary

| Action              | Provider Changes             | UI Updates          |
| ------------------- | ---------------------------- | ------------------- |
| Toggle Auto-Refresh | `autoRefreshEnabledProvider` | Button color, timer |
| Select Sort         | `rankingSortProvider`        | List order          |
| Favorite Store      | `favoritesProvider`          | Heart icon, storage |
| Pull-to-Refresh     | Data providers               | Rankings, movements |
| Auto-Refresh Timer  | Data providers               | Rankings, movements |

---

## Performance Optimizations

✅ **Sort:** Local sorting (no API call)
✅ **Favorites:** Cached in memory + persistent storage
✅ **Preview:** Efficient bottom sheet modal
✅ **Auto-Refresh:** Configurable interval
✅ **Pull-to-Refresh:** Manual, user-triggered
✅ **Movement Detection:** Part of existing provider

---

## User Experience Highlights

🎯 **Discoverability:** All controls in expanded view
🎯 **Flexibility:** Users control refresh rate
🎯 **Engagement:** Favorites for personalization
🎯 **Information:** Quick preview without navigation
🎯 **Customization:** Multiple sort options
🎯 **Transparency:** Movement indicators show ranking changes
🎯 **Responsiveness:** Instant feedback on all actions
