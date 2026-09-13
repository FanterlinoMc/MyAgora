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
