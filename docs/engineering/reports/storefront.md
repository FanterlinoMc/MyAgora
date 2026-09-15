# Team `storefront` - reports
Append-only. The newest entry goes at the bottom.

## 2026-09-13 - Team formed: state of the lane
- **Built:** none - baseline
- **Fixed:** none - baseline
- **Planned:**
  - `bug`: decode product photos at their box with `coverDecodeWidth` and `remoteImageWebRender`, in `store_products_grid.dart:223`, `store_profile_desktop_catalogue.dart:707` and `product_detail_desktop.dart:872`. They draw camera-size uploads into 122-186px tiles, against the CLAUDE.md photo rule.
  - `bug`: localise the category in the 1d/4a standing line (`product_detail_standing.dart:166` passes the stored name straight into `storeRankedInLive`). Arabic readers see the English category there; 2b and 4b already localise it.
  - `bug`: when `DetailPage` has no product id, show the missing state instead of the first row of `searchProducts('')` (`detail_page.dart:64-69`, fed by `streams_providers.dart:554-562`). A `/DetailPage` with an empty cache shows an arbitrary product.
  - `bug`: `updateProductQuantity` writes `quantity` but not `stock_count` (`product_repository.dart:268-271`). It has no callers, so delete it rather than leave a second stock rule.
  - `risk`: correct five stale comments in our files that contradict the code:
    - `store_profile_data.dart:35-37` (top_ranks writer)
    - `store_profile_desktop_catalogue.dart:12-17` (stock columns)
    - `store_profile_desktop_card.dart:23-28` (migrations unapplied)
    - `store_profile_desktop_card.dart:602` (`l10n.error`)
    - `product_detail_desktop.dart:31-33` (no Ranked route)
  - `risk`: the repository swallows errors into `[]` (`getDiscoveryProducts`, `searchProducts`, `searchStores`, `getStoresInBounds`), so a failed query reads as "no results". Surface the errors, coordinating with discovery and platform, whose empty states depend on the current behaviour.
  - `risk`: `getStoresNearby` fetches every active store with no limit (none is passed, and `db_service.dart:184` adds none, so only PostgREST max-rows caps it), then filters in Dart (`store_repository.dart:236-239`). Replace it with a bounded query, together with its callers (platform `nearbyStoresMapProvider`, ranking `store_review_provider.dart:44`).
  - `risk`: `updateStore` sends the full `StoreModel.toMap`, including `rating` and `review_count` (`store.dart:54-77`), so a form save can overwrite the denormalised rating. Narrow the update map after merchant confirms what its forms need.
  - `risk`: `getOwnerStores` returns `[]` for non-UUID owner ids (`store_repository.dart:119`), but `stores.owner_id` is TEXT (`20260316_fix_owner_id_type.sql:12`). Legacy-UID owners never resolve, and the comment at :117 is wrong.
  - `risk`: key `storeProfileSectionProvider` by store id (`store_profile_sections.dart:20`), and build product URLs with `productLocation` instead of by hand (`store_products_grid.dart:145`, `store_profile_desktop_catalogue.dart:582`, `product_detail_desktop.dart:790`).
  - `risk`: delete the 14 dead files listed in the team map and the 8 uncalled repository methods. The deletions need an OWNERS change from the lead.
  - `proposed feature - needs CTO approval`: per-store SEO meta on `/p/:id` (title, description, `og:*`, JSON-LD `LocalBusiness`). Products set meta (`detail_page.dart:114-155`); store profiles set none.
  - `proposed feature - needs CTO approval`: retire the legacy `/Profile` route (`router.dart:716`) and its five files. Nothing in the app links to it, it shows the signed-in owner's own store, and it is still English-only in places.
- **Needs from the lead:**
  - OWNERS: the legacy `/Profile` tree (`lib/ui/pages/profile/profile_page.dart`, `product_row.dart`, `profile_radio.dart`, `profile_textrow.dart`, `profile_feed.dart`) is owner-facing. It watches `appStoreStreamProvider` (the signed-in owner's store), and its taps open `/EditProduct`, `/Dashboard` and `/ProductType`, so it belongs to `merchant` unless it is retired.
  - OWNERS: `lib/helpers/firestore_utils.dart` is a generic Firestore snapshot helper and belongs to `platform`.
  - A go-ahead and an OWNERS update to delete the dead files listed in the team map.
  - `none` for strings, tokens and routes right now. The category fix uses the existing `localizedCategoryTitle`.
- **Needs from other teams:**
  - `discovery` -> `ui/pages/product discovery/components/product_grid.dart:112` and `search_result_card.dart:33`: push `productLocation(productId:, storeId:)` instead of `/DetailPage` through `cacheState`. The current link cannot be shared, and falls back to an arbitrary product when the cache is empty.
  - `platform` -> `helpers/streams_providers.dart:554-562`: `getProductDetail` returns the first of 50 arbitrary products. Retire it or return empty once `DetailPage` stops using it. Separately, `selectedStoreStream` (:341) is a `FutureProvider`; noted so nobody expects realtime.
  - `ranking` -> `services/supabase/realtime/supabase_top_ranks_writer.dart:69`: `getAllStores()` defaults to 20 rows, so the dev-only writer scores at most 20 stores. This is low priority while `pg_cron` writes server-side.
  - `merchant` -> `providers/store_porvider.dart:393,436` and `providers/product_provider.dart:153`: confirm which store columns the forms intend to write, so `updateStore` can stop sending `rating` and `review_count`. For information: `ProfileView(store, showBackButton, onRefreshStore)` and the `store_profile_data.dart` helpers are contracts merchant's dashboards and owner storefront rely on.
  - `pos` -> `systems/servicescoffee_shop_service.dart:913`: for information, `getStoreProducts(productType: 'IN_STORE')` reads `in_store_products`, which has no `stock_count` or `original_price` (`20260314_init_schema.sql:143-164`). POS uses `quantity` (:896), so there is no visible effect today.
- **Needs from the CTO:**
  - A decision: should shopper-facing surfaces (search, the browse grid, shared `/p/` links) hide stores with `is_active = false`? Today `getStoreById` and `searchStores` return them.
  - A decision on the two proposed features above: per-store SEO meta, and retiring `/Profile`.
- **Files touched:** `docs/engineering/teams/storefront.md`, `docs/engineering/reports/storefront.md`
- **Verified:**
  - **Coverage.** Listed the lane with `bash tool/check_team_ownership.sh storefront` (46 files). Read every live file in full; for the dead files, read the headers and class lists.
  - **Dead files.** Resolved importers by path for each file, including the conditional import in `seo_meta.dart`.
  - **Repository callers.** Found callers of every public method by grepping `.method(` across `lib/`, and mapped each caller to its team through OWNERS.
  - **Schema.** Checked columns against `20260314_init_schema.sql`, `20260316_fix_owner_id_type.sql` and `20260321_sync_product_mirrors.sql`.
  - **Arabic strings.** Checked that the keys used by the uncommitted `profile_textrow.dart` diff exist in the `en` map, the `ar` map and a getter. Confirmed `storeChatUnavailable` has all three (lines 1195, 3069, 5087) and `l10n.error` has an English entry (line 240; the `en` map spans lines 17-1957).
  - **Reachability.** Confirmed nothing in `lib/` navigates to `/Profile`.
  - **Limits and stock writes.** Confirmed `SupabaseDBService.select` adds no default limit (`db_service.dart:184`). Confirmed both mirror triggers keep `id = products.id` (`20260321_sync_product_mirrors.sql:280`, `:347-348`). Confirmed merchant's forms write `stockCount` (`Widgets/Froms/product.dart:812`, `edit_product_fileds.dart:1451`), which makes CLAUDE.md's open item "the product form never writes `stock_count`" stale.
- **Not verified:**
  - Rendering and overflow (no app was run).
  - Runtime behaviour of any query.
  - RLS policies.
  - Whether `cacheState` survives a page reload.
  - Callers made through tear-offs or `dynamic` receivers, which a `.method(` grep can miss.
  - No analyze, format or build was run. This entry changed documentation only.

## 2026-09-14 - Fix pass batch 1: photo decode, Arabic category, /DetailPage without an id, discovery errors
- **Built:** none
- **Fixed:**
  - Product photos were decoded at camera size on the store profile grid (`_ProductMedia`, `store_products_grid.dart`), 4b's catalogue (`_CatalogueMedia`, `store_profile_desktop_catalogue.dart`) and 4a's "More from this store" tiles (`_TileMedia`, `product_detail_desktop.dart`). Each now uses `memCacheWidth: coverDecodeWidth(...)` with `remoteImageWebRender`. Every other remote photo in live storefront screens already went through `StorefrontFrontage` / `StoreLogoMark`.
  - The Arabic rank line on product detail showed the English category (`product_detail_standing.dart`). It now renders `localizedCategoryTitle`; the raw value still keys the providers.
  - `/DetailPage` with an empty cache showed an arbitrary product (the first row of an unfiltered search). With no id it now shows the existing missing state with a Back button; with an id it loads by id as before.
  - `getDiscoveryProducts` turned every query error into `[]`. It now rethrows (PGRST205 still returns `[]` for an unmigrated database). Platform's matching provider change landed in the same batch.
- **Planned:** the other methods that swallow errors (`searchProducts`, `searchStores`, `getStoresInBounds`), once each caller is checked; product URLs via `productLocation`. Dead-file deletions wait for a CTO go-ahead.
- **Needs from the lead:** none (no strings).
- **Needs from other teams:** discovery -> `product_grid.dart:106-113`, `search_result_card.dart:28-34`: push `productLocation(productId:, storeId:)` instead of `/DetailPage` with cache state. merchant -> legacy `/Profile` photos (`profile_page.dart:296`, `product_row.dart:292`) have no decode width. storefront (own, later) -> `Models/store.dart` `toMap` is still full-row (merchant's `updateStore` guard now protects the columns).
- **Needs from the CTO:** none
- **Files touched:** `product_repository.dart`, `product_detail_standing.dart`, `detail_page.dart`, `store_products_grid.dart`, `store_profile_desktop_catalogue.dart`, `product_detail_desktop.dart`
- **Verified:** team parse check exit 0 and invisible-character scan 0; callers of `getDiscoveryProducts` read. Lead reviewed the repository, standing-line and detail-page diffs. **Not verified:** rendering, runtime error propagation; analyze runs at batch end.

## 2026-09-15 - Product page and store profile: add-to-cart feedback, double taps, sign-in return, load failures
- **Built:** none (fixes only)
- **Fixed** (ranked by what a shopper notices):
  1. **A double tap on Add to cart put 2 units in the cart and opened the cart twice** (1d dock and 4a buy column). Nothing guarded re-entry. Both taps passed `isProductInCart` before either insert landed. Each `addToCartSafe` call mints its own idempotency key (`cart_repository.dart:82`), and the RPC's `ON CONFLICT ... quantity + EXCLUDED.quantity` (`20260318_marketplace_reliability.sql:385-390`) added both units. Then `/CartPage` was pushed twice, so back from the cart landed on the cart. Fix: `productCartWritesInFlight` in `product_detail_actions.dart` rejects a second write for the same product while one is in flight. Both buttons listen to it and show a spinner, ignoring taps.
  2. **Adding gave no confirmation and forced a page change.** Success pushed `/CartPage` straight away. It now stays on the product and shows `addedToCart` with a `checkout` action that pushes `/CartPage`: the same label and destination as discovery's `handleAddToCart`. "Already in cart" gets the same action.
  3. **Every refusal was the server's English sentence**, including to Arabic readers (`result.error?.message`). `_cartFailureMessage` now words it from the RPC code: `store_unavailable` gives `cartBlockedStoreClosed`; `mixed_store_cart` gives `productCartOtherStore` (new) with the cart action; `out_of_stock` gives `outOfStock`; `product_missing` gives `cartBlockedProductUnavailable`; `queued_for_retry` gives `productCartQueued` (new); anything else gives `searchAddToCartFailed`. `unauthorized` sends the shopper to sign-in.
  4. **Signing in to buy lost the product.** Add to cart and Buy now pushed a bare `/SignInPage`, so after sign-in the redirect sent the shopper to `/`. Both now push `signInLocation(from: productLocation(...))`, which the router redirect and the OAuth round trip honour (`router.dart:571-579`, `sign_in_page.dart:179`). A signed-in shopper whose auth stream had not emitted yet was also treated as signed out; `_currentUser` now falls back to the client session.
  5. **A failed duplicate check showed nothing.** `isProductInCart` rethrows, and the error escaped as an unhandled future. It now shows `searchAddToCartFailed`.
  6. **Snackbars queued.** Repeated outcomes stacked one after another. `_notify` now hides the current snackbar first, so each outcome shows once.
  7. **A double tap on Buy now pushed two checkout pages**, so back from checkout returned to checkout. It now has a 1-second repeat-tap guard per product. The sign-in push has the same guard.
  8. **Product failed to load: no Retry, and the page said the product was removed.** `detail_page.dart` `_MissingState` now has Retry (invalidates `getProductDetailById(params)`; `ProductDetailParams` has `==`). The error branch says `somethingWentWrong` without the "removed" body. That branch only fires once platform rethrows (see below); until then a network failure lands in the empty-result state, which now at least has Retry.
  9. **A store that failed to load, or did not exist, was a dead end.** `_ProfileMessage` had Retry only, and the cover that carries Back is not drawn in that state, so a cold `/p/` link left the browser as the only way out, on phone and desktop. It now has Back (pop, else `go('/')`) when `showBackButton` is true. The owner's tab passes false, so it is unchanged there.
  10. After the add's awaits, `ref` was used to clear checkout state, which throws if the page has been left. Those notifiers are now read before the first await. The product tiles on 2b (`_ProductTile`), 4b (the catalogue tile) and 4a ("More from this store") now build their link with `productLocation`, which leaves out an empty `?storeId=`.
- **Checked and correct, not changed:** Buy now pushes `/CheckOut`, and checkout's back is `canPop() ? pop() : go('/')` (`checkout.dart:719`, `delivery_cart.dart:780`), so back returns to the product. Every back control on 1d, 4a, 2b and 4b (`_MediaBackButton`, `_Breadcrumb`, `_CoverBackButton`, desktop `_BackButton`) goes to `/` when there is nothing to pop. Sold out passes null callbacks to both actions. What the add writes is unchanged: the duplicate check, `addToCartSafe` with quantity 1 (RPC, retry queue), and the direct and cart checkout clears. Buy now's writes are unchanged.
- **Planned:**
  - `bug`: disable both actions on 1d and 4a when the store row the page already loads is inactive, instead of letting the RPC refuse the tap.
  - `bug`: after an `out_of_stock` or `product_missing` refusal, invalidate `getProductDetailById` so the button turns to "Out of stock" without a reload.
  - `risk`: the floating snackbar sits over 1d's docked buttons for its 4 seconds. Moving the dock to `Scaffold.bottomNavigationBar` would lift the snackbar above it; that needs a visual check first.
  - `risk`: give the 2b and 4b grids a real load-failed state once platform rethrows `getProductsFamily`.
- **Needs from the lead:**
  - Strings (both used in `lib/ui/store/products/components/product_detail_actions.dart`, `_cartFailureMessage`):

    | getter | kind | en | ar | used at |
    |---|---|---|---|---|
    | `productCartOtherStore` | get | Your cart has items from another store. Check out or clear it before adding from this one. | سلتك فيها منتجات من متجر آخر. أكمل طلبها أو أفرغها قبل الإضافة من هذا المتجر. | `product_detail_actions.dart:122` |
    | `productCartQueued` | get | No connection. This is saved on your device and will be added to your cart when you're back online. | لا يوجد اتصال. حُفظ هذا على جهازك وسيُضاف إلى سلتك عند عودة الاتصال. | `product_detail_actions.dart:128` |
  - Optional, for consistency across the app: the snackbar action says "Checkout" but opens the cart, here and in discovery's grid. If a `viewCart` string is wanted ("View cart" / "عرض السلة"), both call sites should switch together.
  - Map stamp: `docs/engineering/teams/storefront.md` line 3 now reads 2026-09-15. Fill in the commit sha when you commit.
  - No routes, tokens or shell changes are needed.
- **Needs from other teams:**
  - `platform` -> `lib/helpers/streams_providers.dart`: three providers turn failures into empty or null. Because of that, a network failure reads as "not available":
    - `getProductDetailById` (:805-811): rethrow, keeping `[]` for a missing row. 1d/4a's error state is already built for it.
    - `getProductsFamily` (:848-850): 2b/4b show "No products found" when the fetch failed.
    - `resolvedProfileStoreProvider` (:149-154): the store page shows "not available" when the lookup failed.
  - `platform` -> `lib/Widgets/empty_states.dart` `noProducts`: its second line is `readyToStartSelling`, which has a getter (`app_localizations.dart:4809`) but no `en` or `ar` entry, so every empty store grid on 2b/4b shows a blank line in both languages. It is also seller copy on a shopper's page. It needs a shopper variant, or the line dropped when `showAddProductButton` is false.
  - `discovery` -> `ui/pages/product discovery/components/product_grid.dart` `handleAddToCart` has the same defects fixed here:
    - Signed out, `context.go('/SignInPage')` (:178) has no `from` and discards the stack.
    - A throw from `isProductInCart` (:199) is uncaught.
    - The `addToCart` wrapper throws the server's English message, so every refusal shows the generic `searchAddToCartFailed`.
    - There is no double-tap guard (two units).
    - Snackbars queue.
  - `commerce` -> for information: Add to cart on the product page no longer opens `/CartPage` by itself; the cart is one tap away on the snackbar. We now depend on the RPC error codes above staying stable.
- **Needs from the CTO:** none
- **Files touched:**
  - `lib/ui/store/products/components/product_detail_actions.dart`
  - `lib/ui/store/products/components/product_detail_dock.dart`
  - `lib/ui/store/products/detail_page.dart`
  - `lib/ui/store/products/web/product_detail_desktop.dart`
  - `lib/ui/pages/StoerViews/profile_view.dart`
  - `lib/ui/pages/StoerViews/components/store_products_grid.dart`
  - `lib/ui/pages/StoerViews/web/store_profile_desktop_catalogue.dart`
  - `docs/engineering/teams/storefront.md`
  - `docs/engineering/reports/storefront.md`
- **Verified:**
  - `bash tool/team_verify.sh --team storefront <the 7 Dart files>`:
    ```
    == lane     ok    every file is storefront's
    == parse    ok    7 Dart file(s) parse
    == strings and invisible characters
      ok    invisible characters: 7/7 files add none
      FAIL  missing string getter `productCartOtherStore`, used at lib/ui/store/products/components/product_detail_actions.dart:122
      FAIL  missing string getter `productCartQueued`, used at lib/ui/store/products/components/product_detail_actions.dart:128
      ok    strings: 36 uses checked against 1512 AppLocalizations members, 2 missing
      ok    l10n: keys en 1526 -> 1527, ar 1571 -> 1571; Arabic characters 29102 -> 29102 (+0); parity en-only 11 -> 11, ar-only 56 -> 55
    == owners   ok    468  total
    ```
    The two FAILs are exactly the strings requested above.
  - `app_localizations.dart` changed from HEAD while this task ran, and storefront did not edit it. The first gate run (5 files) reported it unchanged; the second shows one more `en` key. Someone else is editing it in parallel; check that before adding the two strings.
  - Every existing key used has an `en` entry, an `ar` entry and a getter: `addedToCart` (538/2398/4346), `checkout` (78/2073/4735), `productAlreadyInCart` (255/2484/4741), `cartBlockedStoreClosed`, `cartBlockedMixedStores`, `cartBlockedProductUnavailable` (1988-1991/3836-3839/4871-4873), `outOfStock` (535/2395/4345), `searchAddToCartFailed` (1302/3159/5312), `retry` (192/2470/4391), `somethingWentWrong` (519/2476/4397), `back` (543/2483/4740).
  - RPC codes read from `20260318_marketplace_reliability.sql:259-364`; the client adds `queued_for_retry` and `cart_write_failed` (`cart_repository.dart:134,143`).
  - `ProductActionDock` has one caller (`detail_page.dart`).
  - The sign-in `from` is validated by `AuthRedirectConfig.safeInAppPath`, which accepts `/product/<id>?storeId=<id>`.
- **Not verified:**
  - Rendering: the spinner in the 50/52-high buttons, and the snackbar over 1d's dock.
  - Runtime behaviour of any tap.
  - The signed-in add, and the sign-in round trip back to the product.
  - Type checking: analyze was not run. The new `show User` import from `supabase_flutter` and the `ValueListenableBuilder` wrappers are unchecked beyond parsing.
