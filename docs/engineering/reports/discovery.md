# Team `discovery` - reports

Append-only. The newest entry is at the bottom.

## 2026-09-13 - Team formed: state of the lane
- **Built:** none - baseline
- **Fixed:** none - baseline
- **Planned:** (path:line detail for each item is in `docs/engineering/teams/discovery.md`, Known issues)
  1. `bug` - Search drops every product priced over 5000 EGP. The default price range 0-5000 is always sent as `maxPrice` (`streams_providers.dart:926-927,1038` -> `product_repository.dart:127`). Fix: send no upper bound while the range is untouched (needs platform, see below).
  2. `bug` - Search's offline state never appears for products, because both the repository and the provider turn errors into an empty page (`product_repository.dart:161-165`, `streams_providers.dart:1054-1056`). When a product query fails and stores are healthy, shoppers read "Nothing matched" instead of the offline message.
  3. `bug` - The Ranked board's category lives in the POS provider (`systems/providers.dart:45`), and merchant forms (`add_business_from.dart:274,309,973`, `drop_down.dart:137,188`) and the QR menu (`menue_screens.dart:87,113`) write to it. Plan: give the board its own provider in `discover_providers.dart`, and switch `category_pills.dart`, `ranked_desktop_page.dart` and `discover_providers.dart` to it.
  4. `bug` - The phone filter sheet title-cases category values (`discovery_filters.dart:136-137`), but the query matches with an exact `.eq`. Plan: keep the raw value, as the desktop rail does. The fix is ours alone.
  5. `bug` - Grid card favourite button has no label and a target under 44 px (`stores_grid.dart:564-580`). The fix is ours alone.
  6. `bug` - English text in Arabic on our screens: `CommerceFallbacks.storeName` is called without `localizations` (`stores_grid.dart:377`, ours to fix), and `ErrorMapper` messages appear on Near me (needs platform).
  7. `bug` - Phone price labels pin RTL and a 1.0 text scale (`discovery_filters.dart:233-241`). The grid falls back to a store id as a profile id (`stores_grid.dart:376`). The address sheet uses `||` where the page uses `&&` for "located" (`near_me_no_location.dart:626`). All ours.
  8. `risk` - A failed `top_ranks` subscription leaves the board on its skeleton, and no state offers a retry (`realtime_ranking_providers.dart:444`, `ranked_board.dart:29-32`, `ranked_desktop_page.dart:106-111`). Plan: add a retry to both board error states (ours), and ask ranking to forward stream errors.
  9. `risk` - `browsingStoresProvider` never refreshes during a session, caps at 200 stores silently, and lists stores regardless of `is_active` (`discover_providers.dart:68-90`, `store_repository.dart:297-307`). Plan: make it autoDispose, since the shells keep the tab mounted anyway, and show a "200+" signal. Also confirm with storefront/backend what `is_active` means.
  10. `risk` - Server-side Arabic folding (`search_pattern.dart`) is untracked and its repository callers are uncommitted; HEAD `b77120a8` still uses `ilike`. It needs one commit by the lead that includes the storefront repository edits.
  11. `risk` - The phone filter sheet streams the whole `products` table just to build chips (`discovery_filters.dart:97`). Plan: build the chips from `searchCategoryFacetsProvider`, which the rail already uses.
  12. `risk` - Duplicated code that will drift: `NearMeShopRow` vs `_RailCard`; `ranked_formatting.dart` vs `store_profile_data.dart:275-285` (same four formatters); the two `_openStore` copies vs `openStorefront`.
  13. `bug` (cleanup) - Delete the four dead files (`near_me_service.dart`, `rank_movement_badge.dart`, `top_ranks_section.dart`, `discover_top_ranks_provider.dart`) and `getTopRanksByCategoryProvider`.
  14. `proposed feature - needs CTO approval` - Server-side store search and pagination for Search. Today the stores half is matched in Dart over the uncapped `stores` stream, and products stop at 200.
  15. `proposed feature - needs CTO approval` - Structured opening hours, which "Open now" on Near me would need. It stays absent until `working_hours` is structured.
- **Needs from the lead:**
  - Commit `lib/helpers/search_pattern.dart` together with the uncommitted `product_repository.dart` / `store_repository.dart` edits, and confirm whether the last deploy included them.
  - OWNERS review, proposed and not applied:
    - `explore/web/ranked_desktop_kit.dart` -> `platform`: 4 importers across merchant, pos and storefront.
    - `explore/category_theme.dart` -> `platform`: 12 importers across merchant, accounts, storefront and feed.
    - `explore/components/storefront.dart`: split. `StorefrontFrontage`, `StoreLogoMark` and `openStorefront` go to a platform widget file (used by storefront and feed); `RankedHeroStorefront` and `HeroMovementLine` stay with discovery.
    - `explore/components/ranked_formatting.dart`: move `rankConfidence` / `ratingIsAtFullStrength` (they mirror the formula) to `ranking`, since four of its five external importers are `ui/reviews/*`. Merge the number formatters with their duplicate in `StoerViews/components/store_profile_data.dart:275-285`.
    - `helpers/search_text.dart` stays discovery (Arabic folding is this lane). Only `latinDigits`, a display helper used by commerce, could move to platform.
    - `product discovery/components/product_card.dart` and `product_grid.dart` -> `accounts`: only Favourites renders them (`favorite.dart:88,260`), and `handleAddToCart` is a cart write path. Search imports only `searchGridColumns`, which would need splitting out first.
  - Correct CLAUDE.md (a doc I may not edit):
    - "Two location stores" is false (`change_notifiiers.dart:226` aliases `deliveryFeeProvider`).
    - "the shell starts on Feed" is stale (`tab.dart:81`).
    - The `imatch` search is described as shipped but is uncommitted.
  - No strings, tokens or routes needed for this entry.
- **Needs from other teams:**
  - platform -> `helpers/streams_providers.dart`: don't send `maxPrice` while the range is the full default (`:926-927,1038`); let `discoveryProductsStreamProvider` surface errors (`:1054-1056`); remove or rename the second `selectedCategoryProvider` (`:1100`). `helpers/error_mapper.dart`: localised messages (`:29-41`).
  - storefront -> `product_repository.dart`: stop converting query errors to `[]` in `getDiscoveryProducts` (`:161-165`). `store_repository.dart`: decide whether browse (`searchStores('')`, `:292-307`) should filter `is_active`, as `getStoresInBounds` does (`:336`).
  - pos -> `systems/providers.dart:45`: agree that the Ranked board stops using this provider. The QR menu can keep it.
  - merchant -> `add_business_from.dart`, `drop_down.dart`, `product_type.dart`: after the board moves to its own provider, check that nothing merchant-side expected the board to follow the form's category.
  - ranking -> `realtime_ranking_providers.dart`: add `onError` to the `top_ranks` listen (`:444`) so errors reach the board; consider dropping the per-emission review fan-out (`:461-466`), now that `refresh_top_ranks` writes scores server-side.
  - commerce -> `ui/Notification/commerce_ui.dart`: `AdaptiveRemoteImage` prints the English 'Image unavailable' (`:100,120`) on Search cards.
- **Needs from the CTO:**
  - Enable the Geocoding API for the web Maps key. After that we flip `nearMeCanTypeAddress` (`near_me_no_location.dart:28`).
  - Set the Android `MAPS_API_KEY`.
  - Decide on proposed features 14 and 15.
  - Monthly movers stay hidden (M-15); no action unless that changes.
- **Files touched:** `docs/engineering/teams/discovery.md`, `docs/engineering/reports/discovery.md`
- **Verified:**
  - Read all 43 lane files.
  - Checked every importer by basename grep, resolved by path (dead-file test: no import/export/part anywhere in the repo).
  - Checked providers and repositories against their definitions in `streams_providers.dart`, `realtime_ranking_providers.dart`, `product_repository.dart`, `store_repository.dart`, `ranking_repository.dart`, `systems/providers.dart`, `change_notifiiers.dart:226` and `delivery_fee.dart:330`.
  - l10n parity: all 178 `l10n.`/`l.` identifiers used in the lane exist in both the `'en'` and `'ar'` maps. The only misses were `categoryLabel` (resolved through a lookup table) and list methods.
  - Invisible-character scan of the lane (grep -P with a positive control): none.
  - A standalone Dart URI probe confirmed how the four-level import in `discover_providers.dart` resolves.
  - Git: HEAD vs working tree, and the untracked `search_pattern.dart`.
- **Not verified:**
  - No analyze, build, test or parse check was run (docs-only task).
  - No visual rendering at any width or in Arabic.
  - No live data: the casing of `products.category`, whether any product costs over 5000 EGP, whether inactive stores exist, and whether the deployed build includes the uncommitted `imatch` folding.
  - The Ranked-category corruption (item 3) is traced through code, not reproduced in the app.

## 2026-09-14 - Fix pass batch 2: board category decoupled, filter sheet on facets, board retry, grid card fixes
- **Built:** the Ranked board's own category provider, `rankedCategoryProvider` (`discover_providers.dart:37`, null = All). Only the board's pills write it; `selectedDiscoverCategoryProvider` reads it. No discovery file imports `systems/providers.dart` any more.
- **Fixed:**
  - **The business form and the café menu changed the board**, which shared `selectedCategoryProvider`. Fixed by the provider above.
  - **The phone filter sheet title-cased categories** (so the exact `.eq` never matched) **and streamed the whole `products` table** to build chips. Chips now come from `searchCategoryFacetsProvider` with the stored spelling, labels through `localizedCategoryTitle`, with an error Retry.
  - **Grid card favourite button** had no label and a small target: tooltip/semantic label and a 44x44 target.
  - **English fallback store name in Arabic** (`CommerceFallbacks.storeName` now gets `localizations`), and a card with an empty `owner_id` did nothing when tapped (`toMap` writes `''`, so `??` never fell through) - it now takes the first non-empty id.
  - **Phone price labels** no longer pin RTL and a 1.0 text scale; digits via `AgoraTokens.numerals`.
  - **Address sheet "located" test** now `&&`, matching the page.
  - **A failed board subscription had no retry.** Both boards show Retry, invalidating `rankingStreamProvider(category)`, with a new `rankedBoardUnavailableBody` string. Reachable once ranking forwards stream errors (same batch).
  - Removed the private `_docData` helper whose only caller went away.
- **Planned:** `browsingStoresProvider` autoDispose and a 200-cap signal (inactive stores stay visible per the CTO); unify `NearMeShopRow` and `_RailCard`.
- **Needs from the lead:** 1 string (added 2026-09-14).
- **Needs from other teams:** ranking -> `onError` on the `top_ranks` listen (brief sent). platform -> the second `selectedCategoryProvider` at `streams_providers.dart:1100` is a collision risk. pos -> move the menu off `selectedCategoryProvider` (brief sent). storefront -> `StoreModel.toMap` omits `created_at`, so "Newest" sort falls back to rating.
- **Needs from the CTO:** none
- **Files touched:** `discover_providers.dart`, `components/category_pills.dart`, `web/ranked_desktop_page.dart`, `components/ranked_board.dart`, `components/stores_grid.dart`, `product discovery/components/discovery_filters.dart`, `near_me/near_me_no_location.dart`, `near_me/near_me_controller.dart` (comment), `near_me_page.dart` (comment)
- **Verified:** team parse check and invisible-character scan clean; greps confirm no board reader of `selectedCategoryProvider`. **Not verified:** the 44px target in the compact card, Retry rendering, price-label bidi in Arabic; analyze runs at batch end.

## 2026-09-15 - Navigation and feedback audit: Ranked into a product or store, and Search
- **Built:** none
- **Fixed:**
  - **`handleAddToCart` could write a product to the cart twice.** Its duplicate check (`cartRepository.isProductInCart`) is awaited, so two taps on the same `_AddToCartButton` before the first tap's check returned both read "not in cart yet" and both wrote. A module-level pending-id set (`_pendingAddToCart`, `product_grid.dart`) is claimed synchronously before the first `await` and released once the whole attempt finishes (success, failure, missing id, or already-in-cart), so a second tap for the same product while one is in flight is refused before it reaches the network. The write itself (`cartRepository.addToCart`, the `cartNotifer` sync) is unchanged.
  - **Its snackbars could stack.** `notify()` now calls `ScaffoldMessenger.clearSnackBars()` before showing, so "shown once" holds even without the guard above (e.g. two different products added back to back).
  - **The post-add action was labelled "Checkout" but opens `/CartPage`.** Changed to `l10n.cart` ("Cart"/"السلة"), which already existed — no new string needed.
  - **A search result or board entry with no id was a silent dead tap.** `openStorefront` (`explore/components/storefront.dart`) and `DiscoverStoresGrid`'s own copy, `_openStore` (`explore/components/stores_grid.dart`), both did nothing when `profileId` was empty. Both now show `l10n.storeUnavailable` ("Store unavailable"/"المتجر غير متاح"), also an existing string. This is the case the 2026-09-14 pass's "empty `owner_id` dead tap" fix did not cover: that pass made the grid's `profileId` fall back to the store id when `owner_id` is blank, which resolves the common case, not the rarer one where both `owner_id` and `id` are blank.
  - Corrected two stale "Known issues" entries in the team map (both already fixed in the 2026-09-14 pass, confirmed against current code): #1 (Ranked category sharing the POS provider) and #6 (a failed ranking subscription never reaching the board).
- **Planned:** none beyond what is already listed under Known issues in the map.
- **Needs from the lead:** none. No strings, tokens or routes needed — both reused getters (`l10n.cart`, `l10n.storeUnavailable`) already exist in both languages.
- **Needs from other teams:**
  - platform -> `helpers/streams_providers.dart`: Known issue #2 is still open — the default `RangeValues(0, 5000)` is always sent as `maxPrice` (`:926-927,1038`), so nothing priced over 5000 EGP can be found and the filter dot shows no filter is set. Ask: stop sending `maxPrice` while the range sits at its untouched default. This is the same defect the 2026-09-13 baseline report already asked for; it is still unfixed.
  - platform -> `helpers/streams_providers.dart` (`discoveryProductsStreamProvider:1054-1056`) and storefront -> `product_repository.dart` (`getDiscoveryProducts:161-165`): Known issue #3 is still open — a failed product query is turned into `[]` twice over, so it renders as "Nothing matched "{query}"" instead of the offline state (`discovery_page.dart`'s `view.failed`, which only ever trips from the `stores` half). Ask: let the products stream surface its error like the stores stream already does, so `DiscoveryPage` can tell "no results" from "the search failed" the way its own UI already knows how to (`_message` with the `searchGridOfflineTitle` / Try again action is already wired, it just never receives this error).
  - Both of the above were already asked for in the 2026-09-13 baseline entry; repeated here because they are exactly what a shopper would notice on the path this audit covers, and remain unfixed.
- **Needs from the CTO:** none
- **Files touched:** `lib/ui/pages/product discovery/components/product_grid.dart`, `lib/ui/pages/explore/components/storefront.dart`, `lib/ui/pages/explore/components/stores_grid.dart`, `docs/engineering/teams/discovery.md`, `docs/engineering/reports/discovery.md`
- **Verified:**
  - `bash tool/team_verify.sh --team discovery "lib/ui/pages/product discovery/components/product_grid.dart" "lib/ui/pages/explore/components/storefront.dart" "lib/ui/pages/explore/components/stores_grid.dart"`:
    ```
    == 3 file(s) for discovery
    == lane
      ok    every file is discovery's
    == parse
      ok    3 Dart file(s) parse
    == strings and invisible characters
      ok    invisible characters: 3/3 files add none
      ok    strings: 37 uses checked against 1512 AppLocalizations members, 0 missing
      ok    l10n: app_localizations.dart unchanged from HEAD
    == owners
      ok    468  total
    PASS
    ```
  - Read-only audit, confirmed in code rather than assumed: the phone `/SearchScreen` back arrow goes home when there is nothing to pop (`product discovery/discovery_page.dart`'s `_QueryRow`, already unconditional — no change needed). Search result and board taps resolve to the right route (`openSearchProduct` -> `/DetailPage` via `cacheState`; `openStorefront`/`_openStore`/`StoreResultRow` -> `profile_direct` with `owner_id`). Back from a product or store page preserves Search: `/SearchScreen` and `/DetailPage` are sibling top-level `GoRoute`s sharing one `Navigator`, `CustomTransitionPage` defaults to `maintainState: true`, so `DiscoveryPage` stays mounted underneath (not disposed) while a product or store is open — its `StateProvider`s (`discoverySearchQueryProvider`, `discoveryCategoryProvider`, `discoveryPriceRangeProvider`, `discoveryLocationProvider`, all non-autoDispose, in platform's `streams_providers.dart`), its `.autoDispose` providers (still watched, so not disposed) and its `ScrollPosition` (owned by the still-mounted `_DiscoveryPageState`) all survive the round trip. Checked storefront's own back arrows for the CLAUDE.md "back arrow whose fallback does nothing at a shell" trap: `lib/ui/store/products/detail_page.dart:540-543`, `components/product_detail_media.dart:178-181` and `web/product_detail_desktop.dart:191-194` all check `Navigator.of(context).canPop()` before falling back to `context.go('/')`, so none of them can destroy the Search route instead of popping it.
  - Confirmed known issue #1 fixed by reading `discover_providers.dart` directly (`rankedCategoryProvider`, no import of `systems/providers.dart`). Confirmed known issue #6 fixed by reading `realtime_ranking_providers.dart:496-501` (`onError` -> `controller.addError`) and both boards' Retry wiring (`ranked_board.dart`, `ranked_desktop_page.dart`).
- **Not verified:** no analyze, build, test or app render. The double-write race and the dead-tap snackbars are reasoned from the code, not reproduced against a running app. Known issues #2, #3, #4, #7 (a11y), #11 (i18n) and #13 remain as the map and the 2026-09-13 baseline describe them — out of this audit's file set (platform/storefront-owned) or already tracked.

## 2026-09-15 - Second pass: sign-in destination and refusal wording in `handleAddToCart`, matching storefront's `db98380b`
- **Built:** none
- **Fixed** (`product discovery/components/product_grid.dart`, `handleAddToCart`), matching `lib/ui/store/products/components/product_detail_actions.dart`'s `addProductToCart`/`_cartFailureMessage`:
  - **Signed out, the dialog's sign-in discarded the route the shopper was on.** It called `context.go('/SignInPage')`, which replaces the whole stack, with no `from`. Now it pushes `signInLocation(from: GoRouterState.of(context).uri.toString())` — the caller's own current route — the same helper and pattern storefront's `_signInReturningTo` uses. `handleAddToCart` is reached only through `SearchProductGrid`, which today is built only by accounts' `favorite.dart` (route `/FavoritePage`); Search's own grid (`search_result_card.dart`'s `SearchResultsGrid`) has no cart action. `/FavoritePage` is neither in `isPublicAppPath` nor `isAuthBypassLinkPath`, so a cold signed-out visit is redirected to sign-in before this page — and this dialog — can ever build; the branch fires only if the session drops while the page stays mounted (or for a future caller that reaches this grid from a public route). The fix is correct for both cases regardless.
  - **Every refusal showed the same generic `searchAddToCartFailed`.** The write moved from the throwing `cartRepository.addToCart` (which only ever surfaced the RPC's English `error.message` through a caught, un-worded exception) to `cartRepository.addToCartSafe`, whose result carries the RPC's own code. A new `_cartFailureMessage(l10n, code)` — the same five cases as storefront's, reusing its strings (`cartBlockedStoreClosed`, `productCartOtherStore`, `outOfStock`, `cartBlockedProductUnavailable`, `productCartQueued`), default `searchAddToCartFailed` — words the snackbar from it. What is written did not change: same `userId`/`productId`/`quantity`, no `cartId` or `price` (the old wrapper discarded both before calling this same RPC), same retry-queue path on a transient failure (`addToCartSafe`'s own `queued_for_retry` handling, untouched).
  - **A throw from `isProductInCart` was uncaught.** It ran inside `run()`, which is fired with `run().whenComplete(...)` and never awaited by its caller, so an exception there had nowhere to be caught and the shopper saw nothing happen. It is now inside the same `try` as the write, reported with `searchAddToCartFailed` on any throw from either call.
  - Removed the now-unused `uuid` import (the old `addToCart` call was its only user in this file).
- **Confirmed, no change needed:** known issue #3's discovery half (a failed product query reaching Search's offline state) was already correct at HEAD `db98380b`: `discovery_page.dart:181`'s `failed` flag already reads `storesAsync.hasError || productsAsync.hasError`, `search_providers.dart`'s `_searchProductRowsProvider`/`searchStoreResultsProvider`/`searchProductResultsProvider` already propagate an `AsyncError` from `discoveryProductsStreamProvider` instead of swallowing it, and the `view.failed` branch (`discovery_page.dart:343-352`) already offers a Try again action wired to `_retry` (invalidates `getStores` and `discoveryProductsStreamProvider`). The missing half is platform's: `discoveryProductsStreamProvider` (`streams_providers.dart`) itself turned its own query's error into an empty page. That file was seen mid-edit (dirty, uncommitted) during this pass, appearing to rethrow instead of catching — not verified as landed, and not ours to rely on until it commits. Left Open in the map (#3) pending that.
- **Found, not fixed** (the brief said keep what is written identical): `addToCartSafe` is called with `quantity: (doc['quantity'] as num?)?.toInt() ?? 1`. `doc['quantity']` is the product's own stock/listing quantity (`ProductModel.toMap`), not "1 unit for this tap" — storefront's `addProductToCart` passes a literal `quantity: 1`. This is not a regression (the `addToCart` wrapper it replaces read the same field), but it means a Favourites add can cart the product's entire stock count, and a second tap adds it again (the RPC's `quantity + EXCLUDED.quantity`), which can now surface as our new `out_of_stock` wording where it used to be silent or the old generic failure. Reported below.
- **Planned:** none beyond what is already listed under Known issues in the map.
- **Needs from the lead:** none. All five reused refusal strings plus `searchAddToCartFailed` already carry both `'en'` and `'ar'` entries (checked by counting quoted occurrences of each key in `app_localizations.dart`: 3 for each — en map, ar map, `_translate` call — matching every other correctly-paired key). No new strings, tokens or routes needed.
- **Needs from other teams:**
  - accounts -> `lib/ui/pages/User/favorite.dart` (the only caller of `SearchProductGrid`/`handleAddToCart`): the add-to-cart write sends `doc['quantity']` (the product's stock count) as the cart quantity instead of `1`. Decide whether Favourites should add one unit like the product page does, or whether this screen was deliberately meant to cart the full stock; either way it is now more visible, since a large stock count paired with even a small on-hand inventory can trip `out_of_stock` on a second tap.
  - platform -> `helpers/streams_providers.dart`: Known issues #2 and #3 (the 5000 EGP price ceiling, and the products stream swallowing its own error) were seen mid-fix in this same working tree during this pass (dirty, uncommitted `discoveryMaxPriceFor` and a rethrow in `discoveryProductsStreamProvider`). Re-check both once that file commits; the discovery side needs no further change for #3 once it lands.
- **Needs from the CTO:** none
- **Files touched:** `lib/ui/pages/product discovery/components/product_grid.dart`, `docs/engineering/teams/discovery.md`, `docs/engineering/reports/discovery.md`
- **Verified:**
  - `bash tool/team_verify.sh --team discovery "lib/ui/pages/product discovery/components/product_grid.dart"`:
    ```
    == 1 file(s) for discovery
    == lane
      ok    every file is discovery's
    == parse
      ok    1 Dart file(s) parse
    == strings and invisible characters
      ok    invisible characters: 1/1 files add none
      ok    strings: 17 uses checked against 1515 AppLocalizations members, 0 missing
      ok    l10n: keys en 1529 -> 1531, ar 1573 -> 1575; Arabic characters 29217 -> 29266 (+49); parity en-only 11 -> 11, ar-only 55 -> 55
    == owners
      ok    468  total
    PASS
    ```
    (`app_localizations.dart` is a shared file other teams are actively editing in this same tree; the counts above move between runs for that reason. This entry made no edit to it.)
  - Read `lib/ui/store/products/components/product_detail_actions.dart` in full and matched its pattern: `_signInReturningTo`/`signInLocation`, `_cartFailureMessage`'s five codes, one try/catch around the duplicate check and the write, and the `!result.success` check (not `!result.success || result.data == null`, which is the old throwing wrapper's own check — `addToCartSafe`'s result already carries `null` data only alongside `success: false`, so the two checks agree; storefront's `addProductToCart` uses the shorter form too).
  - Read `cart_repository.dart`'s `addToCart` and `addToCartSafe` to confirm the write is unchanged: the old wrapper discarded `cartId` and `price` and called `addToCartSafe(userId, productId, quantity)` with no idempotency key (one is minted inside `addToCartSafe` when omitted) — exactly what the new call sends.
  - Confirmed by `grep` that `handleAddToCart`/`SearchProductGrid` has one caller today, `lib/ui/pages/User/favorite.dart:260`, and that Search's grid is a separate widget (`search_result_card.dart`) with no add-to-cart action.
  - Read `router.dart`'s `isPublicAppPath`/`isAuthBypassLinkPath`/`signInLocation`/`AuthRedirectConfig.safeInAppPath` and confirmed `/FavoritePage` is on neither exemption list, and that `safeInAppPath` accepts both `/FavoritePage` and `/SearchScreen` (single leading slash, no scheme/authority, not `/SignInPage` or `/auth/callback`).
  - Confirmed the five reused l10n keys plus `searchAddToCartFailed` each appear exactly 3 times as a quoted string in `app_localizations.dart` (en map, ar map, `_translate` argument) — the healthy count for a key with both languages.
- **Not verified:** no analyze, build, test or app render. The `isProductInCart`-throw and refusal-wording paths are reasoned from the code and from storefront's own documented behaviour, not reproduced against a running app or a live RPC refusal. Platform's `streams_providers.dart` changes (known issues #2, #3) were read as an uncommitted, in-progress diff, not as landed code.

## 2026-09-15 — Filter audit: Ranked "Newest" sorted like "Rating", the phone Ranked sheet's controls looked inert
- **Built:** none
- **Fixed:** traced every filter control on Search, Ranked and Near me, at both widths. The list runs from what a shopper notices most to least:
  1. **Ranked "Every store": Newest showed the same list as Rating** (phone sheet and desktop masthead). `browsingStoresProvider` returned `StoreModel.toMap()`, and that map never includes `created_at`. It is the repository's write map (`store_repository.dart` inserts and updates with it). `_prepareStores` therefore read a null date for every store, `_compareStores`'s `newest` case compared epoch with epoch and fell through to `_compareByRating`. Fix (`discover_providers.dart`): the rows are built by `_browsingRow`, which adds `created_at` from the parsed model. `toMap` itself is unchanged on purpose, so writes do not start sending `created_at`.
  2. **Ranked phone: sort and service seemed to do nothing.** The masthead's filter icon opens `_showDiscoveryControls` over the board. Both controls act only on "Every store", far below, and the board is never re-sorted. Desktop says this in `rankedDeskGridScopeNote`; the phone said nothing. Fix (`discover_page.dart`): a scope line under the sheet title, using the requested string `rankedSheetScopeNote`.
  3. **Search, Stores segment: a narrowed price changes nothing. Not fixed.** With no query, every store passes `_storeMatches`' word gate, and a store has no price, so the price never reaches this half. The filter dot comes on and the list stays the same. A gate (price set: a store enters only by selling a listed product) was written and then reverted. It would invent new behaviour, and it would silently drop stores whose in-range products fall outside the 200-row page. `search_providers.dart` is back to HEAD. See Planned.
  4. **Ranked grid under a category missed stores the board lists.** `browsingStoresProvider` compared categories without the alias table, while `rankingStreamProvider` folds aliases. Under "Local & Flavor" the board showed a "Restaurants" store and the grid did not. Fix: `_categoryKey` = `normalizeDiscoverCategory`, then lowercase and fold `_`/`-`, on both sides.
  5. **Near me: alias spellings made duplicate chips.** "Beauty & Spas" and "Beauty & Spa" became two chips with the same localised label, each listing only its own spelling. Fix: `nearMeCategoryKey` (`near_me_data.dart`), used by `nearMeCategoriesPresent`, `filterNearMeByCategory`, `_presentCategory` (`near_me_page.dart`) and the chip's selected state (`near_me_category_chips.dart`). The chip's value stays the stored spelling.
  6. **Search phone price slider fired a query per drag frame** (`onChanged` wrote `discoveryPriceRangeProvider`, which two queries watch). Fix (`discovery_filters.dart`): `_PriceRangeControl` commits on `onChangeEnd`, as the desktop rail does.
  7. **Minor.** The phone city chip's tick is now case-blind: the rail writes the raw spelling and the chip is title-cased, so no chip showed as ticked. The grid's service filter now folds `-` and spaces to `_` before comparing `IN_STORE`/`DELIVERY`, matching the server's `upper(replace(product_type,'-','_'))`.

  | control | writes | read by | works? | fix |
  |---|---|---|---|---|
  | Search phone sheet: category chips | `discoveryCategoryProvider` = raw facet value | `discoveryProductsStreamProvider` (`.eq category`), `_storeMatches` (folded), `searchFiltersSetProvider` | yes | none |
  | Search phone sheet: price `RangeSlider` | `discoveryPriceRangeProvider` (was every frame) | products query via `discoveryMaxPriceFor`, `searchCategoryFacetsProvider` | products yes; the Stores half cannot be priced (see Planned) | #6 |
  | Search phone sheet: city chips | `discoveryLocationProvider` = title-cased city | `enrichDiscoveryProducts` (lowercased), `_storeMatches` (folded) | yes; tick could be lost | #7 |
  | Search phone sheet: Reset | all three to defaults | same | yes | none |
  | Search desktop rail: price (on release) | `discoveryPriceRangeProvider` | as above | products yes; the Stores half cannot be priced (see Planned) | none |
  | Search desktop rail: category facets | `discoveryCategoryProvider` = raw | as above | yes | none |
  | Search desktop rail: service | nothing (a sentence, products are DELIVERY-only) | n/a | honest note, not a control | none |
  | Search desktop rail: city radios | `discoveryLocationProvider` = raw trimmed | as above | yes | none |
  | Search rail Clear all / grid Clear filters | `clearSearchFilters` | as above | yes | none |
  | Search sort chip (`openSearchSortOptions`, sheet or menu) | `setSearchOrder`: `searchOrderProvider` + `discoverySortProvider` | `effectiveSearchOrderProvider` -> `searchProductResultsProvider` (Dart sort) + repository order | yes (Closest only with location) | none |
  | Search segments | `searchSegmentProvider` | `DiscoveryPage` (watch) | yes | none |
  | Ranked category pills (phone `CategoryPills`, desktop `_DesktopCategoryPills`) | `rankedCategoryProvider` = `category.key` | `selectedDiscoverCategoryProvider` -> `rankingStreamProvider` (aliases folded), `browsingStoresProvider` (no aliases) | board yes; grid missed alias spellings | #4 |
  | Ranked sort (phone sheet, desktop `_BoardControls`) | `discoverSortOptionProvider` | `DiscoverStoresGrid` -> `_compareStores` | Popularity, Rating, Nearest yes; **Newest = Rating** | #1 |
  | Ranked service (phone sheet, desktop `_BoardControls`) | `discoverServiceFilterProvider` | `_prepareStores`, `_ActiveControlsRow` | yes (exact `IN_STORE` only) | #7 |
  | Ranked phone sheet as a whole | the two above | grid only | works, but reads as inert over the board | #2 |
  | Ranked sheet Reset / grid "Reset filters" | both to defaults | grid | yes | none |
  | `discoverOpenNowFilterProvider` | nothing writes it | nothing reads it | no control exists (hours are free text) | none |
  | Near me "Nearest" chip | `nearMeProvider.setCategory(null)` | `NearMePage` -> `filterNearMeByCategory` -> list, map, desktop rail | yes (clears the category; the list is always distance-ordered, spec 9b's label) | none |
  | Near me category chips (phone strip, desktop wrap with counts) | `nearMeProvider.categoryFilter` = stored spelling | same | yes; alias spellings split | #5 |

  Stale map entries corrected: known issues #2 (5000 EGP ceiling) and #3 (failed products shown as empty) are fixed at `c18e4010`. #4 (title-cased phone chips) is fixed.
- **Planned:**
  - **proposed — needs CTO approval:** on Search's Stores segment, the price filter cannot apply, because a store has no price. The honest option is the house pattern for a filter the data cannot answer (the rail's `_ServiceSection` / `searchServiceDeliveryOnly`): a note, shown with the price control while Stores is selected, saying that the price applies to products only. The other option is a product-sourced-only rule, but it drops stores whose matching products fall outside the 200-row page. Either needs a string, so nothing is built.
  - Unchanged: the Search stores half still matches in Dart over the uncapped `stores` stream (map known issue #8).
- **Needs from the lead:**
  | getter | kind | en | ar | used at |
  |---|---|---|---|---|
  | `rankedSheetScopeNote` | get | Sort and service type apply to the Every store list below the board, not to the ranked board itself. | الترتيب ونوع الخدمة يسريان على قائمة «كل المتاجر» أسفل اللوحة، لا على لوحة المتاجر المرتّبة نفسها. | `lib/ui/pages/explore/discover_page.dart` `_showDiscoveryControls` |
- **Needs from other teams:** none required. For storefront (`lib/Models/store.dart`), information only: `toMap` omits `created_at`, and it must stay that way, because inserts and updates use it. Readers that need the date should take it from the model, as `_browsingRow` does. Platform's `streams_providers.dart` needed no change.
- **Needs from the CTO:** none
- **Files touched:**
  - `lib/ui/pages/explore/discover_providers.dart`
  - `lib/ui/pages/explore/discover_page.dart`
  - `lib/ui/pages/explore/components/stores_grid.dart`
  - `lib/ui/pages/product discovery/components/discovery_filters.dart`
  - `lib/ui/pages/near_me/near_me_data.dart`
  - `lib/ui/pages/near_me/near_me_category_chips.dart`
  - `lib/ui/pages/near_me_page.dart`
  - `docs/engineering/teams/discovery.md`
  - `docs/engineering/reports/discovery.md`
- **Verified:** `bash tool/team_verify.sh --team discovery`, run after the revert on the 7 changed code files plus `search_providers.dart` (which `git diff` shows identical to HEAD):
  ```
  ok    every file is discovery's
  ok    8 Dart file(s) parse
  ok    invisible characters: 8/8 files add none
  FAIL  missing string getter `rankedSheetScopeNote`, used at lib/ui/pages/explore/discover_page.dart:216
  ok    strings: 60 uses checked against 1516 AppLocalizations members, 1 missing
  ok    l10n: app_localizations.dart unchanged from HEAD
  ok    468  total
  ```
  The one FAIL is the string requested above. Also read in code:
  - `stores.created_at` exists (`20260314_init_schema.sql`, the `stores` table: `created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()`), and `searchStores` selects every column.
  - `StoreModel.toMap` has no `created_at`, while `fromMap` parses it.
  - `store_repository.dart` uses `toMap` for its insert and its update.
  - Every other key `_prepareStores` reads for sorting or filtering (`product_type`, `rating`, `review_count`, `latitude`, `longitude`) is in `toMap`.
  - `nearMeStoresProvider`'s `StoreModel.fromMap(map)` accepts the added ISO `created_at`, or skips it when null.
  - `rankingStreamProvider`'s `boardCategoryKey` is `normalizeDiscoverCategory(...).toLowerCase()`, the rule the grid and Near me now share.
- **Not verified:** no analyze, build or render. Which filter the CTO actually tried is unknown. #4, #5 and #7 depend on live data that has alias, case or hyphen variants, which was not checked. The sheet note's layout at large text scale is unchecked.

### Addendum (2026-09-15, lead follow-up on item 3): price hidden on the Stores segment
- **Fixed:** item 3 is now fixed by the house rule: a control that cannot work is hidden, not left inert. `search_providers.dart` gains `searchPriceFilterApplies(SearchSegment)`, which is false on Stores. While Stores is selected:
  - The price section is hidden on the phone sheet (`DiscoveryFilters`: the slider and its gap) and on the desktop rail (`SearchFilterRail`: `_PriceSection` and its gap).
  - `searchFiltersSetProvider` ignores the price, so the filter dot, the rail's "Clear all" and the empty state's "Clear filters" no longer report it. The provider is ours; no signature change and no platform edit.
  - `clearSearchFilters` and the sheet's Reset leave the price untouched.
  - The stored `discoveryPriceRangeProvider` range is never written on Stores, so it applies again on returning to Products. Planned's proposal for item 3 is superseded. No new string.
- **Residual, not fixed:**
  - The Stores half is still built partly from the price-filtered product page (`_storeMatches`' `sellsMatch` and "N matching products"). With a query and a stored narrowed price, a store that matches only through an out-of-range product is left out, and its product count reflects the hidden range.
  - The rail's category facet counts on Stores are also price-filtered.
  - Removing both would need an unpriced product page for the Stores half. That is a second query in platform's `streams_providers.dart`. It is not requested, and the CTO can decide whether it is worth it.
- **Files touched:** `lib/ui/pages/product discovery/search_providers.dart`, `lib/ui/pages/product discovery/components/discovery_filters.dart`, `lib/ui/pages/product discovery/components/search_filter_rail.dart`, `docs/engineering/teams/discovery.md`, this report.
- **Verified:** `bash tool/team_verify.sh --team discovery` on all 9 changed code files of this entry, after the lead added `rankedSheetScopeNote`:
  ```
  ok    every file is discovery's
  ok    9 Dart file(s) parse
  ok    invisible characters: 9/9 files add none
  ok    strings: 71 uses checked against 1517 AppLocalizations members, 0 missing
  ok    l10n: keys en 1532 -> 1533, ar 1576 -> 1577; Arabic characters 29287 -> 29367 (+80); parity en-only 11 -> 11, ar-only 55 -> 55
  ok    468  total
  PASS
  ```
  Also read: `searchSegmentProvider` is declared above `searchFiltersSetProvider` in the same file, and `DiscoveryPage` watches it, so it stays alive while the modal sheet reads it. `SearchFilterButton` and `_SearchView.filtersSet` both read `searchFiltersSetProvider`, so the dot and the empty state follow without edits.
- **Not verified:** no analyze, build or render. The rail and sheet were not seen switching segments.

## 2026-09-15 — Search pages on the server with load more (features 8 + 12); "Open now" on Near me (feature 11)
- **Built:**
  - **Search, both halves paged on the server** (`search_providers.dart`, rewritten around two pagers):
    - `_SearchPager<T>` (a `StateNotifier<SearchResultsState<T>>`) loads page 1 on build and appends pages on `loadMore()`, 30 rows each (`kSearchPageSize`).
    - `SearchResultsState` carries `items`, `loadingFirst`, `firstError`, `hasMore`, `loadingMore`, `moreError`, `partial` and `pagedPastFirst`.
    - **Reset:** each pager is built by an `autoDispose` `StateNotifierProvider` that watches its inputs, so any change builds a new pager at page 1 and disposes the old one.
    - **Stale pages:** a page that lands after its pager was disposed (`mounted`), or after a retry started a new `_generation`, is dropped. Rows that shifted across a page boundary are de-duplicated by id.
    - **Products:** `searchProductPagesProvider` calls `ProductRepository.searchProductsPage`.
      - It watches query, category, city, price and the **server sort token** (`effectiveSearchOrderProvider.select(repositorySortToken)`).
      - Price bounds at the slider's ends are sent as null (no bound).
      - City is matched on the server, so the Dart city pass is gone.
      - Each page's stores are fetched by id (`StoreRepository.getStoresByIds`, only ids not yet cached) and joined through platform's `enrichDiscoveryProducts(location: 'All')` for `storeName`, `storeCity` and `storeRating`.
    - **Product order:** `searchProductResultsProvider` returns the server's order untouched for Cheapest, Most expensive and Newest. Closest sorts only the rows already loaded, by distance to the store (commented as the lead's decision).
    - **Stores:** `searchStorePagesProvider` calls `StoreRepository.searchStoresPage`.
      - It watches query, category and city, **not price** (feature 12).
      - Page 1 first runs `ProductRepository.countMatchingProductsByStore` (no price) once per search. Every page request then passes `alsoIncludeStoreIds: counts.storeIdsByCount`.
      - `SearchStoreResult` gains `matchingProductsAtLeast`, true when the count scan was truncated.
      - `partial` is `page.partial || counts.truncated`.
      - Active stores only, in server order.
    - Replaced and removed: `_storeMatches`, `_searchProductRowsProvider`, `searchStoreResultsProvider`'s `getStores` and product-row inputs, and `searchProductsTruncatedProvider`.
    - `searchCategoryFacetsProvider` is unchanged and out of scope: still one priced 200-row `getDiscoveryProducts` page over `getStores`.
  - **Search screen** (`discovery_page.dart`, phone and desktop compositions):
    - `_SearchView` reads both pagers. `failed` and `loading` follow the half on screen, so a failure in the hidden half does not blank the one being read.
    - `_retry` retries page 1 of whichever half failed.
    - The count reads "N+" while the half on screen has another page (`metaCountAtLimit = pages.hasMore`), on the phone meta row and the desktop header.
    - New `_PagingFooter`: a one-child `SliverList`, so it is built only within the cache extent of the viewport. Built with a next page, it asks for it after the frame and shows a spinner (semantics `l10n.loading`).
    - A failed page shows `searchLoadMoreFailed` and "Try again" (`searchGridTryAgain`), with no automatic repeat. After a second page with none left, it shows `searchEndOfResults`. It carries the list's bottom space.
    - The Stores list opens with `searchStoresMayBeIncomplete` when `partial`.
    - Empty states: the other half is offered as the way on, or quoted as having matched nothing, only once it has loaded.
  - **Store rows** (`store_results.dart`): "12+ matching products" when the count is a floor. The "N+" is wrapped in LRI/PDI built with `String.fromCharCode(0x2066/0x2069)`, not escapes.
  - **Near me, "Open now"** (phone 9b and desktop 4e):
    - `NearMeState.openNow` and `setOpenNow` (`near_me_controller.dart`). The chip is a toggle in `NearMeFilterChips` (`_Chip.toggle`), after Nearest, and combines with the category chip. The order is name search, then Open now, then category.
    - The chip shows only while some loaded store has structured hours, or while it is on. On an unmigrated database it never appears.
    - The desktop chip shows an open count.
    - The empty list while the chip is on reads `nearMeOpenNowEmpty`.
    - `near_me_data.dart`:
      - `NearMeStore.source` is the store's `StoreModel` from `browsingStoresProvider`, and `openingHours` reads through it.
      - Ranked stores borrow the row by id, because ranking rows carry no `opening_hours`; the `toMap`/`fromMap` round trip keeps the column (`store.dart:90,121`).
      - New helpers: `nearMeIsOpenAt` (true only for `statusAt(now)?.isOpen == true`), `filterNearMeOpenNow`, `nearMeOpenIds`, `nearMeAnyStructuredHours`.
    - **Status line:** `NearMeHoursText` (`near_me_store_list.dart`) shows storefront's `openingHoursStatusText(context, store.openingHours, now:)` when it returns text, otherwise the old "Hours as written" line. It is used by `NearMeShopRow`, the rail's `_RailCard` and the desktop `NearMeFloatingCard`.
    - **Minute refresh:**
      - `nearMeClockProvider` (`StateProvider<DateTime>`) is written by `NearMePage` from a one-shot `Timer` re-aimed at each minute boundary.
      - `didChangeDependencies` reads `TickerMode.of(context)`: the timer is cancelled when the shell pauses the tab, and restarted with an immediate post-frame catch-up when the tab returns.
      - Only `NearMeHoursText` watches the clock. The page `ref.listen`s and calls `setState` only when the chip is on and the set of open ids changed (`_openIdsShown`). The map is not rebuilt each minute.
  - **Founder decision 7's "Near me has no Open now" is lifted** where it was recorded: the `NearMeFilterChips` doc comment, the `hoursLabel` comment, and the map (departures and ledger lines).
  - `discoverOpenNowFilterProvider` (`discover_providers.dart`) is deleted. It was a global, unwired placeholder, and the chip's state lives in `NearMeState` beside the category chip.
- **Fixed:** known issue #8 (the Search stores half matched in Dart over the uncapped `stores` stream) is gone with the server paging. Search's results no longer subscribe to `getStores`; only the desktop rail's city list, the phone sheet's city chips and the facets still do.
- **Decisions made here (for the lead):**
  1. **Behaviour removed, not requested: Search no longer re-fetches on product create, update or delete events.** `discoveryProductsStreamProvider` invalidated itself on them; a paged list would jump back to page 1 under the shopper. Try again, or any change to the search, fetches fresh. Say if you want it back, for example as a "new results" prompt.
  2. **A sort change resets to page 1** as well as query, category, city and price: the sort is a server parameter, and page 2 of one order appended to page 1 of another is no list at all. Newest and Closest send the same token, so switching between them keeps the pages.
  3. **Products are enriched per page with `getStoresByIds`** (at most 30 ids, one request per page), not from the `getStores` stream. This costs one extra round trip per page, and in return Search holds no uncapped realtime subscription, which is feature 8's aim. The advisor suggested keeping `getStores`; the swap is contained in `SearchProductPager.fetch` if the lead prefers it.
  4. **The halves fail and load independently.** A failing Stores query (its PostgREST shapes are unconfirmed live, see storefront's report) shows Search's offline state on the Stores half only.
  5. **A changed search shows the skeleton** rather than holding the previous rows. Held rows would be in the previous query's order next to the new chip.
  6. **The end line appears only after a second page.** Under a short single page it says nothing new.
  7. **Search gets no "Open now".** The Stores half is paged on the server, so filtering loaded pages would silently hide open stores on pages not yet loaded. It needs a server filter: backend's proposed `store_is_open_now`.
- **Planned:** check the status line's width in the rail card (452) and the floating card (330) at 1.6x text once the build runs. Retire `getStores` from the rail and sheet city lists with a distinct-cities source (storefront plus platform), and move the facets onto a server count. Both are proposed follow-ups of feature 8, not built.
- **Needs from the lead:**
  - Strings:

    | getter | kind | en | ar | used at |
    |---|---|---|---|---|
    | `searchLoadMoreFailed` | get | Couldn’t load more results. | تعذر تحميل المزيد من النتائج. | `discovery_page.dart` `_PagingFooterRow` |
    | `searchEndOfResults` | get | That’s everything that matches. | هذه كل النتائج المطابقة. | `discovery_page.dart` `_PagingFooterRow` |
    | `searchStoresMayBeIncomplete` | get | Some stores that sell matching products may be missing. Narrow the search to see them all. | قد لا تظهر بعض المتاجر التي تبيع منتجات مطابقة. ضيّق البحث لعرضها كلها. | `discovery_page.dart` `_results` (Stores half) |
    | `nearMeOpenNowChip` | get | Open now | مفتوح الآن | `near_me_category_chips.dart` `NearMeFilterChips` |
    | `nearMeOpenNowEmpty` | get | No shop that lists its opening hours is open right now. | لا يوجد متجر مفتوح الآن من المتاجر التي حددت مواعيد عملها. | `near_me_page.dart` `_buildLocated`, `near_me_desktop_rail.dart` `_RailStatus` |

    Reused: `searchGridTryAgain`, `loading`, `searchStoreMatches` (with a "+"), `searchNoStoresTitle`.
  - **Delete four dead files** (my shell delete was refused). Nothing in `lib/` or `test/` imports them: a grep for each basename and public symbol matched only the files themselves, one another, and one comment in `monthly_movers_section.dart:242`. Then remove the `OWNERS` line `lib/helpers/near_me_service.dart discovery` (line 67); the other three are covered by a directory entry, not named.
    - `lib/helpers/near_me_service.dart`
    - `lib/ui/pages/explore/components/rank_movement_badge.dart`
    - `lib/ui/pages/explore/components/top_ranks_section.dart`
    - `lib/ui/pages/explore/discover_top_ranks_provider.dart`
- **Needs from other teams:**
  - **storefront, landed:** the status helper is at `lib/ui/pages/StoerViews/components/opening_status_text.dart`, not the brief's `ui/pages/profile/` path (lead's correction mid-task). `near_me_store_list.dart` imports it as `package:myagoraz/ui/pages/StoerViews/components/opening_status_text.dart` (`show openingHoursStatusText`) and calls `openingHoursStatusText(context, store.openingHours, now:)`, the `OpeningHours?` variant, since a Near me row is not a `StoreModel`. The status-line strings are the lead's, added with storefront's.
  - **storefront (information):** Search now runs `searchProductsPage`'s `stores!inner(city)` embed and `searchStoresPage`'s `or=(id.in.(…),and(…))` live. If either shape is refused, that half shows the offline state with Try again.
  - **platform → `lib/helpers/streams_providers.dart` (optional):** Search no longer reads `discoveryProductsStreamProvider`, and nothing else in `lib/` does. Platform may delete it. `enrichDiscoveryProducts`, `discoveryMaxPriceFor` and `kDiscoveryProductLimit` are still used (the products pager and the facets).
  - **ranking (optional):** `RankedStoreWithMovement` carries no `opening_hours`. A ranked store missing from the 200-row `browsingStoresProvider` list has no structured hours on Near me: never claimed open, and excluded while the chip is on. Carrying `openingHours` on the ranking row would close that.
- **Needs from the CTO:** none new. The chip appears only after migration 10 (`20260916_store_opening_hours.sql`) and once owners have saved structured hours.
- **Files touched:**
  - `lib/ui/pages/product discovery/search_providers.dart`
  - `lib/ui/pages/product discovery/discovery_page.dart`
  - `lib/ui/pages/product discovery/components/store_results.dart`
  - `lib/ui/pages/product discovery/components/search_header.dart` (comment)
  - `lib/ui/pages/product discovery/components/search_filter_rail.dart` (comments)
  - `lib/ui/pages/explore/discover_providers.dart`
  - `lib/ui/pages/near_me/near_me_controller.dart`
  - `lib/ui/pages/near_me/near_me_data.dart`
  - `lib/ui/pages/near_me/near_me_category_chips.dart`
  - `lib/ui/pages/near_me/near_me_store_list.dart`
  - `lib/ui/pages/near_me/web/near_me_desktop_rail.dart`
  - `lib/ui/pages/near_me/web/near_me_desktop_layout.dart`
  - `lib/ui/pages/near_me/web/near_me_desktop_map_overlay.dart`
  - `lib/ui/pages/near_me_page.dart`
  - `docs/engineering/teams/discovery.md`
  - `docs/engineering/reports/discovery.md`
  - Deleted: none (refused; listed above).
- **Verified:** `bash tool/team_verify.sh --team discovery` on the 14 code files:
  ```
  ok    every file is discovery's
  ok    14 Dart file(s) parse
  ok    invisible characters: 14/14 files add none
  FAIL  missing string getter `nearMeOpenNowChip`, used at lib/ui/pages/near_me/near_me_category_chips.dart:88
  FAIL  missing string getter `nearMeOpenNowEmpty`, used at lib/ui/pages/near_me/web/near_me_desktop_rail.dart:345, lib/ui/pages/near_me_page.dart:780
  FAIL  missing string getter `searchEndOfResults`, used at lib/ui/pages/product discovery/discovery_page.dart:963
  FAIL  missing string getter `searchLoadMoreFailed`, used at lib/ui/pages/product discovery/discovery_page.dart:943
  FAIL  missing string getter `searchStoresMayBeIncomplete`, used at lib/ui/pages/product discovery/discovery_page.dart:462
  ok    strings: 83 uses checked against 1579 AppLocalizations members, 5 missing
  ok    l10n: keys en 1590 -> 1595, ar 1634 -> 1639; Arabic characters 31222 -> 31269 (+47); parity en-only 11 -> 11, ar-only 55 -> 55
  ok    465  total
  FAIL
  ```
  This is the final run, after the helper import moved. The five FAILs are exactly the strings requested above. The l10n line is not this task's: other teams' strings landed during it, and this task did not edit `app_localizations.dart`. Also read in code:
  - `searchProductsPage`, `searchStoresPage`, `countMatchingProductsByStore` and `getStoresByIds` all rethrow, so errors are never swallowed.
  - `SearchPage.nextOffset` is `offset + items.length`.
  - `StoreModel.toMap` writes `opening_hours` when set and `fromMap` parses it.
  - `productRepositoryProvider` and `storeRepositoryProvider` are typed `Provider<ProductRepository>` and `Provider<StoreRepository>`.
- **Not verified:**
  - No analyze, build or render: type errors are not caught by the gate. The pagers are Riverpod-bound and were not run standalone.
  - The helper import was re-gated after the path correction (`near_me_store_list.dart`: PASS, 0 missing strings), but not compiled.
  - No query was run live.
  - Not checked on a device: the auto-load footer (built only within the cache extent), the chip row at large text scale, the minute tick pausing on a hidden tab, and the Closest re-order as pages arrive.

## 2026-09-17 — Wave B: "Open now" filter on Search's Stores half (phone and desktop)
- **Built:**
  - `lib/ui/pages/product discovery/search_providers.dart`: the Open now block. `searchOpenNowFilterApplies(segment)` (Stores half only), `searchOpenNowOnlyProvider` (the choice), `searchOpenNowSupportedProvider` (`StoreRepository.supportsOpenNow()`; a probe error is logged through `AppLogger.warning` and read as false), `searchOpenNowRefusedProvider`, `searchOpenNowAvailableProvider` (shown only once the probe says true and no search was refused; hidden while loading), `searchOpenNowActiveProvider` (what is sent), `refuseSearchOpenNow(ref)`. `SearchStorePager` gains `openNowOnly`, fixed for the pager's life and passed to `searchStoresPage` on every page, so paging keeps the filter. `searchStorePagesProvider` watches `searchOpenNowActiveProvider` (a change reloads page 1). `searchFiltersSetProvider` and `clearSearchFilters` count and clear Open now on the Stores half only, the mirror of the price rule.
  - `lib/ui/pages/product discovery/discovery_page.dart`: a `ref.listen` on `searchStorePagesProvider` calls `refuseSearchOpenNow` when page 1 or a later page fails with `OpenNowUnsupportedException`: the filter goes off, the control hides, and the Stores half reloads without it. `_SearchView.failed` ignores that exception, so it shows as loading, not offline. An empty Stores half with Open now on shows its own state: title `searchOpenNowEmptyTitle`, body `searchOpenNowNote` (stores without listed hours are left out, so it does not say other stores are closed), and a `searchOpenNowTurnOff` action.
  - `lib/ui/pages/product discovery/components/search_filter_rail.dart`: `_OpenNowSection` at the top of the rail on the Stores half (where Price sits on Products). It has an eyebrow, a `_CheckRow` toggle and a `_RailNote`.
  - `lib/ui/pages/product discovery/components/discovery_filters.dart`: `_buildOpenNowFilter` at the top of the phone sheet on the Stores half. It has a label, a `FilterChip` and a note, with text through `AgoraTokens.localized`. Reset also turns Open now off.
  - Behaviour that is intended, not a leak: the choice stays on while the shopper is on Products, as the stored price does on Stores. The Stores pager keeps filtering in the background, and the filter dot and "Clear all" ignore it on Products. Product results are untouched.
- **Fixed:** none
- **Planned:** none
- **Needs from the lead:** 4 strings. The control label reuses the existing `nearMeOpenNowChip` ("Open now" / "مفتوح الآن"). `nearMeOpenNowEmpty` is deliberately **not** reused: it says no shop at all is open, which is false once a query, category or city narrows the list.
  | getter | kind | en | ar | used at |
  |---|---|---|---|---|
  | `searchFilterOpeningHours` | get | Opening hours | مواعيد العمل | `search_filter_rail.dart` `_OpenNowSection`; `discovery_filters.dart` `_buildOpenNowFilter` |
  | `searchOpenNowNote` | get | Only stores that list their opening hours are included. | تظهر فقط المتاجر التي حددت مواعيد عملها. | rail `_OpenNowSection`; sheet `_buildOpenNowFilter`; `discovery_page.dart` Open now empty state (body) |
  | `searchOpenNowEmptyTitle` | get | No matching store with listed hours is open now | لا يوجد متجر مطابق مفتوح الآن من المتاجر التي حددت مواعيد عملها | `discovery_page.dart` `_results`, Stores half |
  | `searchOpenNowTurnOff` | get | Show all stores | عرض كل المتاجر | `discovery_page.dart` `_results`, Stores half |
- **Needs from other teams:** storefront: `lib/services/supabase/database/repositories/store_repository.dart` and `lib/Models/store.dart`. The contract is present and matches in the **working tree** (`searchStoresPage(openNowOnly:)`, `supportsOpenNow()`, `OpenNowUnsupportedException`, `StoreModel.isOpenNow`) but is uncommitted. Discovery's four files do not compile without it, so both must land in the same batch or storefront's first.
- **Needs from the CTO:** apply `supabase/migrations/20260918_store_open_now.sql` (backend's). Until it is applied the control stays hidden, as designed.
- **Files touched:** `lib/ui/pages/product discovery/search_providers.dart`, `lib/ui/pages/product discovery/discovery_page.dart`, `lib/ui/pages/product discovery/components/search_filter_rail.dart`, `lib/ui/pages/product discovery/components/discovery_filters.dart`, `docs/engineering/teams/discovery.md`, `docs/engineering/reports/discovery.md`
- **Verified:** `bash tool/team_verify.sh --team discovery <4 dart files>`:
  ```
  ok    every file is discovery's
  ok    4 Dart file(s) parse
  ok    invisible characters: 4/4 files add none
  FAIL  missing string getter `searchFilterOpeningHours` (requested above)
  FAIL  missing string getter `searchOpenNowEmptyTitle` (requested above)
  FAIL  missing string getter `searchOpenNowNote` (requested above)
  FAIL  missing string getter `searchOpenNowTurnOff` (requested above)
  ok    strings: 50 uses checked against 1608 AppLocalizations members, 4 missing
  ok    l10n: app_localizations.dart unchanged from HEAD
  ok    399  total
  ```
  The four FAILs are exactly the four strings requested. The repository members were read from storefront's working-tree diff.
- **Not verified:**
  - No analyze, build or render. Type errors against storefront's uncommitted members are not caught by the gate.
  - Not run against a live database, whether migrated or unmigrated.
  - When nothing matches the query at all and Open now is on, the Open now empty state shows instead of "Nothing matched". The brief asked for this, and the turn-off action leads back to the generic states.
  - If a later page is refused, the footer's "couldn't load more / Try again" shows for the frame before the listener rebuilds the pager. It corrects itself.
  - The chip and the rail row have not been checked at large text scale or in RTL on a device.

## 2026-09-17 — Fix pass C: Search's category facets say when they are a sample; Near me fetches hours for ranked stores missing from the browsing list
- **Built:**
  - `lib/ui/pages/near_me/near_me_data.dart`: `nearMeMissingStoreRowsProvider` (`FutureProvider.autoDispose.family<Map<String, StoreModel>, String>`). `nearMeStoresProvider` works out which ranked stores `browsingStoresProvider` (200 rows) left out, keys the fetch on their ids sorted and joined (`_missingRowsKey`), and calls `StoreRepository.getStoresByIds` in chunks of 100, in parallel. A ranked store takes its `stores` row, and so its structured `opening_hours`, from the browsing list or else from this fetch. It runs only once the browsing list has settled (data or error), so the missing set does not shrink after the fetch and cause a second one. A ranking emission that only re-scores or re-orders the same stores gives the same key and fetches nothing, and a rebuild never fetches. A failure is logged (`AppLogger.warning`) and treated as no rows: those stores show no structured hours, which claims nothing and never says closed. No ranking file changed: `RankedStoreWithMovement` already carries every other field Near me draws.
- **Fixed:**
  - **Search facets (STATUS §3, partial and honest; the exact fix needs another team).** Brief option (a), counting only the ~14 `discoverCategoryOrder` categories, would be wrong: `products.category` is **free text**, the owner's own product group. `lib/Widgets/Froms/product.dart` writes `finalCategory` = the chosen group, else the store category, else 'General'. A fixed list would silently drop every group the owner named. Exact counts over every match need a grouped count, so I did not build client count queries this pass (see Needs). What changed in `searchCategoryFacetsProvider` (`search_providers.dart`):
    - When the 200-row sample is full (`truncated`), the rail (`search_filter_rail.dart` `_CategorySection`) and the phone sheet (`discovery_filters.dart` `_buildCategoryFilter`) now say under the list that the categories come from the first 200 matching products (`searchCategoriesSampledNote`). Before, the counts were hidden but the list still looked complete.
    - Price no longer narrows the facets on the Stores half. The price control is hidden there and the Stores pager ignores price, and the facets now follow the same `searchPriceFilterApplies` rule.
    - The city is compared folded (`foldForSearch`). `enrichDiscoveryProducts` compared exact lower case, while the grid matches the store's city folded on the server (`foldedEqualsPattern`), so a city spelled with a different alef or ta marbuta made the rail disagree with the grid.
  - **Near me hours (STATUS §3):** fixed as described under Built.
- **Planned:** Once backend's RPC below is applied, replace the facet sample with it (keeping the sample as the fallback on PGRST202/42883), and remove the sampled note and `truncated`.
- **Needs from the lead:** 1 string.
  | getter | kind | en | ar | used at |
  |---|---|---|---|---|
  | `searchCategoriesSampledNote` | `(count)` | Categories found in the first {count} matching products. | الفئات الموجودة في أول {count} منتج مطابق. | `search_filter_rail.dart` `_CategorySection._categories`; `discovery_filters.dart` `_buildCategoryFilter` (called with `localeInt(context, kDiscoveryProductLimit)`) |
- **Needs from other teams:**
  - **backend** (the real facet fix, SQL proposal, not a file). One round trip gives the full list with exact counts. The client passes the patterns it already builds (`foldedMatchPattern(query)`, `foldedEqualsPattern(city)`), so folding stays identical to `searchProductsPage`. It groups by the raw `category`, because the filter compares `.eq('category', raw)`:
    ```sql
    create or replace function public.search_product_category_counts(
      p_name_pattern text default null,  -- foldedMatchPattern(query); null = any
      p_city_pattern text default null,  -- foldedEqualsPattern(city); null = any
      p_min_price numeric default null,
      p_max_price numeric default null
    ) returns table (category text, product_count bigint)
    language sql stable security invoker set search_path = public as $$
      select p.category, count(*)
      from public.products p
      left join public.stores s on s.id = p.store_id
      where p.product_type = 'DELIVERY' and p.is_active
        and (p_name_pattern is null or p.name ~* p_name_pattern
             or p.description ~* p_name_pattern)
        and (p_city_pattern is null or s.city ~* p_city_pattern)
        and (p_min_price is null or p.price >= p_min_price)
        and (p_max_price is null or p.price <= p_max_price)
        and coalesce(btrim(p.category), '') <> ''
      group by p.category
      order by 2 desc, 1;
    $$;
    grant execute on function public.search_product_category_counts(text, text, numeric, numeric) to anon, authenticated;
    ```
    `security invoker` keeps RLS on `products`. The regex comes from the client, just as `imatch` already does today, so this opens nothing new.
  - **storefront** (only if backend's RPC is not wanted): `lib/services/supabase/database/repositories/product_repository.dart`, add `Future<Map<String, int>> countSearchProductsByCategory({query, location, double? minPrice, double? maxPrice, required List<String> categories})`. For each category, in parallel: `from('products').select(_searchSelect('id', location))`, then `_searchFilters(category: c, ...)`, then the price bounds, then `.range(0, 0).count(CountOption.exact)`, reading `response.count`. The caller must supply the categories, because the column is free text. That still leaves the list itself sampled, and it costs one request per category (about 300 ms each from Egypt, in parallel), so the RPC is the better fix.
  - **ranking:** none.
  - **platform** (doc only): `lib/helpers/streams_providers.dart`, doc comment on `enrichDiscoveryProducts`. It says the facet query differs from the grid only in `category: 'All'` and applies the same city pass. That is now stale: the facets pass `location: 'All'` and fold the city themselves, to match the grid's server `imatch`.
- **Needs from the CTO:** approve and apply backend's `search_product_category_counts` when it lands (the app keeps working without it).
- **Files touched:** `lib/ui/pages/product discovery/search_providers.dart`, `lib/ui/pages/product discovery/components/search_filter_rail.dart`, `lib/ui/pages/product discovery/components/discovery_filters.dart`, `lib/ui/pages/near_me/near_me_data.dart`, `docs/engineering/teams/discovery.md`, `docs/engineering/reports/discovery.md`
- **Verified:** `bash tool/team_verify.sh --team discovery <4 dart files>`:
  ```
  ok    every file is discovery's
  ok    4 Dart file(s) parse
  ok    invisible characters: 4/4 files add none
  FAIL  missing string getter `searchCategoriesSampledNote`, used at lib/ui/pages/product discovery/components/search_filter_rail.dart:400, lib/ui/pages/product discovery/components/discovery_filters.dart:237
  ok    strings: 36 uses checked against 1617 AppLocalizations members, 1 missing
  ok    l10n: app_localizations.dart unchanged from HEAD
  ok    393  total
  ```
  The one FAIL is the string requested above.
  - Facets never hold up results. They come from their own provider, separate from both pagers, and both consumers keep the last answer through `valueOrNull`, so nothing flashes.
  - Cost accepted: the facets now watch the segment (through `searchPriceFilterApplies`), so each Products/Stores toggle re-runs one 200-row facet query (about 300 ms, all columns). That is the price of not letting a hidden price narrow the Stores facets.
- **Not verified:**
  - Residual, not changed: the category section (the rail's `_CategorySection` and the sheet's `_buildCategoryFilter`) shows on the Stores half too. There the list and the new note count products ("first 200 matching products") next to a list of stores. That is true, but it is a product facet beside store results.
  - No analyze, build or render. Types were checked by reading only (`searchSegmentProvider.select(searchPriceFilterApplies)`, `AppLogger.warning(msg, error, stack)`, `storeRepositoryProvider` from `repository_providers.dart`).
  - Not run against the live database: neither the count of ranked stores outside the browsing list nor the `id=in.(...)` request with 100 UUIDs.
  - Visible behaviour: while the by-id fetch is in flight with Open now on, a ranked store outside the browsing list is left out and then appears once its hours arrive. That fits "unknown is never called closed", but the list does change. A failed fetch is not retried until the set of missing stores changes or Near me is rebuilt.
  - The facet city fold compares whole folded strings. For a city name longer than 32 folded characters the server matches by prefix, so the two can still differ there.
  - The note's wrapping in the 264 px rail and at large text scale.

## 2026-09-17 — Fix pass C follow-up: exact Search category facets from `search_product_category_counts`
- **Built:** `searchCategoryFacetsProvider` (`lib/ui/pages/product discovery/search_providers.dart`) now tries backend's RPC `search_product_category_counts` (`supabase/migrations/20260918_search_product_category_counts.sql`, not applied) before the sample.
  - **Params:** exactly what the grid sends. `p_name_pattern: foldedMatchPattern(query)` and `p_city_pattern: location == 'All' ? null : foldedEqualsPattern(location)`. Prices follow the grid's own rule from `searchProductPagesProvider`: a bound at the slider's end is null, not `discoveryMaxPriceFor`'s 1e12 stand-in. On the Stores half `priceRange` is already the full range, so both prices are null there.
  - **On success:** the counts are exact and the categories stay raw. Nothing is trimmed, because a tap writes the value to `discoveryCategoryProvider` and the grid compares it with `.eq`. Blank rows are skipped. `truncated: false`, so the rail shows counts and neither the rail nor the sheet shows `searchCategoriesSampledNote`. Neither consumer needed a change. The new `_sortedFacets` sorts both paths the same way: count desc, then category.
  - **On PGRST202, PGRST203 or 42883:** sets `searchCategoryCountsUnsupportedProvider`, a plain `StateProvider<bool>` that is deliberately not autoDispose, so it lasts the session. The provider then uses the 200-row sample and its note, as before.
  - **`ref` is used only before the first await.** The flag's value, its controller and `productRepositoryProvider` are read up front, because a debounced keystroke disposes the provider mid-flight, and a `ref.read` inside the `catch` would have thrown past it. Holding the controller is safe because its provider is not autoDispose. The post-await `ref.watch(productRepositoryProvider)` on the sample path was pre-existing and is now hoisted too.
  - **On any other RPC error:** `AppLogger.warning` and the sample for that request only. Nothing is cached.
  - **Sample failures:** the try/catch covers only the RPC. A failure of the sample itself still surfaces as an AsyncError (`searchResultsUnavailable`), as before.
  - **Results are not blocked:** the facets are their own provider, and both consumers keep the last answer through `valueOrNull` while it reloads.
  - **Deviation from the brief:** PGRST203 is in the "unsupported" set too, per CLAUDE.md's PGRST202/PGRST203/42883 rule. Backend drops every overload, so it should not occur. If it did, classing it as a passing error would retry a failing RPC on every keystroke.
- **Fixed:** the rail and the phone sheet showed a sampled category list, with counts hidden past 200 matches (STATUS §3, map Known issue 16). This takes effect once the migration is applied. Until then behaviour is unchanged.
- **Planned:**
  - Once storefront adds the repository method below, switch the call to it and delete `_fetchSearchProductCategoryCounts` and the `supabase_flutter` import.
  - After the migration is applied and confirmed live, the sample fallback, `truncated` and `searchCategoriesSampledNote` could be removed. They stay for now as the unmigrated-database fallback, which replaces the previous entry's Planned line about removing them. The string is not abandoned: it is present and resolves.
  - Also then: move `await ref.watch(getStores.future)` off the RPC path (proposed, no CTO approval needed; small cost today because the rail already watches `getStores`).
- **Needs from the lead:** none. `searchCategoriesSampledNote`, requested in fix pass C, now resolves (gate: 0 missing).
- **Needs from other teams:**
  - **storefront** → `lib/services/supabase/database/repositories/product_repository.dart`. No discovery file called an RPC before (`discover_providers.dart` only streams `top_ranks` through `Supabase.instance.client`), so the call is kept minimal in `search_providers.dart` as the file-private `_fetchSearchProductCategoryCounts`, and it should move to the repository. Proposed method:
    ```dart
    /// Exact per-category counts for Search's facets. Rethrows every error
    /// (the caller tells PGRST202/PGRST203/42883 apart and falls back).
    Future<List<Map<String, dynamic>>> searchProductCategoryCounts({
      String query = '',
      String location = 'All',
      double? minPrice,
      double? maxPrice,
    }) async {
      final result = await Supabase.instance.client.rpc(
        'search_product_category_counts',
        params: {
          'p_name_pattern': foldedMatchPattern(query),
          'p_city_pattern': location == 'All' ? null : foldedEqualsPattern(location),
          'p_min_price': minPrice,
          'p_max_price': maxPrice,
        },
      );
      return [for (final r in (result as List? ?? const [])) if (r is Map) Map<String, dynamic>.from(r)];
    }
    ```
    Building the patterns inside the repository keeps them next to `_searchFilters`, so the grid and the facets cannot drift. Discovery then passes `query`, `location` and the null-at-end prices.
  - **platform** (doc only, still open from fix pass C): the doc comment on `enrichDiscoveryProducts` in `lib/helpers/streams_providers.dart` is stale about the facets.
- **Needs from the CTO:** apply `supabase/migrations/20260918_search_product_category_counts.sql` (independent of every other file, and needs no app release). Afterwards, check that the desktop rail shows counts and no "first 200" note for a broad search.
- **Files touched:**
  - `D:\Fanterlin's Projects\MyAgora\lib\ui\pages\product discovery\search_providers.dart`
  - `D:\Fanterlin's Projects\MyAgora\docs\engineering\teams\discovery.md`: header, the `search_providers.dart` row, the providers table, the data-sources table, the storefront dependency and Known issue 16.
  - `D:\Fanterlin's Projects\MyAgora\docs\engineering\reports\discovery.md`: this entry.
- **Verified:**
  - `bash tool/team_verify.sh --team discovery "lib/ui/pages/product discovery/search_providers.dart"`:
    ```
    ok    every file is discovery's
    ok    1 Dart file(s) parse
    ok    invisible characters: 1/1 files add none
    ok    strings: 0 uses checked against 1620 AppLocalizations members, 0 missing
    ok    l10n: keys en 1637 -> 1640, ar 1681 -> 1684; Arabic characters 32554 -> 32633 (+79); parity en-only 11 -> 11, ar-only 55 -> 55
    ok    394  total
    PASS
    ```
    The l10n line shows the lead's uncommitted strings, not this change.
  - The same gate on the unchanged consumers `search_filter_rail.dart` and `discovery_filters.dart`: `strings: 29 uses checked ... 0 missing`, PASS.
  - `kDiscoveryPriceFullRange` and `kSearchPriceFullRange` are both `RangeValues(0, 5000)`, so the RPC's null bounds and the sample's bounds agree on where "no bound" starts.
- **Not verified:**
  - No analyze, build or run. The types were checked by reading only: `supabase_flutter` imported with `show PostgrestException, Supabase` to avoid name clashes with riverpod, `rpc(...)` awaited as a dynamic `List`, and `AppLogger.warning(msg, error, stack)`.
  - The call was not made against the database. Unverified: that the pre-apply code is really PGRST202 (backend's reading of PostgREST's docs), and that `product_count` arrives as a JSON number.
  - The RPC path assumes fewer than 1000 distinct categories (PostgREST max-rows). Beyond that the list would be silently incomplete while `truncated` is false. The sampled note is not reused for this case, because its "first 200 matching products" wording would be false there.
  - Visual rendering.

## 2026-09-17 — Fix pass D: Search facets call `ProductRepository.searchProductCategoryCounts`
- **Built:** none
- **Fixed:** discovery made its one direct Supabase call (`_fetchSearchProductCategoryCounts` in `search_providers.dart`, fix pass C follow-up) instead of going through storefront. `searchCategoryFacetsProvider` now calls `productRepository.searchProductCategoryCounts(query: query, location: location, minPrice: …, maxPrice: …)` on the repository instance it already reads before the first await. Price bounds are still null at the slider's ends. The private function is deleted. The imports lose `Supabase` from the `supabase_flutter` show list (`PostgrestException` stays for `_isCategoryCountsUnsupported`) and the `search_pattern.dart` import (`foldedMatchPattern` had no other reader). `foldedEqualsPattern` comes from `Models/search_page.dart`, which is imported with no `show` clause and is still used elsewhere in the file, so there was no show name to remove. `foldForSearch` still has a reader (the fallback's city fold), and the three helpers after the deleted function (`searchCategoryCountsUnsupportedProvider`, `_isCategoryCountsUnsupported`, `_sortedFacets`) are still in place. Nothing else changed: the PGRST202/PGRST203/42883 session flag, the log-and-fall-back for other errors, the 200-row sample fallback and the sampled note all work as before. The doc comment now names the repository method.
- **Planned:** none
- **Needs from the lead:** none
- **Needs from other teams:** none (storefront's request is done). The platform doc note from fix pass C is still open: the doc comment on `enrichDiscoveryProducts` in `lib/helpers/streams_providers.dart` is out of date about the facets.
- **Needs from the CTO:** still apply `supabase/migrations/20260918_search_product_category_counts.sql` (unchanged from the fix pass C follow-up).
- **Files touched:**
  - `D:\Fanterlin's Projects\MyAgora\lib\ui\pages\product discovery\search_providers.dart`
  - `D:\Fanterlin's Projects\MyAgora\docs\engineering\teams\discovery.md`: stamp, the `search_providers.dart` row, the providers, storefront-dependency and data-sources tables, and Known issue 16.
  - `D:\Fanterlin's Projects\MyAgora\docs\engineering\reports\discovery.md`: this entry.
- **Verified:**
  - `bash tool/team_verify.sh --team discovery "lib/ui/pages/product discovery/search_providers.dart" docs/engineering/teams/discovery.md docs/engineering/reports/discovery.md`:
    ```
    == 3 file(s) for discovery
    ok    every file is discovery's
    ok    1 Dart file(s) parse
    ok    invisible characters: 3/3 files add none
    ok    strings: 0 uses checked against 1622 AppLocalizations members, 0 missing
    ok    l10n: keys en 1640 -> 1642, ar 1684 -> 1686; Arabic characters 32633 -> 32660 (+27); parity en-only 11 -> 11, ar-only 55 -> 55
    ok    394  total
    PASS
    ```
    The l10n line comes from the lead's uncommitted strings, not from this change.
  - Same behaviour, checked by reading: the repository method builds `foldedMatchPattern(query)` and `location == 'All' ? null : foldedEqualsPattern(location)`, the same arguments the deleted function received. It sends the same four params, uses the same row mapping, and rethrows with no try/catch. A grep finds no `Supabase`, `foldedMatchPattern` call or `_fetchSearchProductCategoryCounts` left in the file, only doc-comment mentions.
- **Not verified:** `flutter analyze` was not run, so an unused-import or type problem would only show there. The RPC has not been called, because the migration is not applied. Nothing was rendered on screen.

## 2026-11-22 — Category page (lead)

- **Built:**
  - `lib/ui/pages/explore/category_page.dart`, at route `/Category/:category`. The route is public, like `/Ranked`.
  - The page lists every store in one category, in place order, with unranked stores last.
  - Open now uses structured hours only. A store without them shows its free-text `working_hours` verbatim.
  - Sort by Place, Nearest (only with a location) or Rating.
  - Compare two opens as a sheet on phones and a dialog on desktop. A third pick is refused.
  - With one category picked, the phone and desktop boards show `CategoryPageLink` in place of the "Every store" grid. The phone filter icon opens the category page, and the desktop sort and service controls hide. "All" is unchanged.
  - 22 `categoryPage*` strings, in English and Arabic.
- **Not built:** the prototype's sub-type chips and area filter, because `stores` has no field for either.
- **Verified:**
  - team_verify passed: Arabic characters 38791 → 39260 (+469), parity unchanged.
  - `flutter analyze` on the 4 files found no issues.
  - Rendered from the release build at 390 (English) and 1440 (Arabic). Checked: the list, the compare tray, the third-pick refusal, the side-by-side sheet, and the board link under Fashion.
  - Deployed 2026-11-22; Firebase reports the live channel released at 06:38. The live byte check couldn't be run, because this machine's network resets Firebase Hosting connections.
- **Known gaps:**
  - The compare row labelled "Open now" shows free-text hours when a store has no structured hours. All three Fashion stores are like that today.
  - Free-text hours such as "10 : 00am to 12 : 00am" get reordered in RTL, as they do elsewhere in the app.
- **Commits:** `ff380dbb`, `20f69091`.

## 2026-11-22 — Redesign screens pass

- **Built:** Near me (9b / 8f / 4e) and Search (9a / 3b) restyled to `docs/design/redesign/screens/near-me.html` and `search.html`, at phone (<900) and desktop (>=900). This was presentation only. Every live element, its order, and every behaviour is unchanged: the list / band / full-map toggle, Hide and Show map, Open now, distance, Go, paging, Arabic folding, sort, filters, facets and the refusal listener. Colours now come from theme roles. Mapping: `--surface` is `surfaceContainerLow`, `--surface-2` is `surfaceContainer`, `--line` is `outlineVariant`, `--line-strong` is `outline`, `--text-muted` is `onSurfaceVariant`, `--primary-tint` is `primaryContainer`, `--brand-tint` is `secondaryContainer`, `--success` is `secondary`, `--star` is `tertiary`, and `--danger` / `--danger-tint` are `onErrorContainer` / `errorContainer`.
  - `lib/ui/pages/near_me_page.dart`:
    - Titles are in the Readex heading face at semibold; the subline is muted.
    - The search button is a 40px icon button on the card surface with an outline edge. The name field is a pill.
    - The map frame has an `outlineVariant` edge, and the placeholder uses the inset fill.
    - Map pills sit on a solid card surface with an outline edge and a plum glyph. `pillBottom` stays at 30-7.5, which keeps Google's attribution visible.
    - Show map is drawn as a secondary button.
  - `lib/ui/pages/near_me/near_me_category_chips.dart`: chips are redesign `.ma-chip` pills (card surface, outline edge). Pressed is the plum tint with a plum edge and label plus a check. Counts are muted.
  - `lib/ui/pages/near_me/near_me_pin.dart`: the selected or nearest pin is plum (`primary`), 20px; the others are mint (`AgoraTokens.accentSoft`), 14px. Each has a card-surface ring and a 1px `outline` edge. `NearMePinPalette` gains `edge`.
  - `lib/ui/pages/near_me/near_me_store_list.dart`:
    - The selected row takes the plum tint. Dividers are `outlineVariant`.
    - The thumbnail is r16 on the inset fill.
    - The name is in the heading face. The distance numeral is semibold, with a muted unit.
    - Go is a secondary pill.
    - `NearMeHoursText` shows a structured "open" line in `secondary` at medium weight. Free text is never coloured.
  - `lib/ui/pages/near_me/near_me_no_location.dart`:
    - The permission card sits on the card surface with an `outlineVariant` edge, r24. The location mark is in a mint-tint disc, and each reason icon in a plum-tint disc.
    - "Use my location" is the screen's one filled plum button.
    - The fallback rows are flat bordered cards. The place shows as a plain numeral with no tier fill, and the rating is in ink.
    - The address sheet's field has an outline edge and turns plum on focus. Find is filled plum, with elevation 0.
  - `lib/ui/pages/near_me/web/near_me_desktop_rail.dart`:
    - The rail is on the card surface, with an `outlineVariant` end rule.
    - The search field is a pill.
    - Cards have an `outlineVariant` edge. The selected card takes the plum tint plus a 1px plum ring, drawn as a foreground decoration so the layout does not shift.
  - `lib/ui/pages/near_me/web/near_me_desktop_map_overlay.dart`:
    - Zoom and locate controls sit on the card surface with an outline edge, r12.
    - The floating card is flat with an `outlineVariant` border and no shadow.
    - "Open store" is filled plum and Directions is secondary. Disabled uses the inset fill with muted text.
  - `lib/ui/pages/product discovery/components/search_header.dart`:
    - The query field is a pill (radius = height/2) on the card surface, with an outline edge, a muted glyph and plum on focus.
    - The count is muted at medium weight. The U+E000 / U+2066 / U+2069 escapes are untouched.
    - The segment tray sits on the card surface with an outline edge. The selected half is plum tint with a plum label.
  - `lib/ui/pages/product discovery/components/search_filter_bar.dart`:
    - The sort chip is a pill with a sort glyph, the active-order label and a caret.
    - The filter button is a 40x40 icon button with an outline edge. Its dot is plum with a card-surface ring, inside the top-end corner.
    - Sheets use the card surface. The selected sort option is plum at semibold.
  - `lib/ui/pages/product discovery/components/discovery_filters.dart`: the category, Open now and city chips were filled plum with elevation 2. They are now tint chips with a plum edge and elevation 0, so the sheet no longer shows several plum fills.
  - `lib/ui/pages/product discovery/components/search_filter_rail.dart`:
    - The end rule is `outlineVariant`. The title is semibold.
    - The slider is plum.
    - The checkbox and radio are plum with `onPrimary` marks. A checked row's label is plum at semibold.
  - `lib/ui/pages/product discovery/components/search_result_card.dart`:
    - Media is r16 on the inset fill, with a 1px `outlineVariant` edge over the photo.
    - The name and price are in the heading face at semibold; the unit and store line are muted.
    - The discount badge is `onErrorContainer` on `errorContainer`. `saleFill` and `Colors.white` are gone.
  - `lib/ui/pages/product discovery/components/store_results.dart`:
    - The logo is r12. The name is in the heading face.
    - The rating gets a star in `tertiary` in front of the average. Still no rank on Search.
  - `lib/ui/pages/product discovery/discovery_page.dart`:
    - Store dividers are `outlineVariant`. Spinners are plum.
    - Message titles are in the heading face at 17 semibold, with muted bodies.
    - Text actions are plum, r12. The desktop field radius is height/2, and the desktop heading is semibold.
- **Fixed:** none (presentation only).
- **Planned:** prototype items that were not built, and why:
  - The "Map placeholder: dots are not real positions" note is a prototype artefact; the live map is real.
  - The phone title is not visually hidden; the live screen shows "Near me", and the brief says to keep live elements.
  - The area `<select>`: live keeps its address sheet on native and no chooser on web (Geocoding API).
  - The From/To price inputs: live keeps its range slider.
  - The bordered desktop frame around the rail and map: live is full-bleed in the web shell.
  - The floating card's overlay shadow: flat cards, per the brief.
  - The Near me empty states' quiet actions, "Show everything nearby" (turns Open now off) and "Show all nearby" (clears the category). Live shows text only. These would be new controls with new strings and behaviour.
  - `StorefrontFrontage`'s no-photo fill (Near me thumbnails, Search logos) should take the `--cat-*` category tint. It is our file (`explore/components/storefront.dart`), but deferred: it is dirty, and the parallel discovery pass owns the Ranked area. For the lead to assign.
  - `product_card.dart` and `product_grid.dart` render Favourites only and were left alone.
- **Needs from the lead:**
  - No new strings: every label reuses an existing getter.
  - No token, route or shell change. Colours with no exact theme role: none. The pins use `AgoraTokens.accentSoft` for mint, because no scheme role holds mint in light (`secondary` there is #1E6B43).
- **Needs from other teams:** none.
- **Needs from the CTO:** none.
- **Files touched:** `lib/ui/pages/near_me_page.dart`, `lib/ui/pages/near_me/near_me_category_chips.dart`, `lib/ui/pages/near_me/near_me_no_location.dart`, `lib/ui/pages/near_me/near_me_pin.dart`, `lib/ui/pages/near_me/near_me_store_list.dart`, `lib/ui/pages/near_me/web/near_me_desktop_map_overlay.dart`, `lib/ui/pages/near_me/web/near_me_desktop_rail.dart`, `lib/ui/pages/product discovery/discovery_page.dart`, `lib/ui/pages/product discovery/components/discovery_filters.dart`, `lib/ui/pages/product discovery/components/search_filter_bar.dart`, `lib/ui/pages/product discovery/components/search_filter_rail.dart`, `lib/ui/pages/product discovery/components/search_header.dart`, `lib/ui/pages/product discovery/components/search_result_card.dart`, `lib/ui/pages/product discovery/components/store_results.dart`, `docs/engineering/teams/discovery.md`, `docs/engineering/reports/discovery.md`.
- **Verified:** `bash tool/team_verify.sh --team discovery <the 14 files>`:
  ```
  ok    every file is discovery's
  ok    14 Dart file(s) parse
  ok    invisible characters: 14/14 files add none
  ok    strings: 132 uses checked against 1921 AppLocalizations members, 0 missing
  ok    l10n: app_localizations.dart unchanged from HEAD
  ok    428  total
  PASS
  ```
  - A grep of the 14 files finds no `AgoraTokens.accent/accentOn/onAccent/ink*/hairline*/ruleOn/metaInkOn/supportInkOn/chipInkOn/controlSurfaceOn/raisedSurfaceOn/placeholderFillOn/qualifierInkOn/saleFill/tier*`, `Colors.white` or `Color(0x`. The one deliberate mint is the pin's `accentSoft`.
  - CRLF files (`discovery_filters.dart`, `search_filter_rail.dart`) were edited CRLF-preserving and have no mixed endings.
- **Not verified:**
  - `flutter analyze` was not run (brief), so type or const slips would only show there. Constructors and parameters were checked by reading.
  - Nothing was rendered. Overflow risk:
    - The sort chip now carries two 16px glyphs. On the phone it is bounded by `chipMax` and the label ellipsises. On desktop the label sits in a `Flexible` only when bounded (a `LayoutBuilder`), because the desktop header places it after a `Spacer`. No ancestor asks for intrinsic sizes (no `Intrinsic*` under `product discovery/`).
    - Near me chips gained a 16px check when pressed.
    - The 8f reason rows' icon grew from 18 to a 28 disc.

## 2026-11-22 — Redesign screens pass, part A (Discover home, Ranked, category tints)
- **Built:**
  - `lib/ui/pages/explore/home_page.dart` (new): `class HomePage extends ConsumerWidget`, `const HomePage({super.key, this.onOpenTab})`, `final void Function(String tabId)? onOpenTab;`. Phone below 900 is clamped to `mobileFrame.width`; desktop at 900 and up is a 1120-wide column. Sections, in order, all from real data:
    - The order banner appears only while `getUserOrders` has an active order (`OrdersPartition.active`, newest `placedAt` first). It shows the store name, the status the business set, and "See your order". One order opens `/UserOrders?orderId=<id>`, which the route already focuses; several open `/UserOrders`. No ETA and no tracking copy.
    - The tagline, the idea in one line, and "How a place is earned". The link calls ranking's `openEarned(context)` (`lib/ui/reviews/earned_page.dart`, untracked, built in this same pass). That opens `/earned`, which is not in `router.dart` yet. A search icon (phone only; the web shell's bar has the field) opens `/SearchScreen`.
    - Every category except 'All' is an equal tile (`CategoryChip(expand: true)`), from the same `discoverCategoryThemes` source and order as the Ranked chips. A tile calls `openCategoryPage(context, key)`. No counts are shown.
    - "Near you, open now":
      - Without a location signal it shows a prompt card whose button calls `DeliveryFeeNotifier.getCurrentLocation`, the same call Near me makes. A failure is worded by `nearMeLocationIssueText`.
      - With a location it uses `nearMeStoresProvider('All')`, then `filterNearMeOpenNow` at `DateTime.now()`. Only stores with a distance are kept, at most 5, nearest first. Each row shows the thumbnail, name, `nearMeRowMeta`, the structured-hours status line and the distance.
      - If nothing is open it shows `nearMeOpenNowEmpty`. It never relabels the nearest stores as open.
      - "View all" goes to the Near me tab.
    - "What you can do here" has three cards:
      - Compare goes to the Ranked tab, because Compare lives on a category page reached from the board.
      - "Order for delivery or pickup" opens `/UserOrders`. Checkout really records `delivery` or `in_store`.
      - Chat opens `/ChatList`.
  - Category tints, in `lib/ui/pages/explore/category_theme.dart` (handed over by the brief; additive only, no field added to the const class):
    - `Color? categoryTintFor(String? category, Brightness)` and `Color categoryTintOf(BuildContext, String?)`, plus `extension CategoryTint on CategoryTheme { Color? tintFor(Brightness) }`.
    - There are 14 light values (BRIEF Part 1) and 14 dark values (`tokens.css`), keyed like `_categoryThemes`, with a case-folded second try ('Shopping'). 'All' has no tint and falls back to `surfaceContainer`. Ink on a tint is `colorScheme.onSurface` (`--on-cat`).
    - They are used on the category page header, the chips, the home tiles and `StorefrontFrontage`'s no-photo fill. That fill is the item part B deferred to this pass.
  - `CategoryChip` (`components/category_pills.dart`), used by the phone strip, the desktop wrap and the home tiles:
    - Tint fill, category icon and name, 44 minimum height, no border.
    - Selected keeps its tint and adds a 2px `primary` edge and a check.
    - 'All' sits on the surface with an `outlineVariant` edge.
    - `categoryPillsRowHeight` is still the one height source for the sticky band.
  - `RankPlate`, `RankPill` and `heroRankPillLabel` (`components/storefront.dart`):
    - The plate is a surface box with primary digits.
    - The pill is a primary tint with primary text, reading "#1 in {category}". On the 'All' board it shows the tier word, because a place is per category.
- **Fixed:** none as bugs. The Ranked restyle (BRIEF Part 1d colour mapping) changed:
  - Both heroes, phone and desktop: navy band → white flat card with an `outlineVariant` edge; the accent 96/86 numeral → `RankPlate`; the gold tier chip → `RankPill`; the score is `primary` with a `tertiary` star; the confidence bar is an `outlineVariant` track with a `primary` fill.
  - The photo scrim is removed, because nothing is printed on the photo any more.
  - The desktop hero's stat tiles are themed, with bonuses in the success ink. It has exactly one filled primary button ("Open store"); Reviews is outlined.
  - Ladders, phone and desktop, sit in one flat bordered card of rows. Scores are `primary`. The desktop silver chip became `RankPill` ("#2 in {category}"). The phone count pill is the brand (mint) pill.
  - Movement colours (`HeroMovementLine`, the phone ladder, the category page's open dot) go through platform's `movementInk`. The dark-signage mint and pink measured about 1.9:1 on white.
  - Mastheads, phone and desktop: the live dot is mint ringed in `secondary`, the eyebrow is `primary`, and the phone action buttons are 44 with an `outlineVariant` edge.
  - Explainer, board message and skeletons: flat, `surfaceContainer` / `surfaceContainerLow`, with `outlineVariant`.
  - Phone filter sheet chips are `.ma-chip`: surface with an `outline` edge, or selected primary tint with a primary edge. The active-filter chip is a primary tint.
  - "Every store" grid cards are white (`surfaceContainerLow`) instead of the page colour. The favourite heart is `colorScheme.error` instead of `Colors.redAccent`.
  - Category page: the header uses `categoryTintOf` with an `outlineVariant` edge; row cards are white; the picked edge is 2px `primary`; the rank plate digits are `primary`; `CategoryPageLink` is a white card with a primary chevron.
  - All live data and behaviour are kept: board, ladder, explainer, the "Every store" grid on 'All', `CategoryPageLink` for one category, the sheet, desktop menus, See all, and the rail.
  - "How a store earns its place" appears once per composition: `_WhyRankExplainer` on the phone, the rail panel on the desktop. Each now ends in the board's one "How a place is earned" link (`openEarned(context)`, getter `homeHowEarnedLink`, shared with Discover). Rows open their stores; there is no per-row link.
- **Planned:**
  - Not built from the prototype:
    - The per-store "How it earned its place" link on the #1 hero (prototype `why()`). I left it out to keep one link per page; ranking's `openEarned(context, storeId:)` can serve it later.
    - The prototype's "From local businesses" strip and the owner card. Part 1c drops them, and the brief's list does not include them.
    - A horizontal near list. It is built vertical in one card, the safer layout for the 200% text rule.
    - The prototype's "rk-every" line under the board. The live `CategoryPageLink` carries the same job with existing strings.
  - **Navigation targets that need a tab switch** (via `onOpenTab`):
    - `'ranked'` for Compare, with fallback `push('/Ranked')`.
    - `'nearMe'` for "View all" in Near you, with fallback `push('/NearMe')`. A pushed `/NearMe` builds a second map.
    - Routes pushed directly: `/UserOrders` (with `?orderId=`), `/ChatList`, `/SearchScreen`, `/Category/<cat>`, and `/earned` through `openEarned`. `/UserOrders` and `/ChatList` are not public paths, so a signed-out visitor is sent to sign-in with a return path, as elsewhere. The order banner never shows signed out.
- **Needs from the lead:**
  - **Route `/earned`** (ranking's `EarnedPage`) must be in `router.dart`, ideally public like `/Ranked`, before this batch ships. Discover and both Ranked compositions push it. If ranking's `earned_page.dart` does not land in this batch, `home_page.dart`, `discover_page.dart` and `ranked_desktop_rail.dart` will not compile: drop their `openEarned` imports.
  - Add `HomePage` as the first tab of both shells (`navigation_bar.dart`, `tab.dart`). Pass `onOpenTab` mapping 'ranked', 'feed', 'nearMe' and 'account' to the shell's own tab ids, and add `lib/ui/pages/explore/home_page.dart` to `OWNERS` (it falls under `lib/ui/pages/explore/` → discovery already; the checker passes). Tab label: `navDiscover` below.
  - Strings, ready to paste:

    | getter | kind | en | ar | used at |
    |---|---|---|---|---|
    | `homeTagline` | get | Stay alive, stay local. | خلّيك عايش، خلّيك محلي. | home_page.dart `_Masthead` |
    | `homeIdeaLine` | get | Here, a business is seen because of what its customers say, not because it paid for ads. | هنا المكان بيبان باللي زباينه بيقولوه عنه، مش عشان دفع في إعلانات. | `_Masthead` |
    | `homeHowEarnedLink` | get | How a place is earned | المرتبة بتتكسب إزاي | `_Masthead` |
    | `homeNearTitle` | get | Near you, open now | جنبك وفاتح دلوقتي | `_NearOpenNow` |
    | `homeNearPromptTitle` | get | See what's open near you | شوف اللي فاتح جنبك | `_NearPrompt` |
    | `homeNearPromptBody` | get | Share your location to list the closest places that are open right now. | شارك موقعك عشان نوريك أقرب الأماكن الفاتحة دلوقتي. | `_NearPrompt` |
    | `homeDoTitle` | get | What you can do here | تقدر تعمل إيه هنا | `_WhatYouCanDo` |
    | `homeDoCompareTitle` | get | Compare two places | قارن بين مكانين | `_WhatYouCanDo` |
    | `homeDoCompareLine` | get | Pick a category, then put two places side by side. | اختار قسم، وحط مكانين جنب بعض. | `_WhatYouCanDo` |
    | `homeDoOrderTitle` | get | Order for delivery or pickup | اطلب توصيل أو استلم بنفسك | `_WhatYouCanDo` |
    | `homeDoOrderLine` | get | Order from one place and see the status it sets. | اطلب من مكان واحد وشوف الحالة اللي بيحددها. | `_WhatYouCanDo` |
    | `homeDoChatTitle` | get | Chat with a business | كلّم المكان | `_WhatYouCanDo` |
    | `homeDoChatLine` | get | Ask a business your question in a chat. | اسأل المكان اللي عايزه في شات. | `_WhatYouCanDo` |
    | `homeOrderBannerTitle` | get | Your order | طلبك | `_OrderBanner` |
    | `homeOrderBannerStatus` | (business, status) | {business}: {status} | {business}: {status} | `_OrderBanner` |
    | `homeOrderBannerCta` | get | See your order | شوف طلبك | `_OrderBanner` |
    | `homeOrderBannerCtaMany` | get | See your orders | شوف طلباتك | `_OrderBanner` |
    | `navDiscover` | get | Discover | اكتشف | the shells' new first tab (lead) |

  - Existing getters reused: `categories`, `viewAll`, `retry`, `rankedSearchTooltip`, `rankedGridErrorTitle`, `nearMeOpenNowEmpty`, `nearMeV2UseMyLocation`, `rankedRankHash`, `searchPromotedRankInCategory`, `rankedGoldTier`, `rankedSilverTier`. `categories` and `viewAll` are MSA in Arabic ("الفئات", "عرض الكل"); the prototype says "الأقسام" and "شوف الكل". The lead may retranslate them.
  - Colours with no role: none. Every new colour is a theme role, except the 28 tint constants, which are data in `category_theme.dart` (as the category colours already were).
- **Needs from other teams:**
  - platform → `lib/ui/pages/explore/category_theme.dart`: I edited it additively, as the brief handed it over. Platform owns it; please review.
  - platform → `lib/ui/pages/explore/web/ranked_desktop_kit.dart`:
    - `RankedPanel` still fills with `surfaceContainerHighest.withOpacity(..)` and `hairlineOn`. The redesign card is `surfaceContainerLow` with an `outlineVariant` edge. The desktop rail ("Moving now", "How a store earns its place") and the board message use it.
    - `RankedStatTile(onSignage: false)` fill: the same request.
    - `RankedTierChip` (gold/silver) is no longer used by discovery; merchant, pos and storefront may still use it.
  - storefront, feed → `StorefrontFrontage`'s no-photo fill is now the category tint with an `onSurface` icon. It is used by `store_profile_header.dart`, `store_profile_desktop*.dart`, `product_detail_*` and `feed_desktop_page.dart`. Look at those screens once rendered.
  - ranking → `lib/ui/reviews/earned_page.dart`: I depend on `void openEarned(BuildContext context, {String? storeId})` as it stands in the tree.
- **Needs from the CTO:** none.
- **Files touched:** `lib/ui/pages/explore/home_page.dart` (new), `lib/ui/pages/explore/category_theme.dart`, `lib/ui/pages/explore/category_page.dart`, `lib/ui/pages/explore/discover_page.dart`, `lib/ui/pages/explore/components/category_pills.dart`, `lib/ui/pages/explore/components/storefront.dart`, `lib/ui/pages/explore/components/rank_ladder.dart`, `lib/ui/pages/explore/components/ranked_board.dart`, `lib/ui/pages/explore/components/ranked_masthead.dart`, `lib/ui/pages/explore/components/stores_grid.dart`, `lib/ui/pages/explore/web/ranked_desktop_page.dart`, `lib/ui/pages/explore/web/ranked_desktop_hero.dart`, `lib/ui/pages/explore/web/ranked_desktop_ladder.dart`, `lib/ui/pages/explore/web/ranked_desktop_rail.dart`, `docs/engineering/teams/discovery.md`, `docs/engineering/reports/discovery.md`. The lead's uncommitted scrim edits in `storefront.dart` and `ranked_desktop_hero.dart` were superseded: those scrims are removed.
- **Verified:** `bash tool/team_verify.sh --team discovery <the 14 files>`:
  ```
  FAIL  lib/ui/pages/explore/category_theme.dart is not discovery's (fine only if the brief handed it over)   <- handed over by the brief
  ok    14 Dart file(s) parse
  ok    invisible characters: 14/14 files add none
  FAIL  missing string getter ... x17 (homeDoChatLine, homeDoChatTitle, homeDoCompareLine, homeDoCompareTitle, homeDoOrderLine, homeDoOrderTitle, homeDoTitle, homeHowEarnedLink, homeIdeaLine, homeNearPromptBody, homeNearPromptTitle, homeNearTitle, homeOrderBannerCta, homeOrderBannerCtaMany, homeOrderBannerStatus, homeOrderBannerTitle, homeTagline)   <- all requested above
  ok    strings: 179 uses checked against 1924 AppLocalizations members, 17 missing
  ok    l10n: keys en 1949 -> 1952, ar 1993 -> 1996; Arabic characters 39260 -> 39295 (+35); parity en-only 11 -> 11, ar-only 55 -> 55   <- the lead's own l10n edits, not mine
  ok    430  total
  ```
  - The 17 missing getters match the table row for row. `navDiscover` is for the shells and not used in my files.
  - A grep of the Ranked files finds no `AgoraTokens.accent/ink*/navy/hairlineStrong/tierGold/onAccent`, `RankedTierChip`, `Colors.redAccent` or `LinearGradient`.
  - CRLF files were edited CRLF-preserving (a Node script that normalises and restores).
- **Not verified:**
  - `flutter analyze` was not run (brief). Imports, named parameters and const use were checked by reading the callee files.
  - Nothing was rendered. Overflow risks:
    - The phone hero's plate (64 tall, hanging 28) and the band's new 40 top pad.
    - The 44-tall chips in the sticky band (the height is derived, so the band follows).
    - The desktop `_MetaLine` with two `Flexible`s inside the 220 name column.
    - The home desktop "What you can do" row uses `IntrinsicHeight` over three cards.

## 2026-11-22 — Redesign follow-up: category area filter, Near me empty actions, Discover feed strip
- **Built:**
  - **Area filter on the category page** (`lib/ui/pages/explore/category_page.dart`, BRIEF Part 1 "Filters: Open now, area"). The area is `stores.city`, which reaches the page through `browsingStoresProvider` rows (`StoreModel.toMap` carries `city`). The board's "Fashion · maadi" line is ranking's `storePlace` (city, else address). The address fallback is deliberately not used here, because it would offer one area per store. `_areasOf` groups on `foldForSearch(city)` (case, whitespace, and Arabic hamza, ta marbuta and alef maqsura variants). Each chip shows the stores' commonest spelling (ties go to the first seen) and chips are ordered by store count. The section, "All areas" plus one chip per area, appears only when 2 or more areas exist. It combines with Open now and the sort. The choice is re-resolved against the areas present on every build, so a stale choice reads as "all" and never empties the list. Reset clears it. On the phone the chips scroll sideways; in the desktop side column they wrap. Each row's meta line now ends with the store's city, so the filter can be read off the rows. Sub-type chips are not built (pending a CTO decision). The direction contract is updated.
  - **Near me empty-state actions** (`NearMeEmptyMessage` in `lib/ui/pages/near_me/near_me_store_list.dart`, used by the phone `_buildLocated` in `lib/ui/pages/near_me_page.dart` and the desktop `_RailStatus` in `lib/ui/pages/near_me/web/near_me_desktop_rail.dart`). The order follows the prototype:
    1. A name search that found nothing keeps its text and gets no action.
    2. With Open now on, the existing `nearMeOpenNowEmpty` line plus "Show everything nearby", which turns Open now off. This applies even when a category chip is also on, as in the prototype.
    3. With a category chip on, "No {category} near you yet." plus "Show all nearby", which clears the chip.
    4. Otherwise, the generic line.

    The actions are quiet `TextButton`s with a 44 minimum, so no filled button is added. The desktop rail already held `activeCategory`, `onOpenNowChanged` and `onSelectCategory`, so `near_me_desktop_layout.dart` did not change. Today a category can empty the list only together with a name search or Open now, because the chips are built from the stores present.
  - **Discover "From local businesses" strip** (`_FeedStrip` / `_FeedCard` in `lib/ui/pages/explore/home_page.dart`), placed between the categories and "Near you, open now", following BRIEF's declutter order:
    - **Data:** it reads feed's `feedPostsProvider(FeedTab.forYou).valueOrNull?.posts`, read only, without calling `loadMore`. This is the same notifier instance the Feed tab uses.
    - **Layout:** 6 cards on the phone, in a horizontal list. 4 on desktop, side by side with no sideways scroller, because a mouse wheel cannot reach one.
    - **Card:** the first photo, decoded at the box through `StorefrontFrontage`, or the category tint. A video post with no photo gets a play mark with a semantic label. Below it, the store name and two caption lines. No like count and no rank chip.
    - **Tap:** opens the store (`openStorefront` with the store id, else the user id), as feed's "See what it offers" does. There is no per-post route.
    - **See all:** `onOpenTab('feed')`. It is hidden when `onOpenTab` is null, because the router has no feed route to fall back to.
    - **Empty, loading or failed:** the strip draws nothing, and its trailing gap goes with it.
    - **Card height:** derived from the reader's text scale, with the caption `Flexible`.
- **Fixed:** none
- **Planned:** none. The compare table could gain an area row if the CTO wants it (not built, not asked).
- **Needs from the lead:**
  | getter | kind | en | ar | used at |
  |---|---|---|---|---|
  | `categoryPageArea` | get | Area | المنطقة | `category_page.dart` `_Filters` (section label) |
  | `categoryPageAllAreas` | get | All areas | كل المناطق | `category_page.dart` `_Filters` (first area chip) |
  | `nearMeOpenNowEmptyShowAll` | get | Show everything nearby | وريني كل اللي جنبي | `near_me_store_list.dart` `NearMeEmptyMessage` |
  | `nearMeCategoryEmpty` | `(category)` | No {category} near you yet. | لسه مفيش {category} جنبك. | `near_me_store_list.dart` `NearMeEmptyMessage` (`category` = `localizedCategoryTitle`) |
  | `nearMeCategoryEmptyShowAll` | get | Show all nearby | وريني كل اللي جنبي | `near_me_store_list.dart` `NearMeEmptyMessage` |
  | `homeFeedTitle` | get | From local businesses | من الأماكن المحلية | `home_page.dart` `_FeedStrip` |
  | `homeFeedVideo` | get | Video | فيديو | `home_page.dart` `_FeedCard` (semantic label of the play mark) |

  The wording comes from the prototype's `shared/copy.js` and `screens/near-me.html` (`common.area`, `common.allAreas`, `nm.openEmptyOff`, `nm.catEmpty`, `nm.catEmptyAll`, `discover.feedTitle`, `feed.video`). Shells: "See all" on the strip needs `HomePage(onOpenTab: ...)` to accept `'feed'`. The doc comment already lists it, and `tab.dart` / `navigation_bar.dart` have a `'feed'` case.
- **Needs from other teams:** feed → `providers/feed_providers.dart`: I read `feedPostsProvider(FeedTab.forYou)` and `FeedPostsState.posts` as they stand. Tell me if their shape changes.
- **Needs from the CTO:** none. The sub-type chips are still waiting on the CTO decision already pending.
- **Files touched:** `lib/ui/pages/explore/category_page.dart`, `lib/ui/pages/explore/home_page.dart`, `lib/ui/pages/near_me_page.dart`, `lib/ui/pages/near_me/near_me_store_list.dart`, `lib/ui/pages/near_me/web/near_me_desktop_rail.dart`, `docs/engineering/teams/discovery.md`, `docs/engineering/reports/discovery.md`
- **Verified:** `bash tool/team_verify.sh --team discovery <the 5 Dart files + the map + this report>`:
  ```
  ok    every file is discovery's
  ok    5 Dart file(s) parse
  ok    invisible characters: 7/7 files add none
  FAIL  missing string getter x7: categoryPageAllAreas, categoryPageArea, homeFeedTitle, homeFeedVideo, nearMeCategoryEmpty, nearMeCategoryEmptyShowAll, nearMeOpenNowEmptyShowAll   <- requested above
  ok    strings: 102 uses checked against 1994 AppLocalizations members, 7 missing
  ok    l10n: app_localizations.dart unchanged from HEAD
  ok    437  total
  ```
  - `dart format --output=none` on the five files: the only drift left in `near_me_page.dart` and `near_me_store_list.dart` was already there before this pass, and my one drifted line is fixed.
  - Every edited constructor (`_Filters`, `_CategoryStore`, `_RailStatus`) has one call site, which I updated. The strip reads `valueOrNull`: flutter_riverpod is 2.x, where `.value` rethrows on an error.
  - Two locals left unused by the edits are removed (`colorScheme` in `_buildLocated`, `l10n` in `_RailStatus`).
  - Named parameters were checked against `openStorefront`, `StorefrontFrontage`, `CommerceFallbacks.storeName`, `feedPostsProvider` and `foldForSearch` by reading them.
- **Not verified:**
  - `flutter analyze` was not run (brief), and nothing was rendered.
  - Overflow risks: the strip card's derived height under large text scales, and long city labels (capped at 200 px).
  - Cost: Discover is the shell's first tab, so watching `feedPostsProvider(FeedTab.forYou)` there now fetches the 50-post For you first page at app start, where before Feed fetched it only on its first visit. It is the same instance, so opening Feed later costs nothing more.
  - The area chips have not been seen against real `stores.city` values, which may mix English and Arabic spellings. Folding merges letter variants, not translations, so "Maadi" and "المعادي" stay two areas.

## 2026-11-22 — Store sub-type chips on the category page
- **Built:** sub-type chips in `lib/ui/pages/explore/category_page.dart` (CTO-approved; backend report 2026-11-22, Needs from other teams item 4).
  - **Chips:** backend's `subTypesFor(category)` from `lib/config/store_sub_types.dart`, labelled `subTypeLabel(t, l10n.deviceLanguage)`, after an "All" chip, under a "Type" label. The section sits above Area, as in the prototype.
  - **When it shows:** only when the category has sub-types and at least one `browsingStoresProvider(category)` row carries a non-empty `sub_type`. On an unmigrated database no row has the column, so no dead filter appears.
  - **Filtering:**
    - The client compares `row['sub_type']` (trimmed) with the chosen id. Stores with no sub-type appear only under All.
    - It combines with Open now, area and the sort. Reset clears it.
    - The choice is re-resolved against the offered list on every build, so a vanished id reads as All.
  - **Layout:** the phone scrolls sideways and the desktop column wraps, through a `_ChipRun` now shared with the area chips.
  - **Rows:** each row's meta line also names its sub-type, when `subTypeById` knows the id.
  - **Header comment:** the direction contract is updated.
- **Fixed:** none
- **Planned:** none
- **Needs from the lead:**
  | getter | kind | en | ar | used at |
  |---|---|---|---|---|
  | `categoryPageType` | get | Type | النوع | `category_page.dart` `_Filters` (section label) |
  | `categoryPageAllTypes` | get | All | الكل | `category_page.dart` `_Filters` (first sub-type chip) |

  The wording is the prototype's `ct.type` / `ct.typeAll`. I did not reuse an existing "All": `productManagerAll` and `posMenuCategoryAll` belong to merchant and pos screens, and borrowing them would tie this chip to their wording.
- **Needs from other teams:**
  - storefront → `lib/Models/store.dart`: `fromMap` must read `sub_type` and `toMap` must emit it (in progress per the lead). Until then rows never carry it and the section stays hidden.
  - backend → `lib/config/store_sub_types.dart`: I depend on `subTypesFor`, `subTypeLabel`, `subTypeById` and `StoreSubType.id` as they stand.
- **Needs from the CTO:** apply `20261122_store_sub_type.sql` when ready. The chips appear only after that and after owners pick sub-types.
- **Files touched:** `lib/ui/pages/explore/category_page.dart`, `docs/engineering/teams/discovery.md`, `docs/engineering/reports/discovery.md`
- **Verified:** `bash tool/team_verify.sh --team discovery lib/ui/pages/explore/category_page.dart`:
  ```
  ok    every file is discovery's
  ok    1 Dart file(s) parse
  ok    invisible characters: 1/1 files add none
  FAIL  missing string getter `categoryPageAllTypes`, used at lib/ui/pages/explore/category_page.dart:604   <- requested above
  FAIL  missing string getter `categoryPageType`, used at lib/ui/pages/explore/category_page.dart:656   <- requested above
  ok    strings: 51 uses checked against 2031 AppLocalizations members, 2 missing
  ok    l10n: keys en 2022 -> 2063, ar 2066 -> 2107; Arabic characters 40594 -> 41333 (+739); parity en-only 11 -> 11, ar-only 55 -> 55   <- the lead's l10n edits, not mine
  ok    437  total
  ```
  - `dart format --output=show` shows no changes for the file.
  - `_CategoryStore` (now requires `subType`) and `_Filters` (three new arguments) each have one call site, and I updated both.
- **Not verified:** `flutter analyze` (brief) and rendering. The chip labels have not been seen with real sub-type data, because no row carries `sub_type` yet.

## 2026-11-22 — Discover becomes "what's new locally"; Compare made complete (shared picks, Compare page)
- **Built:**
  - **Discover** (`lib/ui/pages/explore/home_page.dart`), with no rank or score on the page. Kept: the order banner, the masthead and search, "From local businesses" and "Near you, open now". Changed and added below. Each list section draws nothing, gap included, while it loads, after a failure, or when empty:
    - `_CategoryRow`: the category grid is now one chip row. It scrolls sideways on the phone. On desktop it wraps, because a mouse wheel cannot scroll a horizontal list (a deliberate change from the spec).
    - `_NewStores` "New on Agora": `StoreRepository.getNewStores(limit: 8)`, active stores newest by `created_at`, with photo or category mark, name, category · city, and "Joined {when}".
    - `_JustReviewed`: a direct `reviews` read (anon can read it: `reviews_select_all USING (true)`) of the 24 newest reviews that have a `comment`, keeping 6 whose store is active. Each shows stars, two lines of text, the store and the time. The reviewer's first name comes from the review's metadata, else `public_profiles.name`; `users` is never read. With no view, the review shows no name.
    - `_FreshProducts`: `ProductRepository.getDiscoveryProducts(sort: 'newest', limit: 40)`, keeping products with a photo from active stores. The photo goes through `StorefrontFrontage` (decoded at its box), the price is `formatWholePrice` + `egp` in Western LTR digits, and a tap calls `openSearchProduct` (Search's route). **DELIVERY products only**, because that is what the repository method returns.
    - `_RecentlyViewedStrip`: `recentlyViewedProvider`.
    - `_TryRow`: "Surprise me" (`pickSurpriseStore`) picks a random active store from `getNewStores(limit: 300)`. It picks a store open now by structured hours when any is, else one with unknown hours, and a known-closed store only when nothing else exists. It never repeats the last pick, and shows a snackbar when there is none or the read fails. Beside it, one Compare card opens `/compare`. "What you can do here" (Compare/Order/Chat) is gone.
    - The shared `CompareTray` sits under the scroll body.
  - **Shared compare picks**: `lib/providers/compare_provider.dart`, `compareSelectionProvider`.
    - Store ids only, up to 3, from any category, kept in SharedPreferences `agora_compare_ids`.
    - `toggle` / `add` / `remove` / `clear`. A 4th pick returns `CompareToggleResult.full` and is refused, never swapped in.
    - A slow first read merges with picks made in the meantime.
  - `lib/ui/pages/explore/compare_widgets.dart`:
    - `toggleCompare`: on a 4th pick it shows a snackbar with a Compare action.
    - `CompareToggleButton(storeId:, storeName:, color:)`: 44 px, with a tooltip.
    - `CompareTray`: "N picked · Clear · Compare". It draws nothing when empty. Compare is enabled from 1 pick, because the page can add more.
  - `lib/ui/pages/explore/compare_page.dart` `ComparePage({storeIds})`:
    - Ids from `?ids=` are shown and edited locally and never overwrite the shopper's picks. A note says so.
    - Per column: photo or monogram, name, area. Rows:
      - category
      - rank "#n in {category}" from `rankingStreamProvider(normalizeDiscoverCategory(first category))`
      - score
      - rating and review count (ranking row, else `stores.rating`/`review_count`)
      - hours (structured, else `working_hours` verbatim, else "Hours not listed")
      - distance (only with a location, else "Location is off")
      - service (`product_type`, else `resolveProductType`)
      - products: count of active `products` rows, "N+" at 1000
      - price range
      - area
      - Open store / Chat (`openStoreChat`) / Remove
    - Ticks only where better is a fact, and none on a tie:
      - higher rating, when every place has reviews
      - nearer, when all have a distance
      - open against closed, when all have structured hours
      - higher rank, only on the same board
      - score is never ticked
    - Layout: on the phone a pinned 92-px label column, with places scrolling sideways at 160 px. Row heights are fixed from the text scaler so the label column stays level with the values. On desktop, one table.
    - Empty state and an "Add a place" section (shown while there are fewer than 3 places): a debounced folded name search (`searchStores`, server `imatch`) and the recently viewed stores, each with an add toggle. Copy link on web.
  - `lib/ui/pages/explore/recently_viewed.dart`:
    - `RecentlyViewedStore` keeps id, profile id, name, photo and first category.
    - `recentlyViewedProvider` keeps 8 in SharedPreferences `agora_recently_viewed`, newest first, as JSON lines.
    - `recordStoreViewed(WidgetRef, StoreModel)` writes in a microtask, so it is safe from `build`. A repeat of the store already first writes nothing.
    - `firstCategoryOf`.
  - `discover_providers.dart` gained `discoverNewStoresProvider`, `discoverRecentReviewsProvider` (+ `DiscoverReview`), `discoverFreshProductsProvider` (+ `DiscoverProduct`), `pickSurpriseStore`, `compareStoresProvider`, `compareStoreProductsProvider` (+ `CompareProductStats`), `compareStoreSearchProvider`.
  - `category_page.dart` now uses the shared picks:
    - Each row carries a `CompareToggleButton`, and its picked border reads the provider.
    - `CompareTray` sits under the page, outside the store query.
    - `_picked`, `_togglePick`, `_compareMax`, `_CompareTray`, `_CompareTable` and `_showCompare` are deleted.
    - Filters, sort and sub-types are unchanged.
- **Fixed:** why Compare "was not working". Traced in code:
  1. **Discover's Compare card was a dead end.** It called `onOpenTab('ranked')`. Ranked opens on whatever category is selected, by default All. On All, Ranked shows `DiscoverStoresGrid`, which has no compare control at all. The only path was: pick a category pill, scroll to `CategoryPageLink`, open the category page, then find an unlabelled `compare_arrows` icon on a row. The card's own line ("Pick a category, then put two places side by side") described a flow the screen it opened did not offer.
  2. **Picks were page-local `State` (`_picked`)**, lost on leaving the page. Only stores of one category could be compared, and nothing else in the app could add one.
  3. **The Compare button stayed disabled until exactly 2 were picked** (`onCompare: picked.length == _compareMax ? … : null`), so one pick showed a dead button.
  4. **The tray was built inside `storesAsync.when(data:)`**, so it disappeared, picks hidden, during a reload or an error.
  5. **The table's hours row was labelled "Open now"** (`nearMeOpenNowChip`) but showed the full hours sentence or the free text.

  All five are gone with the shared provider, tray and page.
- **Planned:** after the CTO sees it rendered, consider an "N new this week" count for New on Agora. Proposed, needs CTO approval. Nothing else.
- **Needs from the lead:**
  - **Route:** `GoRoute(path: '/compare', name: 'Compare')` building `ComparePage(storeIds: state.uri.queryParameters['ids']?.split(','))` (import `package:myagoraz/ui/pages/explore/compare_page.dart`). Code calls `context.push('/compare')`.
  - **Add `path == '/compare'` to `isPublicAppPath`**, or a signed-out shared link bounces to sign-in. Chat still sends signed-out readers to sign-in itself.
  - **Store page (storefront's file), the toggle:** `CompareToggleButton(storeId: store.id, storeName: store.businessName)` from `package:myagoraz/ui/pages/explore/compare_widgets.dart`. Optionally add `const CompareTray()` under the page body in a `Column`.
  - **Store page, the visit:** `recordStoreViewed(ref, store)` from `package:myagoraz/ui/pages/explore/recently_viewed.dart`, where `ref` is a `WidgetRef` and `store` a loaded `StoreModel`. It is safe to call in `build` or after load: it writes in a microtask and skips a repeat.
  - **OWNERS:** I added `lib/providers/compare_provider.dart discovery` (my row only). The new files under `lib/ui/pages/explore/` are covered by the directory row.
  - **Strings:** 40 keys / 36 getters in `C:\Users\User\AppData\Local\Temp\claude\1b8d3a718b29d9c4\489b9782-704b-48d0-acce-07eec3a84345\scratchpad\l10n-keys-discover.json`. There is one plural, `compareTrayPicked(int count, String formattedCount)` through `_countPhrase`, with keys `compareTrayPickedOne/Two/Few/Many/Other` in both maps.
    - Now unused, not deleted: `homeDoTitle`, `homeDoCompareTitle/Line`, `homeDoOrderTitle/Line`, `homeDoChatTitle/Line`, `categoryPageCompareMax/Two/OneMore/Clear/Remove/Store/Title/Note`.

    | getter | kind | en | ar | used at |
    |---|---|---|---|---|
    | discoverNewTitle | get | New on Agora | جديد على أجورا | home_page.dart |
    | discoverJoined | (when: String) | Joined {when} | انضم {when} | home_page.dart |
    | discoverReviewsTitle | get | Just reviewed | مراجعات جديدة | home_page.dart |
    | discoverReviewStars | (stars: int) | Rated {stars} out of 5 | تقييم {stars} من 5 | home_page.dart |
    | discoverFreshTitle | get | Fresh in stores | جديد في المحلات | home_page.dart |
    | discoverRecentTitle | get | Recently viewed | شفتهم مؤخرًا | home_page.dart, compare_page.dart |
    | discoverSurpriseTitle | get | Surprise me | فاجئني | home_page.dart |
    | discoverSurpriseLine | get | Open a random place, preferring one that is open now. | افتح مكان عشوائي، ويفضّل يكون فاتح دلوقتي. | home_page.dart |
    | discoverSurpriseNone | get | There are no places to show yet. | لسه مفيش أماكن نعرضها. | home_page.dart |
    | discoverSurpriseFailed | get | Couldn't pick a place. Check your connection and try again. | مقدرناش نختار مكان. اتأكد من النت وجرب تاني. | home_page.dart |
    | compareTitle | get | Compare | قارن | compare_page.dart / compare_widgets.dart |
    | compareOpen | get | Compare | قارن | compare_page.dart / compare_widgets.dart |
    | compareClear | get | Clear | امسح | compare_page.dart / compare_widgets.dart |
    | compareEntryTitle | get | Compare places | قارن بين الأماكن | home_page.dart |
    | compareEntryLine | get | Put up to 3 places side by side: rating, hours, distance and prices. | حط لحد 3 أماكن جنب بعض: التقييم والمواعيد والمسافة والأسعار. | home_page.dart |
    | compareFullNote | get | You can compare up to 3 places. Remove one to add another. | تقدر تقارن لحد 3 أماكن بس. شيل واحد عشان تضيف غيره. | compare_page.dart / compare_widgets.dart |
    | compareAddStore | (name: String) | Add {name} to the comparison | ضيف {name} للمقارنة | compare_page.dart / compare_widgets.dart |
    | compareRemoveStore | (name: String) | Remove {name} from the comparison | شيل {name} من المقارنة | compare_page.dart / compare_widgets.dart |
    | compareTrayPickMore | get | Pick one more to compare | اختار كمان واحد للمقارنة | compare_page.dart / compare_widgets.dart |
    | compareEmptyTitle | get | Pick places to compare | اختار أماكن تقارن بينها | compare_page.dart / compare_widgets.dart |
    | compareEmptyBody | get | Add up to 3 places from any category: tap the compare mark on a category page or a store page, or search below. | ضيف لحد 3 أماكن من أي قسم: دوس على علامة المقارنة في صفحة القسم أو صفحة المكان، أو دوّر تحت. | compare_page.dart / compare_widgets.dart |
    | compareLoadFailed | get | Couldn't load these places. Check your connection and try again. | مقدرناش نحمّل الأماكن دي. اتأكد من النت وجرب تاني. | compare_page.dart / compare_widgets.dart |
    | compareSharedNote | get | These places came from a shared link. Your own picks are unchanged. | الأماكن دي جاية من لينك متشارك. اختياراتك زي ما هي. | compare_page.dart / compare_widgets.dart |
    | compareHonestNote | get | A tick marks a value only where it is a plain fact: more stars when every place has reviews, nearer, open now, or a higher rank on the same board. Nothing else is judged. | العلامة بتظهر بس لما الأفضل حقيقة واضحة: تقييم أعلى لما كل الأماكن ليها مراجعات، أقرب، فاتح دلوقتي، أو مرتبة أعلى في نفس الترتيب. غير كده مش بنحكم. | compare_page.dart / compare_widgets.dart |
    | compareAddTitle | get | Add a place | ضيف مكان | compare_page.dart / compare_widgets.dart |
    | compareSearchHint | get | Search places by name | دوّر على مكان بالاسم | compare_page.dart / compare_widgets.dart |
    | compareSearchNoMatch | get | No place matches that name. | مفيش مكان بالاسم ده. | compare_page.dart / compare_widgets.dart |
    | compareRankIn | (rank: String, category: String) | #{rank} in {category} | المرتبة {rank} في {category} | compare_page.dart / compare_widgets.dart |
    | compareRowHours | get | Hours | المواعيد | compare_page.dart / compare_widgets.dart |
    | compareRowService | get | Service | الخدمة | compare_page.dart / compare_widgets.dart |
    | compareRowProducts | get | Products | المنتجات | compare_page.dart / compare_widgets.dart |
    | compareRowPrices | get | Prices | الأسعار | compare_page.dart / compare_widgets.dart |
    | compareBetterHere | get | Better on this row | الأفضل في الصف ده | compare_page.dart / compare_widgets.dart |
    | compareOpenStore | get | Open store | افتح المكان | compare_page.dart / compare_widgets.dart |
    | compareChat | get | Chat | راسلهم | compare_page.dart / compare_widgets.dart |
    | compareTrayPicked | plural (count, formattedCount) | One: 1 picked; Two: {count} picked; Few: {count} picked; Many: {count} picked; Other: {count} picked | One: مكان واحد متختار; Two: مكانين متختارين; Few: {count} أماكن متختارة; Many: {count} مكان متختار; Other: {count} مكان متختار | compare_widgets.dart CompareTray |
- **Needs from other teams:**
  - **storefront → the store page** (`profile_view.dart` or wherever the `StoreModel` is loaded): the two calls above. The lead offered to place them.
  - **storefront → `ProductRepository`, optional:** a `getNewestProducts` that includes IN_STORE products would let "Fresh in stores" show them. Today it reuses `getDiscoveryProducts`, which is DELIVERY only.
  - **storefront → `browsingStoresProvider` source, open (map known issue 7):** `searchStores('')` is uncapped by `is_active` and limited to 200, so a category page can still miss stores.
- **Needs from the CTO:** none. No migration: every read is on existing columns. `public_profiles` is optional, and without it reviews show no name.
- **Files touched:**
  - `lib/ui/pages/explore/home_page.dart`
  - `lib/ui/pages/explore/category_page.dart`
  - `lib/ui/pages/explore/discover_providers.dart`
  - `lib/ui/pages/explore/compare_page.dart` (new)
  - `lib/ui/pages/explore/compare_widgets.dart` (new)
  - `lib/ui/pages/explore/recently_viewed.dart` (new)
  - `lib/providers/compare_provider.dart` (new)
  - `docs/engineering/OWNERS` (one discovery row)
  - `docs/engineering/teams/discovery.md`
  - `docs/engineering/reports/discovery.md`
- **Verified:** `bash tool/team_verify.sh --team discovery` on the 7 Dart files. The only FAILs are the 36 getters requested above, which match the list. The l10n line reflects another batch's uncommitted edits to `app_localizations.dart`, which I did not touch:
  ```
  == 7 file(s) for discovery
  == lane
    ok    every file is discovery's
  == parse
    ok    7 Dart file(s) parse
  == strings and invisible characters
    ok    invisible characters: 7/7 files add none
    FAIL  missing string getter `compareAddStore`, used at lib/ui/pages/explore/compare_page.dart:1192, lib/ui/pages/explore/compare_widgets.dart:75
    FAIL  missing string getter `compareAddTitle`, used at lib/ui/pages/explore/compare_page.dart:1019
    FAIL  missing string getter `compareBetterHere`, used at lib/ui/pages/explore/compare_page.dart:722
    FAIL  missing string getter `compareChat`, used at lib/ui/pages/explore/compare_page.dart:818
    FAIL  missing string getter `compareClear`, used at lib/ui/pages/explore/compare_page.dart:248, lib/ui/pages/explore/compare_widgets.dart:155
    FAIL  missing string getter `compareEmptyBody`, used at lib/ui/pages/explore/compare_page.dart:168
    FAIL  missing string getter `compareEmptyTitle`, used at lib/ui/pages/explore/compare_page.dart:167
    FAIL  missing string getter `compareEntryLine`, used at lib/ui/pages/explore/home_page.dart:1735
    FAIL  missing string getter `compareEntryTitle`, used at lib/ui/pages/explore/home_page.dart:1734
    FAIL  missing string getter `compareFullNote`, used at lib/ui/pages/explore/compare_page.dart:102, lib/ui/pages/explore/compare_widgets.dart:33
    FAIL  missing string getter `compareHonestNote`, used at lib/ui/pages/explore/compare_page.dart:193
    FAIL  missing string getter `compareLoadFailed`, used at lib/ui/pages/explore/compare_page.dart:160, lib/ui/pages/explore/compare_page.dart:975
    FAIL  missing string getter `compareOpen`, used at lib/ui/pages/explore/compare_widgets.dart:36, lib/ui/pages/explore/compare_widgets.dart:163
    FAIL  missing string getter `compareOpenStore`, used at lib/ui/pages/explore/compare_page.dart:803
    FAIL  missing string getter `compareRankIn`, used at lib/ui/pages/explore/compare_page.dart:461
    FAIL  missing string getter `compareRemoveStore`, used at lib/ui/pages/explore/compare_page.dart:1191, lib/ui/pages/explore/compare_widgets.dart:74
    FAIL  missing string getter `compareRowHours`, used at lib/ui/pages/explore/compare_page.dart:510
    FAIL  missing string getter `compareRowPrices`, used at lib/ui/pages/explore/compare_page.dart:557
    FAIL  missing string getter `compareRowProducts`, used at lib/ui/pages/explore/compare_page.dart:552
    FAIL  missing string getter `compareRowService`, used at lib/ui/pages/explore/compare_page.dart:540
    FAIL  missing string getter `compareSearchHint`, used at lib/ui/pages/explore/compare_page.dart:1030
    FAIL  missing string getter `compareSearchNoMatch`, used at lib/ui/pages/explore/compare_page.dart:986
    FAIL  missing string getter `compareSharedNote`, used at lib/ui/pages/explore/compare_page.dart:183
    FAIL  missing string getter `compareTitle`, used at lib/ui/pages/explore/compare_page.dart:236
    FAIL  missing string getter `compareTrayPickMore`, used at lib/ui/pages/explore/compare_widgets.dart:134
    FAIL  missing string getter `compareTrayPicked`, used at lib/ui/pages/explore/compare_widgets.dart:134, lib/ui/pages/explore/compare_widgets.dart:135
    FAIL  missing string getter `discoverFreshTitle`, used at lib/ui/pages/explore/home_page.dart:1454
    FAIL  missing string getter `discoverJoined`, used at lib/ui/pages/explore/home_page.dart:1283
    FAIL  missing string getter `discoverNewTitle`, used at lib/ui/pages/explore/home_page.dart:1233
    FAIL  missing string getter `discoverRecentTitle`, used at lib/ui/pages/explore/home_page.dart:1569, lib/ui/pages/explore/compare_page.dart:1049
    FAIL  missing string getter `discoverReviewStars`, used at lib/ui/pages/explore/home_page.dart:1374
    FAIL  missing string getter `discoverReviewsTitle`, used at lib/ui/pages/explore/home_page.dart:1335
    FAIL  missing string getter `discoverSurpriseFailed`, used at lib/ui/pages/explore/home_page.dart:1701
    FAIL  missing string getter `discoverSurpriseLine`, used at lib/ui/pages/explore/home_page.dart:1718
    FAIL  missing string getter `discoverSurpriseNone`, used at lib/ui/pages/explore/home_page.dart:1701
    FAIL  missing string getter `discoverSurpriseTitle`, used at lib/ui/pages/explore/home_page.dart:1717
    ok    strings: 122 uses checked against 2077 AppLocalizations members, 36 missing
    ok    l10n: keys en 2069 -> 2109, ar 2113 -> 2153; Arabic characters 41497 -> 42523 (+1026); parity en-only 11 -> 11, ar-only 55 -> 55
  == owners
    ok    441  total
  FAIL
  ```
  `dart format --output=none` parses all 7. `check_team_ownership.sh discovery` lists the new files.
- **Not verified:**
  - `flutter analyze` (brief), so type errors are possible.
  - Rendering: the phone pinned-column heights are arithmetic only, and the strip card heights too.
  - The live shape of `reviews.metadata` names, and whether `public_profiles` exists on the live database.
  - That `.neq('comment', '')` plus `.not('store_id','is',null)` returns what is expected live.
  - Copy link on web with path URLs.
