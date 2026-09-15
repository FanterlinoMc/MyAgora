# Engineering status — for the CTO

> One page, rewritten by the team lead after every batch. The detail behind
> every line is in `reports/<team>.md`, and each team's map carries a dated
> "Fix pass 2026-09-14" note.
>
> **As of 2026-09-15** · **deployed 05:33 from `de0cec5d`** (pushed to
> `origin/building`; live `main.dart.js` 6,673,616 bytes, SHA-256 matches on
> myagoraz.web.app and myagoraz.com) · includes the 2026-09-14 fix pass and
> the three 2026-09-15 passes · migrations below not yet confirmed applied.

**Verification mark.** `lead-checked` means the team lead re-read the code or
SQL and it holds. Nothing in this pass has been run in an app or against the
live database: every fix is verified by review, parse checks, one full
`flutter analyze` (0 errors, 0 warnings, 62 infos, the baseline) and, for the
POS merge, 22 standalone assertions.

## 1. Needs you

1. ~~Deploy~~ **Done 2026-09-14 03:16** (`c2ebe34a`, pushed and live, hash
   verified on both domains). The fixes are now in front of shoppers, so the
   migrations below are next, and migration 7 no longer has to wait.
2. **Apply the migrations** in the Supabase SQL editor, in this order.
   If a file's opening check stops it, stop there and tell the lead.
   1. `20260914_restrict_ranking_writes.sql`: no signed-in user can write the ranking any more
   2. `20260914_protect_idempotency_keys.sql`
   3. `20260914_fix_notification_rpc_types.sql`: new-order and status notifications start arriving
   4. `20260914_scope_post_writes.sql`
   5. `20260914_scope_storage_objects.sql`
   6. `20260914_store_owner_reads_favorites.sql`: "Saved by N" starts counting
   7. `20260914_scope_cafe_guest_tables.sql`: the café client that sends `user_id` is live, so it can go in now
   8. `20260915_pos_submit_order.sql`: the server function for café orders (feature 1), with the QR-code check, and `tables` made owner-only behind a `public_tables` view. **Apply only after 7 AND after the pos release that sends the QR token and reads `public_tables` is live.** Applied early, guests see "Table not found" and old clients send no token. Before applying, run backend's count of tables with no token or a disabled code (every guest order there would be refused); after applying, run its read-only checks (reports/backend.md, 2026-09-15).
   9. `20260916_notify_store_on_shopper_cancel.sql`: the store gets an in-app notification when a shopper cancels (feature 4). **After 3** (applying 3 again later would remove this). Until applied, the cancel still works and the store is not notified.
   10. `20260916_store_opening_hours.sql`: `stores.opening_hours` for structured hours (feature 11). No prerequisite. Until applied, stores keep showing their free-text hours.
   11. `20260916_checkout_server_fee_and_address.sql`: the server prices the delivery fee and stores the address in two parts (features 6 + 7). **Only after the commerce release that sends the shopper's coordinates is live**; applied earlier, the current app's delivery orders are recorded with no fee. Until applied, the new app falls back to today's app-priced fee.
   12. `20260916_live_ranking_trigger.sql`: the board moves within about a second of a review or helpful vote instead of every 15 minutes (feature 3). **After 1** (`restrict_ranking_writes`; its opening check stops otherwise). Independent of 9–11. Ships the wording term at weight 0 (see §1.7). Until applied, the board still moves every 15 minutes.
   Read-only checks for 9–12 are at the bottom of each file (reports/backend.md and reports/ranking.md, 2026-09-16). After 12, write a review signed in and check `top_ranks.updated_at` is seconds old.
3. **Supabase Auth → URL Configuration → Redirect URLs.** Add these, including
   the `?**` forms, or web sign-in can fall back to the Site URL:
   `https://myagoraz.com/auth/callback`, `https://myagoraz.com/auth/callback?**`,
   `https://myagoraz.web.app/auth/callback`, `https://myagoraz.web.app/auth/callback?**`,
   `http://localhost:*/auth/callback`, `http://localhost:*/auth/callback?**`.
   Also add the two `https://myagoraz.firebaseapp.com/...` forms, or say to drop that origin.
4. **Read-only checks in the SQL editor:**
   - `select jobname, schedule from cron.job;` (both ranking jobs present?)
   - `select count(*) from top_ranks;`, plus Settings → API → Max rows. Every
     board now streams the whole table, so it must fit under Max rows.
   - `select relrowsecurity from pg_class where relname = 'marketplace_idempotency_keys';`
5. **Tests only a signed-in person or a device can do:**
   - web sign-in starting on `myagoraz.web.app` at a protected page (e.g. `/FavoritePage`) returns there
   - other people's names on reviews (2c/4g)
   - a new review's time is right
   - "Saved by N" after migration 6
   - Android video posting
   - following a store, and a helpful vote reaching the score (still outstanding)
6. **Keys (still outstanding):** enable the Geocoding API on the web Maps
   key; set the Android `MAPS_API_KEY`.
7. **Decisions still open:**
   - ~~a Google Analytics ID, or removing the placeholder snippet~~ **Decided 2026-09-15: real analytics.** Platform wires Google Analytics for the website and records screens plus key events (search, add to cart, checkout started, order placed), with a short privacy note. Queued after the approved features. **Needs the CTO:** a Google Analytics property and its Measurement ID (`G-…`).
   - ~~whether native Android/iOS release is in scope~~ **Decided 2026-09-15: Android and iPhone.** This keeps features 10 (app links) and 17 (Crashlytics) worth building. **Needs the CTO:** an Android release signing key and a Google Play developer account; the Android `MAPS_API_KEY`; an Apple Developer account (its team ID for feature 10); and a Mac or a cloud build service for iPhone builds (this machine is Windows).
   - ~~the owner's "Edit": person or storefront~~ **Decided 2026-09-15: both, labelled.** Owners see "Edit store" and "Edit personal details" everywhere (2g chip, 4f card, Settings). Queued as a small accounts batch after the approved features.
   - ~~QR-token enforcement for café tables~~ **Decided 2026-09-15: require it.** A guest's café order needs the table's current QR token (the owner at the till is exempt), and the token is hidden from public reads. It is being built into the café order function (feature 1).
   - the café cart design (a separate POS cart, or a wider shared key)
   - ~~the ~90 dead files the maps list: delete or keep~~ **Decided 2026-09-15: delete as teams go.** A team that works in an area deletes that area's dead files in the same batch (README rule 11).
8. **Approved features, built one at a time in this order** (CTO, 2026-09-15):
   1. **Café orders through one server function** (backend + pos). **Built 2026-09-15, not yet live.** Backend confirmed the loss (café orders wrote only `orders`; items and links were refused and swallowed) and wrote `20260915_pos_submit_order.sql` with the QR check (`9ad41dcf`). Pos calls it, carries the table's QR token from the link, reads `public_tables`, and gives owners Make / New / Turn off / Turn on for a table's code. Until migration 8 is applied, the old direct path keeps running. **To go live:** deploy this release, check tables with no QR code, then apply migrations 1–8 in order. Open follow-ups: price drift between add and send (CTO decision), and paid customisations (proposed).
   1b. **Remove unused packages: runs next, before 2** (CTO: "do it early", so every later build is faster). Platform removes the 19 packages nothing imports, keeps `firebase_core` and `firebase_messaging`, makes room for Crashlytics (item 17), and removes `cloud_firestore`, `firebase_auth` and `firebase_storage` once their last legacy uses are gone. Proven by a full web release build and an APK build, run one at a time.
   2. **Resize store and product photos on upload** (platform + merchant). New uploads only.
   3. **Ranked reads the server's scores, and movement stays live** (backend + ranking). The CTO's condition: no 15-minute delay. A trigger recomputes a store's score and rank when its reviews, ratings or helpful votes change, and the board streams `top_ranks` with no per-store fan-out. **Includes feature 19** (folded in by the CTO): the server score adds the ±0.05 wording term from `reviews.metadata.sentiment` (reviews since 2026-09-07; older rows count 0). Before it ships, check the English/Arabic wording score on real reviews, and change `reviewToneNote`, `reviewsMentionsNote` and MARKETING_BRIEF.md to say wording counts (lead strings, ranking, CTO sign-off on the copy).
   4. **Shopper-side cancel** (commerce + messaging). A Cancel order button on 2f/4f while the order is pending or confirmed, with a confirm dialog and the store notified. No migration; `marketplace_set_order_status` already allows it.
   5. **Real push notifications** (messaging + backend + platform, about two batches). Device token table (migration), a sender on new notification rows (Edge Function or database webhook), the web service worker and the Android channel. **Needs the CTO:** a Firebase service-account key as a Supabase secret, and creating the Edge Function in the dashboard (no Supabase CLI here). iPhone web push only after Add to Home Screen. **Includes feature 23** (folded in by the CTO): a preferences table (in the same migration), a Settings page with per-type switches (owners: new orders, messages; shoppers: order status, messages) in both languages, and the sender skipping anything switched off. In-app notifications unchanged.
   6. **The server calculates the delivery fee** (commerce + backend). Checkout sends the shopper's coordinates, and `marketplace_checkout` computes distance and fee with the same 5 EGP/km formula (migration drops the old signature first). The coordinates still come from the device.
   7. **Split the delivery address, stored in two columns** (commerce + backend). Checkout gets street/building and area fields; `orders` gains two columns (one migration, RPCs extended with the old signatures dropped first), and the app still works unmigrated.
   8. **Server-side store search, and load more** (discovery + storefront + platform, one to two batches). Stores searched on the server with the folded `imatch` pattern; products and stores page with "load more" instead of stopping at 200. No migration. Includes feature 12 (folded in by the CTO): an unpriced product query for the Stores list, so a price set on Products no longer narrows stores or their "N matching products" count.
   9. **Server-built share previews for store and product links** (platform + storefront, one to two batches). A Firebase Hosting function answers link crawlers with the store's or product's title, photo and description, then serves the app; also fix the missing share-card image. **Needs the CTO:** the Firebase Blaze plan, and approving the Functions deploy.
   10. **Links that open the native app** (platform, one batch). `assetlinks.json` and the iPhone AASA file served from myagoraz.com; drop the dead `myagoraz.page.link` filter. **Needs the CTO:** a real Android release signing key (`android/key.properties`; today release is debug-signed) and an Apple Developer team ID for iPhone.
   11. **Structured opening hours and "Open now"** (merchant + backend + discovery + storefront, about two batches). A weekly hours editor on the store form, a structured column (one migration), an "Open now" chip on Near me, and "Open · closes …" / "Closed · opens …" in Cairo time. Stores without structured hours keep their text and never claim to be open. This lifts the earlier "no Open now" departure from spec 9b.
   12. **Feed loads beyond the newest 50** (feed, one batch). Pages load as the shopper nears the end of For you and Following, with a loading row and an end-of-feed state; videos keep the play-when-visible rules. No migration.
   13. **Owners delete and edit their own posts** (feed, one batch). A menu on the owner's own posts: Delete (confirm, and the photo or video file removed) and Edit caption. **Works only after migrations 4 and 5** (`scope_post_writes`, `scope_storage_objects`) are applied.
   14. **A description on the store form** (merchant + storefront, one batch). A description box on the setup and edit store forms (length limit), shown under the store's name on 2b and 4b. No migration; `stores.description` exists. **Includes feature 16** (merged by the CTO): the edit-store page is rebuilt on the shared owner form parts in the same batch, so the form is only rebuilt once.
   15. **A shopper can open a store later** (accounts + merchant, one batch). "Open a store" on the You page and in Settings runs the store setup, then makes the account a store owner, keeping orders, favourites and profile. No migration.
   16. **Refresh the sign-in and role-selection copy** (accounts, small batch). Check every sentence against what is live and against MARKETING_BRIEF.md, then bring the CTO the proposed English and Arabic wording **to approve before it ships**.
   17. **Crash reporting with Firebase Crashlytics** (platform, one batch). The CTO's choice. Release errors that `ErrorHandler` swallows today are reported with the screen and device. **Limit:** Crashlytics does not support the web, where the app is live today, so web errors stay unreported until a web reporter is added; it covers the Android (and later iPhone) builds.
   18. **Retire the old `/Profile` page** (storefront, small batch). Remove the route and its five files; `/Profile` redirects to the owner's store tab, or home for a shopper. No migration.
9. **Proposed features waiting for approval:**
   - commerce: shopper-side cancel; server-side delivery fee
   - discovery: server-side store search with pagination; structured opening hours
   - backend + pos: one server function for café orders
   - ranking: the board reads the server's scores instead of recomputing
   - storefront: per-store share previews; retire the legacy `/Profile`
   - merchant: a store description field; resize photos on upload (with platform)
   - platform: crash reporting; remove unused packages; App Links / Universal Links
   - feed: load posts beyond 50; owners delete their own posts (migration 4 allows it)
   - messaging: real push notifications
   - accounts: a finished shopper opening a store; revisit the sign-in value copy

**Lead defaults taken without asking (reversible):**
- **Review copy:** it no longer claims wording moves the score.
- **Delivery fee:** stays client-priced.
- **This pass:** no deletions and no new features.

## How the teams work from now on (`d96514fb`)

- **Size first.** The lead does small fixes itself (up to ~3 files the map
  locates). Otherwise it uses one team, a batch of up to four, or a read-only
  question. Routine work (strings, restyles, map refreshes, audits) runs on a
  cheaper model. The money path, sign-in, SQL and video work keep the stronger
  one.
- **A one-minute gate** (`tool/team_verify.sh`) runs before anything is
  committed. It checks lane, parse, missing strings, Arabic parity and
  invisible characters, and catches the error that cost the last batch a
  13-minute analyze round trip. `flutter analyze` still runs once per batch.
- **Teams request strings as paste-ready rows** (getter, English, Arabic, call
  site), so the lead adds them in one pass without reading the team's code.
- **Map freshness is measured:** `bash tool/check_team_ownership.sh --stale`.
  All 11 maps are due a refresh today, because this fix pass moved 3 to 20
  files under each. They drain most-moved first (discovery, accounts,
  commerce), one cheap task each, when there is time. Until then a team trusts
  a map's symbol names and re-checks its line numbers.

## 2. Fixed in this pass (committed, not deployed)

| Commit | Team | What shoppers and owners stop seeing |
|---|---|---|
| `f6ab054c` | backend | Seven migrations (above), not applied |
| `bfff7480` | lead | 36 new strings in both languages; review copy made true; unread count plurals |
| `b5c0a7d6` | platform | Search hiding products over 5000 EGP; outages shown as "Nothing matched"; broken web icons; share URLs on the wrong domain; uploader cache-key leak; Android video permission gate |
| `9394f01a` | storefront | Camera-size photos on the store profile and product pages; `/DetailPage` showing an arbitrary product; English category in the Arabic rank line |
| `9b952362` | merchant | **Editing a store resetting its stars, review count and description**; catalogue groups "saved" on failure; stock 0 refused; English dashboard captions; "Add product" opening the manager |
| `61c39547` | discovery | The business form and café menu changing the Ranked board; filter chips that matched nothing; no retry when the board fails |
| `c2552226` | ranking | Category boards missing stores whose category casing differed; reviews losing their authors' names; the dev writer competing with the server |
| `f508d9bf` | accounts | Profile saves erasing metadata or blanking name and photo; choosing a role overwriting a typed name; sign-in returning to the wrong site and page; an open redirect through `from` |
| `2fb35113` | commerce | Store never seeing the shopper's phone; Cancel offered too late; English cart and checkout messages; inactive stores not blocking checkout |
| `c295d365` | messaging | Status notifications opening the store's page; stale unread counts; English banners; banners for the chat being read; the double-flipped send arrow |
| `b25785da` | pos | A repriced round undercharging; the till hiding orders from guests; empty wall display and silent notification panel for owners; café menu resetting the board |
| `734f619f` | feed | **Posts lost when saving failed**; closing reels breaking feed videos; reels ignoring the tapped video; videos kept in memory after scrolling past |

Earlier today: `0ffb9e8b` landed the uncommitted 2026-09-13 Arabic pass, and
`02ca69fe` the Android signing fallback.

## 3. Found in this pass, not fixed yet

| Issue | Team |
|---|---|
| The video preload path hands out an already-disposed controller (needs a device check first) | feed |
| Two video services leak a listener on every reels visit | feed |
| "Buy now" does not block a closed store on the client (the server refuses it) | commerce |
| The status ladder offers Delivered on a `shipped` order, which the server refuses | commerce |
| Café notification chips print the table's id instead of its number | pos |
| A brand-new guest signing in with a return path lands on `/` after onboarding | accounts + lead (router) |
| Share-card images (`og:image`) point at files that do not exist | platform |
| `searchProducts`, `searchStores`, `getStoresInBounds` still turn errors into empty results | storefront |
| Product images upload without a store folder, so only the uploader can replace them after migration 5 | merchant |
| A post author can set `likes_count`; a signed-in user can create (not overwrite) files in another store's folder | backend |
| A chat notification stays unread after its chat is read | messaging |
| Every ranking board now wakes on any `top_ranks` change (cost, not correctness) | ranking |
| Leftover English fallbacks, carried over from the old CLAUDE.md list: `'Store unavailable'` in `streams_providers.dart`, and the English `message` strings in `order_repository.dart`. Check whether either still reaches a screen | platform, commerce |
| The cart's new unfiltered DELETE channel (2026-09-15) is untested on a device. Once a signed-in test shows a delete from a second device leaves the cart, the backstop invalidations in `_removeFromCart` and `_placeOrder` can go. Each open cart receives the ids of every user's `cart_items` deletes (cost) | commerce (device test) |
| Browser back from checkout to the cart, the held Place order in Arabic at large text, and the new load-failed states have not been seen on screen | CTO (device/browser check) |
| Other providers in `streams_providers.dart` still turn failures into empty (`getStore`, `orderDetailProvider`, `getStoreOrders`, `getProductDetail`, …); convert one screen at a time | platform |
| Desktop product page's "More from this store" rail disappears silently when its load fails | storefront |
| The product page lets a shopper tap Add to cart on an inactive store; the server refuses it | storefront |
| `_notifyStore` is awaited before the order-placed dialog appears (one extra round trip on the spinner) | commerce + messaging |
| Search's Stores segment is still built partly from the price-filtered product page: with a query and a narrowed price (set on Products), a store matching only through an out-of-range product drops out, and "N matching products" and the rail's category counts follow the hidden range. Needs an unpriced product query for the Stores half: **CTO decision** (a second query) | discovery + platform |
| Which filter the CTO saw doing nothing is unconfirmed; the 2026-09-15 audit fixed every inert one it found. Re-test on the live site after the next deploy | CTO |

## 4. Teams

| Team | Last shipped | Next planned | Blocked on |
|---|---|---|---|
| backend | `f6ab054c` migrations | Guard derived columns on `orders` and `reviews`; realtime catch-all | You applying the seven files |
| ranking | `c2552226` | Coalesce board refetches | Your approval of the fan-out cut |
| discovery | `61c39547` | `browsingStoresProvider` refresh and 200 cap | — |
| commerce | `2fb35113` | Buy now block; `shipped` ladder | — |
| storefront | `9394f01a` | Remaining error-swallowing searches | — |
| merchant | `9b952362` | Remaining English errors; `/ProductType` fulfilment panel | — |
| accounts | `f508d9bf` | Return path through onboarding | Lead (router); redirect allow-list |
| platform | `b5c0a7d6` | Resize on upload; `_webMemoryCache` | Your GA / native-scope answers |
| feed | `734f619f` | Preload controller bug | A device check |
| messaging | `c295d365` | Mark notification read with its chat | Migration 3 for notifications to arrive |
| pos | `b25785da` | Table number in notification chips | Your QR-token and cart decisions |
