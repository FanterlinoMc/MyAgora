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
