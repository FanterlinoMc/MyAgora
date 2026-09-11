# MyAgoraz — Marketing Brief

Source material for building a marketing strategy and campaign. Everything in the
feature sections below was verified against the shipped app surface — the route
table in `lib/helpers/router.dart`, the tab list in `lib/Widgets/navigation_bar.dart`,
and the localization catalogue in `lib/l10n/app_localizations.dart` — not against
the repository's status documents, which overstate what is integrated.

The final section, **Claims We Cannot Make Yet**, is a hard guardrail. Read it
before writing any copy.

---

## 1. What MyAgoraz Is

**MyAgoraz is a marketplace for local Egyptian brands, organised around a live
ranking of stores.**

Most commerce apps are built for a shopper who already knows what they want: you
arrive, you search, you buy. MyAgoraz is built for the opposite person — the one
who opens the app with no specific target and wants to be *shown* something good.
The product's job is not to answer a query. It is to put local stores the shopper
has never heard of in front of them, with enough evidence attached that opening one
feels like a safe bet.

That evidence is the ranking. Stores are scored and ordered continuously from real
customer activity, and their rank movement is tracked over time. A shopper doesn't
have to trust MyAgoraz's taste — they can see which stores are actually earning
attention right now, and which are sliding.

The app is bilingual English/Arabic with full right-to-left layout, runs on phones
and desktop web from one codebase, and supports both light and dark themes.

**In one line:** *MyAgoraz is where you find the local brands worth knowing — ranked
live by real customers, not by ad spend.*

---

## 2. The Two Parties

| | **Shoppers** | **Store owners** |
|---|---|---|
| Who | People in Egypt looking for local brands and stores | Independent local businesses — retail and food & beverage |
| Mental state on arrival | No specific target; open to being shown something | Need visibility they can't buy on a crowded platform |
| Core job | "Show me a good local store I don't already know" | "Get discovered, then run the whole order" |
| Primary surface | Explore ranking, Near Me, feed, search | Dashboard, products, orders, analytics |
| What success looks like | Opening a store they'd never heard of | Climbing the ranking and converting the traffic it brings |

A third internal audience exists (an admin analytics surface). It is not a market
and should be left out of all campaign material.

---

## 3. The Spine: The Live Ranking

This is the differentiator. It should be the centre of the campaign, not a bullet
in a feature list — a competing product could copy the storefronts and the feed,
but it could not truthfully claim a live, earned ranking without the customer
activity behind it.

**How a store's score is actually calculated.** Verified in
`lib/ui/reviews/realtime_ranking_service.dart` (`calculateRankingScore`), called by
the live writer `lib/services/supabase/realtime/supabase_top_ranks_writer.dart:109`
— the Supabase path that feeds the Explore Top-10 the app actually renders. (A
Firestore twin, `lib/services/top_ranks_writer.dart`, calls the same function but is
no longer on the live path; see §8.)

```
rankingScore = (averageRating × confidence) + helpfulnessBoost + freshnessBoost
               → clamped to 0–5

confidence       = min(1, log₁₀(reviewCount + 1))          // anti-noise
helpfulnessBoost = min(0.3, helpfulCount ÷ reviewCount)    // capped at +0.3
freshnessBoost   = min(0.2, reviewsLast30Days ÷ reviewCount) // capped at +0.2
```

> ⚠️ **Do not use the formula printed in `ENHANCED_RANKING_SYSTEM.md`**
> (`Rating×0.60 + Volume×0.20 + Recency×0.15 + Verified×0.05`). That document
> describes `lib/services/ranking_service.dart`, **which does not exist in the
> codebase.** A second six-factor formula in `lib/providers/review_providers.dart`
> (`storeRankingProvider`) has no callers. Both are unshipped. The block above is
> the one that runs.

Three properties of the real formula are marketable because they are true:

1. **A single glowing review can't buy the top spot.** Rating is multiplied by a
   logarithmic confidence factor, so a 5-star store with one review scores about
   **1.5 out of 5**, not 5. A store needs roughly nine reviews before its rating
   counts at full strength. This is a genuine, specific anti-manipulation claim —
   and it's the strongest integrity story the product has. The flip side is equally
   marketable: confidence **saturates** at ~9 reviews, so past that point sheer
   review volume adds nothing. The ranking is structurally anti-incumbent.
2. **Recent activity is rewarded.** Stores earn up to +0.2 based on the share of
   their reviews written in the last 30 days. An active store outranks a dormant one
   at the same rating.
3. **The community decides which reviews matter.** Reviews other shoppers marked
   helpful add up to +0.3. Reputation is weighted by peer validation, not just
   star count. 🚨 **Not true yet — do not use.** See the warning immediately
   below.

🚨 **Correction on #3 — the helpfulness term is inert.** All three ranking writers
read `helpfulCount` from `reviews.likes_count`, a column declared `DEFAULT 0` that
**nothing has ever written**: helpful reactions land in `review_reactions`,
thumb-ups in `review_likes`, and no trigger syncs either into it. So
`helpfulnessBoost = min(0.3, 0 ÷ n) = 0` for every store, and has been since the
ranking shipped. A third of the formula is currently doing nothing.

Found by the screen-2c agent on 2026-09-10 and verified independently. A migration
(`20260910_wire_review_helpful.sql`) derives the column from helpful reactions by
trigger and repairs all three scorers — **but it is not applied yet.** Until you
confirm it is, the campaign has two live factors, not three: confidence-weighted
rating and recent activity. Do not claim peer validation moves rank.

**Precision required on #2.** Freshness is a *bounded bonus*, not a decay penalty —
a store with old reviews doesn't lose points, it just forgoes the boost. Write
"rewards stores that are active now," never "old reviews expire" or "reputation
decays."

Two things the ranking does **not** currently do, despite the docs:
- **No verified-purchase factor.** The writer never passes verified data. Do not
  claim verified purchases influence rank.
- **No eligibility gate.** There are no minimum thresholds a store must clear to
  appear. The confidence factor suppresses thin-review stores mathematically
  instead.

**Sentiment is now a live ranking factor** (changed 2026-09-07). The writer
aggregates the sentiment of a store's review text and passes it to the scorer as a
bounded **±0.05** modifier. The analyzer is a bilingual English/Arabic lexicon with
negation handling — it reads "not good" and "مش حلو" as negative — and resolves
anything it doesn't recognise to neutral rather than guessing.

Keep claims proportionate: ±0.05 on a 0–5 scale is a tiebreaker, not a pillar.
"Review wording is taken into account" is fair; "AI analyses your reviews" is not —
it's a lexicon, not a model.

Beyond the score itself, the ranking ships with:

- **Top-10 per category**, presented as a podium plus a compact list.
- **Rank movement indicators** — each store shows an up / down / stable direction,
  rendered live in the Top-10 section. Movement is computed against the previously
  observed ranking within the session, so it reflects *live* movement as scores
  update — not a week-over-week comparison. Say "watch stores move in real time,"
  not "this week's biggest climbers."
- **Monthly movers** — a month-over-month view of which stores climbed or fell,
  shown as its own Explore section. Built 2026-09-07; needs a month of accumulated
  history before it displays anything (see §8).
- **Tier labels** (Gold / Silver).
- **Per-category ranking**, so a café competes with cafés.

**Campaign implication:** the ranking is simultaneously the shopper's trust signal
*and* the merchant's growth mechanic. It is the same object viewed from two sides,
which makes it a rare asset — one story that sells both audiences.

---

## 4. Features — Shopper Side

Five main tabs: **Profile · Search · Shopping · Near Me · More.**

**Discovery**
- **Explore** — the ranking surface. Category strip, category summary, Top-10 podium
  and list, and a store grid split into "Recommended" and "Browse stores."
- **Sort and filter** — popularity, rating, newest, nearest; filter by all /
  delivery / in-store. Location-aware sorting activates when a location signal exists.
- **Themed categories** — each category carries its own colour and icon, so the app
  reads as a set of distinct neighbourhoods rather than one undifferentiated grid.
- **Near Me** — a dedicated tab with category chips and a proximity store list.
- **Search / product discovery** — filters, product grid, and a store carousel.

**The feed**
- A scrolling feed of store posts with **video and images**.
- Video **autoplays on visibility** and **preloads the next posts** while you scroll,
  so the feed keeps moving instead of buffering. This is real engineering — a
  dedicated preloader, controller manager, cache service, and network-quality
  handling — and it is a legitimate "feels fast" claim.
- **Like** a post (tap the heart or double-tap the media) with a real, persisted
  like count, and **share** a post to any app. Wired 2026-09-07; before that both
  controls were decorative. Consistent across all three feed surfaces — the
  scrolling card, the full-screen reel, and the image viewer.
- Tap through to a full-screen reel view.
- Offline/poor-connection states are handled explicitly rather than failing blank.

**Buying**
- Cart, checkout with shipping and payment steps, and an order summary.
- Order history and per-order detail.
- Delivery *and* in-store service models.

**Reviews and trust**
- Write reviews with title and body; store review overview and full review list.
- Mark reviews helpful. (Intended to feed the ranking score, but the term is inert
  until `20260910_wire_review_helpful.sql` is applied — see §3.)
- Automatic sentiment analysis (English + Arabic, with negation handling) runs on
  review text and contributes a small ±0.05 ranking modifier — see §3.

**Social and retention**
- Favourites, including a favourite-store concept.
- Direct **chat** with stores, plus a chat list.
- **Push notifications** with granular preferences — order status updates and other
  notification types can be toggled independently.
- **QR codes** — generate, share, download, and scan. Bridges physical premises and
  print to a specific in-app destination.
- **Deep links** to a product (`/product/:productId`) or a profile (`/p/:userId`) —
  directly usable as campaign landing targets.

**Experience**
- Full English/Arabic with RTL as a first-class layout direction (605 localized
  strings; Arabic uses the Alexandria face, English uses Roboto).
- Light and dark themes following the system setting.
- Real phone *and* desktop compositions — desktop is not a stretched phone column.
- Skeletons and designed empty states, so sparse or loading data looks deliberate.

## 5. Features — Store Owner Side

**Getting set up**
- Role selection at onboarding — the same app serves shoppers and businesses, and
  users pick their path.
- Guided business setup and store profile creation.

**Running the storefront**
- Add, edit, and manage products, with a product-suggestion helper and map/location
  support.
- Post to the feed — images and video — to reach shoppers browsing the app.
- Editable store profile.

**Running the business**
- Store dashboard as the operational home.
- Order management with an order list and per-order detail.
- **Analytics dashboard** — orders over time and related KPIs, with charts and a
  refresh control.

**In-store operations (food & beverage)**
- Table creation and management, plus per-table deep links (`/table/:tableId`) —
  the natural pairing with printed QR codes on tables.
- In-store menu, cart, and order flow.
- POS surface: dashboard, kitchen order slips, a wall display, timer badges, and a
  notification panel.

  *Note for campaign targeting:* this in-store/POS depth is currently gated to the
  Coffee Shops category in the dashboard. Market it to cafés and F&B, not to retail
  generally.

**Reach**
- QR code generation and sharing for the store — print it, put it on the counter,
  send it in a DM.
- Shareable store and product links.

---

## 6. How It Benefits Each Party

### For shoppers

**The core benefit: a shortcut to the good local stores, without having to already
know their names.**

- **Discovery without a query.** You don't have to know what you're looking for. The
  ranking, the category strip, and the feed do the work of showing you something
  worth opening.
- **Trust before you commit.** Rank, score, tier, rating, review count, and rank
  movement are visible before you enter a store. You're not gambling on an unknown
  brand — you're seeing what other customers actually did.
- **Freshness you can rely on.** Recent review activity earns a ranking boost, so
  the stores near the top are ones people are actively buying from.
- **Proximity when it matters.** Near Me and nearest-first sorting turn "somewhere in
  Egypt" into "somewhere I can actually get to."
- **Browsing that's enjoyable, not a chore.** The video feed makes discovery feel
  closer to social scrolling than to catalogue search — with preloading so it stays
  smooth.
- **One place for the whole transaction.** Discover, ask the store a question in
  chat, order, and track status without leaving for WhatsApp or Instagram DMs.
- **It works in your language.** Full Arabic with proper RTL, not an afterthought
  translation.

### For store owners

**The core benefit: visibility you earn with service quality rather than buy with
ad budget — plus the tools to convert it once it arrives.**

- **A growth loop you can actually influence.** Serve customers well, keep reviews
  coming, and stay active — rating and recent review activity are what move your
  score. Effort maps to visibility. That is a fundamentally different promise from
  platforms where reach is an auction. (Community-marked helpfulness is designed to
  count too, but that term is inert until the migration in §3 is applied.)
- **Rankings are per-category.** A great new café competes against cafés, not
  against the whole marketplace.
- **Size stops helping after about nine reviews.** The confidence factor maxes out
  at roughly nine reviews, and review volume contributes nothing beyond that. A
  store with 12 reviews at 4.6 outranks one with 500 reviews at 4.2. You are not
  playing catch-up against incumbents on scale — you're competing on service
  quality, from a standing start. This is the single most compelling thing MyAgoraz
  can say to a small merchant.
- **An audience that wants to find you.** Shoppers arrive open to being shown
  something new. The traffic is high-intent for discovery specifically — this is not
  an audience that came for a competitor and needs to be intercepted.
- **A reason to keep showing up.** Posting images and video to the feed puts new
  products and deals in front of shoppers browsing the app.
- **Direct customer relationships.** In-app chat means the customer can reach the
  store directly — the conversation lives with the business, not only with the
  platform.
- **Operations, not just a listing.** Orders, order detail, and an analytics
  dashboard turn MyAgoraz from a directory into the place the business is run.
- **For cafés and F&B, the floor is covered too.** Tables, QR-per-table ordering,
  kitchen slips, a wall display, and a POS dashboard — the in-store experience and
  the online storefront share one system.
- **A bridge from physical to digital.** QR codes on the counter, on the table, on
  packaging, or in a print ad drop customers into a specific store, product, or
  table in the app.

### The flywheel — why the two sides compound

```
Shoppers discover a store via the ranking
        ↓
They order, and leave reviews
        ↓
The store's score rises — rating and recent activity
        ↓
The store climbs the Top-10, and shoppers see it moving up
        ↓
More shoppers discover it → and the loop tightens
```

This is the strategic story: **MyAgoraz doesn't sell merchants visibility, it pays
it out for good service.** Shoppers get a ranking that stays honest because it's
confidence-weighted and activity-boosted; merchants get a growth channel that
rewards the thing they can control. Neither side's benefit works without the
other's, which is what makes the loop defensible.

---

## 7. Positioning & Messaging Direction

**Positioning statement**

> For people in Egypt who want to discover local brands worth buying from, MyAgoraz
> is a marketplace built around a live ranking of stores. Unlike marketplaces where
> placement is bought, MyAgoraz ranks stores on what their customers actually did —
> weighting ratings by how many people left them and rewarding recent activity — so
> shoppers can trust an unfamiliar name and merchants can earn their way to the top.
>
> *(Add "and counting the reviews the community found helpful" only once
> `20260910_wire_review_helpful.sql` is applied — see §3.)*

**Category to claim:** not "another marketplace" but *the ranked marketplace* /
*the local brand leaderboard*.

**Messaging angles — shoppers**
1. *"You don't need to know the name."* — discovery without a query.
2. *"Ranked by customers, not by ad spend."* — the trust/integrity angle.
3. *"Watch the rankings move."* — the live-movement hook. Real, but note it's
   in-session movement, not a weekly chart (see §3).
4. *"Your neighbourhood, ranked."* — Near Me / local pride.
5. *"One review doesn't make a reputation."* — the confidence-weighting angle. Sharp,
   differentiating, and precisely true: a lone five-star rating scores ~1.5 out of 5.

**Messaging angles — merchants**
1. *"Get found for being good."* — the central promise.
2. *"Reach you don't have to bid for."*
3. *"Climb the ranking."* — treat the leaderboard as a game merchants opt into. This
   is the single strongest merchant acquisition device the product has.
   Sharper variant: *"Nine good reviews is all it takes to compete."* — true, concrete,
   and a very low-friction ask for a merchant deciding whether to sign up.
4. *"From the table to the till."* — F&B-specific, for the POS and QR table stack.
5. *"Talk to your customers directly."* — feed posts and in-app chat.

**Assets the product hands the campaign for free**
- **The Top-10 per category** is a ready-made recurring content series (social,
  email) — the app already computes and ranks it, so publishing a category chart
  costs only the design time.

  *Caveat:* a **month-over-month movers** chart is now built (schema, RPCs, Explore
  section), but it produces nothing until a snapshot exists from a previous calendar
  month and a category holds ≥5 ranked stores. Treat "biggest climbers this month"
  as a campaign asset that unlocks later, not one available at launch — and note it
  depends on the production ranking writer below, since snapshots capture whatever
  scores exist.
- **Deep links** (`/product/:productId`, `/p/:userId`) and **QR codes** make
  offline-to-app attribution straightforward — printed placements can point at a
  specific store and be measured.
- **Category colours and icons** are an existing identity system; campaign creative
  can be segmented by category without inventing new visual language.

**Brand facts to hold consistent**
- Package name and description use **myagoraz**; PRODUCT.md also uses "MyAgoraz."
  Product surfaces read **"Agora"** in the tab bar, and the feed header falls back to
  "Agora Market." *Recommendation: settle on one public-facing spelling before any
  campaign ships — this inconsistency is currently visible in the app itself.*
- Palette: accent blue `#0185cc`, navy `#0D2136`, app bar `#082032`. The accent blue
  is the established brand colour across sign-in, CTAs, and selection states.
- Accessibility commitments already made: body text ≥4.5:1, large text ≥3:1 in both
  themes. Campaign creative should hold the same bar.

---

## 8. Claims We Cannot Make Yet

**Do not write, imply, or approve any of the following.** Per `PRODUCT.md`, no
testimonials, press, benchmarks, pricing, or customer counts exist, and fabricating
them is explicitly out of bounds.

- ❌ **Any traction number.** No user counts, download counts, GMV, order volume, or
  "trusted by X shoppers."
- ❌ **Any merchant count.** The database currently holds **three** real stores. No
  "hundreds of local brands," no "growing network of merchants."
- ❌ **Testimonials or quotes.** None exist. Don't invent a shopper or an owner.
- ❌ **Press or awards.** None exist.
- ❌ **Pricing or commission claims.** No pricing model is defined in the product.
  Avoid "free for merchants," "0% commission," or any fee comparison.
- ❌ **Competitive benchmarks.** No comparative data exists — don't claim faster,
  cheaper, or better than any named competitor.
- ❌ **Geographic coverage.** Don't claim city or nationwide coverage. Three stores
  is not coverage.
- ❌ **Ratings-at-scale.** Don't cite an average platform rating or review count.

**Also handle carefully:**

- ⚠️ **Order tracking.** The app ships `orderTrackingComingSoon` and
  `orderDetailsComingSoon` strings — live tracking is **not** complete. Don't
  advertise real-time order tracking.
- ⚠️ **POS and table features.** Currently gated to the Coffee Shops category. Market
  to F&B only.
- ⚠️ **Verified purchases.** Not a ranking factor in the shipped code, despite what
  `ENHANCED_RANKING_SYSTEM.md` says. Don't claim rank resists fake reviews *because
  of purchase verification* — the honest anti-manipulation story is confidence
  weighting (§3).
- ⚠️ **"Reputation decays" / "old reviews expire."** Freshness is a capped bonus, not
  a penalty. Say "rewards active stores" instead.
- ⚠️ **Following stores.** Built on 2026-09-08 — a `store_follows` table with RLS,
  `storeFollowsProvider`, a Follow button on the feed, and a Following tab that
  filters the feed to followed stores. **But it does nothing in production until
  `20260908_add_store_follows.sql` is applied**; until then the Following tab sits in
  an empty state. Once applied, "follow the stores you like" is a fair claim. Still
  don't build merchant messaging on follower *reach* — with three stores and no
  users, there is no reach to cite. *(The old `toggleStore` stub in
  `lib/Data/firestore_service.dart` is dead code, not the feature.)*
- ⚠️ **"Monthly movers."** Built on 2026-09-07 (schema, RPCs, provider and an
  Explore section), but it **cannot produce data yet** and must not be promoted
  until it does. Two gates: a baseline snapshot has to exist from a *previous*
  calendar month, and a category needs ≥5 ranked stores before movement is treated
  as a signal rather than noise. With three stores live, both gates are currently
  closed, and the section renders an explanatory "building history" state. Earliest
  a movers chart could be truthful is one full month after snapshots begin
  accumulating **and** supply grows past five stores per category.
  *(Weekly movers remains unbuilt and should not be revived — the old Firestore
  implementation is on a dead code path.)*
- ⚠️ **Comments.** Not built, and deliberately out of scope. Every feed surface
  answers a comment tap with "coming soon". Don't imply posts are discussable.
- ⚠️ **Sharing a post links to the store profile, not the post.** There is no
  `/post/:id` route, so share sends `/p/{profileId}`. Fine for "check out this
  store", wrong for a campaign that promises a specific post will open.
- ⚠️ **Sentiment wording.** As of 2026-09-07 this *is* a live ranking factor, but it
  is a keyword lexicon capped at ±0.05 — not machine learning. "Review wording is
  taken into account" is fair; **don't call it AI.**
- 🚨 **Ranking freshness in production.** `AppConfig.enableTopRanksWriter` is
  dev-only and `main.dart` skips the writer on web entirely, so **no ranking scores
  are written in a production build.** The Top-10 renders whatever was last written
  by a developer device. This is correct as a safety measure (every client running
  the writer would compete for the same table), but it means the "live ranking" claim
  is not currently true in production. **Do not run a campaign on live rankings until
  a server-side job owns ranking writes.** See §9.
- ✅ **Ranking explainability — now user-visible** (the redesign, 2026-09-08 to
  09-10). Store owners see their live score broken into its terms, with the headroom
  left in each, on the business dashboard (screen 2h). Shoppers see how a store earns
  its place on the desktop board (3a), and the reviews page explains the score
  (2c). "See exactly why a store ranks where it does" is now a fair claim, with
  one caveat: the helpful-review term reads **+0.00** everywhere until
  `20260910_wire_review_helpful.sql` is applied, because it genuinely is zero. Don't
  show a screenshot where that term looks earned.
- ✅ **The ranking's placement — now a primary destination.** Previously buried under
  the **More** tab. The redesign made it the first tab on mobile (**Ranked**) and the
  **Agora Discover** tab on web, with a public `/Ranked` link that a signed-out
  reader can open. A campaign can now make the leaderboard the hero without routing
  around the app. *(Still subject to the 🚨 freshness caveat above: the board is
  prominent, but its scores are not written in production.)*

**What honest early-stage positioning looks like here:** lead with the *mechanism*,
not the scale. "One review doesn't make a reputation — ratings are weighted by how
many people left them" is a true, specific, differentiating claim that requires zero
traction to make. Launch messaging should sell how the ranking works and why it's
fair; that story is fully supported by what's built, provided the copy is drawn from
§3 and not from the repository's ranking documentation.

---

## 9. Open Questions Before Campaign Launch

1. **Which name ships?** MyAgoraz, Agora, or MyAgora — currently inconsistent across
   the package, PRODUCT.md, and the UI.
2. **What's the merchant offer?** No pricing or commission model exists in the
   product. Merchant acquisition creative needs one.
3. **Which launch city or category?** With three stores live, a narrow beachhead
   (one category, one area) is the only credible launch shape.
4. **Is the ranking promoted to a primary tab before launch?** This determines
   whether the leaderboard can be the campaign hero.
5. **Do we seed supply first?** The flywheel needs enough stores per category for a
   Top-10 to be meaningful. A Top-10 of three stores undercuts the core claim.
6. **Who writes rankings in production?** Currently nothing does (see §8). The
   ranking is the product's central claim, and it is inert in a release build until
   a scheduled Supabase job takes ownership of score writes. This is the single
   highest-priority engineering dependency for any ranking-led campaign.
