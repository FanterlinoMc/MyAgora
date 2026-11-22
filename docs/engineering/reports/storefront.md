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

## 2026-09-15 - Load failures stop reading as "not available" / "No products found" (second pass)
- **Built:** none (fixes only)
- **Fixed:**
  1. **A store that failed to load looked identical to a store that does not exist.** `ProfileView`'s `_ProfileMessage` (used by both 2b and 4b, since both compositions share `resolved()`) always showed `storeProfileMissingTitle/Body`. It now takes a `failed` flag: the `resolvedProfileStoreProvider` error branch passes `failed: true` and gets `somethingWentWrong` with no body (a second sentence claiming the store is unavailable would not yet be true); the genuinely-null-data branch is unchanged. Both keep Retry (invalidates `resolvedProfileStoreProvider`) and, when `showBackButton`, Back — unaffected, since that gate already existed and already covered a cold `/p/` link.
  2. **A failed product grid said "No products found."** `StoreProductsSliver` (2b) and `StoreDesktopProductsSliver` (4b) both called `EmptyStates.noProducts` on `storeProfileProductsProvider`'s error branch — the "ready to start selling" empty-catalogue copy, on a fetch that never returned. Both now call `EmptyStates.genericEmpty` with `somethingWentWrong` / `productsLoadFailedBody` and Retry, invalidating the same `getProductsFamily((storeId, productType: ''))` the grid watches, so Retry re-runs the exact query that failed.
  3. **Product detail (1d/4a): confirmed already correct**, not changed. `_MissingState(failed: true)` (built 2026-09-15) is reachable from `getProductDetailById`'s `AsyncError` branch on both the phone and the centred desktop composition, shows `somethingWentWrong` with Retry and no "removed" body, and the genuinely-empty-result branch keeps `productMissingTitle/Body`. Reworded a comment at `detail_page.dart` that described the old swallow-to-`[]` behaviour instead of this contract.
  4. **`ProductRepository.searchProducts` swallowed every error into `[]`**, same class of bug as `getDiscoveryProducts` before its 2026-09-14 fix. It now rethrows (PGRST205, an unmigrated database, still returns `[]`), matching `getDiscoveryProducts`. Checked all three callers first (`getProductSuggtion`, `getProductDetail`, `getRandomProduct`, all in platform's `streams_providers.dart`): each already wraps the call in its own try/catch that returns an empty result, so this is a repository-contract fix with no caller change needed and no observable behaviour change today — none of them is a Search surface (Search runs on `getDiscoveryProducts`, already fixed). Recorded as fixed rather than as restoring a real user-facing signal.
  5. **After an `out_of_stock` or `product_missing` cart refusal, the dock still offered Add to cart** for stock the server had just refused. `addProductToCart` now invalidates the `getProductDetailById` **family** (not one `ProductDetailParams` member) on those two codes: the action doesn't know whether the page that called it is watching `storeId: product.storeId` or `storeId: null` (`productLocation` drops an empty store id, and the legacy `/DetailPage` route can carry none at all), so invalidating a specific member could invalidate one nobody is watching. The container is captured before the first `await`, same reasoning as why `cartRepo`/`directCheckout`/`cartCheckout` already were: a disposed `WidgetRef` throws, but the `ProviderContainer` outlives the widget.
- **Checked and correct, not changed:** `storeProfileProductsProvider`'s `whenData` passes an `AsyncError` through unchanged, so both grids' new error branches are genuinely reachable once `getProductsFamily` rethrows. `product_detail_desktop.dart`'s `_MoreFromStore` reads the same provider with `.valueOrNull` and renders `SizedBox.shrink()` on `null`, so a failed fetch there quietly hides the rail rather than showing a wrong message — no fix needed, but it also means a shopper gets no sign that "more from this store" failed to load, left as a planned item below.
- **Planned:**
  - `risk`: `_MoreFromStore` (product_detail_desktop.dart) drops silently on a failed `storeProfileProductsProvider` fetch instead of a load-failed row. Low priority: it is a secondary rail, not the primary content.
  - `risk`: `searchStores` and `getStoresInBounds` still swallow errors into `[]` (store_repository.dart:309-312, :345-348), carried over from the 2026-09-13 baseline.
  - `bug`: disable both product actions when the store row the page already loaded is inactive, instead of letting the RPC refuse the tap (carried over from 2026-09-15).
- **Needs from the lead:**
  - String (used in `lib/ui/pages/StoerViews/components/store_products_grid.dart:63` and `lib/ui/pages/StoerViews/web/store_profile_desktop_catalogue.dart:507`):

    | getter | kind | en | ar | used at |
    |---|---|---|---|---|
    | `productsLoadFailedBody` | get | These products could not be loaded. | تعذّر تحميل هذه المنتجات. | `store_products_grid.dart:63`, `store_profile_desktop_catalogue.dart:507` |
  - No routes, tokens or shell changes are needed.
- **Needs from other teams:**
  - `platform` -> `lib/helpers/streams_providers.dart:620-628` `getProductDetail`: still swallows `searchProducts`'s (now thrown) error into `[]`. For information only: `detail_page.dart` stopped calling it as a fallback on 2026-09-14, but merchant's `edit_product.dart:374` and our own dead `stores.dart:186` and legacy `product_row.dart:274` still invalidate/refresh it.
  - `platform` -> confirmed no action needed: the contract items for `getProductDetailById`, `getProductsFamily` and `resolvedProfileStoreProvider` are exactly what this pass built against. If platform's rollout lands after this, our error branches were already reachable in the current code (verified `whenData` and `.when` pass `AsyncError` through), so no re-check should be needed on our side — flagging in case platform's implementation shapes the error differently than a plain rethrow.
- **Needs from the CTO:** none
- **Files touched:**
  - `lib/services/supabase/database/repositories/product_repository.dart`
  - `lib/ui/pages/StoerViews/profile_view.dart`
  - `lib/ui/pages/StoerViews/components/store_products_grid.dart`
  - `lib/ui/pages/StoerViews/web/store_profile_desktop_catalogue.dart`
  - `lib/ui/store/products/components/product_detail_actions.dart`
  - `lib/ui/store/products/detail_page.dart`
  - `docs/engineering/teams/storefront.md`
  - `docs/engineering/reports/storefront.md`
- **Verified:**
  - `bash tool/team_verify.sh --team storefront <the 6 Dart files + the map>`:
    ```
    == 7 file(s) for storefront
    == lane     ok    every file is storefront's
    == parse    ok    6 Dart file(s) parse
    == strings and invisible characters
      ok    invisible characters: 7/7 files add none
      FAIL  missing string getter `productsLoadFailedBody`, used at lib/ui/pages/StoerViews/components/store_products_grid.dart:63, lib/ui/pages/StoerViews/web/store_profile_desktop_catalogue.dart:507
      ok    strings: 40 uses checked against 1515 AppLocalizations members, 1 missing
      ok    l10n: keys en 1529 -> 1531, ar 1573 -> 1575; Arabic characters 29217 -> 29266 (+49); parity en-only 11 -> 11, ar-only 55 -> 55
    == owners   ok    468  total
    ```
    The one FAIL is exactly the requested string above.
  - Confirmed `ProviderContainer.invalidate(Family)` invalidates every currently-instantiated member of that family (`riverpod-2.6.1/lib/src/framework/container.dart:289-306`; `pubspec.yaml` pins `flutter_riverpod: ^2.6.1`), so `container.invalidate(getProductDetailById)` is a valid call and reaches whichever `ProductDetailParams` the page is actually watching regardless of its `storeId`.
  - Grepped every caller of `searchProducts(` in `lib/`: three, all in platform's `streams_providers.dart`, all already catching generically into an empty result.
  - Confirmed `_MoreFromStore` (`product_detail_desktop.dart:663-664`) reads `storeProfileProductsProvider` with `.valueOrNull` and short-circuits on `null`, so it neither breaks nor gains a message from this change.
  - Existing strings reused: `somethingWentWrong` (519/2476/4397 in the previous pass's line numbers, re-read this pass), `retry`, `back`, `storeProfileMissingTitle/Body`, `productMissingTitle/Body` all have an `en` entry, an `ar` entry and a getter.
- **Not verified:**
  - Rendering: icon choice (`Icons.cloud_off_rounded`), spacing when `_ProfileMessage`'s body line is omitted, and the two grids' `genericEmpty` layout against 2b's 122-tall tiles and 4b's 168-tall tiles.
  - Runtime behaviour: no query was actually forced to fail, no cart refusal was actually triggered.
  - Whether platform's in-parallel change to the four contract providers shapes its `AsyncError` in a way our `.when`/`.valueOrNull` handling doesn't expect.
  - Analyze was not run.

## 2026-09-15 - 2b phone store page: product category tabs over the grid
- **Built:**
  - Category tabs on the phone store page (2b, below 900): "All categories" first, then each category the store's active products carry, filtering the grid. Drawn inside the existing pinned header, under the Products / Feed bar, so they stay reachable while scrolling the goods. Shown only when Products is the section, the grid has data (`.when` with the grid's own defaults, so neither loading nor a failed fetch draws them) and there are two or more categories. The load-failed state (`productsLoadFailedBody` + Retry), loading and empty states are unchanged. Files: `components/store_profile_sections.dart` (`StoreCategoryTabs`, `_CategoryTab`), `profile_view.dart` (`_SectionBarDelegate` now takes `storeId`, `barHeight`, `bandHeight`, `categories`), `components/store_products_grid.dart` (`StoreProductsSliver` filters, and takes `minExtent`).
  - One derivation for both compositions: `storeCatalogueCategoryProvider` and `storeCatalogueCategories` were lifted unchanged out of `web/store_profile_desktop_catalogue.dart` into `components/store_products_grid.dart`, plus `storeCatalogueActiveCategory` and `storeCatalogueFiltered` split out of 4b's `storeCatalogueView` (which now copies the filtered list and sorts it, the same result as before). The selection is a family keyed by store id, shared by 2b and 4b, so a window crossing 900 keeps the choice. The phone grid keeps DB order; it does not take 4b's sort.
  - Look: spec 1a's filter pill (6/12 padding, r9, 7 gap, 12/600 label, accent fill with navy label when chosen), each pill centred in a 44-high hit target. The list is horizontal, so its order mirrors in Arabic by itself. Labels ellipsise at 180. No counts on the pills.
  - Scroll: changing tab never scrolls to the top of the store. If the page is scrolled past the header's pin point, it settles exactly there, so the chosen category starts under the pinned header. Otherwise it does not move. While the tabs show, the grid reserves at least the viewport less the header and bottom inset (as bottom padding), so a short category cannot clamp the header back down to the store's identity.
- **Fixed:** 4b's category menu showed the stored English category name to Arabic readers. The selected label and the menu entries now go through `localizedCategoryTitle`; the value selected stays the lower-cased stored label. Layout unchanged.
- **Planned:**
  - Key `storeProfileSectionProvider` by store id, as the category provider is. Two stacked profiles still share the Products / Feed choice (known issue).
  - A shorter first-tab label ("All" / "الكل") if the lead prefers it to the reused `storeAllCategories` ("All categories" / "كل الفئات"). It is one getter, and a swap in `StoreCategoryTabs.build`.
- **Needs from the lead:** none. No new strings: the first tab reuses `storeAllCategories`, and category names reuse `localizedCategoryTitle`. No tokens: the 44 hit target is a file-local constant (`_categoryTabTarget`), since `AgoraTokens.minTarget` is 38 and no 44 token exists. Say if it should become a token.
- **Needs from other teams:** none. No repository or model signature changed. `ProfileView(store, showBackButton, onRefreshStore)` is unchanged, so merchant's `OwnerStorefrontPage` needs nothing.
- **Needs from the CTO:** none
- **Files touched:**
  - `lib/ui/pages/StoerViews/profile_view.dart`
  - `lib/ui/pages/StoerViews/components/store_products_grid.dart`
  - `lib/ui/pages/StoerViews/components/store_profile_sections.dart`
  - `lib/ui/pages/StoerViews/web/store_profile_desktop_catalogue.dart`
  - `lib/ui/pages/StoerViews/web/store_profile_desktop.dart` (import `show` clause only)
  - `docs/engineering/teams/storefront.md`
  - `docs/engineering/reports/storefront.md`
- **Verified:**
  - `bash tool/team_verify.sh --team storefront <the 5 Dart files + the map + this report>`, final run:
    ```
    == 7 file(s) for storefront
    == lane
      ok    every file is storefront's
    == parse
      ok    5 Dart file(s) parse
    == strings and invisible characters
      ok    invisible characters: 7/7 files add none
      ok    strings: 26 uses checked against 1517 AppLocalizations members, 0 missing
      ok    l10n: keys en 1532 -> 1533, ar 1576 -> 1577; Arabic characters 29287 -> 29367 (+80); parity en-only 11 -> 11, ar-only 55 -> 55
    == owners
      ok    468  total
    PASS
    ```
    The l10n line is not this task's: storefront never edited `lib/l10n/app_localizations.dart`. The earlier runs in this task reported it "unchanged from HEAD", so a concurrent edit (the lead's or another team's) landed during the task. This change adds no string and uses only getters already at HEAD.
  - Imports checked against the SDK: `material.dart` / `widgets.dart` re-export neither `RenderSliver` nor `listEquals`, so `package:flutter/rendering.dart show RenderSliver` (sections) and `package:flutter/foundation.dart show listEquals` (profile_view) are needed, not redundant. `productCategoryLabel` is removed from the catalogue's `show` because nothing there uses it now. `store_profile_desktop.dart` gets `storeCatalogueCategories` from the grid file's `show`.
  - Filter equivalence with 4b's old code: the old `storeCatalogueView` treated a key missing from the lower-cased category set as All. `storeCatalogueActiveCategory` does the same, and also treats `''` as All, so uncategorised products (label `''`) can never be selected by a key. They appear only under All.
  - Pinned header height (the delegate's `minExtent == maxExtent == barHeight + bandHeight`, and its Column children are exactly those two `SizedBox`es):
    - English 1×: bar 12 + 14×1.35 (18.9) + 9 + 3 = 42.9. Pill max(29, 12×1.35 + 12 = 28.2) = 29. Band max(44, 29) + 2×2 = 48. Header 90.9.
    - Arabic 1×: label 10×1.45 = 14.5, so pill 29 and band 48. Header 90.9.
    - English 2× text: bar 61.8, pill 44.4, band 48.4, header 110.2.
    - The painted pill (29) sits 7.5 inside its 44 target, 9.5 from each hairline. The label line never exceeds pill − 12.
  - Width: the strip is a horizontal `ListView`, so it cannot overflow. At 320 the content between the 18 insets is 284, and the widest pill (12 + 180 + 12 = 204) fits. At 424 it is 388. The section bar and the grid's tile arithmetic are unchanged.
  - Reserved extent: grid extent = 14 + rows×tile + 12×(rows − 1). Bottom padding = max(26, minExtent − grid extent), with minExtent = viewport − header − bottom inset. So total scroll extent ≥ pin point + viewport, and the jump to the pin point stays in range after any category change.
  - `_keepPlace` finds the right objects, checked in the Flutter SDK source. `findAncestorRenderObjectOfType<T>` (`packages/flutter/lib/src/widgets/framework.dart:5160-5170`) walks ancestor elements and returns the first `RenderObjectElement` whose render object `is T`. The `SizedBox` and `Column` between the strip and the header have box render objects, so they are skipped. The header's element is `_SliverPersistentHeaderElement extends RenderObjectElement` (`sliver_persistent_header.dart:250`), whose render object is `_RenderSliverPinnedPersistentHeaderForWidgets extends RenderSliverPinnedPersistentHeader` (`:438`), so that is what the lookup returns. The strip's horizontal `ListView` is below the `build` context, so neither lookup lands on it. `header.constraints` is read only in the tap callback, never during build.
  - The `LayoutBuilder` wraps the `RefreshIndicator` (`LayoutBuilder > RefreshIndicator > CustomScrollView`), so the indicator and its scroll view are still directly paired.
- **Trade-off for the lead (kept deliberately, reviewed):** the reserved extent leaves blank room under a category shorter than the screen, about 405 px under two tiles on a 700-high viewport, whether or not the shopper had scrolled. Dropping it removes the blank room, but then choosing a short category from deep in the grid clamps the offset once the shorter list lays out. The pinned header drops back down the screen with the store's identity above it, which is what the brief rules out. Clamping `jumpTo` to `position.maxScrollExtent` does not help: at tap time that is still the longer list's maximum. If the lead prefers no blank room, delete `minExtent` (grid), `gridMinExtent` and its `LayoutBuilder` (profile_view), and keep `_keepPlace`.
- **Not verified:**
  - Rendering and feel: pill contrast in light theme, the double hairline (under the section bar and under the strip), and the jump on a real device.
  - Arabic coverage of category names: `localizedCategoryTitle` maps the *store*-category vocabulary (`_categoryLabelKeys`: Fashion, Tech Stores, ...). Tab labels are product groups from `products.category`, and a group outside that vocabulary falls back to its stored English, on 2b and 4b alike. That is an honest fallback, but "Arabic readers see Arabic" holds only for groups that overlap store categories. Mapping product groups would be discovery's `category_theme.dart` plus lead strings, and is not requested here.
  - Analyze was not run: type errors, if any, are not caught by the gate.

## 2026-09-15 — Server-side store search and paging (feature 8), unpriced store counts (feature 12), opening hours model (feature 11)
- **Built:**
  - **Paged product search:** `ProductRepository.searchProductsPage({String query = '', String category = 'All', String location = 'All', double? minPrice, double? maxPrice, String sort = 'newest', int offset = 0, int pageSize = kSearchPageSize})` returns `Future<SearchPage<ProductModel>>`.
    - The product set matches `getDiscoveryProducts`: `product_type = DELIVERY`, `is_active`, the folded `or=(name.imatch."…",description.imatch."…")` and `category` eq.
    - `location` filters on the **store's** city on the server, through `select('*,stores!inner(city)')` plus `stores.city=imatch.<anchored folded pattern>`. The only foreign key from `products` to `stores` is `products.store_id` (init:94).
    - A null price bound means no bound, so the `1e12` stand-in is no longer needed.
    - `sort` takes the existing tokens (`newest` is the default, and an unknown token also sorts newest), with `id` ascending as the tiebreaker.
  - **Paged store search:** `StoreRepository.searchStoresPage({String query = '', String category = 'All', String location = 'All', Iterable<String> alsoIncludeStoreIds = const [], bool activeOnly = true, int offset = 0, int pageSize = kSearchPageSize})` returns `Future<SearchPage<StoreModel>>`. It replaces the Dart filtering in discovery's `_storeMatches` over the whole `getStores` stream.
    - Filters: `is_active` (on by default), and `city` matched as a whole value when `location` is set.
    - Match rule: the store's id is in `alsoIncludeStoreIds`, **or** the store matches on its own: its category (one entry of the comma list, folded) **and** the query words, folded, found in `business_name`, `description`, `category` or `city` (the four fields `_storeMatches` checks).
    - Every value is double-quoted inside `or=`, and the URL is `or=(id.in.(…),and(category.imatch."…",or(…)))`.
    - At most 150 ids are kept (`maxIncludedStoreIds`), in the caller's order. Past that, `partial` is true.
    - Order: `business_name` ascending, then `id`.
  - **Paging contract (both methods):** range paging.
    - `pageSize` defaults to `kSearchPageSize` = 30 and is clamped to 1…`kSearchPageSizeMax` (100).
    - Each request is `.range(offset, offset + pageSize)`, which fetches one probe row past the page. `hasMore` is true when that row arrives, and it is dropped from `items`.
    - Ask for `page.nextOffset` next. No count query is made per page.
    - Errors are rethrown. PGRST205 (no table) returns an empty page.
  - **Feature 12, the unpriced count:** `ProductRepository.countMatchingProductsByStore({String query = '', String category = 'All', String location = 'All', int maxRows = 2000})` returns `Future<StoreProductMatchCounts>` (`counts: Map<storeId, int>`, `totalProducts`, `truncated`, `storeIdsByCount`).
    - It applies the same filters as `searchProductsPage` **with no price**.
    - It selects only `store_id`, in id order, 500 rows per request. The first request asks for `CountOption.exact`, so `truncated` is exact whatever the server's `max-rows`.
    - PostgREST cannot group rows without a migration, so the tally is made in Dart over the one column.
    - Today the Stores half is derived from the *priced* product page: `_storeMatches` counts `discoveryProductsStreamProvider` rows, and that provider sends `discoveryPriceRangeProvider`. So a price set on Products narrowed the Stores list and its counts. This method is how it stops.
  - **`lib/Models/search_page.dart`** (new, pure Dart): `SearchPage<T>`, `StoreProductMatchCounts`, the page-size constants and `clampSearchPageSize`, and the anchored folded patterns `foldedEqualsPattern` / `foldedListEntryPattern`. Both are built on `foldedMatchPattern`, and both drop the end anchor for a value longer than its 32-character cap.
  - **Opening hours (feature 11):** `lib/Models/opening_hours.dart` (new, pure Dart, no imports).
    - **Types:** `OpeningDay` (sat…fri, plus `key`, `dateTimeWeekday` and `fromDateTimeWeekday`) and `OpeningRange(open, close)`, in minutes, where close runs 0-1440 and close < open means overnight.
    - **`OpeningHours`** (immutable, all seven days): `OpeningHours(Map<OpeningDay, List<OpeningRange>>)`, `static OpeningHours? tryParse(Object? raw)`, `static OpeningHoursIssue? checkJson(Object? raw)`, `OpeningHoursIssue? validate()`, `Map<String, dynamic> toJson()`, `closedAllWeek`.
    - **Open-now logic:**
      - `OpeningState stateAt({required OpeningDay day, required int minute})` is pure: `isOpen`, `nextChangeDay`, `nextChangeMinute`, `minutesUntilChange`. The ranges from the day before through a week ahead are merged, so a `24:00` close followed by a `00:00` open is one stretch, not a change.
      - `OpeningStatus? statusAt(DateTime instant)` gives `isOpen`, the Cairo `day` and `minute`, `cairoOffset`, `nextChangeUtc`, `nextChangeDay` and `nextChangeMinute`, and prints with `formatOpeningMinute`.
      - "Never changes" (open 24/7, or closed all week) gives a null next change.
    - **Cairo time:** nothing in `lib/` computes it. `dashboard_data.dart` uses the device zone on purpose, and there is no `package:timezone`.
      - `cairoUtcOffset(instant)` encodes IANA tzdata `Rule Egypt 2023 max`: summer time starts on the last Friday of April at 00:00 and ends on the last Thursday of October at 24:00. UTC+2 otherwise.
      - It answers **only from 2023-01-01 to 2028-01-01 UTC** and returns null outside that window, so `statusAt` then claims nothing.
      - `cairoWallToUtc` resolves October's repeated hour to the summer instant, and April's skipped hour to the switch.
    - **`StoreModel`:** `final OpeningHours? openingHours` (an optional constructor parameter).
      - `fromMap` reads `opening_hours` through `tryParse`, which never throws.
      - `toMap` emits `opening_hours` **only when the model has hours**.
      - `copyWith(openingHours:, clearOpeningHours:)`.
    - **`StoreRepository` writes:**
      - `createStore` / `updateStore` validate first (`InvalidOpeningHoursException(issue)`). When `opening_hours` was sent and PostgREST answers PGRST204 naming it, they retry once without it.
      - New `Future<bool> updateOpeningHours(String storeId, OpeningHours? hours)` writes only that column (null clears it). It returns false on PGRST204 (not migrated, nothing saved) and throws `InvalidOpeningHoursException` before sending a bad value.
- **Fixed:** none (feature work). No existing signature or query changed: `getDiscoveryProducts`, `searchProducts` and `searchStores` are untouched. `searchStores` still swallows errors into `[]`; the new methods rethrow.
- **Planned:**
  - Once discovery moves Search onto the paged methods, retire the 200-row `searchStores('')` browse use and the uncapped `getStores` stream in Search. Those belong to discovery and platform, so this is noted here, not done.
  - Rule 11 deletions (below) once the lead runs them.
- **Needs from the lead:**
  - **Delete four dead files.** My shell delete was refused by the permission classifier. Nothing in `lib/` or `test/` imports any of them, checked by path (including relative and conditional imports; the two `features/product` files import only each other):
    - `lib/Models/business_model.dart`
    - `lib/providers/stores_providers.dart` (also removes a dead `searchStores` caller)
    - `lib/features/product/data/product_repository.dart`
    - `lib/features/product/providers/product_repository_provider.dart`
    - Then remove their OWNERS lines: `lib/features/product/`, `lib/providers/stores_providers.dart`, `lib/Models/business_model.dart`.
  - **OWNERS:** as the brief directed, I added two lines in the storefront block, after `lib/Models/store.dart`: `lib/Models/opening_hours.dart storefront` and `lib/Models/search_page.dart storefront`. OWNERS already carried another team's uncommitted change, and that change was left alone.
  - **Strings:** none. This is data layer only.
- **Needs from other teams:**
  - **discovery → `lib/ui/pages/product discovery/search_providers.dart`:** move Search onto the new methods. The exact changes:
    1. Add the unpriced counts, which deliberately do not watch `discoveryPriceRangeProvider`:
       ```dart
       final searchStoreMatchCountsProvider =
           FutureProvider.autoDispose<StoreProductMatchCounts>((ref) =>
               ref.watch(productRepositoryProvider).countMatchingProductsByStore(
                     query: ref.watch(discoverySearchQueryProvider),
                     category: ref.watch(discoveryCategoryProvider),
                     location: ref.watch(discoveryLocationProvider),
                   ));
       ```
    2. Replace `_storeMatches` and `searchStoreResultsProvider`'s `getStores` / `_searchProductRowsProvider` inputs with pages:
       ```dart
       final counts = await ref.watch(searchStoreMatchCountsProvider.future);
       final page = await ref.watch(storeRepositoryProvider).searchStoresPage(
         query: query, category: category, location: location,
         alsoIncludeStoreIds: counts.storeIdsByCount, offset: offset);
       // SearchStoreResult(store: s, matchingProducts: counts.counts[s.id] ?? 0)
       ```
       Show "N+" when `counts.truncated`, and say the list may be incomplete when `page.partial`.
    3. Products: `searchProductsPage(query:, category:, location:, minPrice: range.start <= 0 ? null : range.start, maxPrice: range.end >= kSearchPriceFullRange.end ? null : range.end, sort: repositorySortToken(order), offset:)`. The location pass in `enrichDiscoveryProducts` is then redundant; its store enrichment (name, rating) is still needed. `hasMore` replaces `truncated` / "200+".
    - **Behaviour changes to decide on:**
      - Stores are active-only by default, where `getStores` shows inactive stores too.
      - Store order is Postgres collation, not `foldForSearch` order, so hamza spellings may sort apart. Do not re-sort paged lists in Dart.
      - Closest has no server order, so with paging it can only sort the rows already loaded.
      - `matchingProducts` now counts every match regardless of price (feature 12).
      - The category facet counts (`searchCategoryFacetsProvider`) are still capped at 200 rows and priced; out of scope here.
  - **platform → `lib/helpers/streams_providers.dart`:** `discoveryProductsStreamProvider` can call `searchProductsPage` with a null `maxPrice` and drop `_kDiscoveryUncappedMaxPrice`, or stay as it is. Nothing is forced.
  - **merchant:**
    - The hours editor builds an `OpeningHours`, shows `validate()`'s issue, and saves with `updateOpeningHours(storeId, hours)`. `false` means "hours can't be saved until the update is applied". Catch `InvalidOpeningHoursException`.
    - A store form that saves through `updateStore` with a model it built itself sends no `opening_hours`, so it cannot erase them. To keep hours in a round trip, copy `openingHours` from the loaded store.
  - **discovery + storefront screens:**
    - "Open now": `store.openingHours?.statusAt(DateTime.now())`. Null means show `working_hours` verbatim.
    - Otherwise `isOpen`, plus `nextChangeDay` and `formatOpeningMinute(nextChangeMinute!)` for "Closes 02:00" / "Opens Sat 09:00". Those strings are the screens' to request.
  - **backend (proposal, no SQL written):**
    - Confirm the two PostgREST shapes that were never run live: the `stores!inner(city)` embed with `stores.city=imatch`, and `or=(id.in.(…),and(…,or(…)))`.
    - Indexes, when the tables grow:
      - `products (product_type, is_active, created_at DESC, id)` and `products (product_type, is_active, price, id)` for the paged sorts
      - `stores (is_active, business_name, id)`
      - `products (store_id)`, if Postgres has not already indexed the FK (it does not do so automatically)
      - `pg_trgm` GIN on `products.name` / `description` and on `stores.business_name` / `description`, for the `imatch` scans
    - Proposed, needs CTO approval: a server-side `store_is_open_now(opening_hours)` using `AT TIME ZONE 'Africa/Cairo'`, which would remove the client's dated DST window.
- **Needs from the CTO:**
  - No new decision. `updateOpeningHours` returns true only after migration 10 (`20260916_store_opening_hours.sql`) is applied.
  - Note: the client's Cairo summer-time rule is valid only through 2027. Egypt's rule must be re-checked before extending that window.
- **Files touched:**
  - `lib/Models/opening_hours.dart` (new)
  - `lib/Models/search_page.dart` (new)
  - `lib/Models/store.dart`
  - `lib/services/supabase/database/repositories/product_repository.dart`
  - `lib/services/supabase/database/repositories/store_repository.dart`
  - `docs/engineering/OWNERS` (two lines added)
  - `docs/engineering/teams/storefront.md`
  - `docs/engineering/reports/storefront.md`
  - Deleted: none (refused; listed above).
  - Outside the repo: `%TEMP%\myagora_opening_hours\` (a copy of `opening_hours.dart` and `bin/check.dart`).
- **Verified:**
  - `bash tool/team_verify.sh --team storefront` on the five Dart files plus `docs/engineering/teams/storefront.md` and `docs/engineering/reports/storefront.md`, final run after the `.or()` fix:
    ```
    == 7 file(s) for storefront
    == lane
      ok    every file is storefront's
    == parse
      ok    5 Dart file(s) parse
    == strings and invisible characters
      ok    invisible characters: 7/7 files add none
      ok    strings: 0 uses checked against 1564 AppLocalizations members, 0 missing
      ok    l10n: keys en 1578 -> 1580, ar 1622 -> 1624; Arabic characters 30968 -> 30991 (+23); parity en-only 11 -> 11, ar-only 55 -> 55
    == owners
      ok    462  total
    PASS
    ```
    The l10n line is not this task's. Storefront never edited `app_localizations.dart`, and earlier runs in this task reported it "unchanged from HEAD", so another team's edit landed during the task. This change adds and uses no string. `docs/engineering/OWNERS` is left out of the gate because it is the lead's file (lane); `check_team_ownership.sh storefront` lists both new files.
  - **Standalone:** `opening_hours.dart` was copied to `%TEMP%\myagora_opening_hours` and run with `dart.exe run bin/check.dart`: **67 passed, 0 failed**. The run covered:
    - validation mirroring SQL, including backend's three literals
    - overnight ranges, `24:00` and `00:00` closes, a previous day's range past midnight, closed days, 24/7 and closed all week
    - summer-time switches for 2023, 2024 and 2026, and the offsets either side of each switch
    - both 2026 switch dates through `statusAt`, and unknown outside the window
    - The full output is in this task's final message.
  - **postgrest-2.6.0 source:**
    - `order()` appends to the existing `order` parameter, so the first call is primary. Nulls go last unless asked.
    - `range(from, to)` sends `offset=from` and `limit=to-from+1`, so `range(o, o+size)` is size+1 rows.
    - `count(CountOption.exact)` returns a `PostgrestResponse` with `data` and `count`. `count` is parsed from the part of `content-range` after the `/` (`postgrest_builder.dart:228-233`), which is the filtered total, not the page, so `truncated` is exact.
    - `.or()` uses `appendSearchParams`, so a second call sends a second `or=` parameter. The first version of `searchStoresPage` called it once per term when there were no ids. That relied on PostgREST ANDing repeated `or` parameters, which is unconfirmed, so it was changed before handoff: the category is now a plain `category=imatch.<entry>` filter, and the words are the only `or=`.
  - **Literal filter strings, printed standalone.** `%TEMP%\myagora_urls\bin\urls.dart` holds the repositories' term construction plus copies of `search_pattern.dart`, `search_text.dart` and `search_page.dart`. It was run with the query `أورجينال, (x)`, category `Hoteles & Travel` and city `Cairo`. The patterns are replaced by `""` below; every string had balanced parentheses and quotes, and every comma or parenthesis from the query is inside quotes:
    - stores, city: `city=imatch.^[[:space:]]*c<marks>a<marks>i<marks>r<marks>o<marks>[[:space:]]*$`
    - stores, with ids: `or=(id.in.(11111111-…,22222222-…),and(category.imatch."",or(business_name.imatch."",description.imatch."",category.imatch."",city.imatch."")))`
    - stores, with ids and no category: `or=(id.in.(…,…),business_name.imatch."",description.imatch."",category.imatch."",city.imatch."")`
    - stores, no ids: `category=imatch.(^|,)[[:space:]]*h…l[[:space:]]*(,|$)` plus `or=(business_name.imatch."",description.imatch."",category.imatch."",city.imatch."")`
    - products, city: `select=*,stores!inner(city)` plus `stores.city=imatch.^[[:space:]]*c…o[[:space:]]*$`
    - products, words: `or=(name.imatch."",description.imatch."")`, unchanged from `getDiscoveryProducts`
  - **Protecting ranking's and merchant's `updateStore` callers before the migration:** `toMap` emits `opening_hours` only when `openingHours != null`. A model carries hours only if it was read from a row that has the column (`fromMap`), or if a caller set them. So no existing caller sends the key to an unmigrated database, and the PGRST204 retry covers the one that sets them.
  - Dead-file proof: a grep over `lib/` and `test/` for `business_model`, `BusinessModel`, `stores_providers`, `product_repository_provider` and `features/product/` matched only the dead files themselves.
- **Not verified:**
  - No query was executed against Supabase. Unconfirmed live: the embedded `stores!inner` filter, nested `or`/`and` with `id.in`, `count` combined with `range`, and the anchored patterns' behaviour on real city and category values.
  - `flutter analyze` was not run. The query chains are `dynamic` (as in the existing methods), so a wrong method name would surface only at run time.
  - The tzdata rule was written from knowledge of the IANA file and matches the published 2023 and 2024 switch dates. It was not re-read from a live tzdata copy.

## 2026-09-15 — Store profile shows open/closed and the description; legacy `/Profile` retirement handed over (features 11, 14, 18)
- **Built:**
  - **Feature 11, the shared status text.** It is at `lib/ui/pages/StoerViews/components/opening_status_text.dart`, **not** `lib/ui/pages/profile/`: that folder is merchant's (OWNERS `lib/ui/pages/profile/ merchant`), so the lane check would refuse a file there. `StoerViews/` is already storefront's, so no OWNERS line is needed. **Discovery's import must point at this path.**
    - `String? openingStatusText(BuildContext context, StoreModel store, {DateTime? now})`, exactly as briefed.
    - `String? openingHoursStatusText(BuildContext context, OpeningHours? hours, {DateTime? now})`, for Near me: its rows are `near_me_data.dart` models carrying `workingHours`, not a `StoreModel`.
    - `openingStatusLineText(context, line)` and `openingDayLabel(context, day, {full})`. The weekday comes from intl `DateFormat.E`/`EEEE` for the app locale, on a January 2024 reference date; weekday names have no digits.
    - The time is `formatOpeningMinute`, ASCII digits in both languages. The sentence is not wrapped in `AgoraTokens.numerals`, which would force Roboto on Arabic prose.
  - **The pure variant choice** was added to `lib/Models/opening_hours.dart` (still no imports): `OpeningStatusVariant`, `OpeningStatusLine`, `openingStatusLineFor(OpeningStatus)` and `openingStatusLineAt(OpeningHours?, DateTime)`.
    - Null for no hours or an unknown Cairo offset.
    - Open with no next change is `open24Hours`; closed with none is `closed`.
    - "Opens 09:00" (no day) is used only when the opening is the same Cairo weekday **and** a later minute. A store open only on Saturdays, asked on Saturday after closing, reads "opens Sat 09:00", not "opens 09:00".
    - A close never carries a day, so a `24:00` close reads "closes 00:00".
  - **2b and 4b, hours.** `lib/ui/pages/StoerViews/components/store_opening_hours.dart`:
    - `StoreOpeningHoursBlock` is a 44-high status line (green dot when open) that expands to a Saturday-first weekly table. Today is bold, and each range is its own LTR `Text` so Arabic cannot print "23:00–09:00". Closed days and all-day ranges use the new strings.
    - When `statusAt` is null (outside the 2023–2028 window), the line reads "Working Hours" and still shows the table.
    - Placement: on 2b, under the identity row (`StoreProfileAboutBlock`, a new sliver in `profile_view.dart`); on 4b's card, collapsed, under the meta line. 4b's About tab shows the verbatim hours fact only when there are no structured hours: the card sits beside the tab and never scrolls away, so a second table there would put the same table on screen twice.
    - Without structured hours nothing changes: `working_hours` stays verbatim. `storeMetaLine` gained `{bool includeHours = true}`, and the identity row and card pass `includeHours: store.openingHours == null`, so the free text is not repeated beside the table. Merchant's dashboards do not call `storeMetaLine` (only a comment in `dashboard_header.dart:239`), and the default keeps the old line anyway.
    - **Refresh:** a one-shot `Timer` to just after the next minute boundary, re-armed after each tick, running only while `TickerMode.of(context)` is on, and cancelled on dispose. The owner's Business tab is an `IndexedStack` child, which is never disposed and is only paused through `TickerMode`, which does not stop timers.
  - **Feature 14, description.** `stores.description` is shown trimmed and hidden when blank.
    - 2b: in `StoreProfileAboutBlock`, 3 lines. A "More" button (existing `more` getter) appears only when a `TextPainter` says the text is cut off, and expands it in place.
    - 4b: on the card under the name and meta, clamped to 4 lines. The full text stays on the About tab, which exists exactly when a description does.
    - **No model or repository change was needed:** `StoreModel` already carries `description` in the constructor, `fromMap`, `toMap` and `copyWith`, and `updateStore`/`createStore` send `toMap`. Merchant does not need to send a diff.
  - **Feature 18, `/Profile`.**
    - **Callers:** a grep over `lib/`, `web/` and `test/` for `/Profile`, `'Profile'`, `goNamed`/`pushNamed('Profile')` and route-name constants matched only `router.dart:729-730`. No notification route, deep link or web file uses it (`ios/…/Runner.xcscheme`'s `"Profile"` is Xcode's build configuration). No caller needs changing.
    - **Legacy files (resolved by path):** `router.dart:51` imports `profile/profile_page.dart` (`StoreProfile`), which imports `product_row.dart`, `profile_feed.dart`, `profile_radio.dart` and `profile_textrow.dart` by relative path (profile_page.dart:16-19). Nothing else imports those four. The only other `StoreProfile` importer is our dead `lib/ui/WebUI/web_Profile.dart:12`. Once the route redirects and `web_Profile.dart` is deleted, all five are unreachable, as are the already dead `info_cloumn.dart`, `post.dart` and `widgets/profile_image.dart`. `ProfileView`, `/ProfileView` and `/p/:id` are untouched.
    - **Behaviour:** see Needs from the lead. `/Profile` goes to `/` for everyone. **This does not meet the owner half of the brief.** Neither shell can be told which tab to open: `NaviBar._selectedPage` and `MyTab._selected` are private state that starts on Ranked, and nothing reads a query parameter, `extra` or provider for it. Both shells are lead-held, and a redirect cannot know the owner's store id to use `/p/:id`. An owner lands one tap from Business. Nothing navigates to `/Profile` today, so no in-app path regresses.
- **Fixed:** `product_repository.dart` `countMatchingProductsByStore`: removed the `!` in `read >= total!` (lead's analyzer report, `unnecessary_non_null_assertion`). `total` is promoted to `int` on both branches of the `if (total == null)` before that line, so behaviour is unchanged.
- **Planned:**
  - Once the lead adds a shell initial-tab parameter (below), send owners from `/Profile` to Business.
  - Open question for the CTO: "Open · closes 23:00" says no day even when the close is days away (a store open continuously Monday to Thursday reads "closes 23:00" on Monday). The brief gives no day variant for closes, and it is rare. Adding one would be `storeHoursOpenClosesDayAt(day, time)` and one branch in `openingStatusLineFor`. **proposed — needs CTO approval**
- **Needs from the lead:**
  - **Strings** (5 getters; the gate's 5 missing-getter FAILs are exactly these):

    | getter | kind | en | ar | used at |
    |---|---|---|---|---|
    | `storeHoursOpenClosesAt` | `(time)` | `Open · closes {time}` | `مفتوح · يغلق {time}` | `components/opening_status_text.dart` `openingStatusLineText` |
    | `storeHoursClosedOpensAt` | `(time)` | `Closed · opens {time}` | `مغلق · يفتح {time}` | same (also the fallback when a day is missing) |
    | `storeHoursClosedOpensDayAt` | `(day, time)` | `Closed · opens {day} {time}` | `مغلق · يفتح {day} {time}` | same |
    | `storeHoursOpen24h` | `get` | `Open 24 hours` | `مفتوح على مدار الساعة` | same; `components/store_opening_hours.dart` `_OpeningDayRow` (all-day range) |
    | `storeHoursClosed` | `get` | `Closed` | `مغلق` | same; `_OpeningDayRow` (closed day) |

    The existing `closed` and `open` getters were not reused: both have an `'en'` entry (app_localizations.dart:167-168) and **no `'ar'` entry**, so they render blank in Arabic. Adding their Arabic would fix a parity gap, but nothing of ours needs it. Reused: `more`, `workingHours`.
  - **router.dart (lead-held), feature 18:** remove `import '../ui/pages/profile/profile_page.dart';` (:51). Send `/Profile` to `/` in the top-level redirect before the auth branch, as `/NaviBar` is, so a signed-out visitor is not bounced to sign-in first. Replace the route body at :728-756 with a route-level redirect. `selectedStoreIdProvider`, `streams_providers.dart` and `AppLocalizations` stay used elsewhere in the file (:327, :1253). `errorLoadingProfile` then has no caller (harmless; delete at will). The exact diff is in this task's final message.
  - **Follow-up for the owner half (optional; shells are lead-held):** give `NaviBar` and `MyTab` an initial destination (e.g. `/` reading `state.uri.queryParameters['tab'] == 'you'` and passing `initialTab`, used in `initState` for `_selectedPage`/`_selected` and `_visited`), then redirect owners (`ref.read(onboardingStateProvider) == AppOnboardingStep.completedStoreOwner`) to `/?tab=you`.
  - **Deletes refused by the shell (rule 11), all storefront's, all re-proven dead** (by path and class name over `lib/`, `test/`, `web/`; only comments mention them):
    - `lib/ui/WebUI/web_Profile.dart`
    - `lib/ui/pages/StoerViews/product_row_view.dart`, `lib/ui/pages/StoerViews/product_text_view.dart`, `lib/ui/pages/StoerViews/stores.dart`
    - `lib/Models/business_model.dart`
    - `lib/features/product/data/product_repository.dart`, `lib/features/product/providers/product_repository_provider.dart`
    - `lib/helpers/seo_meta_web.dart`, `lib/providers/stores_providers.dart`
    - `lib/ui/Notification/store_layouts.dart`, `lib/ui/Notification/store_widgets.dart`
    - OWNERS lines to remove with them: `lib/ui/WebUI/`, `lib/ui/Notification/store_layouts.dart`, `lib/ui/Notification/store_widgets.dart`, `lib/features/product/`, `lib/helpers/seo_meta_web.dart`, `lib/providers/stores_providers.dart`, `lib/Models/business_model.dart` (all `storefront`).
  - **OWNERS:** no line is needed for the two new files (covered by `lib/ui/pages/StoerViews/`).
- **Needs from other teams:**
  - **discovery** → Near me: import `package:myagoraz/ui/pages/StoerViews/components/opening_status_text.dart` (not `ui/pages/profile/…`). Use `openingStatusText(context, store)` with a `StoreModel`, or `openingHoursStatusText(context, hours)` with only `OpeningHours`. Refreshing per minute is the caller's job (see `StoreOpeningHoursBlock` for a `TickerMode`-aware timer).
  - **merchant** → delete `lib/ui/pages/profile/` whole (`profile_page.dart`, `product_row.dart`, `profile_feed.dart`, `profile_radio.dart`, `profile_textrow.dart`, `info_cloumn.dart`, `post.dart`, `widgets/profile_image.dart`) once the router diff lands and `web_Profile.dart` is deleted, and have the lead drop OWNERS `lib/ui/pages/profile/ merchant`. Proof is under Built.
  - **platform** → once `profile_page.dart` and our `stores.dart` are gone, `lib/helpers/firestore_utils.dart` has no importer (those were its only two). `streams_providers.dart`'s `productRow` (:69/91) was read by legacy `product_row.dart`; check for other readers before removing. Stale comment at `streams_providers.dart:839-840` naming `product_row_view.dart` and `profile/product_row.dart`.
  - **accounts** → stale comments only: `sign_in_page.dart:84` (`web_Profile.dart`), `favorite_repository.dart:476` (`profile_textrow.dart`).
- **Needs from the CTO:** the one proposal under Planned. No migration: `opening_hours` is backend's `20260916_store_opening_hours.sql`, and every change here renders the old way when the column is missing (`openingHours` is null).
- **Files touched:**
  - `lib/Models/opening_hours.dart`
  - `lib/ui/pages/StoerViews/components/opening_status_text.dart` (new)
  - `lib/ui/pages/StoerViews/components/store_opening_hours.dart` (new)
  - `lib/ui/pages/StoerViews/components/store_profile_data.dart`
  - `lib/ui/pages/StoerViews/components/store_profile_header.dart`
  - `lib/ui/pages/StoerViews/profile_view.dart`
  - `lib/ui/pages/StoerViews/web/store_profile_desktop_card.dart`
  - `lib/ui/pages/StoerViews/web/store_profile_desktop_catalogue.dart`
  - `lib/services/supabase/database/repositories/product_repository.dart`
  - `docs/engineering/teams/storefront.md`, `docs/engineering/reports/storefront.md`
  - Deleted: none (refused, listed above).
- **Verified:**
  - Gate, `bash tool/team_verify.sh --team storefront` on the 9 Dart files:
    ```
    == 9 file(s) for storefront
    == lane
      ok    every file is storefront's
    == parse
      ok    9 Dart file(s) parse
    == strings and invisible characters
      ok    invisible characters: 9/9 files add none
      FAIL  missing string getter `storeHoursClosed`, used at lib/ui/pages/StoerViews/components/opening_status_text.dart:65, lib/ui/pages/StoerViews/components/store_opening_hours.dart:337
      FAIL  missing string getter `storeHoursClosedOpensAt`, used at lib/ui/pages/StoerViews/components/opening_status_text.dart:52, lib/ui/pages/StoerViews/components/opening_status_text.dart:56
      FAIL  missing string getter `storeHoursClosedOpensDayAt`, used at lib/ui/pages/StoerViews/components/opening_status_text.dart:57
      FAIL  missing string getter `storeHoursOpen24h`, used at lib/ui/pages/StoerViews/components/opening_status_text.dart:63, lib/ui/pages/StoerViews/components/store_opening_hours.dart:345
      FAIL  missing string getter `storeHoursOpenClosesAt`, used at lib/ui/pages/StoerViews/components/opening_status_text.dart:50
      ok    strings: 49 uses checked against 1574 AppLocalizations members, 5 missing
      ok    l10n: app_localizations.dart unchanged from HEAD
    == owners
      ok    465  total
    FAIL
    ```
    The five FAILs are the five requested strings, exactly.
  - **Standalone:** the edited `opening_hours.dart` and a check file were copied to `/tmp/opening_status_check` (Git Bash) and run with `C:\src\flutter\bin\dart.bat run main.dart`: **28 checks, 0 failures**. The run covered:
    - weekday anchors, and the `openingDayLabel` reference date for all seven days
    - open; opens later today; exactly at close; Friday closed, reading "Sat"; winter (UTC+2) and summer (UTC+3)
    - 24 hours; closed all week; a `24:00` close ("00:00"); `24:00` joined to `00:00` ("02:00")
    - an overnight range from inside, before and after
    - Saturday-only after closing ("09:00 sat") and before opening ("09:00")
    - no hours, and outside the offset window, both null
  - **Not verified:**
    - `flutter analyze` was not run. `TextPainter.textScaler`/`dispose`, `TickerMode.of` and the exhaustive `switch` without a trailing return assume the repo's Flutter (the tree already uses `MediaQuery.textScalerOf` and Dart 3 switch syntax).
    - Nothing was rendered, so overflow of the card with a long description, the 96-wide day column at large text scale, and the Arabic line are unchecked.
    - intl's `ar` weekday names were not printed (needs Flutter's intl).
    - The router redirect was not exercised.

## 2026-09-15 — Fix pass: store searches rethrow, inactive-store ordering, 4a rail failure, post rows keyed
- **Built:** none (bug fixes only).
- **Fixed:**
  - **`searchStores` and `getStoresInBounds` turned every error into `[]`**, so a failed request read as "no stores". Both now rethrow. PGRST205 (no `stores` table: an unmigrated database) still returns `[]`, as the paged methods do (`store_repository.dart`). `searchProducts` already rethrew (fixed earlier the same day; `product_repository.dart` unchanged).
    - **Caller audit** (grep over `lib/`). No caller is in storefront's files, and none now crashes or spins:
      - **platform** `storeMap`, `storeSearchProvider`, `storeMapFiltered` (`streams_providers.dart`) still catch into `[]` and have no watchers. Nothing observable changes; an optional diff is below.
      - **platform** `getProductSuggtion`, `getProductDetail`, `getRandomProduct` (the `searchProducts` callers) catch into empty. None is watched; `getProductDetail` is only invalidated, by merchant's legacy `product_row.dart` and our dead `stores.dart`.
      - **ranking** `searchStoresProvider` (`store_review_provider.dart`) has no catch, so it becomes an `AsyncError`. It has no watchers, so nothing is needed.
      - **discovery** `browsingStoresProvider` (`discover_providers.dart`) has no catch. It is the only provider that newly surfaces an error to a screen, and **both readers already handle `AsyncError`**:
        - `stores_grid.dart` shows `rankedGridErrorTitle` / `rankedGridErrorBody` with `retry`, which refreshes the provider.
        - `near_me_data.dart` returns the error when the ranking source is empty too, and `near_me_page.dart` renders it as `ErrorRetryWidget`. When ranking loaded but browsing failed, Near me shows the ranked stores only, the same list it showed before, when the failure arrived as `[]`.
      - dead `stores_providers.dart`.
  - **Product detail let a shopper tap Add to cart / Buy now on an inactive store**, which the server refuses. The page could not tell: `StoreModel` had no `is_active`.
    - **Model:** `StoreModel.isActive` now reads `is_active != false` (missing or null reads as true).
      - `toMap` never writes it. `updateStore` sends `toMap()`, and a model built without reading the row would otherwise switch the store off.
      - `copyWith(isActive:)` was added.
    - **Gate:** `productStoreRefusesOrders(store)` (`product_detail_dock.dart`) is true only for a loaded `StoreModel` with `isActive == false`. That matches commerce's cart rule exactly:
      - `marketplace_add_to_cart` (`20260318_marketplace_reliability.sql`, `IF NOT FOUND OR v_store.is_active = FALSE` → `store_unavailable`)
      - `marketplace_checkout_single_product` (`20260320_add_direct_product_checkout.sql`, same test)
      - `CartRepository.getCartItemsSnapshot` (`store['is_active'] != false` → `cartBlockStoreClosed`)
    - **Not gated:**
      - Opening hours. None of those three reads `opening_hours` or `working_hours`, so the server accepts orders at a store closed by its hours.
      - A null store. `selectedStoreStream` turns a failed lookup into null, and gating on null would block ordering during an outage.
    - **UI:**
      - 1d's `ProductActionDock` gained a `note` parameter.
      - 1d and 4a's `_BuyColumn` pass null callbacks for both actions and show `ProductOrderingNote` with `cartBlockedStoreClosed`, the sentence the cart and checkout already use for this condition.
      - A sold-out product at an inactive store still labels its button "Out of stock", with the note above it.
  - **4a's "More from this store" rail disappeared silently when its load failed.**
    - `_MoreFromStore` now watches the source `getProductsFamily((storeId, ''))` for the failure and loading flags, and `storeProfileProductsProvider` for the tiles. On a source error it keeps its heading over `_MoreFromStoreFailed`: a hairline box with `productsLoadFailedBody` and Retry.
    - Retry invalidates the source family, not the derived provider, and shows a spinner while the retry is in flight. The flags come from the `FutureProvider` itself, whose reload keeps the previous error; the `whenData`-derived provider is not relied on to carry them.
    - The rail is still absent while loading, with no store id, and when the store has no other active product.
    - The failed state drops the "All N products" link, because there is no count.
  - **Storefront post rows were matched by position**, so after a delete the rows below were handed the next post and their videos restarted. Both lists now follow feed's `feed_post_list.dart`:
    - `profile_feed_view.dart` keys the `EnhancedFeedPost` itself, which is the row's outermost widget.
    - `store_profile_desktop_catalogue.dart` (`StoreDesktopFeedSliver`) keys the outer `Padding`.
    - Both delegates got `findChildIndexCallback` over an id-to-index map.
    - The third list, `lib/ui/pages/profile/profile_feed.dart`, is merchant's (since 2026-09-14) and reachable only through the retiring `/Profile`. Its diff is under Needs from other teams.
- **Planned:**
  - A product that is itself `is_active = false` (reachable by a direct link) still enables both actions, and the server answers `product_missing`. It needs the same gate with `cartBlockedProductUnavailable`. That is a bug fix, outside this brief.
  - `getStoreById` / `searchStores` still do not filter `is_active` for shoppers (map, Known issues).
- **Needs from the lead:**
  - Strings: **none**. Every string is an existing getter: `cartBlockedStoreClosed`, `productMoreFromStore`, `productsLoadFailedBody`, `retry`.
  - Rule 11, dead files to delete, with their OWNERS lines. Re-proven today: grep by path over `lib/`, `test/` and `web/` finds no import, and the two that call `searchStores` / `getProductDetail` were rechecked by name. No delete was attempted, because the shell has refused them before.
    - `lib/Models/business_model.dart`
    - `lib/features/product/data/product_repository.dart`
    - `lib/features/product/providers/product_repository_provider.dart`
    - `lib/helpers/seo_meta_web.dart`
    - `lib/providers/stores_providers.dart`
    - `lib/ui/Notification/store_layouts.dart`
    - `lib/ui/Notification/store_widgets.dart`
    - `lib/ui/WebUI/web_Profile.dart`
    - `lib/ui/pages/StoerViews/product_row_view.dart`
    - `lib/ui/pages/StoerViews/product_text_view.dart`
    - `lib/ui/pages/StoerViews/stores.dart`
- **Needs from other teams:**
  - **Contract note, all readers of `StoreModel`:** a new optional named field, `isActive` (default true). It is read-only: `toMap` does not include it, so no write payload changed and no existing call breaks.
  - **merchant** → `lib/ui/pages/profile/profile_feed.dart` → key the post rows by id. Only needed if the file outlives the `/Profile` retirement; it is on merchant's delete list.
    ```diff
             return SliverList(
               delegate: SliverChildBuilderDelegate(
                 (context, index) => EnhancedFeedPost(
    +              key: ValueKey<String>(posts[index].id),
                   post: posts[index],
                   allPosts: posts,
                   currentIndex: index,
                 ),
                 childCount: posts.length,
    +            findChildIndexCallback: (key) {
    +              if (key is! ValueKey<String>) return null;
    +              final i = posts.indexWhere((p) => p.id == key.value);
    +              return i < 0 ? null : i;
    +            },
               ),
             );
    ```
  - **platform** → `lib/helpers/streams_providers.dart` → optional, low priority. Nothing watches these providers today; the change only stops a future watcher from reading an outage as "no stores".
    - Stop catching in `storeSearchProvider`, as below, and the same way in `storeMapFiltered` (`getStoresInBounds`) and `storeMap` (`searchStores('')`).
    - Or, if they are confirmed unused, delete all three and `storeMapFilteredLegacy`.
    ```diff
    -  try {
    -    final storeRepo = ref.watch(storeRepositoryProvider);
    -    return await storeRepo.searchStores(query);
    -  } catch (e) {
    -    AppLogger.error('Error in storeSearchProvider: $e');
    -    return [];
    -  }
    +  final storeRepo = ref.watch(storeRepositoryProvider);
    +  return storeRepo.searchStores(query);
    ```
  - **discovery**, **ranking:** nothing. Their callers already handle `AsyncError` or have no watcher (above).
  - **commerce:** nothing. If the cart rule ever refuses on opening hours, `productStoreRefusesOrders` must follow.
- **Needs from the CTO:** none.
- **Files touched:**
  - `lib/Models/store.dart`
  - `lib/services/supabase/database/repositories/store_repository.dart`
  - `lib/ui/pages/StoerViews/profile_feed_view.dart`
  - `lib/ui/pages/StoerViews/web/store_profile_desktop_catalogue.dart`
  - `lib/ui/store/products/components/product_detail_dock.dart`
  - `lib/ui/store/products/detail_page.dart`
  - `lib/ui/store/products/web/product_detail_desktop.dart`
  - `docs/engineering/teams/storefront.md`
  - `docs/engineering/reports/storefront.md`
  - Deleted: none (listed above).
- **Verified:**
  - Gate, `bash tool/team_verify.sh --team storefront` on the 7 Dart files, re-run after the rail's flags were moved to the source family:
    ```
    == 7 file(s) for storefront
    == lane
      ok    every file is storefront's
    == parse
      ok    7 Dart file(s) parse
    == strings and invisible characters
      ok    invisible characters: 7/7 files add none
      ok    strings: 29 uses checked against 1605 AppLocalizations members, 0 missing
      ok    l10n: app_localizations.dart unchanged from HEAD
    == owners
      ok    468  total
    PASS
    ```
    (The owners total was 465 on the first run; other teams added files in between.)
  - The caller audit above was done by grep. The server rule was read in the migrations cited.
- **Not verified:**
  - `flutter analyze` was not run. `PostgrestException` is assumed to come through `supabase_flutter`, which `store_repository.dart` already imports. (`ShoppingFeedModel.id` was checked: `final String id`, so `ValueKey<String>` is sound.)
  - Nothing was rendered. Unchecked: the dock's height with the note at a large Arabic text scale, and the failed rail at 900 px.
  - An inactive store was not tested against the live database.

## 2026-09-17 — Wave B: "Open now" contract for Search (StoreRepository, StoreModel)
- **Built:**
  - `lib/services/supabase/database/repositories/store_repository.dart`:
    - `class OpenNowUnsupportedException implements Exception { const OpenNowUnsupportedException(); }`, top-level in the repository file.
    - `Future<List<StoreModel>> searchStores(String query, {int limit = 200, bool openNowOnly = false})`
    - `Future<SearchPage<StoreModel>> searchStoresPage({String query = '', String category = 'All', String location = 'All', Iterable<String> alsoIncludeStoreIds = const <String>[], bool activeOnly = true, int offset = 0, int pageSize = kSearchPageSize, bool openNowOnly = false})`. Search 9a (`search_providers.dart`) calls this one.
    - `Future<bool> supportsOpenNow()`, an instance method.
    - `static bool? get openNowSupported`: the session cache, null until something has asked.
  - With `openNowOnly: true`, both searches read `select('*, is_open_now')` plus `.eq('is_open_now', true)`, so stores whose status is unknown are left out. On `searchStoresPage` the filter is ANDed with every other filter, including the `id.in` product-match branch. A success caches supported = true. A `PostgrestException` with code 42703, PGRST200 or PGRST204 caches supported = false and throws `OpenNowUnsupportedException`. Once false is cached, both methods throw it before sending any request. Any other error takes the old path (PGRST205 still gives an empty result, and everything else rethrows).
  - `supportsOpenNow()` sends `select('id, is_open_now').limit(1)` once. It caches and returns false only on those three codes, caches true on success, and rethrows any other error without caching it.
  - The cache is a static field, because callers construct `StoreRepository()` directly. It lasts for the app session, so the migration takes effect after a reload.
  - With `openNowOnly: false` the query is the same as before.
  - `lib/Models/store.dart`: `final bool? isOpenNow`, parsed from `is_open_now` only when the value is a bool (otherwise null). It is also a constructor parameter and in `copyWith(isOpenNow:)`. `toMap` never sends it. Nothing renders it.
- **Fixed:** none
- **Planned:** none
- **Needs from the lead:** none
- **Needs from other teams:** discovery → `search_providers.dart` / the Search UI: call `searchStoresPage(openNowOnly: ...)` and catch `OpenNowUnsupportedException` (import it from `store_repository.dart`), or check `supportsOpenNow()` before showing the chip. Both are additive: no existing caller has to change.
- **Needs from the CTO:** apply `supabase/migrations/20260918_store_open_now.sql` (backend's), or the filter reports unsupported.
- **Files touched:** `lib/services/supabase/database/repositories/store_repository.dart`, `lib/Models/store.dart`, `docs/engineering/teams/storefront.md`, `docs/engineering/reports/storefront.md`
- **Verified:**
    ```
    == 2 file(s) for storefront
    == lane
      ok    every file is storefront's
    == parse
      ok    2 Dart file(s) parse
    == strings and invisible characters
      ok    invisible characters: 2/2 files add none
      ok    strings: 0 uses checked against 1608 AppLocalizations members, 0 missing
      ok    l10n: keys en 1628 -> 1628, ar 1672 -> 1672; Arabic characters 32214 -> 32214 (+0); parity en-only 11 -> 11, ar-only 55 -> 55
    == owners
      ok    399  total
    PASS
    ```
  - Types: `postgrest-2.6.0` (the only version in the pub cache) declares `PostgrestFilterBuilder<T> eq(String column, Object value)` and `PostgrestFilterBuilder<T> or(...)`, so the two arms of the `searchStores` ternary have the same type and `.or` still applies. `searchStoresPage` already holds `request` as `dynamic`.
  - Names: a grep over `lib/` finds `OpenNowUnsupportedException` / `openNowSupported` declared only in `store_repository.dart`. Discovery already imports it `show OpenNowUnsupportedException` (`discovery_page.dart`) and refers to it in `search_providers.dart`.
  - The map stamp was reset to the README shape, and `check_team_ownership.sh --stale` reads it: `storefront  ff9c3857  0 commits  0 files  2 uncommitted`.
- **Not verified:** `flutter analyze` was not run. No request was sent to the live database, so the exact error code PostgREST returns for an unknown computed column on this server (42703 expected per the migration header) is unconfirmed.

## 2026-09-17 — Fix pass C: Cairo summer time no longer stops after 2027
- **Built:** none
- **Fixed:**
  - **The problem (STATUS §3):** after 2027 the app would stop answering "open now". `cairoUtcOffset` in `lib/Models/opening_hours.dart` returned null for any instant at or after `kCairoOffsetKnownUntil = DateTime.utc(2028, 1, 1)`. `statusAt`, `openingStatusLineAt`, 2b/4b's hours line and discovery's Near me status would then have said nothing.
  - **The brief was partly wrong:** there was no table of DST dates. The rule was already computed: `cairoSummerStartUtc` is the last Friday of April at 00:00 EET, and `cairoSummerEndUtc` is the last Thursday of October at 24:00 EEST. They match tzdata's `Rule Egypt 2023 max`. The only thing limiting it to 2023–2027 was that constant.
  - **The fix:** I deleted `kCairoOffsetKnownUntil`. `cairoUtcOffset` now returns null only before `kCairoOffsetKnownFrom` (2023-01-01 UTC), which keeps today's behaviour before 2023. I rewrote the header comment and the doc comments on `cairoUtcOffset` and `cairoWallToUtc`. `cairoWallToUtc` is unchanged, so the repeated October hour still resolves to its first (summer-time) occurrence, and a time in the skipped April hour still resolves to the switch instant. Nothing outside the file referred to the constant (grep over `lib/`).
- **Planned:** none
- **Needs from the lead:** STATUS §3, the row "The app's Cairo summer-time rule covers 2023–2027 only": mark it fixed (build pending).
- **Needs from other teams:** backend → `supabase/migrations/20260918_store_open_now.sql`, header comment only (§Time zone, ~line 31–32). "The Dart model hardcodes the 2023+ rule and answers "unknown" outside 2023-2027" is now wrong. It should read "answers "unknown" before 2023". The SQL itself is unaffected.
- **Needs from the CTO:** none
- **Files touched:** `lib/Models/opening_hours.dart`, `docs/engineering/teams/storefront.md`, `docs/engineering/reports/storefront.md`
- **Verified:**
    ```
    == 3 file(s) for storefront
    == lane
      ok    every file is storefront's
    == parse
      ok    1 Dart file(s) parse
    == strings and invisible characters
      ok    invisible characters: 3/3 files add none
      ok    strings: 0 uses checked against 1617 AppLocalizations members, 0 missing
      ok    l10n: app_localizations.dart unchanged from HEAD
    == owners
      ok    393  total
    PASS
    ```
  - **Map stamp:** moved to `da0d199c`. `check_team_ownership.sh --stale` reports `storefront  da0d199c    0 commits    0 files    1 uncommitted`.
  - **Standalone run:** `dart run` in a temp folder (`%TEMP%\cairo_dst\h`, nothing added to the repo). It tested the old file (copied before the edit) and the new file side by side: **pass 298174, fail 0**.
    - **The reference:** Node 22's ICU time-zone data (tzdata 2025c), which shares no code with the Dart file. It lists 26 Africa/Cairo switches between 2022 and 2035, none in 2022. Every one sits on the expected night: April 00:00 EET is 22:00Z the day before, and October 24:00 EEST is 21:00Z. For example, 2026 switches at 2026-04-23T22:00Z and 2026-10-29T21:00Z, which are the SQL file's switch instants.
    - **Switch dates:** fixed local dates for 2023–2035, checked as last Friday of April and last Thursday of October, match both `cairoSummerStartUtc`/`cairoSummerEndUtc` and ICU.
    - **Each switch, 2023–2035:** `cairoUtcOffset` matches ICU at the switch instant and one minute either side.
    - **Every hour of 2022–2035:** the offset matches ICU. It is null for every 2022 hour, non-null from 2023-01-01T00:00Z, and +3 in July 2100.
    - **Old against new:** they agree at every hour the old code answered, and the old code answered every hour of 2023–2027. From 2028 on, the old file returned null and the new one returns the ICU offset.
    - **`cairoWallToUtc`:** tested every minute of the four wall-clock hours around both switches, for every year 2023–2035. It matches an ICU-based resolution (summer reading first, then standard, then the switch instant for skipped times), and gives the same results as the old code for 2023–2027. Spot checks for each year: April 00:30 and 01:00 give the switch instant, October Thu 23:30 gives 20:30Z (summer), and October Fri 00:00 gives 22:00Z.
    - **SQL assertions:** rows 1–31 of the set in `20260918_store_open_now.sql`, run through `OpeningHours.tryParse(...)?.statusAt(...)?.isOpen`, all match. That covers the DST rows 20–28 and the null results for null hours, `tz: UTC` and misordered ranges. The same switch nights in 2031 give the expected open and closed answers, where the old code returned null.
    - **The run can fail:** with the October rule changed to Friday in the temp copy, it reports 2301 failures.
- **Not verified:** SQL rows 32–33 (a NULL or infinite instant) have no Dart `DateTime` equivalent. `flutter analyze` was not run. Nothing was rendered on screen. If Egypt changes its rule again, this code will be wrong until it is updated, while the server follows whatever tzdata Postgres has.

## 2026-09-17 — Fix pass D: `ProductRepository.searchProductCategoryCounts` for Search's facets
- **Built:** `searchProductCategoryCounts` in `lib/services/supabase/database/repositories/product_repository.dart`, placed after `countMatchingProductsByStore`:
    ```dart
    Future<List<Map<String, dynamic>>> searchProductCategoryCounts({
      String query = '',
      String location = 'All',
      double? minPrice,
      double? maxPrice,
    })
    ```
  - It calls RPC `search_product_category_counts` (`20260918_search_product_category_counts.sql`, not applied). The params are `p_name_pattern: foldedMatchPattern(query)`, `p_city_pattern: location == 'All' ? null : foldedEqualsPattern(location)`, and `p_min_price` / `p_max_price` as given.
  - **Matches discovery's current code byte for byte:** it is `_fetchSearchProductCategoryCounts` in `search_providers.dart` (~:751). Same `<String, dynamic>` params map, same four keys, prices passed through unchanged (null = no bound; the caller keeps its rule that a bound at the slider's end is null), and the same result handling: `result as List? ?? const []`, keeping only `Map` rows copied to `Map<String, dynamic>`.
  - The patterns match `_searchFilters`: `foldedMatchOrFilter` is built on `foldedMatchPattern`, and the city uses `foldedEqualsPattern` with the same `'All'` test. So the facets and `searchProductsPage` cannot drift.
  - **Rethrows every error:** no try/catch, no logging, and no PGRST205 case. The caller tells PGRST202/PGRST203/42883 apart and logs the rest itself.
- **Fixed:** none
- **Planned:** none
- **Needs from the lead:** none
- **Needs from other teams:** **discovery** → `lib/ui/pages/product discovery/search_providers.dart`: in `searchCategoryFacetsProvider`, call `productRepository.searchProductCategoryCounts(query: query, location: location, minPrice: …, maxPrice: …)` with the prices null at the slider's ends, as now. Then delete `_fetchSearchProductCategoryCounts`. Keep the `supabase_flutter` import, because `_isCategoryCountsUnsupported` still reads `PostgrestException`, but drop `Supabase` from its `show` list (`:19-20`) if nothing else uses it. Also drop `show foldedMatchPattern` (`:27`) and the `foldedEqualsPattern` use if they now have no other reader. `productRepository` is already read before the first await. This is a new method, so no existing signature changed.
- **Needs from the CTO:** none
- **Files touched:** `lib/services/supabase/database/repositories/product_repository.dart`, `docs/engineering/teams/storefront.md` (new Repository API row, stamp note), `docs/engineering/reports/storefront.md`
- **Verified:**
    ```
    == 3 file(s) for storefront
    == lane
      ok    every file is storefront's
    == parse
      ok    1 Dart file(s) parse
    == strings and invisible characters
      ok    invisible characters: 3/3 files add none
      ok    strings: 0 uses checked against 1620 AppLocalizations members, 0 missing
      ok    l10n: app_localizations.dart unchanged from HEAD
    == owners
      ok    394  total
    PASS
    ```
- **Not verified:** `flutter analyze` was not run. The RPC has not been called, because the migration is not applied.

## 2026-11-22 — Redesign screens pass
- **Built:** The business page (2b phone / 4b desktop) and product detail (1d phone / 4a desktop) now use the redesign's colours. This is a restyle only. Every element and its order is kept in both compositions, including Follow, likes in post rows, the delivery and fulfilment chip, the discount badge, `showBackButton` and `onRefreshStore`. Colours come from theme roles (`colorScheme.*`), not the dark-signage constants. The prototype's tokens map to the scheme like this: `--surface` = `surfaceContainerLow`, `--surface-2` = `surfaceContainer`, `--line` = `outlineVariant`, `--line-strong` = `outline`, `--primary-tint` = `primaryContainer`, `--success`/`--brand-tint` = `secondary`/`secondaryContainer`, `--danger(-tint)` = `error(Container)`, `--star` = `tertiary`. Each screen has one filled plum button: Chat on 4b's card, Add to cart on 1d/4a, and Retry on the missing and failed states.
    - `lib/ui/pages/StoerViews/profile_view.dart`: the Retry button on `_ProfileMessage` is now `primary`/`onPrimary` (it was accent/navy).
    - `lib/ui/pages/StoerViews/components/store_stat_tiles.dart`: the tiles are flat insets (`surfaceContainer`, 1px `outlineVariant`). Labels are sentence case at 12/500 instead of a 10px capital eyebrow. The score is in `primary`. Movement is `secondary`/`error`, which only shows with the flag on.
    - `lib/ui/pages/StoerViews/components/store_action_pills.dart`: the Chat/Reviews/Map pills are now the redesign's chip: `surfaceContainerLow` fill with an `outline` edge.
    - `lib/ui/pages/StoerViews/components/store_profile_sections.dart`: a chosen category pill is `primaryContainer` with a `primary` edge and label. It used to be a filled light-plum accent with navy text. Unchosen pills are the card fill with an `outline` edge. The tab underline is `primary`. The second tab is now labelled "Posts" (`storeTabPosts`).
    - `lib/ui/pages/StoerViews/components/store_opening_hours.dart`: the open dot is `secondary`. It was `movementUp`, mint, which nearly vanishes on paper.
    - `lib/ui/pages/StoerViews/web/store_profile_desktop_card.dart`: the card is flat (`surfaceContainerLow`, 1px `outlineVariant`). The rank chip is now a rank pill (`primary` on `primaryContainer`). The gold/silver `RankedTierChip` fills are replaced by `_TierPill`, which keeps the "Gold tier"/"Silver tier" words on `secondaryContainer` under the same rules. Chat is filled `primary`; Follow and Share are secondary buttons with a `primary` label, and "Following" uses the inset fill. The score is `primary`, the stars are `tertiary`, and the mention chips sit on `surfaceContainer`.
    - `lib/ui/pages/StoerViews/web/store_profile_desktop_catalogue.dart`: the tabs are Products · Posts (`storeTabPosts`) · About, with a `primary` underline. The active category/order menu is `primaryContainer` with a `primary` edge and label; inactive menus use the card fill with an `outline` edge.
    - `lib/ui/store/products/components/product_detail_standing.dart`: `ProductStoreStanding` was a navy sign and is now a flat themed card, with the rank in a rank pill. Ink comes from `onSurface`/`onSurfaceVariant`. The stat tiles match 2b's (inset, sentence-case captions, score in `primary`). `_NumeralValue` gained an optional `color`.
    - `lib/ui/store/products/components/product_detail_dock.dart`: the dock bar is `surfaceContainerLow` with an `outlineVariant` rule. Add to cart is `primary`/`onPrimary`. Buy now is the secondary (card fill, `outline` edge, `primary` label). When disabled, both use `surfaceContainer` with `onSurfaceVariant`.
    - `lib/ui/store/products/web/product_detail_desktop.dart`: `_ActionButton` follows the dock's rule. The breadcrumb's back circle is the card fill with an `outline` edge. "All products" is in `primary`.
    - `lib/ui/store/products/components/product_detail_media.dart`: the discount badge is `onErrorContainer` on `errorContainer` (the BRIEF's `saleFill` mapping). It was a plum accent fill.
    - `lib/ui/store/products/components/product_detail_facts.dart`: the fulfilment chip is mint used as a surface: `secondaryContainer` with `onSecondaryContainer`, no border.
    - `lib/ui/store/products/detail_page.dart`: the Retry button on `_MissingState` is `primary`/`onPrimary`.
- **Fixed:** On the light theme, several dark-page constants had become illegible or wrong: `movementUp` mint for the open dot and movement, filled `AgoraTokens.accent` (light plum) with navy for selected pills and primary buttons, and navy for the product page's store card. All of these now use theme roles.
- **Planned:** none. Prototype items I did not build, and why:
    - **"Order for pickup" button and the sticky order strip** (marked [new] in the prototype). They would be a new feature on the money path, so they are proposed and need CTO approval.
    - **Per-tile "Add" buttons in the product grid.** Same reason: a cart write from the grid is new behaviour.
    - **Reviews listed below the tabs.** The live page has no structure for this. Reviews already have their home: the Reviews pill on 2b and the review summary with "See all" on 4b, which matches the prototype's note "Reviews live on review.html".
    - **Prototype's flat cover with no scrim or fade.** The brief keeps photo scrims, so the 2b scrim and 4b's 120px fade into the page stay.
    - **Cover and card radius 24 (`--radius-xl`).** There is no r24 radius token, so they stay at r20.
- **Needs from the lead:**
    | getter | kind | en | ar | used at |
    |---|---|---|---|---|
    | `storeTabPosts` | get | Posts | المنشورات | `store_profile_sections.dart` `StoreProfileSectionBar`, `store_profile_desktop_catalogue.dart` `StoreDesktopSectionBar` |
    - **Tokens, raw hex with no role (brief rule 3):**
        - The photo scrims `Color(0x990F2A1D)`/`Color(0x000F2A1D)` in `store_profile_header.dart`, `store_profile_desktop.dart` and `product_detail_media.dart`.
        - The sold-out dim `Color(0x590D1F17)` in `product_detail_media.dart`.
        - `AgoraTokens.navy.withOpacity(0.55/0.78)` behind the overlay buttons (cover back, share, save) and 4a/4b's "Only N left" badge.
        - Proposal: `AgoraTokens.photoScrim` (start/end) and `AgoraTokens.photoOverlay` for these, all fixed and theme-independent.
    - **Token check, `--surface-2`:** I mapped it to `surfaceContainer`. That is exact in light (#EDF4EF). In dark, `surfaceContainer` is #162F24 while the prototype's `--surface-2` is #1A3529, which equals `surfaceContainerHigh`. Please confirm the mapping or change `darkScheme.surfaceContainer` to #1A3529.
    - **No category-tint role** (`--cat-*`). The logo tiles keep their alpha-blend of the category colour.
    - **Pre-existing edits in my files:** three of my files already had your uncommitted palette edits (the scrim and sold-out hex values): `store_profile_header.dart`, `store_profile_desktop.dart` (which I did not touch otherwise) and `product_detail_media.dart` (which I also edited). The gate's `--list` will include all three.
    - **Dead files, carried from the map:** still awaiting your delete: `lib/ui/pages/StoerViews/product_row_view.dart`, `product_text_view.dart`, `stores.dart` and the other 11 listed under Dead code in `teams/storefront.md`. I did not retry the delete, which was refused twice before.
    - **Router, shell, main:** none.
- **Needs from other teams:**
    - discovery → `lib/ui/pages/explore/web/ranked_desktop_kit.dart`. `RankedStatTile` is used by 4b's stat row and still fills with `surfaceContainerHighest @0.7` and a `hairlineOn` border. The redesign wants `--surface-2` with a 1px `--line` border, as 2b's tiles now have. Storefront no longer uses `RankedTierChip`.
    - feed → `lib/Widgets/follow_store_button.dart` and `EnhancedFeedPost`: no change is needed for this page. They already take theme ink.
- **Needs from the CTO:** none
- **Files touched:** `lib/ui/pages/StoerViews/profile_view.dart`, `lib/ui/pages/StoerViews/components/store_stat_tiles.dart`, `lib/ui/pages/StoerViews/components/store_action_pills.dart`, `lib/ui/pages/StoerViews/components/store_profile_sections.dart`, `lib/ui/pages/StoerViews/components/store_opening_hours.dart`, `lib/ui/pages/StoerViews/web/store_profile_desktop_card.dart`, `lib/ui/pages/StoerViews/web/store_profile_desktop_catalogue.dart`, `lib/ui/store/products/detail_page.dart`, `lib/ui/store/products/components/product_detail_standing.dart`, `lib/ui/store/products/components/product_detail_dock.dart`, `lib/ui/store/products/components/product_detail_media.dart`, `lib/ui/store/products/components/product_detail_facts.dart`, `lib/ui/store/products/web/product_detail_desktop.dart`, `docs/engineering/teams/storefront.md` (stamp note, and the section bar, category tabs, desktop card, standing card and dock rows edited in place), `docs/engineering/reports/storefront.md`
- **Verified:** The gate was run on the 13 Dart files plus the map. The only FAIL is the string requested above:
    ```
    == 14 file(s) for storefront
    == lane
      ok    every file is storefront's
    == parse
      ok    13 Dart file(s) parse
    == strings and invisible characters
      ok    invisible characters: 14/14 files add none
      FAIL  missing string getter `storeTabPosts`, used at lib/ui/pages/StoerViews/components/store_profile_sections.dart:48, lib/ui/pages/StoerViews/web/store_profile_desktop_catalogue.dart:180
      ok    strings: 108 uses checked against 1921 AppLocalizations members, 1 missing
      ok    l10n: app_localizations.dart unchanged from HEAD
    == owners
      ok    428  total
    FAIL
    ```
    Checked by reading the code: every `colorScheme` role used exists in both `lightScheme` and `darkScheme`. `AgoraTokens.label12`, `label115` and `localized` exist. No `const` constructor was left around a theme lookup. `AgoraTokens.numerals` and the title and label tokens carry no colour, so the product tiles' name and price still take `onSurface` from their parent.
- **Not verified:**
    - Nothing was rendered, and `flutter analyze` was not run (brief).
    - The stat-tile captions changed from 10px uppercase to 12px sentence case inside `IntrinsicHeight` rows (2b's tiles and `ProductStatTiles`). Check for ellipsis or overflow at the 320 frame in Arabic at 1.3× text.
    - Contrast of `primary` text on `primaryContainer` and `onSecondaryContainer` on `secondaryContainer` was not measured in the app. It is taken from the prototype's token notes (8.08:1 and 13.48:1 in light).
    - One process note: early on I wrote a helper to the shared scratchpad path `scratchpad/rep.py`, which another session may also have been using. All my later helpers are under `scratchpad/storefront_tools/`.

## 2026-11-22 — Redesign follow-up: ordering from the business page, the earned link
- **Built:**
    - **Per-tile Add on 2b and 4b** (CTO-approved from `docs/design/redesign/screens/business.html`). New file `lib/ui/pages/StoerViews/components/store_order.dart`, covered by the directory line in OWNERS.
        - Add calls product detail's own `addProductToCart`. Nothing in the cart path is duplicated: the sign-in route, the duplicate check, `addToCartSafe`, the in-flight guard and every snackbar come from product detail. That includes the one-store rule's existing `productCartOtherStore` message with its Cart action.
        - A product already in this store's cart lines shows "Added" (check icon, selected-chip fill), and tapping it opens `/CartPage`.
        - Gates follow product detail. A sold-out product (`productIsSoldOut`) shows `outOfStock` text and no button. A store known to be inactive (`productStoreRefusesOrders`, never opening hours) gets no order slot, and neither does the owner (`viewerOwnsStore`). The tile tap still opens product detail in every case.
        - The slot sits beside the tile's tap target, not inside it, so the two taps and their semantics stay apart. Both `_tileExtent`s add the slot's 8 + 44.
    - **"Your order" strip** (`StoreOrderStrip`, `storeCartSummaryProvider`).
        - It reads commerce's realtime `getCart` stream, filters this store's lines, and sums them through `CheckoutLine.from` exactly as the cart page does (Σ quantity, Σ `lineTotal`).
        - It shows the title, the subtotal (Western digits, LTR), "Subtotal, N items" (existing `checkoutSubtotalItems` / `checkoutItemCount`), and one filled primary button, `cart`, which pushes `/CartPage`. Delivery or pickup is still chosen there, so the strip is not pickup-only.
        - 2b: the strip sits under the scroll view inside the 424 frame and takes over the bottom safe area.
        - 4b: the strip sits under the catalogue at its width. While it shows, the card's Chat drops to secondary, so the page keeps one primary.
        - It is hidden for the owner, when signed out (`getCart` is empty), and when the cart has no line from this store.
    - **"How it earned its place"** (`StoreEarnedLink` in `components/store_stat_tiles.dart`).
        - It reuses `feedHowEarned` and calls `openEarned(context, storeId: id)`.
        - It is drawn only when `storeRankStandingProvider` has a standing, so it appears exactly with the rank tile or pill.
        - 2b: under the stat tiles. 4b: under the card's standing chips.
- **Fixed:** `addProductToCart` refreshed only `getProductDetailById` on `out_of_stock` / `product_missing`, so a store-page tile would have kept offering Add. That branch now also invalidates `getProductsFamily`. Nothing else in the money path changed.
- **Planned:** none.
- **Needs from the lead:** five strings, in the redesign's wording (`business.html` `bz.*`, `copy.js` `business.addToOrder`):

  | getter | kind | en | ar | used at |
  |---|---|---|---|---|
  | `storeAddToOrder` | get | Add | ضيف | `store_order.dart` `StoreTileOrderSlot` |
  | `storeAddedToOrder` | get | Added | اتضاف | same |
  | `storeAddItemLabel` | `(item)` | Add {item} to your order | ضيف {item} لطلبك | same (semantics label) |
  | `storeItemInOrderLabel` | `(item)` | {item} is in your order. Opens your cart. | {item} في طلبك. بيفتح السلة. | same (semantics label) |
  | `storeOrderTitle` | get | Your order | طلبك | `store_order.dart` `StoreOrderStrip` |

- **Needs from other teams:**
    - **feed** → `lib/ui/categroise/views/enhanced_feed.dart`: `EnhancedFeedPost` has no `showStoreLinks` flag. Its constructor takes only `post`, `allPosts`, `currentIndex`, `showDivider` and `variant`. So on the store's own Posts tab (2b `ProfileFeedSliver`, 4b `StoreDesktopFeedSliver`), each row still carries its own links to the store the reader is already on. On the store's own page the post header repeats what the page already shows: `StoreRankChip`, `_HowEarnedLink` and `FollowStoreButton` (the post header row in `enhanced_feed.dart`, ~:340-390). Asked for: an opt-out such as `showStoreLinks = true` that hides those three when false. Once it exists, storefront passes `false` in both slivers.
- **Needs from the CTO:** none.
- **Files touched:**
    - `lib/ui/pages/StoerViews/components/store_order.dart` (new)
    - `lib/ui/pages/StoerViews/components/store_products_grid.dart`
    - `lib/ui/pages/StoerViews/components/store_stat_tiles.dart`
    - `lib/ui/pages/StoerViews/profile_view.dart`
    - `lib/ui/pages/StoerViews/web/store_profile_desktop.dart`
    - `lib/ui/pages/StoerViews/web/store_profile_desktop_catalogue.dart`
    - `lib/ui/pages/StoerViews/web/store_profile_desktop_card.dart`
    - `lib/ui/store/products/components/product_detail_actions.dart`
    - `docs/engineering/teams/storefront.md`
    - `docs/engineering/reports/storefront.md`
- **Verified:** `bash tool/team_verify.sh --team storefront <the 8 Dart files>`:
    - `ok    every file is storefront's`
    - `ok    8 Dart file(s) parse`
    - `ok    invisible characters: 8/8 files add none`
    - `FAIL  missing string getter` ×5: `storeAddItemLabel`, `storeAddToOrder`, `storeAddedToOrder`, `storeItemInOrderLabel`, `storeOrderTitle`. These are exactly the five requested above.
    - `ok    strings: 82 uses checked against 1994 AppLocalizations members, 5 missing`
    - `ok    l10n: app_localizations.dart unchanged from HEAD`
    - `ok    437  total`
- **Not verified:**
    - Nothing was rendered, and analyze was not run (brief). Imports, `show` lists and named parameters were checked by reading the code called.
    - Tile overflow at 4b's tightest column (~131 at 1024) and on 2b at 320 in Arabic at 1.3× text. The Add label is a `FittedBox` scaleDown.
    - The strip's entrance is not animated, and its appearance was not checked for layout shift under the finger. The scroll view is always the `Column`'s first child, so the strip appearing does not reset the scroll offset.
    - That `getCart`'s realtime insert reaches the strip promptly after an add. The strip relies on `observeCart`'s stream and does not invalidate `getCart` itself.
- **Not built, and why:**
    - The prototype's "Empty the order" and remove-on-second-tap: they are destructive, outside the brief, and product detail has no equivalent.
    - "Place order" as the strip's label: the button opens the cart, so it says Cart, as the add snackbar's action does.
    - An options gate: `ProductModel` has no options and product detail has no option step. Café `product_options` belong to table orders, not the marketplace cart, so there is nothing to route to detail.
- **Behaviour notes:**
    - Signed out, Add goes to sign-in and comes back to the product page, not the store. That is product detail's behaviour, as the brief asked.
    - `viewerOwnsStore` fails open, so the owner of a legacy store whose `owner_id` is a Firebase UID may still see Add buttons and the strip.

## 2026-11-22 — Store sub-types (model and repository), and no store links on the store's own Posts tab
- **Built:**
    - **`StoreModel.subType`** (`lib/Models/store.dart`), as backend asked in its 2026-11-22 entry, items 1 and 2.
        - It is a `String?` in the constructor and in `copyWith`. `copyWith` also gets `clearSubType`, the same pattern as `clearOpeningHours`.
        - `fromMap` reads `sub_type`, trimmed. A blank or non-string value becomes null.
        - `toMap` sends `sub_type` only when it is non-null, so a caller that never sets it cannot erase a saved value or trip an unmigrated database.
    - **`StoreRepository`** (`store_repository.dart`):
        - Missing-column retry: `_optionalColumns` = {`opening_hours`, `sub_type`}. `_missingOptionalColumn(e)` matches PGRST204 or 42703 when the error message names one of those columns.
        - `_writeDroppingMissingColumns` drops that key and retries, at most once per optional column, and only when the payload carries the key. Any other error is rethrown.
        - `createStore` and `updateStore` both go through it. This lands together with `toMap`'s new key, so store saves keep working on the unmigrated database.
        - New `updateSubType(storeId, String? subType)` → `Future<bool>`, modelled on `updateOpeningHours`. It writes only `sub_type` and `updated_at`, and null clears the value. It throws `ArgumentError` when `isWellFormedSubTypeId` fails, returns false on PGRST204/42703 naming `sub_type`, and rethrows anything else (23514 is the CHECK).
    - **`showStoreLinks: false`** on feed's `EnhancedFeedPost`, which has now landed with a default of true. It is set in 2b's `ProfileFeedSliver` and in 4b's `StoreDesktopFeedSliver`.
        - On the store's own Posts tab, rows no longer repeat the rank chip, the earned link, Follow, Chat or "See what it offers".
        - The owner's post menu stays.
        - This closes my earlier request to feed.
- **Fixed:** none.
- **Planned:** none.
- **Needs from the lead:**
    - None.
    - The five strings from the previous entry are now present: the gate on `store_order.dart` shows 0 missing.
- **Needs from other teams:**
    - **merchant**: the store form can now call `updateSubType` after the row saves, as in backend's entry. A false result means "not saved yet".
    - **discovery**: rows built from `StoreModel.toMap()` will carry `sub_type` once the migration is applied.
- **Needs from the CTO:** none new. Backend's `20261122_store_sub_type.sql` is still unapplied, and the app works without it.
- **Files touched:**
    - `lib/Models/store.dart`
    - `lib/services/supabase/database/repositories/store_repository.dart`
    - `lib/ui/pages/StoerViews/profile_feed_view.dart`
    - `lib/ui/pages/StoerViews/web/store_profile_desktop_catalogue.dart`
    - `docs/engineering/teams/storefront.md`
    - `docs/engineering/reports/storefront.md`
- **Verified:** `bash tool/team_verify.sh --team storefront <the 4 Dart files>`:
    - `ok    every file is storefront's`
    - `ok    4 Dart file(s) parse`
    - `ok    invisible characters: 4/4 files add none`
    - `ok    strings: 17 uses checked against 2031 AppLocalizations members, 0 missing`
    - `ok    437  total`
    - `PASS`
- **Not verified:**
    - Analyze was not run (brief).
    - The retry path was not exercised against a real PGRST204 or 42703. It rests on the error text naming the column, as the old `opening_hours` check did.
    - `store_repository.dart` now imports `lib/config/store_sub_types.dart`, which imports `category_theme.dart` (Flutter). The repository thereby depends on a UI file. That is harmless in the app, but it would stop a standalone `dart run` of the repository.
    - `updateOpeningHours`'s missing-column test now also accepts 42703 naming `opening_hours`. That widens the old PGRST204-only check.
