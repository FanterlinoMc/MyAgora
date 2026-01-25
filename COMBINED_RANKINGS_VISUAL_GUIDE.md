# Combined Top-10 Rankings Visual Guide

## Section Overview

The new combined rankings section displays the top 10 stores with their current rankings and movement indicators from the previous week.

## Layout Structure

```
┌────────────────────────────────────────────────────────────┐
│ [📊] Top 10 Category Stores               [v]              │ ← Header (Collapsible)
│      Ranked by customer ratings (with movement)           │
├────────────────────────────────────────────────────────────┤
│                                                             │
│  ┌─────────────────────────────────────────────────┐       │
│  │ 🟨  │ Store Name              ↑3   │ ⭐4.8 │View│       │ Rank #1 (Gold Badge)
│  │#1   │ (127 reviews) was #4           │        │ │       │ Movement: ↑ Up 3
│  └─────────────────────────────────────────────────┘       │
│                                                             │
│  ┌─────────────────────────────────────────────────┐       │
│  │ ⬜  │ Coffee Shop             —    │ ⭐4.6 │View│       │ Rank #2 (Silver Badge)
│  │#2   │ (98 reviews)                   │        │ │       │ No Movement Data
│  └─────────────────────────────────────────────────┘       │
│                                                             │
│  ┌─────────────────────────────────────────────────┐       │
│  │ 🟧  │ Restaurant              ↓2   │ ⭐4.5 │View│       │ Rank #3 (Bronze Badge)
│  │#3   │ (156 reviews) was #1           │        │ │       │ Movement: ↓ Down 2
│  └─────────────────────────────────────────────────┘       │
│                                                             │
│  ┌─────────────────────────────────────────────────┐       │
│  │ 🎨  │ Boutique Hotel          ↑1   │ ⭐4.3 │View│       │ Rank #4+ (Primary Color)
│  │#4   │ (82 reviews) was #5            │        │ │       │ Movement: ↑ Up 1
│  └─────────────────────────────────────────────────┘       │
│                                                             │
│  ... (continues for ranks 5-10)                           │
│                                                             │
└────────────────────────────────────────────────────────────┘
```

## Individual Card Breakdown

### Card Header (Left Side)

```
┌─────┐
│  #1 │  ← Rank number (1-10)
│ 🟨  │  ← Color-coded badge:
└─────┘      🟨 Gold for #1
            ⬜ Silver for #2
            🟧 Orange for #3
            🎨 Primary color for #4-10
```

### Store Information (Middle)

```
Store Name                    [Movement Badge]
(123 reviews) was #4         [↑3 or ↓2]

Text breakdown:
├─ Store Name: Primary store name (truncated if long)
├─ Review Count: Number of total reviews
├─ Previous Rank: Where store ranked last week (if available)
├─ Movement Badge: Shows rank change with icon and number
│  ├─ Green ↑ = Moved up
│  ├─ Red ↓ = Moved down
│  └─ Only shows if movement data available
└─ Only "was #X" appears if previousRank != null
```

### Rating Display (Right)

```
⭐ 4.8 (127)   ← Star + Rating + Review Count

Breakdown:
├─ ⭐ = Star icon (amber colored)
├─ 4.8 = Average rating (0-5 scale, 1 decimal)
└─ (127) = Total number of reviews
```

### Action Button (Far Right)

```
┌───────┐
│ View  │  ← Opens store detail page
└───────┘     Uses category primary color
```

## Movement Indicators

### Ranking Up (Green)

```
[↑3]  ← Green background with up arrow
      ← Shows store moved up 3 positions
      ← Example: "was #6" now "#3"
```

### Ranking Down (Red)

```
[↓2]  ← Red background with down arrow
      ← Shows store moved down 2 positions
      ← Example: "was #1" now "#3"
```

### No Movement Data (Hidden)

```
(No badge)  ← Card renders normally without movement indicator
            ← Common in first week after deployment
            ← No "was #X" text if previousRank is null
```

## Color Scheme

### Rank Badge Colors

```
#1 Position: Colors.amber (Bright Gold)
            Example: 🟨 Golden glow
            Highest visual prominence

#2 Position: Colors.grey.shade400 (Silver Gray)
            Example: ⬜ Neutral silver
            Subdued but distinct

#3 Position: Colors.orange.shade700 (Bronze Orange)
            Example: 🟧 Warm bronze
            Professional appearance

#4-10:      categoryTheme['primaryColor']
            Example: 🎨 Category-specific color
            Consistent with app theme
```

### Movement Colors

```
Ranking Up:   Colors.green (#4CAF50)
              ✓ Positive connotation
              ✓ Easy to identify
              ✓ Standard convention

Ranking Down: Colors.red (#F44336)
              ✓ Clear indication of drop
              ✓ Contrasts with green
              ✓ Standard convention
```

### Background Colors

```
Movement Badge:
├─ Green movement: Green.withOpacity(0.15) = Light green
├─ Red movement:  Red.withOpacity(0.15)   = Light red
└─ Previous rank: Color-matched to movement direction

Card Border:
├─ Left border: 4px solid, badge color
├─ Creates visual separation
└─ Matches rank badge for consistency
```

## Responsive Layout

### Mobile (Portrait)

```
Full width cards
All text visible except long names (→ truncated)
Proper touch targets (48x48 minimum)
Single column layout
```

### Tablet/Desktop

```
Same layout (single column preferred)
Larger touch targets available
More breathing room
Text sizing appropriate for larger screens
```

## States and Edge Cases

### Normal State (Full Data)

```
[#1] Store Name        ↑3 ⭐4.8(127) was #4 [View]
     All data available, movement indicator showing
```

### Loading State

```
[Spinner]
Loading top rankings...
     Shows while fetching from Firestore
```

### Empty State

```
ℹ️ No stores with enough reviews yet
   When category has no eligible stores
   (< 5 reviews or < 30% verified)
```

### Partial Data (Movement Loading)

```
[#2] Coffee Shop       — ⭐4.6(98) [View]
     Movement data not yet loaded
     Shows top 10 without movement indicators
```

### Error State

```
⚠️ Error loading rankings
   Fallback message if provider fails
```

## Interaction Flow

### 1. User Taps Store Card or "View" Button

```
_buildCombinedListItem()
└─ GestureDetector.onTap()
   └─ _handleStoreTap(ref.read(cacheState), storeData, context)
      └─ Navigate to store detail page
         └─ Display full store information
```

### 2. User Switches Category

```
selectedCategoryProvider value changes
└─ _buildCombinedRankingsSection() rebuilds
   └─ Fetches new topTenByCategoryReviewsProvider(newCategory)
   └─ Fetches new weeklyMoversProvider(newCategory)
      └─ Combines and displays updated rankings
```

### 3. Week Passes (Automatic)

```
Next week:
├─ New ranking_snapshot created
├─ computeWeeklyMovers() has data to compare
└─ Movement indicators populate automatically
   └─ Users see "was #X" and ↑/↓ indicators
```

## Accessibility

### Visual

- ✓ High contrast badges (gold, silver, bronze)
- ✓ Clear movement colors (green ↑, red ↓)
- ✓ Icon + text combination
- ✓ Readable font sizes (12-16px)

### Semantic

- ✓ Semantic HTML structure
- ✓ Clear labels ("was #X")
- ✓ Icon meanings explained by context
- ✓ Navigation to store details straightforward

### Interactive

- ✓ Touch targets ≥48x48 pixels
- ✓ Tappable entire card
- ✓ Button provides secondary action
- ✓ Clear visual feedback on tap

## Dark Mode Support

### Colors Auto-Adapt

```
Amber (Gold):    ✓ Visible in light & dark
Gray (Silver):   ✓ Adapts to background
Orange (Bronze): ✓ Bright in both modes
Primary Color:   ✓ Uses theme color (dark-aware)
Green (Up):      ✓ Bright green in both
Red (Down):      ✓ Bright red in both
```

### Background Colors

```
Card Background: Theme.of(context).colorScheme.surface
                 ✓ Auto-adjusts per theme

Border Colors:   Same as badges (high contrast)
                 ✓ Maintains visibility

Text Colors:     Theme-aware defaults
                 ✓ Legible in all modes
```

## Performance Characteristics

### Rendering

- Single ListView of max 10 items (optimized)
- No complex animations
- Lazy loading via ExpansionTile
- Efficient widget rebuilding

### Data Fetching

- Parallel fetches (top 10 + movers)
- Built-in Riverpod caching
- Graceful degradation if movers fail
- Timeout handling per provider

### Memory Usage

- Minimal (10 cards max)
- Reusable widget tree
- Garbage collection friendly
- No circular references

## Testing Scenarios

### Scenario 1: All Ranked Stores Have Movement Data

```
#1 ↑3 ⭐4.8(127) was #4 ✓
#2 — ⭐4.6(98) ✓
#3 ↓2 ⭐4.5(156) was #1 ✓
... all items with/without movement
```

**Expected:** All stores show correctly, some with indicators

### Scenario 2: First Week After Deployment

```
#1 — ⭐4.8(127) ✓
#2 — ⭐4.6(98) ✓
#3 — ⭐4.5(156) ✓
... no movement data yet
```

**Expected:** Stores visible, no "was #X" or movement badges

### Scenario 3: Category Switch During Load

```
Restaurants → [Loading...] → Bakeries ✓
```

**Expected:** Spinner, then Bakeries load, no error

### Scenario 4: No Eligible Stores

```
ℹ️ No stores with enough reviews yet
```

**Expected:** Message, no crash, section visible

---

**Document Version:** 1.0
**Last Updated:** January 14, 2026
**Status:** Ready for Production ✅
