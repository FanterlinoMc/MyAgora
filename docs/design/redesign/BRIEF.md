# MyAgora redesign — brief and build contract

Part 1 is the CTO's brief, verbatim (2026-11-20). Part 2 is the build contract every
agent follows so the pieces fit. Where this brief and CLAUDE.md disagree about this
design work, **this brief wins** (e.g. the wordmark is "MyAgora"; pickup only).

---

## Part 1 — the brief (verbatim)

Redesign how the MyAgora web app (myagoraz.com) is organised and how it looks: its
navigation, its home screen, its category pages, and the way each feature is introduced.
Goals, in order: (1) a first-time visitor understands in five seconds why MyAgora exists;
(2) anyone can reach any kind of local business in two taps; (3) every screen is easy to
read; (4) each feature is shown where it is useful, not hidden behind a menu.
Mobile first at 390px, plus desktop at 1440px. English (LTR) and Egyptian Arabic (RTL,
fully mirrored) for every screen.

WHY MYAGORA EXISTS — THE IDEA EVERY SCREEN SHOULD CARRY
Good local businesses were paying social media just to be seen, and vanishing the day they
stopped. On MyAgora a business is seen because of what its customers say: its place in its
category comes from its customers' ratings and reviews. Not from ads, and not from anything
else. One five-star review cannot buy the top spot — a rating counts for more as reviews
accumulate — and every business page shows how its place was built.
Tagline: "Stay alive, stay local." Customer promise: "Discover local. Compare smart.
Support the businesses around you." Owner promise: "Get discovered by the customers who
choose you."
Ranks are PER CATEGORY ("#3 in Pets"), never per area. Never show price, distance,
service, orders, followers or engagement as ranking inputs.

THE NEW APPROACH (carry it everywhere)
- One clear job per screen or section. If a screen does two things, split it.
- Every category is an equal. Nothing is designed around cafes or food.
- The reason is visible, not explained: wherever a rank appears, the way to see how it was
  earned is one tap away.
- Honest emptiness. The platform is new; many categories hold few businesses. Empty and
  near-empty states are designed screens that invite, never broken-looking gaps.
- Plain words. Name things by what people do ("Near me", "What it offers"), not by
  internal module names.

NAVIGATION
Propose and justify one navigation model for customers, with these destinations:
  Discover (home) · Categories · Near me · Search · Orders · Account.
- Mobile: a bottom bar with at most five items, labelled with words, not icons alone.
- Desktop: a left side navigation that collapses to icons.
- Business owners switch into their own space ("My business") from Account. It has its
  own navigation: Page · What you offer · Orders · Posts & chat · Insights.
- Every screen has a visible way back and a visible title. Search is reachable from every
  customer screen.
Note: whether Discover or Explore is the first tab is an open product decision — design
it so either order works.

HOME — "DISCOVER"
A vertical sequence, each block one job, each one short enough to take in at a glance:
  1. The idea in one line, plus a link to "How a place is earned" (an explainer screen).
  2. Categories — all fourteen as equal tiles, each with its own flat tint and a line icon.
  3. Near you, open now — a short horizontal list, with "See all" into Near me.
  4. "What you can do here" — one card per feature (list below), each opening the real
     screen where that feature lives, with a one-sentence description.
  5. For business owners — one card into "My business", with the owner promise.

THE FOURTEEN CATEGORIES (equal, alphabetical in English; in Arabic use the app's own
labels in the same order)
Active Life · Art & Entertainment · Beauty & Spa · Cinema · Coffee Shops · Event Planning
& Services · Fashion · Health & Medical · Home Services · Hotels & Travel · Local & Flavor ·
Pets · Shopping · Tech Stores.
Design ONE category page template and show it applied to all fourteen:
- A header in the category's tint with its icon and name, and one plain line about what
  you find there.
- The ranked list for that category. Each row: name, area, rating, review count, open
  now or closed, and "How it earned its place".
- Filters: Open now, area. No sorting by anything the ranking does not use.
- An empty state ("No businesses here yet") with a way to explore other categories and a
  line for owners to add theirs.
Never write how many categories there are.

THE FEATURES TO SHOWCASE (only these — they exist today)
- See what's near you, with "Open now", as a list or on a map.
- Compare businesses side by side in a category, each with its rating, review count and
  how it earned its place.
- A page for every business: what it offers with photos and prices in EGP, hours, area.
- Reviews written by customers, with "helpful" votes.
- How a place was earned: the rating breakdown, visible to everyone.
- Order from one business for pickup, and see the status the business records (Placed →
  Confirmed → Preparing → Picked up). It is a status the business sets, not tracking.
- Chat with a business directly.
- For owners: a page, what you offer, the order queue and its status, posts and chat,
  and Insights — what is selling and how your place was built.

WHAT MUST NOT APPEAR (none of it exists)
Online payment, cards, wallets, or "pay" as an in-app action. Bookings, appointments,
calendars, slots or deposits. Live order tracking, courier location or arrival times. A
cart across several businesses. Stock or availability, inventory sync, barcode scanning.
Offers, promotions or discounts. Following a business. Customer lists, "who bought",
repeat-buyer or visitor analytics. Monthly rank movement. Push notifications. Comments on
posts. "Download the app". "Best", "number one", "guaranteed", "AI" or "algorithm" as a
claim. A sort called "Popularity". Ranks per neighbourhood.

READABILITY RULES
- Body text at least 16px on mobile and 16–17px on desktop; secondary text at least 14px.
  Never lighter than regular weight for body copy.
- Line length 45–75 characters. Line height 1.5–1.7 for Latin, a little more for Arabic.
- Contrast at least 4.5:1 for text, 3:1 for large headings and controls. Green #8FD6A8 is
  never used for text on white.
- One primary action per screen, visually obvious. Secondary actions are quieter.
- Numbers (ratings, prices, counts) in Western digits in both languages; money keeps
  left-to-right order ("EGP 250").
- Tap targets at least 44x44px. Layouts survive a 200% browser text size.

VISUAL DIRECTION (from the new landing page)
Flat colour, no gradients.
Fresh green #8FD6A8 (brand surfaces, highlights) · plum #6B2D5C (primary actions, links,
selected state) · ink #0F2A1D (text, dark surfaces) · white · paper #F6FAF7 · green tint
#E2F5E8 · plum tint #F4E6F0 · lines #DCE8E0 · muted text #4F6157.
Category tints: Active Life #D2F1F4 · Art & Entertainment #E3DEFF · Beauty & Spa #FFD9E1 ·
Cinema #D9E8FF · Coffee Shops #FFE1B0 · Event Planning #F9D7F2 · Fashion #FFDCC9 · Health &
Medical #D6F5E6 · Home Services #DDEBD0 · Hotels & Travel #FFE9B8 · Local & Flavor #FFD9C2 ·
Pets #E6F0C8 · Shopping #CFE9FF · Tech Stores #E0E4EA.
Type: Readex Pro for headings and numbers, IBM Plex Sans Arabic for everything else (both
carry Arabic). Light theme first; a dark theme mapped from the same roles.
Motion: small and purposeful — tab and chip changes, list re-ranking, a gentle load.
Respect reduced motion.

LANGUAGE
Arabic is the default and is Egyptian colloquial, never formal MSA. The wordmark stays
Latin "MyAgora" in both languages. Mirror everything in RTL, including arrows.

DATA IN THE MOCKUPS
Clearly labelled placeholders only — "[Business name]", "[Area]", "[4.6]". No invented
business names, ratings, review text, counts, logos or testimonials. No screenshots of the
current ranked board. No AI-generated people, shopfronts or faces.

DELIVERABLES
1. A sitemap and the navigation model for customers and for owners, with one paragraph on
   why it beats the current structure.
2. Discover (home), the category page template, Near me, Search with results, a business
   page, the "How a place is earned" explainer, Orders, and My business → Insights — each
   at 390px and 1440px, English and Arabic.
3. The category page template applied to all fourteen categories (a contact sheet is
   fine), plus its empty state.
4. A clickable flow: Discover → pick a category → open a business → see how it earned its
   place → write a review.
5. Tokens (colour roles light and dark, type scale with Arabic line heights, spacing,
   radii) and a component sheet: navigation bars, category tile, ranked row, business
   card, feature card, review, rating breakdown, order-status steps, inputs, empty state.

---

## Part 1b — amendment: the social layer (CTO, 2026-11-21)

The CTO asked that the social part of the app be present and showcased. This amends Part 1:

- **Feed is a customer destination** (Arabic: المنشورات, per the glossary). It shows posts
  businesses publish: photo or video, a caption, the business (name, category, its
  per-category rank with the one-tap "How it earned its place"), **share**, **chat**, and
  "See what it offers" into the business page. Tabs: **For you · Top ranked**.
- **Chat** with a business is a real screen (conversation list + a conversation), reached
  from business pages, posts and Account.
- **Owners: Posts & chat** is a real screen: write a post (photo/video + caption), their
  posts with edit caption / delete, and their conversations.
- **Discover** links to the Feed (superseded by Part 1c: Discover no longer shows a post
  strip). **Business pages** get a Posts tab.
- **Navigation:** mobile bottom bar = Discover · Ranked · Feed · Near me · Account (Ranked
  replaced Categories per Part 1c).
  **Orders moves into Account** (a row at the top of Account, plus a "Your order" banner on
  Discover while an order is active). The desktop side nav lists every destination,
  including Orders and Search.
- **Still excluded:** following a business (no Follow button, no Following tab), comments
  on posts, push notifications. A place still comes only from ratings and reviews.

**Amendment (user request, 2026-11-21): likes are not shown on post cards.** No like
button, no like count and no "likes don't change a place" note, in the Feed, the Discover
strip, business-page posts or owner Posts & chat. (This replaces the "likes with a count"
and "each post's like count" items above.)

**Declutter pass (user request, 2026-11-21) — what was built; Part 1c below governs
where the two differ.** The first screen shows one purpose and its primary action;
secondary detail moves behind a tab, a "See all" link or a collapsed disclosure. As
built, Discover holds, in order: the order banner (only while an order is active), the
idea in one line with the categories, the "From local businesses" strip, one "Near you,
open now" list, and three "What you can do here" cards (Compare, Order for pickup, Chat).
The owner card left Discover; owners reach My business from Account. Part 1c's "Discover
does not duplicate other lists" would also drop the strip and the near list: that call is
open.

---

## Part 1c — the simplicity rule (user, 2026-11-21) — applies to EVERY screen

User's words: "Take the simplicity of the old business page and just add the colors, and use
that simple design as a rule for the rest of the screens. I want the user to [know] what each
page does and doesn't mix between them. I want simple, understandable, easy to read and
navigate." Also: "add back the live rank list and avoid repeating features across screens."

1. **The model is the live app's store page (2b phone / 4b desktop)**, in this prototype's
   colours and tokens: identity row → a few stat tiles → action pills → one pinned section
   bar → one list or grid. Every screen follows that shape: a short header that says what
   the page is, at most one row of actions, then ONE list.
2. **One page, one job.** Each screen does one thing, named in its title. It does not also
   do another screen's job. Other features appear only as a link to their home screen.
3. **Each feature has exactly one home:**
   - Ranked (live board, category chips) — the ranking. Category pages are this board filtered.
   - Feed — posts. Elsewhere posts appear only on the business page's Posts tab.
   - Business page — one business: Products | Posts, reviews below.
   - Near me — what is near. Search — finding by name. Orders — orders. Chat — messages.
   - How a place is earned — the explanation; everywhere else it is one link.
4. **Navigation:** phone bar is Discover · Ranked · Feed · Near me · Account (Ranked replaces
   Categories). Discover is a short front door that links to the others; it does not
   duplicate their lists.
5. **Read-ability over completeness:** at most one primary (plum) button per screen, no side
   cards that repeat the main column, no explanatory paragraphs where a label will do. If a
   screen needs scrolling past its header to learn what it is for, it is too crowded.
6. Likes are not shown on post cards.

## Part 1d — the live app's layouts, in the new colours (user, 2026-11-21) — SUPERSEDES parts of 1c

User's words: "the old business page was good and well detailed, use that and the rest of the
design as well with the new colors and ideas." Asked: the old page = the live Flutter app's
store page (2b/4b), and every other screen follows its live-app layout too.

1. **The model for every screen is the live app's layout**, phone (<900) and desktop (>=900):
   the Dart code in `lib/` is the source of truth (read-only); `docs/design/SCREEN_SPECS.txt` and
   `screen-specs.pdf` show intent. Every element the live screen shows comes back, in its order.
   **Full detail within a screen; no duplication across screens.**
2. **Reversed from 1c:** "minimise", "labels instead of paragraphs", "short front door" and
   "a few stat tiles" no longer cut live detail. The live screen's density is the target.
3. **Still in force (the user asked for these and has not withdrawn them):** no likes and no
   Follow on post cards or store pages; no feature repeated across screens (one home each,
   1c.3); the phone bar Discover · Ranked · Feed · Near me · Account (not the live four tabs);
   placeholders only and the Part 1 "must not appear" rules; the glossary; at most one plum
   primary button per screen.
4. **Colour mapping (live AgoraTokens role → prototype token):**

   | Live (AgoraTokens) | Prototype |
   |---|---|
   | `navy` page / `pageDark` | `--bg` (dark theme `--bg`) |
   | `surfaceDark` cards, bars | `--surface`; insets and rails `--surface-2` |
   | `hairline`, `hairlineStrong` | `--line`, `--line-strong` |
   | `ink`, `inkMuted`, `inkFaint` | `--text`, `--text-muted` (no fainter tier) |
   | `accent` / `accentLight` (primary action, links, selected pill) | `--primary` (plum); selected fill `--primary` with `--on-primary`, or `--primary-tint` |
   | `accentSoft` (soft highlights) | `--brand-tint` / `--brand` (mint) |
   | `tierGold` / `tierSilver` (rank #1 / #2-3) | the rank pill in components.css (`.ma-rank*`); no gold fills |
   | `movementUp` / `movementDown` | `--success` / `--danger` |
   | `saleFill` | `--danger` on `--danger-tint` |
   | `stateReady/Busy/Blocked` | `--success` / `--star` / `--danger` |
   | category colours | `--cat-*` tints from `shared/categories.js` |
   | photos, logos | placeholders (monogram, striped media block) |

5. **Discover** has no live counterpart (the live web app opens on Ranked). It stays as the
   new front door, restyled to sit with the rest.
6. Snapshot of the prototype before this pass: the session scratchpad,
   `redesign-snapshot-2026-11-21-pre-live-layouts/`.

## Part 1e — the category page, again its own page (user, 2026-11-21)

The user asked: "Redesign the category page, make it more useful." They chose: the category
page is its **own page again** (`screens/category.html?cat=<id>`), opened from a category tile on
Discover, while the **Ranked tab stays the live board**; each row shows **open now / closed and
distance**, with an **Open now** filter; **sub-type chips** narrow the category (for Pets: Food,
Grooming, Vets, Accessories; placeholders, since the live schema has no sub-type field yet);
**Compare two**: pick two businesses and see place, score, rating, reviews, open now and
distance side by side (Part 1's "compare side by side"); and **less repetition**: ONE "How a
place is earned" link per page instead of one per row, and ONE list of every business in rank
order instead of a top-10 plus a separate "Every business" grid. Sort is limited to Place
(default), Nearest and Rating; no popularity. The shown number is always the earned place, even
when sorted by distance or rating, and the page says distance and opening hours never change a
place. A third Compare pick is blocked with a note (nothing is swapped silently). This
supersedes: 1c.3's "category pages are this board filtered"; Part 1's "no sorting by anything
the ranking does not use" (the user chose Nearest); and "every rank one tap from how it was
earned" where a row already opens the business (the hero on Ranked and the page-level link
keep it). Ranked's "Every business in {cat}" grid is replaced by one "See every business in
{cat}" link to this page.

---

## Part 2 — build contract

**Format.** A static HTML/CSS/vanilla-JS prototype, no build step, no framework, opened
straight from disk (`file://`) or any static server. Each screen is **one responsive page**:
the mobile composition below 900px (designed at 390), the desktop composition at 900px and
above (designed at 1440). Language and direction come from the URL, so EN/AR are the same
file. Use CSS logical properties (`margin-inline-start`, `inset-inline-end`, `text-align:
start`) everywhere so RTL mirrors by construction; directional icons get
`[dir=rtl] .icon-dir { transform: scaleX(-1) }`.

**URL parameters** (every page): `lang=ar|en` (default `ar`), `theme=light|dark` (default
light). Every internal link must carry `lang` and `theme` forward — use `MA.href()`.

**Tree** (`docs/design/redesign/`):

```
BRIEF.md                    this file (lead)
shared/categories.js        frozen category + glossary data (lead) — do not retranslate
shared/tokens.css           colour roles light+dark, type scale, spacing, radii, motion (foundation)
shared/components.css       every component class (foundation)
shared/icons.js             window.MA_ICONS: inline line-icon SVG strings (foundation)
shared/shell.js             window.MA: lang/theme, t(), href(), nav rendering (foundation)
shared/copy.js              window.MA_COPY = { en:{...}, ar:{...} } (copy agent)
tokens.html                 token sheet (foundation)
components.html             component sheet (foundation)
screens/discover.html       Discover home
screens/ranked.html         the live board: category chips + ranked list, ?cat=<id> (&empty=1); links to category.html for the full list
screens/categories.html     redirect → ranked.html (kept so old links work)
screens/category.html       the category page (Part 1e): every business in one category, Open now, distance, sub-types,
                            Compare two; ?cat=<id> (default pets) &compare=1 &open=1 &loc=off &empty=1 &sub=1 &sort=near|rating
screens/near-me.html        list/map toggle, Open now
screens/search.html         ?q=  search + results
screens/business.html       a business page
screens/earned.html         "How a place is earned" — general explainer; ?for=business shows one business's breakdown
screens/review.html         write a review
screens/orders.html         the customer's orders + status steps
screens/account.html        account, with the switch into My business
screens/owner-insights.html My business → Insights (owner navigation)
screens/stub.html           ?s=<name> — honest "outside this pass" page for nav targets not designed here
contact-sheet.html          the category page (category.html) × all categories + empty state
viewer.html                 every screen framed at 390 and 1440, EN and AR
sitemap.html                sitemap + nav model (customers, owners) + the rationale paragraph
flow.html                   start of the clickable flow, with the 5 steps listed
index.html                  entry: links to everything above
tools/render-check.mjs      headless-Chrome check (reviewers)
```

**shell.js API** (foundation implements; everyone else uses):
- `MA.lang` (`'ar'|'en'`), `MA.dir`, `MA.theme`. On load it sets `<html lang dir data-theme>`.
- `MA.t(key)` → string from `window.MA_PAGE_COPY[lang][key]` first, then `MA_COPY[lang][key]`;
  missing → `[[key]]` (visible, so gaps are caught). `MA.cat(id)` → category object;
  `MA.catLabel(id)`.
- `MA.href(path, params)` → URL with `lang`/`theme` carried forward.
- `MA.icon(name, {dir:true})` → SVG string from `MA_ICONS`.
- `MA.mountShell({ kind: 'customer'|'owner', active: '<nav id>', title: MA.t(...),
  back: '<path or null>' })` renders: the top bar (back, visible title, Search entry on every
  customer screen, EN/ع language switch), the mobile bottom bar (<900px) and the desktop left
  side nav (≥900px, collapsible to icons, collapsed state remembered in try/catch'd
  localStorage). Page content goes in `<main id="main">`.
- Customer nav is driven by **one config array** `MA.CUSTOMER_NAV` so Discover/Explore order
  is a one-line change. Owner nav: `MA.OWNER_NAV` = Page · What you offer · Orders ·
  Posts & chat · Insights, plus a visible way back to the customer side.
- Fill text with `data-t="key"` attributes (`MA.applyCopy()` runs on load) or JS.

**copy.js keys** are namespaced: `nav.*`, `common.*`, `discover.*`, `categories.*`,
`category.*` (incl. one plain line per category: `category.line.<id>`), `near.*`, `search.*`,
`business.*`, `earned.*`, `review.*`, `orders.*`, `account.*`, `owner.*`, `empty.*`,
`feature.*`. A screen that needs more strings defines `window.MA_PAGE_COPY = {en:{},ar:{}}`
inline in its own page — it never edits copy.js (only the copy agent and the lead do).

**Placeholders.** Latin: `[Business name]`, `[Area]`, `[4.6]`, `[128] reviews`, `[Item name]`,
`EGP [250]`, `[Sun–Thu 10:00–22:00]`. Arabic: `[اسم المكان]`, `[المنطقة]`, `[اسم الصنف]`,
numbers stay Western digits in brackets: `[4.6]`, `[128] مراجعة`, `EGP [250]` kept LTR
(wrap money in `<bdi dir="ltr">`). Rank reads `#[3] in Pets` / `المرتبة #[3] في الحيوانات
الأليفة`. Image slots are flat tinted boxes labelled `[Photo]` / `[صورة]` — never images,
never generated art. **Do not use any image-, video- or audio-generation tool or MCP.**

**Facts the design may state** (and nothing beyond them): place within a category comes
only from customers' ratings and reviews; a rating counts for more as reviews accumulate
(confidence saturates around nine reviews); recent reviews and "helpful" votes add a
little; one five-star review cannot buy the top spot; nobody can pay for a place. Do not
show the formula's numbers as a promise, and never mention review wording/sentiment (it is
weighted 0).

**Don't touch** `lib/`, `web/` (the user has uncommitted edits there), or anything outside
`docs/design/redesign/`.
