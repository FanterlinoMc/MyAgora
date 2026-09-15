# Team `storefront` - Storefront
> Agent `eng-storefront` - report `docs/engineering/reports/storefront.md` - files: `bash tool/check_team_ownership.sh storefront` (46 files, 14 of them dead)
> Last verified against the code: 2026-09-15 (sha filled in by the lead at commit); body sections for product detail actions, dock, missing states and `_ProfileMessage` re-verified that day, and the 2b category tabs (`profile_view.dart`, `store_products_grid.dart`, `store_profile_sections.dart`, the 4b catalogue's lifted category layer) re-verified after that change. Earlier baseline: 2026-09-13 at commit `b77120a8`. Six of our files had uncommitted changes in the working tree, and this map describes the working tree: `product_repository.dart`, `store_repository.dart` (both moved search to `foldedMatchOrFilter`), `store_profile_data.dart` (`storeMetaLine` now takes `AppLocalizations`), `store_profile_header.dart`, `store_profile_desktop_card.dart` and `profile_textrow.dart` (Arabic strings).

> **Ownership changes 2026-09-14** (lead's OWNERS review; the file count above predates them, run the checker for today's):
> - **Lost to merchant:** all of `lib/ui/pages/profile/`, the legacy `/Profile` page, which is owner-facing.
> - **Lost to platform:** `lib/helpers/firestore_utils.dart`.
>
> Rows about both below are kept as reference. `lib/ui/WebUI/web_Profile.dart` stays here until its deletion is decided.

> **Fix pass 2026-09-14** (details in `reports/storefront.md`; the body below predates it, and line numbers may have shifted):
> - Fixed: product photos decoded at camera size (`_ProductMedia`, `_CatalogueMedia`, `_TileMedia` now use `coverDecodeWidth` + `remoteImageWebRender`); the English category in product detail's Arabic rank line; `/DetailPage` with no id now shows the missing state instead of an arbitrary product.
> - Changed: `getDiscoveryProducts` rethrows errors (PGRST205 still returns `[]`); `getProductDetail` has no callers. Merchant held `store_repository.dart` this pass: `updateStore` now drops `id`, `rating`, `review_count`, `ranking_score`, `created_at`.

## Mission
What a shopper sees of a store and a product: the store profile (2b phone, 4b desktop), product detail (1d phone, 4a desktop), the product SEO meta, and the legacy `/Profile` page. We also own `ProductRepository`, `StoreRepository`, `StoreModel` and `ProductModel`, which nine other teams call. A change to them is a contract change. Money and follow writes go through other teams' code; our screens only call it.

## Entry points
| Route | File | Phone (<900) | Desktop (>=900) |
|---|---|---|---|
| `/p/:userId` (router.dart:984) | `_ProfileDirectWrapper` (router.dart:429) writes `cacheState.randomString/userId/routerId` post-frame, shows a spinner until then, then `ProfileView()` | 2b `_StoreProfile` in the 424 frame (profile_view.dart:117-131) | 4b `StoreProfileDesktop` (profile_view.dart:108-115) |
| `/ProfileView` (router.dart:973) | `_LegacyProfileWrapper` (router.dart:316): cache target -> `_ProfileDirectWrapper`, else bare `ProfileView` | same | same |
| `/ReviewPage` (router.dart:826) | bare `ProfileView()` fallback | same | same |
| Owner's Business tab (merchant) | `owner_storefront_page.dart:127` `ProfileView(store:, showBackButton: false, onRefreshStore: invalidate appStoreStreamProvider)` | same | same |
| `/product/:productId?storeId=` (router.dart:870) | `DetailPage(productId, storeId)` | 1d `_ProductDetailView`, max width 600 (detail_page.dart:94-108) | 4a `ProductDetailDesktop` (detail_page.dart:81-91) |
| `/DetailPage` (router.dart:848), `/DetaliPage` redirect (858) | `_LegacyProductDetailWrapper` (router.dart:296) reads `cacheState.dcoId` / `collectionName` | same | same |
| `/Profile` (router.dart:716) | legacy `StoreProfile` (profile_page.dart:26). **Nothing in the app navigates here**, so it is reachable only by typing the URL | NestedScrollView, 500 wide above 1200 | same |

`/p/`, `/product/`, `/DetailPage` and `/ProfileView` are public paths (router.dart:222-242). `/p/`, `/product/` and `/DetailPage` also bypass the auth redirect (router.dart:244-252). The composition is chosen by the width the page is given (`LayoutBuilder` against `AgoraTokens.webBreakpoint`), never by `kIsWeb`.

## Map of the code
### Store profile, 2b and 4b: `lib/ui/pages/StoerViews/`
- `profile_view.dart`: `ProfileView(store?, showBackButton, onRefreshStore)`. Phone slivers: cover, identity row, stat tiles, action pills, pinned `_SectionBarDelegate` (the section bar, plus `StoreCategoryTabs` under it when Products is showing, the grid has data, and `storeCatalogueCategories` gives two or more; the delegate is told `barHeight` and `bandHeight` by the page), then `StoreProductsSliver(minExtent:)` or `ProfileFeedSliver`. A `LayoutBuilder` round the scroll view supplies `minExtent` (viewport less header less bottom inset) while the tabs show, so a short category cannot clamp the pinned header off the top. `RefreshIndicator` invalidates the store row, `getStorePostsFamily` and `getProductsFamily`. `_ProfileMessage` takes a `failed` flag (2026-09-15): "not found" (data null) keeps `storeProfileMissingTitle/Body`; a failed lookup (`AsyncError`) shows `somethingWentWrong` with no body, matching 1d's `_MissingState`. Both get Retry (invalidates `resolvedProfileStoreProvider`) and, when `showBackButton`, a Back that pops or goes to `/` (the cover, which carries the normal back button, is not drawn in this state).
- `components/store_profile_data.dart`: the derivation layer, so no widget invents a number. `storeRankStandingProvider`, `storeMonthlyMovementProvider`, `storeReviewSummaryProvider`, `storeProfileDistanceKm`, `viewerOwnsStore`, `storeHasLocation`, `storePrimaryCategory`, `storePlace`, `storeMetaLine(l10n, store)`, `storeServiceLabel`, `storeMonogram`, `latinInt/latinScore/latinPrice` (Western digits) and `localeInt/localeDistance` (locale digits).
- `components/store_profile_header.dart`: `StoreProfileCover` (216 high, `StorefrontFrontage`, scrim, `_CoverBackButton` pops or goes to `/`) and `StoreIdentityRow` (`_StoreLogoTile` via `StoreLogoMark` with a monogram fallback, name, meta line, `FollowStoreButton` unless the viewer owns the store).
- `components/store_stat_tiles.dart`: `StoreStatTiles` shows Rank (a skeleton while loading, absent when unranked), Score (from reviews, not `stores.rating`) and Distance (absent with no location). Movement is gated by the flag.
- `components/store_action_pills.dart`: `StoreActionPills` shows Chat (not on your own store), Reviews (`/store/:id/reviews`) and Map (`/NearMe` via `cacheState`, only with real coordinates). The top-level `openStoreChat` calls `sendMessageNotifer.saveRoom` and then `pushNamed('chatPage')`, and 4b reuses it.
- `components/store_products_grid.dart`: `storeProfileProductsProvider` filters out `isActive == false` rows and passes an `AsyncError` through unchanged. **The category layer both compositions share** (lifted out of 4b's catalogue 2026-09-15): `storeCatalogueCategoryProvider` (family by store id, lower-cased label, null = All), `storeCatalogueCategories` (first-seen `productCategoryLabel`s, de-duplicated case-insensitively; uncategorised products add none), `storeCatalogueActiveCategory` (a stale key reads as All) and `storeCatalogueFiltered` (filters, never sorts; returns the input list itself for All). `StoreProductsSliver(storeId, minExtent = 0)` is a 2-column grid over `storeCatalogueFiltered` in DB order, with a derived tile height; `minExtent` becomes extra bottom padding; its error branch (2026-09-15) shows `somethingWentWrong` / `productsLoadFailedBody` with Retry (`EmptyStates.genericEmpty`), not `EmptyStates.noProducts`, so a failed fetch cannot read as an empty shopfront. `_ProductTile` opens `/product/:id?storeId=`.
- `components/store_profile_sections.dart`: `StoreProfileSection` {products, feed}, `storeProfileSectionProvider` and `StoreProfileSectionBar`. Also `StoreCategoryTabs(storeId, categories)` (2026-09-15): a horizontal `ListView` of 1a-style pills (6/12 padding, r9, 7 gap, accent fill with `onAccent` label when chosen, `storeAllCategories` first, then each category through `localizedCategoryTitle`), each in a local 44-high hit target (`GestureDetector` margin round the pill's `InkWell`). `StoreCategoryTabs.bandHeight(context, ref)` = max(44, max(29, label line + 12)) + 2×2. On a tap, `_keepPlace` jumps the page to the header's pin point only if it is scrolled past it (`ScrollableState` ancestor and the header's `RenderSliver.constraints.precedingScrollExtent`); it never scrolls to the top.
- `profile_feed_view.dart`: `ProfileFeedSliver` over `getStorePostsFamily`, rendering feed's `EnhancedFeedPost`.
- `web/store_profile_desktop.dart`: 4b uses a spine of `min(viewport - 64, webSpineMax)`, a fixed 352 card column (its own `SingleChildScrollView`, `primary: false`), a 28 gap, and a catalogue `CustomScrollView`: `_DesktopCover` (228 high with a 120 fade), then an unpinned section bar, then the body.
- `web/store_profile_desktop_card.dart`: `StoreDesktopCard`: 76 logo, name, meta, `_StandingChips` (gold for #1; silver for #2-3 only when `ratingIsAtFullStrength`), `_StatRow`, and Chat, Follow (`storeFollowsProvider`) and Share (`generateStoreLink` to the clipboard). Then `_ReviewSummary` (`computeReviewAggregates`, mention chips).
- `web/store_profile_desktop_catalogue.dart`: the providers `storeDesktopSectionProvider` and `storeCatalogueOrderProvider`, families keyed by store id (the category provider and derivation moved to `components/store_products_grid.dart` 2026-09-15, shared with 2b). Also `storeCatalogueView` (`storeCatalogueFiltered`, copied, then sorted) and `storeCatalogueColumns`, `StoreDesktopSectionBar` (a Wrap with category and order menus; category labels shown through `localizedCategoryTitle` since 2026-09-15), `StoreDesktopProductsSliver` (4 columns, dropping below 130px, "ONLY N LEFT" badge; same 2026-09-15 load-failed state as 2b's grid, not `noProducts`), `StoreDesktopFeedSliver` (card variant) and `StoreDesktopAboutSliver` (only when a description exists).

### Product detail, 1d and 4a: `lib/ui/store/products/` (except edit_product, map_dialog and product_view, which are merchant's)
- `detail_page.dart`: `DetailPage` watches `getProductDetailById` when it has an id, and `getProductDetail` otherwise. The phone view is the media, then title, price, stock line, `ProductStoreStanding`, `ProductStatTiles`, description and fulfilment chip, with `ProductActionDock` outside the scroll view. `_MissingState(failed, onRetry)`: the no-id case has Back only; an empty result has Retry and Back; an error says `somethingWentWrong` instead of claiming the product was removed. `_setSeoMeta` sets the title, `description`, `og:*`, the canonical link and JSON-LD `Product` with real availability.
- `components/product_detail_data.dart`: `kProductDetailLowStock = 5`, `productEffectiveStock` (the larger of `stock_count` and `quantity`), `productIsSoldOut`, `productIsLowStock`, `productHasDiscount/DiscountPercent`, `productDistanceKm`, `productCategoryLabel`, `productFulfilmentLabel` and `productImageUrl`.
- `components/product_detail_actions.dart` (**money path**): `openProductStore` (sets `cacheState.randomString`, then pushes `profileLocation`), `addProductToCart` and `buyProductNow`. Add to cart: `isProductInCart`, then `addToCartSafe` (quantity 1), then it clears direct and cart checkout. It stays on the product and shows one snackbar per outcome (`_notify` hides the current one first): `addedToCart` or `productAlreadyInCart` with a `checkout` action that pushes `/CartPage`, as discovery's grid does, or a failure worded from the RPC's `error.code` by `_cartFailureMessage`, never the server's English. `productCartWritesInFlight` (a `ValueNotifier<Set<String>>` of product ids) is both the double-tap guard and what both buy buttons listen to for their busy state. Buy now: `directCheckoutProvider.setProduct`, then push `/CheckOut`, with a 1-second repeat-tap guard (`_isRepeatTap`). Signed out, both push `signInLocation(from: productLocation(...))`, so sign-in returns to the product. `_currentUser` falls back to the client session while the auth stream has not emitted.
- `components/product_detail_media.dart`: `ProductDetailMedia(height?, showBack, buttonSize, overlayInset)`: sold-out greyscale; back, share (`generateProductLink`) and save (`unifiedFavoritesProvider.toggleProduct`); discount badge.
- `components/product_detail_standing.dart`: `ProductStoreStanding` is a navy card with `_StandingLine` (rank, movement). `ProductStatTiles` always shows three tiles: score, reviews, and distance or the city.
- `components/product_detail_facts.dart`: `ProductStockLine` and `ProductFulfilmentChip`, shared by 1d and 4a.
- `components/product_detail_dock.dart`: `ProductActionDock(onAddToCart, onBuyNow, soldOut, busy)`, where a null callback really disables the button, and `busy` swaps the primary label for a spinner and ignores taps. 4a's `_ActionButton` has the same `busy`.
- `web/product_detail_desktop.dart`: 4a uses a spine of `min(viewport - 64, webSpineMin)`. It has `_Breadcrumb` (the only back control), `_Hero` (the media at 508), a 412-wide `_BuyColumn`, `_MoreFromStore` (4 tiles from `storeProfileProductsProvider`) and `ProductDetailDesktopSkeleton`.

### Legacy `/Profile`: `lib/ui/pages/profile/` (reachable only through the route)
- `profile_page.dart`: `StoreProfile` watches `appStoreStreamProvider`, **the signed-in owner's own store**. With no store it shows `AddBusiness`. Hero, `TextProRow`, English-only Feed/Products tabs and the `ProfileRadio` FAB.
- `profile_textrow.dart`: `TextProRow` chips: favourite (an owner sees the count and a customers sheet), review, location and chat.
- `product_row.dart`: `ProductRow` tabs from `buildStoreProductTabLabels` over `productRow`. `_ProductTypeGrid` reads `getProductsFamily`, and a tap opens **`/EditProduct`**.
- `profile_feed.dart`: `ProfileFeed` over `getUserPost`. `profile_radio.dart`: SpeedDial with Dashboard, Share (native only) and About.

### Models, repositories, SEO
- `lib/Models/store.dart`: `StoreModel`. `fromMap` resolves `photo_url` through `storeImageBuckets`. `toMap` sends every column, including `rating`, `review_count` and `updated_at = now`.
- `lib/Models/product.dart`: `ProductModel`. `toInsertMap` is the write contract with merchant's two forms. `fromMap` resolves `photo_url` through `productImageBuckets`.
- `lib/helpers/seo_meta.dart`: `SeoMetaHelper` conditionally imports `seo_meta_mobile.dart`, or `seo_meta_web_browser.dart` when `dart.library.html` is available. It is called by `detail_page.dart` and by the router's SEO observer (router.dart:99-121). Store profiles set no meta of their own.
- The repositories are indexed below.

## Repository API
`ProductRepository` (`lib/services/supabase/database/repositories/product_repository.dart`). Every method is a one-shot query; none streams.
| Method | Query | Callers (team) |
|---|---|---|
| `createProduct(p)` :16 | insert `products` with `toInsertMap()` | `Widgets/Froms/product.dart:826` (merchant), `providers/product_provider.dart:74` (merchant) |
| `getProductById(id)` :36 | `products` where `id`, limit 1 | `helpers/streams_providers.dart:741` `getProductDetailById` (platform, used by us), `:867` `getFavorites` (platform, used by accounts), `systems/servicescoffee_shop_service.dart:709` (pos) |
| `getStoreProducts(storeId, productType?)` :55 | `products` where `store_id`. With a type it reads the **mirror** `delivery_products` / `in_store_products` plus a `product_type` filter. No `is_active` filter, no order, and no limit is passed (`db_service.dart:184` adds none; only PostgREST max-rows caps it) | `streams_providers.dart:91` `productRow` (legacy ProductRow), `:372` `productRowView` (never watched), `:767` `getProductsFamily` (our grids), `servicescoffee_shop_service.dart:913` with `IN_STORE` (pos) |
| `getDiscoveryProducts(...)` :91 | `products` where `product_type=DELIVERY` and `is_active`; `or=` `foldedMatchOrFilter(name, description)`; `category` eq; `city` eq; price range; sort switch (default `created_at` desc); limit. **Every error becomes []** | `streams_providers.dart:1031` (platform), `product discovery/search_providers.dart:400` (discovery) |
| `searchProducts(q, productType?)` :171 | `products`, optional `product_type`, folded match, limit 50, no `is_active`, no order. Rethrows (2026-09-15), matching `getDiscoveryProducts`; PGRST205 (unmigrated database) still returns `[]` | `streams_providers.dart:104` `getProductSuggtion`, `:620-628` `getProductDetail` (`detail_page.dart` stopped calling it as a fallback 2026-09-14; still invalidated by merchant's `edit_product.dart:374` and by our own dead `stores.dart:186` and legacy `product_row.dart:274`), `:1065` `getRandomProduct` (all platform; all three already catch generically and return empty, so the rethrow changed nothing observable yet) |
| `updateProduct(p)` :230 | update `products` by `id` with `toInsertMap` plus `updated_at` | `Widgets/Froms/edit_product_fileds.dart:1460` (merchant) |
| `deleteProduct(id)` :318 | select, then delete `products` by `id` | `edit_product_fileds.dart:550` (merchant) |
| `getProductsByCategory` :196, `getFeaturedProducts` :213, `updateProductQuantity` :254, `deactivateProduct` :288, `getStoreProductCount` :341, `getAllActiveProducts` :355 | as named | **no callers** |

`StoreRepository` (`.../repositories/store_repository.dart`, table `stores`)
| Method | Query | Callers (team) |
|---|---|---|
| `createStore(s)` :15 | insert `toMap()` | `providers/store_review_provider.dart:97` (ranking), `providers/store_porvider.dart:419` (merchant) |
| `getStoreById(id)` :31 | UUID guard, then `id` eq, limit 1. **No `is_active` filter** | `streams_providers.dart:144` `resolvedProfileStoreProvider`, `:355` `selectedStoreStream`, `:465` `messageList`, `:895` `getFavoriteStores` (platform); `supabase_top_ranks_writer.dart:89`, `store_review_provider.dart:65,105,127`, `review_providers.dart:115`, `realtime_ranking_providers.dart:415` (ranking); `Data/firestore_service.dart:104` (platform); `notification_repository.dart:308` (messaging); `store_porvider.dart:430` (merchant) |
| `getStoresByIds(ids)` :63 | `in('id')`, dropping non-UUIDs | `ui/pages/feed/feed_rail_providers.dart:29` (feed) |
| `getNewStores(limit 8)` :95 | `is_active`, `created_at` desc | `feed_rail_providers.dart:61` (feed) |
| `getOwnerStores(ownerId)` :114 | **returns [] for non-UUID ids**; `owner_id` eq and `is_active` | `streams_providers.dart:87,139,182,819` (platform); `store_porvider.dart:357,456` and `product_provider.dart:135` (merchant) |
| `streamOwnerStores(ownerId)` :198 | realtime `.stream` on `owner_id` (the only stream) | **no callers** |
| `getStoresByCategory(c)` :208 | exact `category` eq and `is_active` | only the dead `providers/stores_providers.dart:28` |
| `getStoresNearby(lat, lng, r, cat?)` :225 | **every active store** (no limit passed; `db_service.dart:184` adds none), then Haversine and category match in Dart, sorted by distance | `streams_providers.dart:323` `nearbyStoresMapProvider` (platform), `store_review_provider.dart:44` (ranking) |
| `searchStores(q, limit 200)` :292 | folded `or=` on `business_name` and `description`. No `is_active`; errors become [] | `streams_providers.dart:192` `storeMap`, `:279` `storeSearchProvider` (platform); `store_review_provider.dart:74` (ranking); `explore/discover_providers.dart:73` (discovery); dead `stores_providers.dart:24` |
| `getStoresInBounds(...)` :316 | lat/lng range, `is_active`, limit 100, category filtered in Dart; errors become [] | `streams_providers.dart:298` `storeMapFiltered` (platform) |
| `updateStore(s)` :352 | update by `id` with the **full** `toMap()` | `store_review_provider.dart:118` (ranking); `store_porvider.dart:393,436`, `product_provider.dart:153` (merchant) |
| `deleteStore(id)` :423 | delete by `id` | `store_porvider.dart:446` (merchant) |
| `getAllStores(limit 20, offset)` :439 | `is_active`, no order | `supabase_top_ranks_writer.dart:69` (ranking, so the dev-only writer sees only 20 stores); dead `stores_providers.dart:31` |
| `updateStoreRating` :372, `deactivateStore` :400 | as named | **no callers** |

Both repositories are exposed through `productRepositoryProvider` (:28) and `storeRepositoryProvider` (:40) in the lead-held `lib/providers/repository_providers.dart`. POS, `firestore_service`, the top-ranks writer, `notification_repository` and `store_porvider` construct them directly with `ProductRepository()` / `StoreRepository()`.

## Providers
Ours:
- `storeRankStandingProvider` (store_profile_data.dart:42): `Provider.autoDispose.family<AsyncValue<StoreRankStanding?>, (storeId, category)>`. Reads `rankingStreamProvider(category)`, then `('All')`. Watched by `store_stat_tiles`, `store_profile_desktop_card`, `product_detail_standing`, and merchant's `dash_bord.dart`, `dashboard_desktop_data.dart` and `dashboard_desktop_page.dart`.
- `storeMonthlyMovementProvider` (:105): `FutureProvider.autoDispose.family<int, ...>`. Calls `rankingRepository.getMonthlyMovers(limit 500)` (RPC `get_monthly_movers`). Watched only when `AppConfig.showMonthlyRankMovement` is on: the stat tiles, the card, the standing line, and merchant's `dash_bord` and `dashboard_desktop_page`.
- `storeReviewSummaryProvider` (:147): `Provider.autoDispose.family<AsyncValue<StoreReviewSummary>, String>` over ranking's `storeReviewsProvider` (`review_providers.dart:14`; a second provider with the same name exists at `store_review_provider.dart:200`). Watched by the stat tiles and `ProductStatTiles`.
- `storeProfileProductsProvider` (store_products_grid.dart:23): `Provider.autoDispose.family` over `getProductsFamily((storeId, ''))`, keeping only `isActive` rows. Watched by `profile_view`, the grid, `store_profile_desktop`, the catalogue and `product_detail_desktop`.
- `storeCatalogueCategoryProvider` (store_products_grid.dart): `StateProvider.autoDispose.family<String?, String>` by store id, the lower-cased category label or null for All. Written by 2b's `StoreCategoryTabs` and 4b's `_CategoryMenu`; read by both grids, so the two compositions share one selection.
- `storeProfileSectionProvider` (store_profile_sections.dart): `StateProvider.autoDispose`, **not keyed by store**. The two desktop providers left in the catalogue (`storeDesktopSectionProvider`, `storeCatalogueOrderProvider`) are families keyed by store id.

Consumed from platform's `lib/helpers/streams_providers.dart`:
- `resolvedProfileStoreProvider` (:147) resolves the target from `cacheState.randomString`, then `cache.userId`, then `selectedStoreIdProvider`, then `currentUserId`. It calls `getOwnerStores(target)` first and `getStoreById` second. Also used by merchant's dashboards and commerce's `ui/store/orders.dart`.
- `getProductsFamily` (:748), `getProductDetailById` (:729), `getProductDetail` (:554) and `getStorePostsFamily` (:607; it rethrows). The legacy page also reads `getUserPost` (:671, which swallows errors) and `productRow` (:69). `selectedStoreStream` (:341) is a `FutureProvider` despite its name.
- They are invalidated by `eventBusProvider` events (`services/event_bus/app_event_bus.dart:157`), not by realtime.

## Data
- `stores` (supabase/migrations/20260314_init_schema.sql:57): `id` UUID; `owner_id` **TEXT** (changed from UUID by `20260316_fix_owner_id_type.sql:12`); `business_name`; `category` (a comma list, so only the first segment is trusted); `description`, `photo_url`, `phone`, `email`, `latitude`, `longitude`, `city`, `address`, `product_type`, `productType0-3`, `working_hours` (free text), `is_active`, `rating`, `review_count`, `ranking_score`. Every `StoreRepository` method touches it.
- `products` (:92): adds `original_price`, `quantity`, `stock_count` (default 0), `is_available`, `is_active`, `store_name`, `store_photo_url`, `metadata`. Every `ProductRepository` method except typed `getStoreProducts` reads it.
- `delivery_products` (:118) and `in_store_products` (:143) are mirrors kept in sync by trigger `tr_sync_product_mirror_from_products` (20260321_sync_product_mirrors.sql:241, :398), with `id = products.id` (`:280` for in-store, `:347-348` for delivery). **They have no `stock_count` or `original_price`.** Only `getStoreProducts(productType:)` reads them.
- Storage buckets (`helpers/media_url_resolver.dart:7-14`): `store-images` then `profile-images` for stores; `product-images` for products.
- RPC `get_monthly_movers` (`ranking_repository.dart:98`), through `storeMonthlyMovementProvider`.

## Contracts
### We depend on
- **platform**: `streams_providers.dart` (above); `deep_link_service.dart` (`generateStoreLink`, `generateProductLink`); `core/utils/product_category_display.dart`; `media_url_resolver.dart`; `config/app_config.dart` (`showMonthlyRankMovement`); `remote_image_decode.dart`; `Widgets/empty_states.dart`, `shimmer_loading.dart`, `state_builders.dart`; `localization_helper.dart`.
- **discovery**: `explore/components/storefront.dart` (`StorefrontFrontage`, `StoreLogoMark`); `explore/category_theme.dart` (`localizedCategoryTitle`, `categoryThemeProvider`); `ranked_formatting.dart` (`ratingIsAtFullStrength`); `web/ranked_desktop_kit.dart`; `helpers/search_pattern.dart` (`foldedMatchOrFilter`).
- **ranking**: `rankingStreamProvider`, `storeReviewsProvider`, `rankingRepositoryProvider.getMonthlyMovers`, `review_aggregates.dart`, and the `/store/:storeId/reviews` route.
- **feed**: `FollowStoreButton`, `storeFollowsProvider`, `EnhancedFeedPost`, `ShoppingFeedRepository.getFeedPosts`.
- **commerce**: `helpers/change_notifiiers.dart` (`cacheState`, `deliveryFeeNotifierProvider`, `sendMessageNotifer`); `providers/delivery_fee.dart` (`calculateDistanceKm`); `cartRepositoryProvider`; `directCheckoutProvider`; `cartCheckoutProvider`; `CommerceFallbacks`; the `/CartPage` and `/CheckOut` routes.
- **accounts**: `unifiedFavoritesProvider`, `FavoriteHeartButton`, `appStoreStreamProvider`, `currentUserIdProvider`. **messaging**: `ChatPageArgs`, the `chatPage` route. **merchant** (legacy page only): `AddBusiness`, `/EditProduct`, `/Dashboard`, `/ProductType`.
- **lead**: `router.dart` (`productLocation`, `profileLocation`, routes), `repository_providers.dart`, `app_localizations.dart`, `design_tokens.dart`.

### Others depend on us (changing these needs a note in the report)
- **Every repository method signature and query shape in the index above**, including the error-swallowing behaviour that discovery's and platform's empty states rely on.
- `StoreModel` / `ProductModel` field names, `fromMap` URL resolution, and `toInsertMap`. Merchant's two forms are the only writers of `toInsertMap` (product.dart:184-196). The stock rule is shared with the server's `GREATEST(stock_count, quantity)` and with discovery's `kLowStockThreshold` (product_detail_data.dart:18-24).
- `ProfileView(store, showBackButton, onRefreshStore)`: merchant `owner_storefront_page.dart:127` and the router. `DetailPage(productId, storeId)`: the router.
- `store_profile_data.dart` helpers and providers: merchant (`dash_bord.dart`, `components/dashboard_*.dart`, `web/dashboard_desktop_*.dart`) and commerce (`ui/store/order_detail.dart`, `show localeInt`).
- `product_detail_data.dart`: merchant `edit_product_fileds.dart` (stock, category and fulfilment helpers).
- `SeoMetaHelper`: the router's SEO observer.

## Rules and traps
- **The tab-versus-pushed-page decision belongs to the caller.** Use `showBackButton` (profile_view.dart:46-55, store_profile_header.dart:84, store_profile_desktop.dart:265). `canPop()` is false both on a tab and on a cold `/p/` link, so it cannot tell them apart.
- **Pull-to-refresh on a supplied store** calls `onRefreshStore` (profile_view.dart:165-171). Invalidating `resolvedProfileStoreProvider` or a derived `Provider` refreshes nothing the page shows; invalidate the source stream (owner_storefront_page.dart:130).
- **Never resolve the store a second time.** `resolvedProfileStoreProvider` prefers the *last viewed* store (streams_providers.dart:112-131). When you hold a `StoreModel`, key posts by `(storeId, ownerId)` through `getStorePostsFamily`, never `getUserPost`. `_ProfileDirectWrapper` gates its first frame on the cache write (router.dart:438-492).
- **`/p/:id` tries `getOwnerStores(id)` before `getStoreById(id)`** (streams_providers.dart:139-144). Share the store id, not the owner id (store_profile_desktop_card.dart:587-590).
- **`getOwnerStores` drops any id that is not a UUID** (store_repository.dart:119), but `stores.owner_id` is TEXT. Its comment at :117 ("UUID-typed") is wrong. `viewerOwnsStore` deliberately fails open (store_profile_data.dart:193-205).
- **Name clashes; resolve by path.** Two `storeMetaLine` functions: ours at store_profile_data.dart:241 `(AppLocalizations, StoreModel)` and discovery's at `ranked_formatting.dart:101` `(BuildContext, RankedStoreWithMovement)`. Two `storeRepositoryProvider`: `repository_providers.dart:40` (live) and `stores_providers.dart:7` (dead). Two `productRepositoryProvider`: `repository_providers.dart:28` (Supabase) and `features/product/providers/product_repository_provider.dart:8` (Firestore, dead). Two `storeReviewsProvider`. Import with `show`.
- **Categories:** compare and key on `storePrimaryCategory` (the stored spelling, store_profile_data.dart:218). Display through `localizedCategoryTitle` (store_profile_data.dart:244, store_stat_tiles.dart:199). `'All'` is matched by identity in `rankingStreamProvider` (store_profile_data.dart:77-79).
- **Search:** only through `foldedMatchOrFilter` with quoted `or=` (product_repository.dart:111, :182; store_repository.dart:301-305). Never string-build `ilike`.
- **Stock:** `productEffectiveStock` is the larger of `stock_count` and `quantity` (product_detail_data.dart:31). `toInsertMap` always writes `stock_count` (product.dart:196), and writes `original_price` only when it is above 0 (:182).
- **Ledger:** movement renders only behind `AppConfig.showMonthlyRankMovement` (store_stat_tiles.dart:53, store_profile_desktop_card.dart:348, product_detail_standing.dart:154).
- **Money path:** keep `product_detail_actions.dart` behaviour as it is. Sold out passes null callbacks (detail_page.dart:227-228, product_detail_desktop.dart:333-346).
- **Photos:** decode at their box with `coverDecodeWidth` plus `remoteImageWebRender`, as `storefront.dart:86-91` does. `memCacheWidth` alone does nothing on the web.
- **Digits and arrows:** ranks, scores and prices use `latin*`; prose counts use `localeInt`. Arrows rely on `matchTextDirection` (store_profile_header.dart:135) and must never be swapped by hand.
- **`StoreModel.toMap` sends `rating`, `review_count` and `id`** on every `updateStore` (store.dart:54-77).

## Dead code
Nothing imports these 14 files (checked by path, including conditional imports):
- `lib/Models/business_model.dart`
- `lib/features/product/data/product_repository.dart` and `lib/features/product/providers/product_repository_provider.dart` (Firestore; they import only each other)
- `lib/helpers/seo_meta_web.dart` (`seo_meta.dart:5-7` picks `_mobile` or `_web_browser`)
- `lib/providers/stores_providers.dart`
- `lib/ui/Notification/store_layouts.dart`, `lib/ui/Notification/store_widgets.dart`
- `lib/ui/WebUI/web_Profile.dart` (the only mention is a comment at `sign_in_page.dart:84`)
- `lib/ui/pages/StoerViews/product_row_view.dart`, `product_text_view.dart`, `stores.dart`
- `lib/ui/pages/profile/info_cloumn.dart`, `post.dart`, `widgets/profile_image.dart`

Only reachable by typing the `/Profile` URL: `profile/profile_page.dart`, `product_row.dart`, `profile_feed.dart`, `profile_radio.dart`, `profile_textrow.dart`. `helpers/firestore_utils.dart` is imported by `profile_page.dart:10` and the dead `stores.dart`.

Uncalled repository methods: the eight "no callers" rows above. `getStoresByCategory` is reachable only from dead code.

## Known issues
- **bug, open.** Product photos are not decoded at their box: `store_products_grid.dart:223`, `store_profile_desktop_catalogue.dart:707`, `product_detail_desktop.dart:872`, plus the legacy `profile_page.dart:296` and `product_row.dart:292`. All draw camera-size uploads into 122-186px tiles.
- **bug, open.** 1d/4a put the stored category name into the Arabic sentence: `product_detail_standing.dart:166` calls `storeRankedInLive(resolved.category!)` without `localizedCategoryTitle`. 2b and 4b localise it.
- **fixed, 2026-09-14.** `DetailPage` with no id used to fall back to `getProductDetail`, the first row of `searchProducts('')`, showing an arbitrary product. It now shows the missing state instead (detail_page.dart:70-86). Discovery still pushes `/DetailPage` through the cache rather than `productLocation` (`product_grid.dart:112`, `search_result_card.dart:33`), so an empty cache still lands here, just on an honest state now.
- **risk, open.** Shopper reads ignore `is_active`: `getStoreById` (:41), `searchStores` (:297) and `getStoreProducts` (:77). The 2b/4b grid filters in Dart, but a deactivated store's profile and browse row still show.
- **risk, open.** Errors are still swallowed into `[]` by `searchStores` (:309-312) and `getStoresInBounds` (:345-348), so a failure there reads as "no results". `getDiscoveryProducts` (2026-09-14) and `searchProducts` (2026-09-15) now rethrow (PGRST205, an unmigrated database, still returns `[]`).
- **risk, open.** `getStoresNearby` loads every active store (store_repository.dart:236-239). It passes no limit, and `db_service.dart:184` adds none, so only PostgREST max-rows caps it. `getAllStores` defaults to 20 rows with no order (:439-451).
- **risk, open.** `updateStore` writes the full `toMap` (store.dart:54-77), so a form save can overwrite `rating` / `review_count` with a stale value.
- **bug (dead method).** `updateProductQuantity` writes `quantity` only (product_repository.dart:268-271), breaking the both-columns stock rule.
- **risk.** The mirror tables have no stock or discount columns, so typed `getStoreProducts` yields `stockCount` 0. POS uses `quantity` today (`servicescoffee_shop_service.dart:896`).
- **risk.** `storeProfileSectionProvider` is not keyed by store (store_profile_sections.dart:20), so two stacked profiles share a tab. The grid's "newest listing order" (store_products_grid.dart:21) is really DB order: `getStoreProducts` has no `order`.
- **Stale comments contradicting code or CLAUDE.md:**
  - `store_profile_data.dart:35-37`: says `top_ranks.rank` is written only by a dev-only writer. `pg_cron` writes it now.
  - `store_profile_desktop_catalogue.dart:12-17`: says the forms write neither stock column. `product.dart:184-196` says both do.
  - `store_profile_desktop_card.dart:23-28`: says the follows and helpful-vote migrations are unapplied. They were applied 2026-09-12.
  - `store_profile_desktop_card.dart:602`, and CLAUDE.md: say `l10n.error` has no English entry. It has one at `app_localizations.dart:240`, in the `en` map.
  - `product_detail_desktop.dart:31-33`: omits the spec's "Ranked" crumb because no route reaches the shell's Ranked tab. That premise is still true, but the conclusion is stale: the standalone `/Ranked` route now exists (router.dart:811-825, outside the shell), so a crumb has somewhere to point.
  - CLAUDE.md's open item "`stock_count` defaults to 0 and the product form never writes it" is stale. Both merchant forms write `stockCount` (`Widgets/Froms/product.dart:812`, `edit_product_fileds.dart:1451`), and `toInsertMap` always sends it (product.dart:196).
- **Legacy `/Profile` (nothing links to it):** hard-coded English 'Feed', 'Products' and 'Store' (profile_page.dart:179, 198, 207). Chat pushes `'ChatList'` with `ChatPageArgs` (profile_textrow.dart:327-336), where 2b pushes `'chatPage'`. The product tap opens `/EditProduct` (product_row.dart:276). Retry refreshes `getProducts` rather than the family (product_row.dart:415). The uncommitted working tree is still adding Arabic strings to `profile_textrow.dart`, a screen nothing in the app links to.

## Where to start for common changes
- **Phone store profile layout:** `profile_view.dart` and `components/*`. **Desktop:** `web/store_profile_desktop*.dart`. Keep both below and above 900.
- **A number on a store** (rank, score, distance): `components/store_profile_data.dart`. Merchant's dashboards read it too, so report any change.
- **Product detail:** phone in `detail_page.dart`, desktop in `web/product_detail_desktop.dart`. Shared facts, actions and standing live in `components/`.
- **Cart / Buy now:** `product_detail_actions.dart`. This is the money path; commerce owns what it calls.
- **A new query:** add it to the repository, add a caller row to this map, and expose it with a storefront provider or through platform's `streams_providers.dart` (a need for platform).
- **SEO:** `detail_page.dart` `_setSeoMeta`. A store profile has none.
- **A new string:** list it under Needs from the lead.
