# Team `discovery` - Ranked, Search, Near me
> Agent `eng-discovery` | report `docs/engineering/reports/discovery.md` | files: `bash tool/check_team_ownership.sh discovery` (43 files, 16,768 lines)
> Last verified against the code: 2026-09-15 at commit `c18e4010` for the filter paths (Search sheet and rail, Ranked pills, sort and service, Near me chips); the rest was last verified 2026-09-13 at commit `b77120a8`. The tree was dirty: 13 lane files modified (search_text, ranked_formatting, stores_grid, ranked_desktop_rail, near_me_category_chips/_data/_no_location/_store_list, near_me desktop map_overlay/rail, discovery_filters, product_card, search_providers) and `lib/helpers/search_pattern.dart` is UNTRACKED (never committed). Line numbers below are the working tree. The checker exits 0 and reports no problems.

> **Ownership changes 2026-09-14** (lead's OWNERS review; the file count above predates them, run the checker for today's):
> - **Lost to platform:** `lib/ui/pages/explore/category_theme.dart` and `lib/ui/pages/explore/web/ranked_desktop_kit.dart`. Five or more teams import them. Rows about them below are kept as reference.
> - **Deferred until the code is split:** the platform half of `components/storefront.dart`; the formula helpers in `ranked_formatting.dart` (to ranking); `product_card.dart` and `product_grid.dart` (to accounts, once `searchGridColumns` is split out).

> **Fix pass 2026-09-14** (details in `reports/discovery.md`; the body below predates it, and line numbers may have shifted):
> - Changed: the Ranked board has its own `rankedCategoryProvider` (`discover_providers.dart`); no discovery file reads the POS `selectedCategoryProvider` any more. The phone filter sheet builds chips from `searchCategoryFacetsProvider` (raw values, localised labels) instead of streaming `products`. Both boards have a Retry error state (`rankedBoardUnavailableBody`). Ranking's boards now match categories in Dart, so category boards may include alias and case variants.
> - Fixed: grid favourite button label and target; English fallback store name; empty `owner_id` dead tap; price labels' pinned RTL; the address sheet's `||`. Platform edited `search_providers.dart` this pass (products-error branch, facet price bound).

> **Fix pass 2026-09-15** (navigation/feedback audit, details in `reports/discovery.md`):
> - Fixed: `handleAddToCart` (`product_grid.dart`) could double-write on a fast double tap — the async `isProductInCart` check left a gap where two taps both saw "not in cart" before either wrote. A module-level pending-id guard closes it. Its snackbars now call `clearSnackBars()` first ("shown once"), and the post-add action now reads `l10n.cart` (it opens `/CartPage`; it was labelled `l10n.checkout`, naming a screen it doesn't open).
> - Fixed: `openStorefront` (`storefront.dart`) and `DiscoverStoresGrid`'s own `_openStore` (`stores_grid.dart`) went from a silent no-op to `l10n.storeUnavailable` when a row's id is empty — the "empty `owner_id` dead tap" line above turns out to have covered only one of the two copies.
> - Verified, no change needed: the phone back arrow on `/SearchScreen` with nothing to pop goes home (`discovery_page.dart`'s `_QueryRow`, already unconditional); tapping a search result or board entry opens the right product/store page; back from a product or store page returns to Search with query, segment, filters and scroll position intact (`CustomTransitionPage` keeps `DiscoveryPage` mounted underneath the pushed route, so its `StateProvider`s, its `ScrollPosition` and even the `autoDispose` providers it is still watching all survive); storefront's own back arrows (`detail_page.dart`, `product_detail_media.dart`, `product_detail_desktop.dart`) all check `canPop()` before falling back to `go('/')`, so none of them destroy the Search route.
> - Known issues #1 and #6 below were stale (both already fixed in the 2026-09-14 pass); corrected in place. #2 (price ceiling hides everything over 5000 EGP) and #3 (a failed product query renders as "nothing matched") are unfixed and cross into platform/storefront; see `reports/discovery.md` → Needs from other teams.

> **Fix pass 2026-09-15, second pass** (matching storefront's `db98380b` product-page fixes; details in `reports/discovery.md`):
> - Fixed in `handleAddToCart` (`product_grid.dart`): signed-out now pushes `signInLocation(from: GoRouterState.of(context).uri.toString())` (the current route) instead of `context.go('/SignInPage')`, which discarded the underlying route from the stack with no way back. `handleAddToCart` is reached only through `SearchProductGrid`, which today is built only by accounts' `favorite.dart` (`/FavoritePage`) — Search's own grid is `search_result_card.dart`'s `SearchResultsGrid`, a separate component with no cart action. `/FavoritePage` is neither a public path nor an auth-bypass link, so a cold, signed-out visit is redirected away before this dialog can ever show; the branch fires only if the session drops while the page is already mounted. The fix is correct for that case and for whichever caller adds a cart action to `SearchProductGrid`/`DiscoveryProductCard` next (Search itself does not, today). Every refusal is now worded from the RPC's own result code (`addToCartSafe`, not the throwing `addToCart` wrapper) through a `_cartFailureMessage` mirroring storefront's in `product_detail_actions.dart` — same five codes, same reused strings — instead of the one generic `searchAddToCartFailed` every refusal showed before. A throw from `isProductInCart` is now caught and reported with `searchAddToCartFailed`; it used to escape uncaught, since `run()` is fired and forgotten, not awaited by its caller. The double-tap guard and the typed `authState.when<Future<void>>` from the first pass are unchanged.
> - Found, not fixed (brief said keep the write identical to what was there): `addToCartSafe` is called with `quantity: (doc['quantity'] as num?)?.toInt() ?? 1` — `doc['quantity']` is the product's stock/listing quantity from `ProductModel.toMap`, not "1 unit added by this tap". Storefront's `addProductToCart` passes a literal `quantity: 1`. This was already the behaviour of the `addToCart` wrapper this replaces (same `doc['quantity']`), so it is not a regression, but it means a Favourites add can put the product's whole stock count in the cart, and a second tap adds it again (the RPC's `quantity + EXCLUDED.quantity`), which can now surface as our new `out_of_stock` wording where it used to be the generic failure or a silent over-add. Flagged under Needs from other teams.
> **Filter audit 2026-09-15** (every filter control traced, table in `reports/discovery.md`):
> - Fixed: the "Every store" grid's Newest sort rendered the same list as Rating. `StoreModel.toMap` is the write map and carries no `created_at`, so `browsingStoresProvider` now builds its rows with `_browsingRow` (adds `created_at`). Its category match now folds aliases through `_categoryKey` (`normalizeDiscoverCategory`, the board's rule), so the grid no longer drops alias-spelled stores the board lists. The grid's service filter folds `-` and spaces to `_` before comparing `IN_STORE`/`DELIVERY`.
> - Fixed: the phone Ranked sheet (`_showDiscoveryControls`) now says that sort and service act on "Every store", not the board (`rankedSheetScopeNote`, requested from the lead).
> - Fixed (Search): the phone sheet's price slider commits on release (`_PriceRangeControl`), like the rail. The city chip's tick is case-blind.
> - Fixed (Search): the price filter cannot act on the Stores half (a store has no price), so it is hidden there. `searchPriceFilterApplies(segment)` in `search_providers.dart` drives the phone sheet, the rail's `_PriceSection`, `searchFiltersSetProvider` (price not counted on Stores) and `clearSearchFilters` (leaves the hidden price alone). The stored range applies again on Products. Residual: the Stores half's product-sourced entries and counts, and the rail's facet counts, still reflect the stored price.
> - Fixed (Near me): `nearMeCategoryKey` (`near_me_data.dart`) folds aliases and case for chip de-duplication, filtering, `_presentCategory` and the chip's selected state.
> - Known issues #2, #3, #4 are closed at HEAD `c18e4010` (see below).
>
> - Confirmed, no change needed: the *discovery* half of known issue #3 (products error never reaching Search's offline state) was already correct at HEAD `db98380b` — `discovery_page.dart:181`'s `failed` flag already ORs `productsAsync.hasError`, `search_providers.dart` already propagates an `AsyncError` from `discoveryProductsStreamProvider` rather than swallowing it, and the `view.failed` branch (`discovery_page.dart:343-352`) already offers `_retry`, which invalidates `getStores` and `discoveryProductsStreamProvider`. The other half — `discoveryProductsStreamProvider` itself (platform's `streams_providers.dart`) turning its own query error into an empty page — is platform's file and was seen mid-edit (dirty, uncommitted) during this pass; not re-verified after it lands. See known issue #3 below, left Open pending that commit.

## Mission
The shopper's way in: the live Ranked board (1a phone / 3a desktop), Search that shows goods, not rank (9a, with 3b's desktop composition), and Near me organised by distance (9b located / 8f no location, 4e desktop). We also own Arabic search folding: client-side in `search_text.dart`, server-side as a PostgREST `imatch` pattern in `search_pattern.dart`. We do not own the ranking formula or stream (`ranking`), the repositories we query (`storefront`), or the location store (`commerce`).

## Entry points
| Way in | File | Phone (< 900) | Desktop (>= 900) |
|---|---|---|---|
| Phone shell tab 0 "Ranked" (`navigation_bar.dart:62`), web shell tab `ranked` (`tab.dart:96`, opened first `tab.dart:81`), route `/Ranked` (`router.dart:815-825`) | `explore/discover_page.dart` `DiscoverPage` | `RankedMasthead`, pinned `CategoryPills`, `_ActiveControlsRow`, `RankedBoard` (hero `RankedHeroStorefront` + `RankLadder`), `_WhyRankExplainer`, [flag-off `MonthlyMoversSection`], `DiscoverStoresGrid`; controls in a bottom sheet (`_showDiscoveryControls`) | `AgoraTokens.isWeb(context)` -> `web/ranked_desktop_page.dart` `RankedDesktopPage`: `_DesktopMasthead` with `_BoardControls` menus, wrapped `_DesktopCategoryPills`, `_BoardColumn` (`RankedDesktopHero` + `RankedDesktopLadder`) beside `RankedDesktopRail` (split only when spine >= 1004, `:86`), then `DiscoverStoresGrid(horizontalPadding: 0, scopeNote)` |
| Phone shell tab 2 "Near me" (`navigation_bar.dart:64`), web shell tab `nearMe` (`tab.dart:98`), route `/NearMe` (`router.dart:800-810`) | `near_me_page.dart` `NearMePage` | No location: title, `NearMePermissionCard`, `NearMeRankedFallback` (8f). Located: `_LocatedHeader`, optional `_SearchField`, `_MapFrame` band 150 or `_ShowMapButton`, `NearMeFilterChips`, `NearMeShopSliver`; "Full map" replaces the list (9b) | `LayoutBuilder` `constraints.maxWidth >= webBreakpoint` (`:379`) -> `near_me/web/near_me_desktop_layout.dart`: `NearMeDesktopRail` (452) + map with `NearMeMapControls` and `NearMeFloatingCard` |
| Masthead search icon (`discover_page.dart:97`), route `/SearchScreen` (`router.dart:836-845`), web shell tab `search` via the bar's field (`tab.dart:99`) | `search_page.dart` `SearchScreen` (thin wrapper) -> `product discovery/discovery_page.dart` `DiscoveryPage` | `_QueryRow` (back + `SearchQueryField`), `SearchSegments`, `_MetaRow` (`SearchResultCount`, `SearchSortChip`, `SearchFilterButton`), `SearchResultsGrid` of `SearchResultCard` or `StoreResultRow` list | `AgoraTokens.isWeb(context)` (`:187`) -> `_desktop`: `SearchFilterRail` (264) + `_DesktopHeader` + grid with `searchGridColumns(width)` columns |

Store taps go to `profile_direct` (`/p/:userId`, keyed on `stores.owner_id`, `router.dart:984`) via `openStorefront` (`storefront.dart:34-40`). Product taps go to `/DetailPage` through the legacy `cacheState` notifier (`search_result_card.dart:23-35`). The desktop hero's Reviews button uses `storeReviews` (`ranked_desktop_hero.dart:375-378`).

## Map of the code
### Ranked (1a / 3a)
- `explore/discover_page.dart` (532) - phone page, filter sheet, `_WhyRankExplainer` (1b's idea, watches the same ranking family member), sticky pill header.
- `explore/components/ranked_masthead.dart` (179) - eyebrow, "Ranked in {city}" (city = most common among ranked stores, `boardCity`), search and filter icons.
- `explore/components/category_pills.dart` (114) - text pills from `discoverCategoryThemes`; writes `selectedCategoryProvider` (the POS one, see traps); `categoryPillsBandHeight` sizes the sticky header.
- `explore/components/ranked_board.dart` (168) - one watch of `rankingStreamProvider(category)` feeds hero and ladder; skeleton and message states.
- `explore/components/storefront.dart` (574) - `openStorefront`, `StorefrontFrontage` (photo or category mark, decoded at the box), `StoreLogoMark`, `RankedHeroStorefront` (96/900 plate, navy band, confidence bar), `HeroMovementLine`.
- `explore/components/rank_ladder.dart` (391) - `RankLadder`, "Top N" pill capped at 10, `_LadderRow` (rating bar, trust line, in-session delta).
- `explore/components/ranked_formatting.dart` (137) - `rankConfidence` (mirrors the formula's log10 term), `latinInt`, `latinScore`, `localeInt`, `localeDistance`, `primaryCategory`, `storePlace`, `storeDistanceKm`, `storeMetaLine`, `boardCity`.
- `explore/components/stores_grid.dart` (856) - `DiscoverStoresGrid` "Every store": `browsingStoresProvider` rows joined to the ranking by store id, service filter + sort (`_prepareStores`, `_compareStores`), `_DiscoveryStoreCard` with favourite toggle, `_RatingLine` (board's rating, not score).
- `explore/components/monthly_movers_section.dart` (359) - month-over-month strip; imported but never built while `AppConfig.showMonthlyRankMovement` is false (`app_config.dart:63`).
- `explore/category_theme.dart` (341) - `CategoryTheme` table, `discoverCategoryOrder`, `categoryThemeProvider`, `normalizeDiscoverCategory` (aliases), `localizedCategoryTitle` (display only).
- `explore/discover_providers.dart` (90) - sort/service enums and providers, `browsingStoresProvider`; two unused providers.
- `explore/web/ranked_desktop_page.dart` (586) - 3a page, `_BoardControls` (`PopupMenuButton`s), `sortOptionLabel`, `serviceFilterLabel` (also used by the phone grid).
- `explore/web/ranked_desktop_hero.dart` (459) - horizontal hero >= 560 wide, `_ScoreTerms` tiles with `helpfulnessBoostOf` / `freshnessBoostOf` (re-derived caps 0.3 / 0.2), Reviews + Open store.
- `explore/web/ranked_desktop_ladder.dart` (398) - 9 chasers then in-place "See all N"; silver chip for ranks 2-3.
- `explore/web/ranked_desktop_rail.dart` (481) - "Moving now" (window = last update), "How a store earns its place", flag-off monthly panel.
- `explore/web/ranked_desktop_kit.dart` (234) - `movementInk`, `bonusTerm`, `RankedPanel`, `RankedStatTile`, `RankedTierChip` (imported by merchant, pos and storefront).
- Dead: `explore/components/top_ranks_section.dart`, `explore/components/rank_movement_badge.dart`, `explore/discover_top_ranks_provider.dart` (see Dead code).

### Search (9a / 3b)
- `search_page.dart` (25) - `SearchScreen` wrapper for the route.
- `product discovery/discovery_page.dart` (818) - both compositions, `_SearchView` (counts, loading, failed), result slivers, state messages, debounce 400 ms, `_retry`.
- `product discovery/search_providers.dart` (435) - `SearchSegment`, `SearchOrder`, `setSearchOrder`, filter helpers, `_storeMatches` (stores half, folded, alphabetical), product ordering, facets.
- `product discovery/components/search_header.dart` (301) - `SearchQueryField`, `SearchResultCount` ("{n} items", LTR-isolated digits), `SearchSegments`, `searchCountLabel`.
- `product discovery/components/search_filter_bar.dart` (373) - `kSearchHitTarget` 44, `openSearchFilters` (phone sheet), `openSearchSortOptions` (sheet on phone, menu on desktop), `SearchSortChip`, `SearchFilterButton` (dot when filtered).
- `product discovery/components/discovery_filters.dart` (444) - phone filter panel: categories from the products stream, price `RangeSlider`, cities.
- `product discovery/components/search_filter_rail.dart` (602) - desktop rail: price (commits on release), category facets with counts, service note, city radios.
- `product discovery/components/search_result_card.dart` (390) - `openSearchProduct`, `SearchResultCard` (186 media, discount badge only from `original_price`, "{store} | {city}"), skeleton, `SearchResultsGrid` (rows of `Expanded`, not a `SliverGrid`).
- `product discovery/components/store_results.dart` (159) - `StoreResultRow` (logo, category + city, "N matching products" or "matched by name", `stores.rating` when reviews back it).
- `product discovery/components/product_grid.dart` (358) - `searchGridColumns` (used by Search), `SearchProductGrid` and `handleAddToCart` (used only by Favourites). `handleAddToCart`'s sign-in push and refusal wording now match storefront's `product_detail_actions.dart` (2026-09-15, second pass): `signInLocation(from: GoRouterState.of(context).uri.toString())`, and `_cartFailureMessage` for the RPC's result code.
- `product discovery/components/product_card.dart` (628) - `DiscoveryProductCard` (used only by Favourites via `SearchProductGrid`; carries `StoreRankChip`, wishlist, add-to-cart).

### Near me (9b / 8f / 4e)
- `near_me_page.dart` (1249) - the one `GoogleMap`, `_MapSlot` handling, camera placement, pin scheduling, located/no-location/full-map compositions, `_LocatedHeader`, `_MapFrame`, `_MapPill`, stripe placeholder.
- `near_me/near_me_controller.dart` (92) - `NearMeState` (search, selection, local category chip, band collapsed, full map), `nearMeProvider`.
- `near_me/near_me_data.dart` (348) - `NearMeStore`, `nearMeStoresProvider` (ranking + browsing join), sort by distance, folded name filter, category helpers, directions URI (no origin), distance parts, row meta, hours line, area label, shop count.
- `near_me/near_me_no_location.dart` (741) - `nearMeCanTypeAddress` (false on web), `nearMeLocationIssueText`, `NearMePermissionCard`, `NearMeRankedFallback` (top 5 of `rankingStreamProvider('All')`), `showNearMeAddressSheet` (typed address into `DeliveryFeeNotifier`).
- `near_me/near_me_store_list.dart` (363) - `nearMeHitTarget` 44, `nearMeTextScale`, `openNearMeDirections`, `NearMeShopSliver`, `NearMeShopRow`, `NearMeDistance`, `NearMeGoButton`.
- `near_me/near_me_category_chips.dart` (168) - "Nearest" + categories present; counts and wrap on desktop.
- `near_me/near_me_pin.dart` (159) - painted dot pins, cache keyed by primary + brightness.
- `near_me/web/near_me_desktop_layout.dart` (184), `near_me_desktop_rail.dart` (519), `near_me_desktop_map_overlay.dart` (293) - 4e rail, `_RailCard` (same content as `NearMeShopRow`, second implementation), map controls, floating card.

### Helpers
- `helpers/search_text.dart` (81) - `foldForSearch`, `searchMatches`, `latinDigits`. Pure Dart.
- `helpers/search_pattern.dart` (106, untracked) - `foldedMatchOrFilter`, `foldedMatchPattern`. Pure Dart.
- `helpers/near_me_service.dart` (49) - dead.

## Providers
### Ours
| Name | Type | Source | Watched by |
|---|---|---|---|
| `selectedDiscoverCategoryProvider` | `Provider<String>` | `normalizeDiscoverCategory(selectedCategoryProvider)` (`discover_providers.dart:29`) | `DiscoverPage`, `RankedDesktopPage`, `DiscoverStoresGrid`, `MonthlyMoversSection` |
| `discoverSortOptionProvider` | `StateProvider<DiscoverSortOption>` = popularity | local | grid, phone sheet, `_BoardControls` |
| `discoverServiceFilterProvider` | `StateProvider<DiscoverServiceFilter>` = all | local | `DiscoverPage`, grid, phone sheet, `_BoardControls` |
| `discoverOpenNowFilterProvider` | `StateProvider<bool>` | local | nobody (kept unwired on purpose) |
| `getTopRanksByCategoryProvider` | `StreamProvider.family` (not autoDispose) | `top_ranks` realtime | nobody |
| `browsingStoresProvider` | `FutureProvider.family<List<Map>, String?>` (NOT autoDispose) | `storeRepository.searchStores('')`, category filtered in Dart | `DiscoverStoresGrid(category)`, `nearMeStoresProvider('All')` |
| `categoryThemeProvider` | `Provider.family<CategoryTheme, String?>` | const table | `StorefrontFrontage`; storefront `store_profile_header.dart:230`, `store_profile_desktop_card.dart:177` |
| `nearMeProvider` | `StateNotifierProvider<NearMeController, NearMeState>` (not autoDispose) | local | `NearMePage` |
| `nearMeStoresProvider` | `Provider.autoDispose.family<AsyncValue<List<NearMeStore>>, String>` | `rankingStreamProvider` + `browsingStoresProvider` + `deliveryFeeNotifierProvider` | `NearMePage('All')` |
| `searchSegmentProvider` | `StateProvider.autoDispose<SearchSegment>` = products | local | `DiscoveryPage`, `SearchSegments` |
| `searchOrderProvider` | `StateProvider.autoDispose<SearchOrder>` = cheapest | written by `setSearchOrder` | `effectiveSearchOrderProvider`, `DiscoveryPage` listener |
| `searchHasLocationProvider` | `Provider.autoDispose<bool>` | delivery notifier lat/lng | options, effective order, `DiscoveryPage` listener |
| `searchOrderOptionsProvider` | `Provider.autoDispose<List<SearchOrder>>` | Closest only with location | `SearchSortChip`, `openSearchSortOptions` |
| `effectiveSearchOrderProvider` | `Provider.autoDispose<SearchOrder>` | Closest falls back to cheapest | `SearchSortChip`, `searchProductResultsProvider` |
| `searchFiltersSetProvider` | `Provider.autoDispose<bool>` | price != 0-5000, category/city != All | `DiscoveryPage`, `SearchFilterButton`, `SearchFilterRail` |
| `_searchProductRowsProvider` (private) | `Provider.autoDispose<AsyncValue<List<Map>>>` | `discoveryProductsStreamProvider` items (`search_providers.dart:217`) | `searchStoreResultsProvider`, `searchProductResultsProvider` (the shared source for both halves) |
| `searchStoreResultsProvider` | `Provider.autoDispose<AsyncValue<List<SearchStoreResult>>>` | `getStores` + product rows + query/category/city | `DiscoveryPage` |
| `searchProductResultsProvider` | `Provider.autoDispose<AsyncValue<List<Map>>>` | `discoveryProductsStreamProvider` ordered in Dart (Closest adds `getStores` + delivery) | `DiscoveryPage` |
| `searchProductsTruncatedProvider` | `Provider.autoDispose<bool>` | page hit 200 | `DiscoveryPage` |
| `searchCategoryFacetsProvider` | `FutureProvider.autoDispose<SearchCategoryFacets>` | second `getDiscoveryProducts` with category All | rail `_CategorySection` |

### Consumed from other teams
- ranking: `rankingStreamProvider` family + `RankedStoreWithMovement` (`realtime_ranking_providers.dart:17,129`) in board, rail, grid, Near me join and fallback, explainer; `monthlyMoversProvider` + `MonthlyMover` (`monthly_movers_provider.dart:82`, flag-gated); `StoreRankChip` (`store_rank_chip.dart:20`, product_card only).
- platform (`helpers/streams_providers.dart`): `discoverySearchQueryProvider:924`, `discoveryCategoryProvider:925`, `discoveryPriceRangeProvider:926`, `discoveryLocationProvider:928`, `discoverySortProvider:929`, `kDiscoveryProductLimit:942` (200), `enrichDiscoveryProducts:973`, `discoveryProductsStreamProvider:1004`, `getProducts:1090`, `getStores:1092`, `allStoresLocationsProvider:1097`, `authStateStraem`; `AppConfig.showMonthlyRankMovement`.
- pos: `selectedCategoryProvider` (`systems/providers.dart:45`, `StateProvider<String?>`, null) - the Ranked board's category.
- commerce: `deliveryFeeNotifierProvider` (`change_notifiiers.dart:226`, an alias of `deliveryFeeProvider`, `delivery_fee.dart:330`), `DeliveryLocationIssue`, `calculateDistanceKm` (`delivery_fee.dart:311`), `cacheState`, `cartNotifer`, cart providers; `commerce_ui.dart`: `AdaptiveRemoteImage`, `EmptyStateWidget`, `CommerceFallbacks`.
- accounts: `unifiedFavoritesProvider`, `isStoreFavoritedProvider`, `isStoreFavoritePendingProvider`, `isProductFavorited*`.

## Data
| Read or write | Where it runs | Called from |
|---|---|---|
| `top_ranks` realtime (`ranking_repository.dart:15-30`, `.eq('category')` unless All), `stores` batch, per-store `reviews` (up to 24/16 stores per emission, `realtime_ranking_providers.dart:461-466`) | ranking's `rankingStreamProvider` | board, ladder, rail, grid join, Near me join + fallback |
| `stores` select, no filter, `limit 200` (`store_repository.dart:292-307`) | `browsingStoresProvider` | "Every store" grid, Near me list |
| `stores` realtime, uncapped, no filter (`streams_providers.dart:1092`) | `getStores` | Search stores half, Closest sort, facets, city lists |
| `products` select: `product_type=DELIVERY`, `is_active`, `or=(name.imatch."..",description.imatch."..")`, `eq category`, `gte/lte price`, order, `limit 200` (`product_repository.dart:91-165`) | `discoveryProductsStreamProvider`, `searchCategoryFacetsProvider` | Search grid, rail facets |
| `products` realtime, whole table (`streams_providers.dart`, `getProducts`) | `getProducts` | no discovery file since the phone sheet moved to `searchCategoryFacetsProvider` |
| `cart` add / exists (`cartRepository`) | `handleAddToCart` (`product_grid.dart:134`) | Favourites only |
| favourites toggle | `unifiedFavoritesProvider` | grid card, `DiscoveryProductCard` |
| device location, reverse geocode, typed-address geocode | `DeliveryFeeNotifier.getCurrentLocation` / `setCustomerAddressBySearch` | `near_me_page.dart:179-194`, `near_me_no_location.dart:616-628` |
| Google Maps directions URL, no origin (`near_me_data.dart:273-279`) | `url_launcher` | Go button, Directions |
No direct SQL table access or RPC in live discovery code. The only direct `.from()` calls are in the dead `getTopRanksByCategoryProvider` (`discover_providers.dart:46`) and the dead Firestore file.

## Contracts
### We depend on
- `rankingStreamProvider(category)`: the category string goes verbatim into `.eq('category', ...)`, except 'All'. Emissions are rank-ordered, and `rankDelta` is relative to the previous emission of the same session.
- `StoreModel.toMap` keys `id, owner_id, business_name, category (= categories), working_hours, photo_url, rating, review_count, product_type` (`Models/store.dart:56-71`), which `stores_grid._prepareStores` reads.
- `getDiscoveryProducts` always limits to active DELIVERY products and matches category exactly (`product_repository.dart:107,118`).
- `DeliveryFeeNotifier`: `customerLat == 0 && customerLng == 0` means no signal. `customerAddressAr` is the displayed area line, and null means no area.
- `profile_direct` takes `userId` = `stores.owner_id`. `/DetailPage` reads `cacheState` collection/doc ids.
- The shells: `IndexedStack` + visited set + `TickerMode(enabled: selected)` (`navigation_bar.dart:92-106`, `tab.dart:125-140`). Near me relies on `TickerMode.of`.
### Others depend on us   (changing these needs a note in the report)
- Shells and router: `DiscoverPage`, `NearMePage`, `DiscoveryPage` (`navigation_bar.dart:8-9`, `tab.dart:15-17`), `SearchScreen` (`router.dart:51`). Each page carries its own Scaffold and reads nothing from the shell.
- `category_theme.dart` (`localizedCategoryTitle`, `discoverCategoryOrder`, `categoryThemeProvider`): merchant `dashboard_desktop_nav.dart:31`, `dashboard_header.dart:25`, `product_type.dart:55`, `product.dart:70`, `edit_product_fileds.dart:71`, `add_business_from.dart:103`, `drop_down.dart:11`; accounts `user_profile_form.dart:63`; storefront `store_profile_desktop_card.dart:45`, `store_stat_tiles.dart:20`, `store_profile_header.dart:23`, `store_profile_data.dart:19`; feed `feed_desktop_page.dart:16`.
- `ranked_desktop_kit.dart`: merchant `dashboard_desktop_kpis.dart:30`, `dashboard_desktop_climb.dart:33`; pos `analytics_dashboard.dart:130`; storefront `store_profile_desktop_card.dart:49`.
- `storefront.dart` (`StorefrontFrontage`, `StoreLogoMark`, `openStorefront`): storefront `product_detail_standing.dart:29`, `product_detail_media.dart:22`, `store_profile_desktop_card.dart:48`, `store_profile_desktop.dart:50`, `store_profile_header.dart:24`; feed `feed_desktop_page.dart:17`.
- `ranked_formatting.dart`: ranking `write_review_sheet.dart:17`, `store_reviews_desktop.dart:45`, `store_reviews_overview.dart:29`, `review_item.dart:35`; storefront `store_profile_desktop_card.dart:46`.
- `search_text.dart`: merchant `edit_product_fileds.dart:65`, commerce `orders_data.dart:22`. `search_pattern.dart`: storefront `product_repository.dart:3`, `store_repository.dart:4`.
- `product_grid.dart` / `product_card.dart`: accounts `favorite.dart:88,260,263`.

## Rules and traps
- **Fold both sides, in both places.** Client folding is `search_text.dart:18-49`: lower-case, 10 letter folds (`:62-73`), marks and tatweel dropped, Arabic-Indic digits made Western. The server pattern (`search_pattern.dart:45-77`) expands each folded letter back into a class of its variants (`:95-106`). The two maps must stay mirror images. Code points are written as integers on purpose (`search_text.dart:10-11`).
- **Quote every `or=()` value.** Use `'$column.imatch."$pattern"'` (`search_pattern.dart:34`). Every non-alphanumeric ASCII character becomes `.`, so `"` and `\` can never reach the quoted value. The pattern stops after 32 folded characters (`:26,:56`), so longer queries match on their prefix.
- **Category: display localised, compare raw.** Use `localizedCategoryTitle` for text only (`category_theme.dart:82-84`). Selection and filtering use the stored spelling (`category_pills.dart:90-92`, `near_me_category_chips.dart:63-68`, `search_filter_rail.dart:332-347`).
- **The Ranked category is the POS provider.** `discover_providers.dart:5`, `category_pills.dart:8` and `ranked_desktop_page.dart:43` import `systems/providers.dart` (`:45`, `String?`, null). A second, unrelated `selectedCategoryProvider` (`String`, 'All') sits at `streams_providers.dart:1100`, and merchant forms already `hide` one of them (`product_type.dart:43`, `add_business_from.dart:76`). Importing the wrong one silently splits the state.
- **Import depth.** `discover_providers.dart:4-5` climbs four levels from `lib/ui/pages/explore/`, one too many. It works only because package URIs clamp at the package root: a Dart probe resolved it to `package:myagoraz/systems/providers.dart`, while as a `file:` URI it points outside `lib`.
- **`dir="ltr"` stays** (`web/index.html:12`). The Near me map is a platform view (`near_me_page.dart:767`), and RTL on the document double-shifts it.
- **A paused tab holds no map.** `!TickerMode.of(context)` gives `_MapSlot.none` (`near_me_page.dart:384-394`). A slot change drops the controller and restarts the 10 s wait (`:293-308`). Never dispose the controller by hand; it crashes the web plugin (`:84-88`). The band takes no gestures (`:781-786`), `webCameraControlEnabled: false` (`:780`), and the pills sit 30 px up to keep Google's logo and attribution visible (`:1031-1034`).
- **900 breakpoint, two tests.** `DiscoverPage:51` and `DiscoveryPage:187` use `AgoraTokens.isWeb(context)`. `NearMePage:379` uses its own constraints. The 3a split has a second gate at spine >= 1004 (`ranked_desktop_page.dart:86`), and the Search column count comes from width (`product_grid.dart:45-51`).
- **Photos decoded at their box.** `StorefrontFrontage` and `StoreLogoMark` use `coverDecodeWidth` + `remoteImageWebRender` (`storefront.dart:81-95,137-154`). Search cards use `AdaptiveRemoteImage`, which does the same. `monthly_movers_section.dart:350` is a bare `Image.network` (hidden by the flag).
- **Digits.** Plates, scores and prices stay Western (`latinInt`/`latinScore`, `ranked_formatting.dart:41-44`), and prose counts use `localeInt`. `SearchResultCount` splits its sentence on a private-use marker (U+E000) and wraps the number in LRI/PDI isolates (U+2066, U+2069) (`search_header.dart:183,198`). In the source these are written as backslash-u escapes, not raw characters (the scan confirmed it). An edit that turns them into raw characters breaks the invisible-character rule, and an agent's own edit can do exactly that.
- **Arrows.** `arrow_back` mirrors by itself (`discovery_page.dart:728-731`). Vertical movement arrows never mirror. The Go button's `directions` icon does not mirror, so it is flipped by hand (`near_me_store_list.dart:335-344`).
- **Location signal** is `customerLat != 0 && customerLng != 0` (`near_me_page.dart:334`, `discover_page.dart:59`, `stores_grid.dart:57`). Store coordinates of (0,0) count as absent (`near_me_data.dart:62-67`).
- **Ledger.** No monthly movers while the flag is off (`discover_page.dart:134`, `ranked_desktop_rail.dart:60`). Movement is in-session only: "last update", never "last hour" or "today" (`ranked_desktop_rail.dart:10-16`, `storefront.dart:488-494`). Hours are shown verbatim, never parsed (`near_me_data.dart:69-75`). No ETA, and the delivery-fee reason must not drift toward tracking (`near_me_no_location.dart:137-139`).
- **Deliberate spec departures, do not "fix".**
  - Search: no rank, tier, score or promoted store (`search_providers.dart:1-9`, `store_results.dart:13-16`); cheapest first by default (`:52-53`); discount badge only from `original_price` (`search_result_card.dart:95-105`); `{area}` = store city (`:107-117`); the SERVICE radios are a sentence, because products are DELIVERY-only (`search_filter_rail.dart:380-402`).
  - Near me: no "Open now" chip (`near_me_category_chips.dart:11-17`); eyebrow "RANKED" not "in Cairo", and the fallback shows the average rating from `rankingStreamProvider('All')` (`near_me_no_location.dart:301-316,538-540`); "Same location, used everywhere" (`:146-154`); typed address hidden on web (`:28`).
  - Ranked: "Top N" not "Top 10" (`rank_ladder.dart:21-24`).
- **`DiscoveryProductCard` shows `StoreRankChip`** (`product_card.dart:308`). That is correct: the card now renders only Favourites, not Search.
- **Grid vs board.** Sort and service controls act only on "Every store". The board is never re-sorted (`discover_page.dart:141-155`, `ranked_desktop_page.dart:158-170`).
- **Order in two places.** `setSearchOrder` writes the chip state and the repository token (`search_providers.dart:63-66`); `DiscoveryPage` syncs both on open (`discovery_page.dart:120-125`).

## Dead code
Test used: grep every `.dart` file in the repo for the basename (import, export or part) and for the public symbols. The only hits were in comments inside other dead files and `monthly_movers_section.dart:242`.
- `lib/helpers/near_me_service.dart` - `NearMeService`, no importers.
- `lib/ui/pages/explore/components/rank_movement_badge.dart` - self-declared unused.
- `lib/ui/pages/explore/components/top_ranks_section.dart` - 1,761 lines of the old Top-10, hard-coded English.
- `lib/ui/pages/explore/discover_top_ranks_provider.dart` - Firestore `top_ranks`, self-declared dead.
- Dead symbols in live files: `getTopRanksByCategoryProvider` (`discover_providers.dart:42-66`), `discoverOpenNowFilterProvider` (`:40`, kept on purpose), `_DiscoveryLogo.rank` (`stores_grid.dart:682`).
- Not dead: `monthly_movers_section.dart` (imported, flag-gated); `product_card.dart` / `product_grid.dart` (Favourites).

## Known issues
1. **Fixed (2026-09-14 pass, confirmed 2026-09-15).** Ranked no longer reads the POS `selectedCategoryProvider`: `discover_providers.dart` now declares its own `rankedCategoryProvider` (`StateProvider<String?>`, written only by the board's own pills), and `selectedDiscoverCategoryProvider` normalizes that instead. Verified in code: no discovery file imports `systems/providers.dart` any more.
2. **Fixed, confirmed at `c18e4010`.** `discoveryMaxPriceFor` (`streams_providers.dart`) sends no real upper bound when the slider's end sits at 5000. Both `discoveryProductsStreamProvider` and `searchCategoryFacetsProvider` use it.
3. **Fixed, confirmed at `c18e4010`.** `discoveryProductsStreamProvider` rethrows instead of returning `DiscoveryProducts.empty`, so a failed product query reaches `discovery_page.dart`'s `failed` state and its Retry.
4. **Fixed.** The phone sheet builds its category chips from `searchCategoryFacetsProvider`: raw stored values, labels through `localizedCategoryTitle`, no title-casing.
5. **risk - server-side Arabic folding is uncommitted.** `search_pattern.dart` is untracked, and the importing repository edits are uncommitted storefront files. HEAD `b77120a8` (the last deploy) still uses `ilike` (`product_repository.dart:110,180`, `store_repository.dart:300` at HEAD). CLAUDE.md describes it as done. Open.
6. **Fixed, confirmed 2026-09-15.** `getRankingStream(...).listen` now has an `onError` that calls `controller.addError` (ranking's `realtime_ranking_providers.dart:496-501`), and both boards' error branches invalidate `rankingStreamProvider(category)` behind a Retry button (`ranked_board.dart:32-37`, `ranked_desktop_page.dart:108-115`), which does recreate the autoDispose family member on a kept-mounted tab.
7. **risk - stale and capped store lists.** `browsingStoresProvider` is not autoDispose, fetched once per category per session (`discover_providers.dart:68-90`), capped at 200 with no "200+", and unfiltered by `is_active` (`store_repository.dart:297-307`; compare `:336`). New stores reach the grid and Near me only after a restart. Open.
8. **perf, open.** The Search stores half matches in Dart over the uncapped `stores` stream (`_storeMatches`, `search_providers.dart`). The phone sheet no longer subscribes to `products`: it reads `searchCategoryFacetsProvider`.
9. **perf - ranking fan-out** re-fetches up to 24 stores' reviews per `top_ranks` emission (`realtime_ranking_providers.dart:461-466`). The server already writes the scores every 15 min. Owned by ranking. Open.
10. **a11y - grid card favourite button.** No tooltip or label, and `BoxConstraints()` keeps the target under 44 (`stores_grid.dart:564-580`). Open.
11. **i18n - English in Arabic.** `ErrorMapper` strings (`error_mapper.dart:29-41`) are shown at `near_me_page.dart:668`, `near_me_desktop_rail.dart:318` and `near_me_no_location.dart:365`. `CommerceFallbacks.storeName` is called without `localizations` (`stores_grid.dart:377`). `AdaptiveRemoteImage` shows 'Image unavailable' (`commerce_ui.dart:100,120`). City names stay verbatim. Open.
12. **minor.** Phone price labels pin `TextDirection.rtl` and `textScaleFactor: 1.0` (`discovery_filters.dart:233-241`), while the rail pins LTR (`search_filter_rail.dart:261`). Grid `profileId` falls back to the store id (`stores_grid.dart:376`). The address sheet counts `lat != 0 || lng != 0` as located (`near_me_no_location.dart:626`), unlike the page's `&&`. `NearMeShopRow` and `_RailCard` duplicate row content. Open.
13. **external.** A typed address cannot be located on web until the Geocoding API is enabled (`near_me_no_location.dart:28`). Android has no `MAPS_API_KEY`, and a map with no tiles cannot be detected (`near_me_page.dart:696-698`). Waiting on the CTO.
14. **doc - CLAUDE.md is wrong or stale in three places.**
    - "Two location stores ... a location granted on one is not seen by the other" is false: `change_notifiiers.dart:226` is `deliveryFeeNotifierProvider = deliveryFeeProvider` (`delivery_fee.dart:330`), one provider and one instance.
    - "No route opens the web shell's Ranked tab; the shell starts on Feed" is stale: `tab.dart:81` opens on Ranked, and `/Ranked` exists (`router.dart:815-825`).
    - The `imatch` search is described as done but is uncommitted (item 5).
    CLAUDE.md is the lead's to correct.
15. Nothing here has been visually verified. RenderFlex overflow remains the likeliest defect.

## Where to start for common changes
- **Ranked hero, ladder or explainer (phone):** `storefront.dart`, `rank_ladder.dart`, `discover_page.dart`. Desktop: `web/ranked_desktop_hero.dart`, `_ladder.dart`, `_rail.dart`. Keep the phone and desktop wording on the same l10n keys.
- **Add or rename a category:** `category_theme.dart` (order, theme, aliases), plus `categoryLabel` keys through the lead. Merchant, accounts, storefront and feed all read this file.
- **Grid sort or service filter:** `discover_providers.dart` enums, `stores_grid.dart` `_compareStores`, `ranked_desktop_page.dart` label functions, and the phone sheet in `discover_page.dart`.
- **Search order:** `search_providers.dart` (`SearchOrder`, `repositorySortToken`, `searchProductResultsProvider`) and `search_filter_bar.dart` `searchOrderLabel`.
- **Search filters:** the providers live in platform's `streams_providers.dart`. UI is `search_filter_rail.dart` (desktop) and `discovery_filters.dart` (phone). Update `searchFiltersSetProvider` / `clearSearchFilters` too.
- **Arabic matching:** `search_text.dart` and `search_pattern.dart` together. Verify standalone with `dart run`, since `flutter test` cannot load here.
- **Near me row:** `near_me_store_list.dart` `NearMeShopRow` and `web/near_me_desktop_rail.dart` `_RailCard`, both. Map, camera and pins: `near_me_page.dart`, `near_me_pin.dart`. Location: ask commerce, do not fork `DeliveryFeeNotifier`.
- **Enable typed addresses on web** after the Geocoding API is on: return true from `nearMeCanTypeAddress`.
