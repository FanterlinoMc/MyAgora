# Engineering status — for the CTO

> One page, rewritten by the team lead after every batch. The detail behind
> every line is in `reports/<team>.md`.
>
> **As of 2026-12-03** · **live: `fbbf87e8`** (pushed; deployed 2026-12-03): product groups are real records, up to 20 per store, and renaming or deleting a group carries its products with it (`20261202_store_product_groups.sql` **applied** by the CTO 2026-12-03; checked from outside: 14 groups over 4 stores, 45 of 45 products linked, every store's `product_group_names` filled, the four group functions refuse anon). Also `ebe4830f`: deep-link stub, duplicate `supabaseSchemaReadyProvider`, dead `saveCart`, unused config constants and the last raw `print(` calls removed. Analyzer 0 errors / 0 warnings / 48 infos. `main.dart.js` 7,458,260 bytes, SHA-256 `63964b3d…` on both domains. **To test signed in:** add a group, rename one with products (they follow), delete one with products (asks where to move them), move a group up, add a product into a fifth group, and the café menu showing every group. Earlier deploys since 2026-11-22: `a0747fdb`, `6df16448`, `fe3b60fc` (see CLAUDE.md) · previous: `9ed91993` (pushed; released 11:08): the rest of the redesign — desktop left side nav, owner mode (Page · What you offer · Orders · Posts & chat · Insights) and `/OwnerPosts`, Insights "What is selling", Add buttons and the Your order strip on the business page, `/UserOrders/:orderId`, the area filter, Near me empty actions, the Discover posts strip, and store sub-types. **Waiting on the CTO: apply `supabase/migrations/20261122_store_sub_type.sql`** (until then owners see "not saved yet" and the chips stay hidden) and review the sub-type list in `lib/config/store_sub_types.dart`. Analyzer 0/0; checked locally: desktop Discover with the side nav, phone category page · previous: `243e9ddf` (pushed to `origin/building`): the whole MyAgora redesign (`docs/design/redesign/`). New palette and type (`AgoraTokens.lightScheme`/`darkScheme`, Readex Pro + IBM Plex Sans Arabic), the name MyAgora, the logo and splash recoloured (ink/mint), a new Discover home as the first tab (phone bar Discover · Ranked · Feed · Near me · You), a new `/earned` and `/store/:id/earned`, and every screen restyled by its team; likes, Follow, delivery and notifications kept. Analyzer 0 errors / 0 warnings; Discover (390 dark, 1440 light), `/earned` and Ranked checked locally from the release build. `main.dart.js` 7,249,097 bytes, SHA-256 `8155aa60…`; live channel released 10:16. The live byte check still cannot run from this machine. Not rendered: most screens in Arabic, store and order pages signed in · previous: `2cfbc645` (the palette, fonts and name alone, 09:2x) · previous: `20f69091` (the category page, `/Category/:category`: every store in one category with Open now, sort by place / nearest / rating, and compare two. The Ranked board links there instead of repeating its grid when a category is picked. This release also ships the undeployed order-notification, notification-settings and privacy-policy commits. `main.dart.js` 7,186,642 bytes, SHA-256 `7c9aacfe…82cb`. Firebase reports the live channel released 2026-11-22 06:38. **The byte check on the live domains could not be run:** this machine's network resets every Firebase Hosting connection, flutter.dev included. Built without the uncommitted `web/` "MyAgora" rename, which stays in the working copy) · previous: `d3f40ab2` (the café loop pass and the warm table editor, §0) · previous: `3e831953` (the café suite: all thirteen surfaces of
> CAFE_SUITE_SPEC — floor plan on tablet and owner phone, table detail, till 1b, bar slip,
> menu manager, item panel, the two-column wall, the three guest QR screens, Trade — plus
> the warm palette and the Arabic pass; its five migrations are NOT applied, so the suite
> runs in fallback (§2d); live `main.dart.js` 6,987,899 bytes, SHA-256 matches on both
> domains. **Not one surface has been drawn on a screen yet.**) · previous: `860e2e06`
> (fix passes C and D: feed videos that failed or preloaded now play, reels stop leaking listeners, a new account returns to the page it signed up from, an abandoned "Open a store" is resumable with "Finish later", Open now and exact category counts in Search, Near me hours for ranked stores, Cairo summer time past 2027, Agora share card and install icons, truthful share copy, dead code removed; live `main.dart.js` 6,858,469 bytes, SHA-256 matches on both domains, /og-image.png answers image/png) · previous: `7c71cdc8` (Wave B: whole-pound delivery
> fee, a location required for delivery, a typed street re-locates, Open now in
> Search (hidden until migration 17), till status through the server (with a
> fallback until 19), Top ranked feed paging, "Hotels & Travel"; live
> `main.dart.js` 6,848,694 bytes, SHA-256 matches on both domains. **Migrations
> 16–18 may now be applied; 19 last.** Previous release `185dd6f9`, Wave A: the app is called
> Agora, approved sign-in copy, the Arabic glossary, owners' /Profile opens
> their Business tab, a separate Cancelled filter, "Fill from weekly hours",
> the rebuilt Arabic review-wording lexicon (weight still 0), 76 dead files and
> 8 packages removed; live `main.dart.js` 6,832,889 bytes, SHA-256 matches on
> myagoraz.web.app and myagoraz.com. Previous releases `db64da33` (fix pass),
> `8d9db025`, `6ca6d2dd`) · includes the
> café QR fix and every approved feature that could be built without your keys
> (§2) · **all twelve migrations applied** (CTO, 2026-09-15; outside checks in
> §1.2) · next: the signed-in tests (§1.5), the Crashlytics console, and the
> decisions in §1.7.

**Verification mark.** Everything below is checked by review, parse checks,
standalone `dart run` assertions where logic is pure, and one full
`flutter analyze lib/` on the final tree: **0 errors, 0 warnings, 54 infos**
(baseline was 62; no new infos). **Release builds pass:** the live web build is
`main.dart.js` 6,816,320 bytes (fix pass, 2026-09-16; no native
crash-reporting code in it), and the Android APK built at 32 MB, debug-signed,
from the feature-pass tree. SQL is parsed with libpg-query, never run.
**Only one thing here has been used in the running app:** the shopper cancel
(CTO, 2026-09-15). Everything else is unverified on screen, on a device and
against the database.

## 0. Café loop pass, 2026-09-21 (deployed 2026-09-22 as `d3f40ab2`, 7,112,504 bytes, SHA-256 matches on both domains)

The CTO tested the suite: "good but not functional". The audit (pos report,
2026-09-21) found the loop broken in four places. Fixed on the client, working on
the live database as it is:

- **Phones reach everything:** the till draws on a phone, and the phone tab bar is
  Floor · Till · Menu · Trade (`06376a2b`).
- **Staff no longer go through the guest cart:** Seat guests, New tab and Another
  round open the till on that table (`06376a2b`).
- **Status moves:** Start preparing → Mark ready on the table detail and the till.
  The floor, the wall's Ready column and the guest ladder follow. A new round puts
  the tab back to pending. There is no "served" until file 3 (`06376a2b`).
- **Take payment:** one pay sheet with the due amount, discount, one or two methods
  (cash, card or wallet), cash handed over and change. Cancel needs a reason.
  - `20260922_pos_close_tab.sql` (`572f7a51`) is **APPLIED, 2026-09-26** (the CTO
    approved all three files in one sitting): `orders.closed_at`, `paid_total`,
    `discount_total`, `tendered_total`, `change_given` and `payments` exist, no
    client role can write them (`orders_guard_settlement`), and
    `pos_close_tab(uuid, jsonb, numeric, numeric, text)` /
    `pos_cancel_tab(uuid, text)` are SECURITY DEFINER owned by postgres and
    granted to `authenticated` only. Verified by reading the catalogue back.
  - **The app that calls them is not deployed** (`8fd9d2f3` / `67ef2fcf`): live is
    still `d3f40ab2`, so a counter today still gets the fallback close. Deploying
    is what switches the recording on.
- **Also:**
  - options at the till
  - option prices shown only when the server charges them (never, until file 3)
  - out of order needs a reason and switches the QR off
  - zones and a reserved note (in `tables.metadata` until file 4; copy SQL in the
    pos report)
  - deleting a table with an open tab is refused
  - the guest sign-in prompt returns to the table
  - notification chips open the table
  - "tab closed" on the guest page
  - a "No table" group for the two orphan tabs at La cafe

**Not built, on purpose:** moving a tab, split by item, walk-in tabs with no table,
real printing, a waiter's own login changing status (the status function is
owner-only), and a café settings screen (late minutes, zones, zone money; file 4).

**Unlocks, in order of value:** ~~apply `20260922_pos_close_tab.sql`~~ **done
2026-09-26** → paste file 3 (rounds, served, option prices) → file 4 (run the pos
report's reason-copy SQL first) → file 5.

## 0b. Order notifications, 2026-09-24/26 (committed, NOT deployed; both triggers APPLIED)

Two passes, `fcf51d69` and `67ef2fcf`, plus two migrations **applied 2026-09-26**:

- `20260924_notify_customer_on_order_status.sql` — AFTER UPDATE on `orders`: the
  customer's notification is written inside the status change, so the café till's
  Preparing / Ready, `pos_close_tab`, `pos_cancel_tab`, the dashboard and a hand fix
  all reach the shopper, and the store's app dying between two calls cannot lose it.
  It skips a change the customer made themselves.
- `20260924_notify_store_on_new_order.sql` — AFTER INSERT on `orders` (the store is
  told the instant an order exists, not when the buyer's phone finishes one more
  RPC) and AFTER INSERT on `cafe_rounds` (a QR tab and every extra round notify the
  owner at all, for the first time; type `cafeRoundSent`). An owner ordering from
  their own shop is no longer told about it. Both halves verified, `cafe_rounds`
  included.
- **App side, not deployed:** the reader's own language for every status, a café tab
  that reads as a tab and not "delivered", a cancellation that tells each side its
  own truth, one row per chat thread instead of one per message, the phone shell's
  unread badge, a notification that opens its own order, and the collapse that turns
  the trigger's row plus the client's row into one.

⚠ **Until `67ef2fcf` is deployed, the live build (`d3f40ab2`) has none of that
collapse**, so a shopper or owner on the live site can see **two rows for one
change** (the client writes one, the trigger writes the other; their ids cannot
collide, so nothing server-side can merge them), and a café round row reads as a
plain English bell row. Nothing is wrong, only doubled. Deploying is the fix.

**Still not built:** real push to a closed app (needs a Firebase server key, a
token store and a sender — the device half is in progress), and notification
settings with quiet hours (in progress).

## 1. Needs you

1. ~~Push and deploy this release~~ **Done 2026-09-15** (`6ca6d2dd`, hash
   verified on both domains). Migrations 8 and 11 may now go in, in order.
2. ~~Apply the migrations~~ **Applied by the CTO 2026-09-15** (all twelve).
   Checked from outside with the public key, read-only: `stores.opening_hours`
   and `orders.delivery_street/area` exist; `public_tables` answers and anon
   reads of `tables` return nothing; the new checkout signature is accepted
   (refused as unauthorized, not PGRST202); `pos_submit_order`,
   `refresh_top_ranks` and `marketplace_idempotency_keys` refuse anon (42501,
   as intended: café guests sign in before the cart); the wording weight is 0;
   `top_ranks.updated_at` is being stamped. Migrations 1, 3–7 and 9 change
   policies and function bodies that only the signed-in tests (item 5) or the
   read-only checks at the bottom of each file can confirm. The list, for
   reference:
   1. `20260914_restrict_ranking_writes.sql`: no signed-in user can write the ranking
   2. `20260914_protect_idempotency_keys.sql`
   3. `20260914_fix_notification_rpc_types.sql`: new-order and status notifications start arriving
   4. `20260914_scope_post_writes.sql`: only a post's author or store owner can edit or delete it
   5. `20260914_scope_storage_objects.sql`
   6. `20260914_store_owner_reads_favorites.sql`: "Saved by N" starts counting
   7. `20260914_scope_cafe_guest_tables.sql`
   8. `20260915_pos_submit_order.sql`: café orders through one server function with the table's QR code. **Only after 7 and after this release is live.** Before applying, run backend's count of tables with no QR code or a disabled one (reports/backend.md, 2026-09-15).
   9. `20260916_notify_store_on_shopper_cancel.sql`: the store is notified when a shopper cancels. **After 3** (re-applying 3 later would remove it).
   10. `20260916_store_opening_hours.sql`: structured opening hours. No prerequisite. Until applied, owners who set weekly hours see "can't be saved yet" and shoppers see the text hours.
   11. `20260916_checkout_server_fee_and_address.sql`: the server prices delivery and stores street and area. **Only after this release is live**; applied earlier, the live app's delivery orders are recorded with no fee.
   12. `20260916_live_ranking_trigger.sql`: the board moves within about a second of a review or helpful vote. **After 1.** Wording term shipped at weight 0 (item 7). After applying, write a review signed in and check `top_ranks.updated_at` is seconds old.
   13. `20260917_guard_derived_counts.sql` — **applied 2026-09-20** (lead, through the Supabase connection): the one-time repair changed nothing (no faked like counts, Helpful counts, verified badges or store ratings existed). Original note: clients can no longer set post likes, review Helpful counts (a ranking input), the verified badge or a store's star rating; faked values are repaired once. Prerequisites all applied. Optional before applying: the three "counts agree" queries at the bottom show how many rows the repair changes.
   14. `20260917_scope_store_folders.sql` — **STOPPED ITSELF 2026-09-20, nothing changed.** Its own check found a live policy the file did not know about, `Authenticated Upload Access`, which still lets any signed-in user upload into profile-images, product-images, store-images and review-images. Dropping it as-is would break review-image uploads, because this file writes no INSERT rule for `review-images`. Backend needs a follow-up migration (drop that policy, add a review-images rule) before 14 can go in. Until then, uploads into another store's folder are still possible. Original note: uploads only into your own profile folder and your own store's folders (product photos included: the bucket-root exception was dropped 2026-09-17 because the live app already uploads under the store folder; an Android APK older than 2026-09-16 would fail to upload product photos). Independent of 13. If a NOTICE lists extra buckets, tell the lead.
   15. `20260917_delete_test_store_great_day.sql` — **applied 2026-09-20** (lead, through the Supabase connection): "Great day" is gone (3 stores left) and its owner account is a shopper. Original ruling 2026-09-17: deletes "Great day", the test store stored under `General` (0 products, 0 reviews), before M-49 removes that category. Stops without changing anything if the store now has products, orders, reviews, posts or café tables. Its owner account also becomes a shopper in the same run (CTO, 2026-09-17). Independent of 13–14.
   16. `20260918_checkout_rounding_location.sql` — **NOT APPLIED: needs your go-ahead.** The tooling refused it as a production deploy, because it rewrites both live checkout money functions. Nothing was changed; the fee is still unrounded (2.544 km still prices at 12.72, not 13). It was prepared safely: the live functions were confirmed byte-identical to the previous migration, and the patch adds only the five reviewed differences, aborting unless the result matches the reviewed file exactly. Original note: the delivery fee rounds to whole pounds, a delivery order with no shopper location is refused (no more fee-0 deliveries), and the shopper's point is saved on the order. **Apply after the Wave B release is live** (it shows the new refusal clearly), or after enabling the Geocoding API on the web Maps key; applied earlier, web shoppers who typed an address get a generic error and must use "Use my location".
   17. `20260918_store_open_now.sql` — **applied 2026-09-20** (lead, through the Supabase connection): all 33 assertions pass and the server's summer-time data is current (July noon UTC = 15:00 Cairo). No store has structured hours yet, so every store answers "unknown", never "closed". Original note: "Open now" in Search. Independent. After applying, the editor shows 33 test rows; every one must read `pass = true` (rows 20–28 check Egypt's summer time).
   18. `20260918_hotels_travel_and_descriptions.sql` — **applied 2026-09-20** (lead, through the Supabase connection): no row used the old spelling, so the rename was a no-op; all 4 invented "Store located in <city>" descriptions were cleared, with no near-misses. Original note: renames "Hoteles & Travel" to "Hotels & Travel" in every table and re-ranks that board; clears only the invented "Store located in <city>" descriptions. Independent; apply with the Wave B release (the app accepts both spellings).
   19. `20260918_order_status_server_only.sql` — **applied 2026-09-20** (lead, through the Supabase connection): **not yet tested at the till.** Change a café order's status on a real till and confirm it still works; if it silently does nothing, tell me. Original note: only a store owner, through the server, can change a café order's status; a shopper can no longer mark their own order delivered to get a verified review. **Apply only after the Wave B release (pos) is live.** Applied earlier, every till status tap silently does nothing.
   20. `20260918_order_insert_pending.sql` — **applied 2026-09-20** (lead, through the Supabase connection): its check found only 2 non-pending orders, both café orders completed at the till, neither with a verified review, so nothing was faked. Original decision 2026-09-17: an order a shopper creates directly always starts as pending, closing the insert half of the verified-review hole (19 closes the update half). Independent, no release needed, safe any time. Afterwards run its read-only check 4: it lists past non-pending orders that look client-made. Decide what to do with those before applying 13, because reviews verified by a forged order stay verified.
   21. `20260918_search_product_category_counts.sql` — **applied 2026-09-20** (lead, through the Supabase connection): live counts read T Shirt 6, Shoes 4, Hoodies 2. Search shows them once the next release ships (the code is committed, not deployed). Original note: exact category counts in Search. Independent, no release needed. Afterwards run its six read-only checks, and check a broad search shows counts with no "first 200" note.
   After 13–14, signed-in tests: editing `likes_count` / `is_verified` / `stores.rating` directly does nothing; a like and a Helpful vote from another account still move the counts and the ranking; store, post, product and profile photos still upload; uploading into another store's folder is refused.
2b. **Wave B storage maintenance (run with the service-role key in your shell, never in the repo; sweep first):**
   `export SUPABASE_URL=… SUPABASE_SERVICE_ROLE_KEY=…`, then `node tool/sweep_orphaned_post_media.mjs` (dry run; open a few sample URLs), then `--delete`.
   Then install `sharp` (`mkdir -p build/maintenance/node && cd build/maintenance/node && npm init -y && npm install sharp@0.34.5`), `node tool/resize_existing_photos.mjs` (dry run), `--apply --limit 3` and check those photos in the app, then `--apply`. Deletes cannot be undone; originals of resized photos are kept in `build/maintenance/originals/`.
2c. **Decisions from Wave B:** (a) the café-cart plan (CTO 2026-09-17: a new design exists for the café profile, product details and cart; the cart work follows it — lead needs its location): a separate `table_cart_items` table (recommended: today café lines share the shopper's delivery cart and can be charged by delivery checkout) vs filtering the shared table; old café cart lines deleted (recommended) or moved; may an owner see a guest's unsent cart (default no); (b) ~~force `pending` on shopper-created orders~~ **approved 2026-09-17**, migration 20; (c) guard the order money columns (`total_price`, `delivery_fee`) against direct edits.
2d. **The café suite (2026-09-20/21).** Twelve of the spec's thirteen surfaces are built
   (`docs/design/CAFE_SUITE_SPEC.pdf`, plan in `docs/engineering/CAFE_BUILD_PLAN.md`):
   floor plan (tablet and owner phone), table detail, till 1b, bar slip, menu manager,
   item panel, wall display, the three guest QR screens, and Trade. The Arabic pass is
   the last one. **Nothing has been drawn on a screen yet** — the checks are the gate,
   `flutter analyze`, and pure-Dart assertions on the logic (17 till, 21 wall, 15 menu,
   64 Trade).

   **Cafe migrations: 1 and 2 APPLIED 2026-09-21** (lead). cafe_rounds and
   cafe_item_options are live: the round tables exist with no client write path, 44 items
   were matched to their group slot, no item needed the stock-0 repair, and is_available is
   now the single cafe off-flag. **3, 4 and 5 are NOT applied.** File 3
   (pos_submit_order v2) is 43 KB of money-path SQL and is best pasted into the Supabase
   SQL editor rather than retyped; files 4 and 5 wait behind it on purpose, because the
   one-open-tab index in file 4 would make a second round with a stale order id fail at the
   till until v2 is live. Order: In order:
   `20260920_cafe_rounds.sql` → `20260920_cafe_item_options.sql` →
   `20260920_pos_submit_order_rounds.sql` (rewrites the café order function, so the
   tooling needs your explicit approval) → `20260920_cafe_shop_and_table_settings.sql` →
   `20260921_cafe_trade_read.sql` (read-only; needs files 1 and 4 first).
   **Until they are applied the suite runs in fallback:** every tab is one round, no
   round numbers, no QR marks, no option prices, no zone money, no median, and **no
   table can turn red** — the late rule has no input, and a hard-coded threshold is
   forbidden. Nothing shows a wrong figure; it shows no figure and says why.

   **Two visible changes when you apply them:** the item-options file takes every
   zero-stock café item off the menu at once (the spec's intent, reversible by adding
   stock); and once options exist, a café that defined "Large +10" starts charging a
   guest for it.

   **Decisions waiting on you:**
   - **The order-to-table median's sample floor.** pos refuses to print a median below
     10 rounds and shows the count instead; backend deliberately encoded no floor,
     arguing a hidden threshold blanks an owner's figure in the quiet week they most
     want it. The spec lets any timing sentence in the app rest on this number, so the
     floor belongs here rather than in a constant in a POS file.
   - **The wall's buttons.** READY / PREPARING / CLEAR and the long-press sheet are gone
     (spec §12.7: a ticket leaves only on a tap at the floor or the till, and the display
     is assumed untouchable). Say if your staff tap that screen and they come back.
   - ~~Which way money reads in Arabic~~ **settled 2026-09-21 (CTO): numbers stay in
     English form (Western digits) and money keeps the existing left-to-right pin, so a
     figure reads the same on every screen.** The cafe slip already matches it.
   - **Guest theming.** The spec wants the merchant's storefront theme; no such
     mechanism exists, so v1 uses the warm café palette, decided in one file.
   - **Trade vs the analytics dashboard** will quote different revenue for the same day:
     Trade counts closed café tabs, the dashboard counts everything including open and
     marketplace orders. Point the dashboard at Trade's rule, or say on it what it counts.

   **Two gaps worth closing before launch:** the router carries the QR token only to the
   menu route, so a page reload on the cart or order screen loses it; and
   `orders.updated_at` is the only close time the schema has and is client-writable, so a
   later edit of a settled tab moves its takings to another day (the fix is a
   `pos_close_tab` that stamps an immutable close time).
3. **Supabase Auth → URL Configuration → Redirect URLs.** Add these, including
   the `?**` forms: `https://myagoraz.com/auth/callback`, `https://myagoraz.com/auth/callback?**`,
   `https://myagoraz.web.app/auth/callback`, `https://myagoraz.web.app/auth/callback?**`,
   `http://localhost:*/auth/callback`, `http://localhost:*/auth/callback?**`.
   Also the two `https://myagoraz.firebaseapp.com/...` forms, or say to drop that origin.
4. **Read-only checks in the SQL editor:** `select jobname, schedule from cron.job;`
   (both ranking jobs present?); `select count(*) from top_ranks;` against
   Settings → API → Max rows; `select relrowsecurity from pg_class where relname = 'marketplace_idempotency_keys';`
5. **Fix pass C tests (2026-09-17):** (a) signed out, open `/CartPage`, sign up with a new Google account as a shopper: you should end on the cart; (b) a new store owner ends on `/` after store setup; (c) tap "Open a store", leave mid-setup: the app works as a shopper and shows "Continue store setup", which resumes it; (d) scroll slowly past 4+ feed videos: each preloaded one plays; (e) open Reels, swipe 3, close, 5 times: the feed stays smooth; (f) fling the feed and stop: no audio from off-screen video; (g) share a myagoraz.com link: the card shows the Agora image (Facebook Sharing Debugger clears old previews). Also: does the `@AgoraEgypt` X account exist? The share tags name it.
5. **Tests only a signed-in person or a device can do** (none of this pass has been seen on screen):
   - web sign-in from a protected page returns there; other people's names on reviews; a new review's time; "Saved by N" after 6; Android video posting; following a store; a helpful vote reaching the score
   - ~~cancel a pending order~~ **passed** (CTO, 2026-09-15); still to confirm: the store's in-app notification of it (migration 9)
   - **new:** place a delivery order with street + area (before and after 11); open a store from a shopper account and back out; set weekly hours (after 10) and see "Open now" on Near me and the store page; Search load more on products and stores; delete and edit your own post, including a playing video on page 2; feed past 50 posts; upload a large photo on web and Android and check its size; café guest order from a QR link (after 8)
6. **Keys and consoles:**
   - enable the Geocoding API on the web Maps key; set the Android `MAPS_API_KEY`
   - **Firebase console → Crashlytics:** enable it for the Android app `com.believers.myagoraz`. The release APK build uploads its mapping file, so it needs network.
   - an Android release signing key (`android/key.properties`); today release is debug-signed
7. **Decided by the CTO, 2026-09-17** (everything below is now a build instruction, not a question):
   - **Review wording weight:** ranking fixes the Arabic lexicon (prefixes, endings, Egyptian words), re-scores stored sentiment, re-tests on real Arabic reviews, then switches the term on at ±0.05 with copy variant B. Stays at 0 until then.
   - **Sign-in and role copy (14 rows):** proposed wording for `roleSwitchLaterBody`, `signInWhyBody`, `roleNextForShopper`, `roleNextForStore`, `customerSetupSwitchBody`, `switchToShopper`, `continueWithGoogle` (Arabic "Google"), `authError`; `signInCanFollow` hidden until following passes its signed-in test; **kept as is:** `signInCanOrder` (CTO override of the no-tracking-copy rule, M-16), `roleShopBody`, `notBusinessOwner`, `switchToShopperDesc`; `welcomeTitle` becomes "Welcome to Agora".
   - **Brand:** "Agora" inside the app (tab bar, headers, welcome, value panel); MyAgoraz for the company, domain and store listings.
   - **Arabic glossary:** propose fixes for Rank/Ranked (both الترتيب), Score vs Reviews (التقييم / التقييمات) and Feed (التغذية); the CTO approves a table before anything changes.
   - **`Hoteles & Travel`:** renamed to "Hotels & Travel" everywhere, with a migration for stored values.
   - **Restaurants:** sign up under **Local & Flavor** (Merchant Success rule).
   - **Bookings:** not for launch. Service categories are listings; no copy says "book".
   - **Great day's owner account:** becomes a shopper (uncomment the last line of migration 15).
   - **`/Profile`:** owners land on their Business tab (shells gain a starting tab), shoppers on home.
   - **Search refresh:** left as is. **Store form steps:** all three merchant choices accepted. **Hours rules:** both kept.
   - **Store descriptions:** 300-character limit kept; a migration blanks invented "Store located in …" descriptions after a count.
   - **Dead files:** delete all ~75 (admin dashboard included), with their OWNERS rows and the freed packages.
   - **Approved proposals:** refuse a delivery order with no shopper location; save the shopper's coordinates on the order; round the delivery fee to the nearest 1 EGP (app and server together); a typed street re-prices the fee; shoppers can no longer set order status directly (café till moves to a server function first); resize photos already in storage to 1600 px; sweep orphaned post files; server paging for Top ranked; web crash reporting (**service not chosen yet**); a separate café cart (scope first: migration and pos work); a separate "cancelled" notification filter for owners; server-side "Open now" in Search; "Fill from weekly hours" button.
   - **Not approved:** shopper cancel while preparing; locking order money columns; café line price fixed at add time; a "new results" prompt in Search.

   **New asks from Wave A (2026-09-17):**
   - **Review wording, next steps before switching it on** (ranking report 2026-09-17): the Arabic lexicon now scores 90% on 67 Arabic test reviews against 93% English (was 31%), with no sign flips; the weight is still 0. Before switching on: (1) run the re-score tool and apply its SQL files (lead runs `tool/rescore_review_sentiment.dart`, you apply the output in the SQL editor; decide whether to include reviews written before 2026-09-07); (2) have ~50 live Arabic reviews labelled by someone who has not seen the lexicon; (3) decide whether reviewers may keep writing their own sentiment score (nothing on the server checks it today); (4) decide whether a store with 2 happy reviews for every unhappy one should earn the bonus (equal word weights would make it so).

   **Earlier decisions still open:**
   (older list, kept for reference) Decisions that were waiting before 2026-09-17:
   - **Review wording weight** (ranking, 2026-09-16): shipped at **0**. On 44 test reviews the lexicon read English 82% right and Arabic 55%, so at 0.05 Arabic-reviewed stores would miss a bonus English ones get. Recommended: keep 0, approve the Arabic lexicon fix and a re-analysis, then switch on with copy variant B. Copy stays as is while the weight is 0.
   - **Sign-in and role-selection copy** (feature 16, accounts report 2026-09-15): 13 rows with a problem and proposed English/Arabic; nothing changed until you approve. Includes one claim that is untrue now ("You can switch later").
   - **Public brand spelling** ("MyAgoraz" vs "myagoraz"), and **MARKETING_BRIEF.md** is out of date against the code (sentiment, helpful votes, live scores).
   - **Store description:** 300 characters (form rule only); blank saved as `''` (column is NOT NULL). Optional: clear the invented "Store located in <city>" descriptions with one UPDATE.
   - **Hours editor** refuses to save a week with every day closed (use "Remove weekly hours"). Free-text hours stay required.
   - **Store form in steps** (merchant, 2026-09-15; your request): on phones, creating a store no longer shows the onboarding "Step 2 of 2" (the form's own 3-step bar replaces it); step 2's Next refuses without a map pin but does not open the location prompt itself (Create still tries); on step 3 the keyboard's last action creates the store. Proposed: highlight the section in view on the edit page's jump bar.
   - **`/Profile`** now goes to home for everyone; sending owners to their Business tab needs the shells to accept a starting tab (small lead change).
   - Search no longer refreshes itself when products change mid-scroll (it would jump to page 1); say if you want a "new results" prompt.
   - Still open from before: the café cart design; price drift between add and send on café orders.
8. ~~Deletes the permission system refused~~ **Done 2026-09-17 (CTO approved):** 76 files deleted after a script re-checked that no surviving file imports any of them; 29 OWNERS rows and 8 packages (`fl_chart`, `csv`, `pdf`, `printing`, `rxdart`, `google_sign_in`, `badges`, `flutter_speed_dial`) removed; `getUserPost` removed with its last reader. The list, for reference:
   - `lib/admin/` (12 files), then drop `fl_chart`, `csv`, `pdf`, `printing`, `rxdart`
   - commerce (7): `Models/checkout_form_state.dart`, `Models/delivery_model.dart`, `Models/order.dart`, `Widgets/Froms/check_from.dart`, `Widgets/order_status_button.dart`, `providers/checkout_state.dart`, `providers/delivery_provider.dart`
   - messaging (13): the dead `ui/Notification/` widgets (badge ×2, list, overlay, settings screen, snackbar, test button, tile), `Data/notification_triggers.dart`, `Data/notification_service.dart`, `helpers/notification_permissions.dart`, `Models/fcm.dart`, `Models/messages_model.dart`
   - accounts (8): `helpers/web_google_signin.dart` (then `google_sign_in` can go), `helpers/auth_guards.dart`, `providers/user_data_provider.dart`, `providers/user_provider.dart`, `Models/favorite_model.dart`, `Models/favorite_store_model.dart`, `features/onboarding/models/create_store_params.dart`, `ui/Notification/more_screen_state.dart`
   - platform (12): `helpers/web_image_uploader.dart`, `firestore_result.dart`, `global_utils.dart`, `responsive.dart`, `network_status{,_stub,_web}.dart`, `compat/firebase_{auth,core,storage}_adapter.dart`, `services/logger_service.dart`, `helpers/async_error_handler.dart`
   - storefront (11) and merchant (8): the legacy `/Profile` files (`ui/WebUI/web_Profile.dart`, all of `ui/pages/profile/`) and the store and product leftovers listed in reports/storefront.md (2026-09-15, second entry)
   - discovery (4): `helpers/near_me_service.dart`, `explore/components/rank_movement_badge.dart`, `explore/components/top_ranks_section.dart`, `explore/discover_top_ranks_provider.dart`
   - `tools/migrate_top_ranks.dart` (imports a deleted file; outside analyze)
9. **Features waiting on your inputs** (not started):
   - **5 Push notifications** (with the preferences page): a Firebase service-account key as a Supabase secret, and creating the Edge Function in the dashboard
   - **9 Share previews:** the Firebase Blaze plan
   - **10 Links that open the app:** the release signing key's SHA-256 and an Apple team ID
   - **Google Analytics for the website:** the Measurement ID (`G-…`)
10. **Proposals from this pass, need approval:** shoppers cancel at "preparing" too; refuse a delivery checkout with no shopper location; round the delivery fee; store the shopper's coordinates on the order; a typed street re-locates the fee; resize photos already in storage; sweep orphaned post files; server paging for Top ranked; a separate "cancelled" notification filter; server-side "Open now" for Search; "Fill in from weekly hours" for the text field; a web crash reporter.

## 2. Built in this pass (committed, not pushed or deployed)

| Feature | Commits | Live after |
|---|---|---|
| 1 Café orders through `pos_submit_order`, guests need the table's QR code | `9ad41dcf` `28cc75d1` `70d35049` | deploy + migrations 7, 8 |
| 1b 20 unused packages removed (19 + `chewie`) | `2c078633` `aac60765` `6681266f` (+ in `9b902506`) | deploy |
| 2 Photos scaled to 1600 px before upload (web and Android) | `9b902506` | deploy |
| 3 Ranking rescored live by trigger; board reads server rows | `23f08a5f` | deploy + migration 12 |
| 4 Shopper cancels a pending/confirmed order; store notified | `d86f3b86` `6be7863a` `915f657b` | deploy (notification: migration 9) |
| 6 + 7 Server-priced delivery fee; street + area address | `915f657b` `37dc232f` | deploy, then migration 11 |
| 8 + 12 Search pages on the server with load more; Stores ignore price | `ea9c153c` `4aee209a` | deploy |
| 11 Weekly opening hours; "Open now" on Near me; status on the store page | `915f657b` `ea9c153c` `ca0ad4c5` `4aee209a` | deploy + migration 10 |
| 12 Feed loads beyond the newest 50 | `5ac69020` | deploy |
| 13 Owners delete and edit their own posts | `569bf83f` | deploy (locked to owners by 4, 5) |
| 14 (+16 merged) Store description; edit-store page rebuilt | `ca0ad4c5` `ea9c153c` | deploy |
| 15 A shopper opens a store later; "Edit store" / "Edit personal details" | `dc88414d` | deploy |
| 16 Sign-in copy | proposal only (item 7) | your approval |
| 17 Crashlytics (Android; web has none) | `433c81fc` | APK build + console |
| 18 `/Profile` retired (redirects home) | `ea9c153c` | deploy |
| Strings (both languages; Arabic 30,451 → 31,954; parity unchanged) | `f3e127b7` `35594848` `39c04c26` | — |
| Lead: gate fix, docs | `62e67370` `b51bc139` | — |

Also removed as dead while teams worked (README rule 11): 17 feed and ranking
files, 3 merchant files. The strings commit `35594848` states the Arabic count
as 31180; the true count after it was 31222.

## How the teams work (`d96514fb`)

- **Size first.** The lead does small fixes itself (up to ~3 files the map
  locates). Otherwise one team, a batch of up to four, or a read-only question.
  Routine work runs on a cheaper model; money path, sign-in, SQL and video keep
  the stronger one.
- **A one-minute gate** (`tool/team_verify.sh`) runs before anything is
  committed: lane, parse, missing strings, Arabic parity, invisible characters.
  `flutter analyze` still runs once per batch.
- **Teams request strings as paste-ready rows**; the lead adds them in one pass
  and checks the Arabic character count moved by exactly what was added.
- **Map freshness:** `bash tool/check_team_ownership.sh --stale`.

## 3. Open issues (not fixed)

**Read the top block first; the struck-through rows below it are history.**
Everything with `~~strikethrough~~` was fixed between 2026-09-15 and 2026-09-21
and is live as of `d3f40ab2` — the rows are kept because each names the device
check that would prove it. The genuinely open issues, as of 2026-10-06:

| Open issue | Team | Note |
|---|---|---|
| **Six of seven storage buckets are public, with no size or MIME limit** | backend | A profile or review photo opens for anyone with the URL; any account can upload any file of any size. Needs a CTO decision, then a migration. `docs/PLAY_DATA_SAFETY.md` §4 |
| **`total_price` and `delivery_fee` are not guarded against client writes** | backend | The settlement columns got a guard on 2026-09-26; these did not |
| **Nothing sends push** | platform + messaging | The device keeps a token; no sender exists and it has no owner. A closed app receives nothing |
| **Notification preferences live on the device only** | messaging | They do not follow a reader to another phone or the web |
| **No screen has been drawn on a device** | all | `docs/DEVICE_TEST_SCRIPT.md` is the fix. RenderFlex overflow in Arabic is the likeliest defect |
| **Duplicate notification rows on the live web build** | — | The triggers are applied; the build that collapses them is not deployed |
| Seven raw `print(` calls in release code | feed + platform | Catch-arm diagnostics, no personal data; should be `AppLogger` |
| PWA icons are still Flutter placeholders | platform | — |
| iPhone: no Podfile, deployment target below Firebase's iOS 15, no dSYM upload | platform | iOS has never been built here |
| The cart's unfiltered DELETE channel is untested on a device | commerce | Device test |
| Which filter the CTO saw doing nothing is unconfirmed | CTO | Re-test after the next deploy |

### Fixed earlier, kept for the device checks they name

| Issue | Team |
|---|---|
| ~~The video preload path hands out an already-disposed controller~~ fixed 2026-09-17 (fix pass C, not deployed): proven from the code, it happened every time (feed cards too); device test in §1 item 5 | feed |
| ~~Two video services leak a listener on every reels visit~~ fixed 2026-09-17 (fix pass C, not deployed), plus a connectivity subscription and timer added on every visit | feed |
| ~~Storefront post rows are not keyed by post id, so a delete there restarts videos below it~~ fixed 2026-09-15 (fix pass, not deployed) | storefront |
| ~~"Buy now" does not block a closed store on the client~~ fixed 2026-09-15 (fix pass, not deployed) | commerce |
| ~~The status ladder offers Delivered on a `shipped` order~~ fixed 2026-09-15 (fix pass, not deployed) | commerce |
| ~~Café notification chips print the table's id instead of its number~~ fixed 2026-09-15 (owner panel, and the guest menu, cart and order pages, which built "Table 3fa85f64…" from the uuid; now looked up once per table from `public_tables`; fix pass, not deployed) | pos |
| ~~A brand-new guest signing in with a return path lands on `/` after onboarding~~ fixed 2026-09-17 (fix pass C, not deployed): the page rides through onboarding as `?from=`; a new store owner still lands on `/` after store setup | accounts + lead (router) |
| ~~Share-card images (`og:image`) point at files that do not exist~~ fixed 2026-09-17 (fix pass C, not deployed): `web/og-image.png`; share copy no longer claims best price, trusted stores or exclusive offers. Still open: PWA icons are Flutter placeholders | platform |
| ~~`searchProducts`, `searchStores`, `getStoresInBounds` still turn errors into empty results~~ fixed 2026-09-15 (fix pass, not deployed; every screen reader already had an error state) | storefront |
| ~~Product images upload without a store folder~~ fixed 2026-09-15 (fix pass, not deployed): new photos go to `product-images/<storeId>/<uuid>_<name>`. Migration 14 still allows root uploads so the live app keeps working; drop that leg in a later migration once this release is live | merchant, then backend |
| ~~A post author can set `likes_count`; a signed-in user can create files in another store's folder~~ fix written 2026-09-15 (migrations 13–14, not applied); also guards review Helpful counts, the verified badge and store ratings | backend |
| ~~A chat notification stays unread after its chat is read~~ fixed 2026-09-15 (fix pass, not deployed; device-check the `data->>conversation_id` filter) | messaging |
| ~~Search's category facets still read 200 priced rows~~ fixed 2026-09-17 (fix pass C, not deployed): exact once migration 21 is applied; until then the list says it is a sample of the first 200 | discovery + backend |
| ~~A ranked store outside the 200-row browsing list shows no structured hours on Near me~~ fixed 2026-09-17 (fix pass C, not deployed) | ranking + discovery |
| ~~The app's Cairo summer-time rule covers 2023–2027 only~~ fixed 2026-09-17 (fix pass C, not deployed): the rule was already computed; the 2028 cut-off is removed (checked hourly 2022–2035 against ICU) | storefront |
| ~~An account that abandons "Open a store" mid-setup is held on store setup until it finishes or backs out~~ fixed 2026-09-17 (fix pass C, not deployed): it is a shopper with "Continue store setup" | accounts + lead (router) |
| iPhone: no Podfile, deployment target 11.0 vs Firebase's iOS 15, no dSYM upload | platform |
| The cart's unfiltered DELETE channel is untested on a device | commerce (device test) |
| ~~Other providers in `streams_providers.dart` still turn failures into empty~~ fixed 2026-09-15 (fix pass, not deployed): `orderDetailProvider`, `getStoreOrders`, `productRow` now surface errors; 23 unread providers deleted. `getStore` and `getStoreProductCategories` followed on 2026-09-17 once the router gates and merchant's product forms got error states; only `getUserPost` still swallows, until the retired `/Profile` files that read it are deleted — diffs in reports/platform.md 2026-09-15 | platform, merchant, lead |
| ~~Desktop product page's "More from this store" rail disappears silently when its load fails~~ fixed 2026-09-15 (fix pass, not deployed) | storefront |
| ~~The product page lets a shopper tap Add to cart on an inactive store~~ fixed 2026-09-15 (fix pass, not deployed); an inactive *product* still has working buttons (server refuses) | storefront |
| Which filter the CTO saw doing nothing is unconfirmed; re-test after the next deploy | CTO |
| The web build warns the CupertinoIcons font is referenced but missing (`cupertino_icons` was removed as unused). Nothing in the app, its packages or Flutter's Material widgets draws a Cupertino icon (only the unreachable admin's `printing` names the font), so no icon should go blank. If an iPhone check shows an empty square where an icon belongs, re-add `cupertino_icons` | platform (iPhone check) |

## 4. Teams

Refreshed 2026-10-06. The previous version still named September blockers that
are long closed (migrations 1–12, the APK proof, the café QR chips). Where a row
reads "—" the team genuinely has nothing queued, not that nobody looked.

| Team | Last shipped | Next planned | Blocked on |
|---|---|---|---|
| pos | `d3f40ab2` warm table editor; `8fd9d2f3` pay sheet | Move a tab, split by item, walk-in tabs, a café settings screen | Café files 3 and 4 (the CTO pastes 3) |
| messaging | `79bf215d` settings and quiet hours | New review / follower / post / low-stock notifications; preferences that follow the account | A sender for push; the CTO's call on both |
| platform | `dd05d7b6` Play hardening; `79bf215d` the push device half | The push sender (no owner yet); PWA icons; a web crash reporter; iOS has no Podfile | The CTO's keystore, Maps key and service-account key |
| backend | `3a893b09` deletion applied; both 0924 triggers | Guard `total_price` / `delivery_fee`; a `push_tokens` table; lock the public buckets | The CTO's decision on buckets and push |
| commerce | `8fd9d2f3` pay-sheet callers | Retire the client-side new-order and status writes, now the triggers are live | The release that carries it being deployed |
| ranking | `23f08a5f` live trigger | Lift the review-wording weight above 0 | The CTO's weight decision, then a re-score |
| discovery | `4aee209a` paged Search, Open now | A distinct-cities source for Near me | — |
| feed | `569bf83f` owner post actions | Replace seven raw `print(` calls with `AppLogger` | — |
| accounts | `7cd1da44` delete my account | — | — |
| storefront | `ea9c153c` search API, hours, description | — | — |
| merchant | `ca0ad4c5` description, form, hours editor | — | — |
