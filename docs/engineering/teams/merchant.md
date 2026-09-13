# Team `merchant` - Merchant Tools
> Agent `eng-merchant` - report `docs/engineering/reports/merchant.md` - files: `bash tool/check_team_ownership.sh merchant` (24 files, ~12,800 lines)
> Last verified against the code: 2026-09-14 at commit b77120a8. Working tree had uncommitted edits in 5 of our files, all localisation/RTL with no save-path change: `Widgets/Froms/edit_product_fileds.dart` (manager search via `searchMatches`), `Widgets/Froms/merchant_form_parts.dart` (back arrow uses `matchTextDirection`), `ui/store/components/dashboard_header.dart` and `ui/store/web/dashboard_desktop_nav.dart` (category via `localizedCategoryTitle`), `ui/store/products/product_view.dart` (`PositionedDirectional`). Line numbers below are the working tree.

> **Ownership changes 2026-09-14** (lead's OWNERS review; the file count above predates them, run the checker for today's):
> - **Gained from storefront:** all of `lib/ui/pages/profile/`, the legacy `/Profile` page. It shows the signed-in owner's own store, and its taps open `/EditProduct`, `/Dashboard` and `/ProductType`. Its description is in `teams/storefront.md`. Whether to retire it is a pending CTO decision.
> - **Gained from platform:** `lib/core/constants/store_categories.dart`, `lib/core/utils/store_type_resolver.dart` and `test/core/utils/store_type_resolver_test.dart`. Only merchant reads them.
> - **Pending a CTO decision:** `lib/ui/store/products/product_view.dart`, to delete or move to storefront.

> **Fix pass 2026-09-14** (details in `reports/merchant.md`; the body below predates it, and line numbers may have shifted):
> - Fixed: editing a store reset stars, review count and description (`saveStoreDraft` builds on `existing.copyWith`; `updateStore` drops server-owned columns; create writes `description: ''`); catalogue groups said "saved" on failure (`createProductType` now throws); Arabic dashboard rank captions; dashboard logo tiles and product manager grid decoded at camera size; "Add product" opened the manager (now `/AddProduct`).
> - Changed: the add-product form accepts stock 0 (CTO approved). Rules and traps "Stores are written full-row" and "cannot record stock 0" are no longer true.

## Mission
The tools a store owner runs the store with: the business dashboard 2h (phone) / 3c (desktop), the owner's own storefront as their account tab, listing / editing / deleting products, naming the catalogue groups, and the add/edit business form (onboarding step and dashboard edit). None of the forms has a spec screen; they extend the system through `merchant_form_parts.dart`. Order screens under `ui/store/` are commerce's; product detail is storefront's. Render nothing we cannot source (README rule 6): no rank tile without a ranking row, no invented groups, no invented map centre.

## Entry points
| Route | File | Phone (<900) / desktop (>=900) |
|---|---|---|
| `/Dashboard` (router.dart:960) | `ui/store/dash_bord.dart:56` `Dashboard` | `LayoutBuilder` at `:74-81`: `_MobileDashboard` `:86` (2h, 424 frame) / `DashboardDesktopPage` web/dashboard_desktop_page.dart:62 (3c). Pushed from owner_storefront_page.dart:292, you_page.dart:611, account_desktop_rail.dart:432, profile_radio.dart:44 (its `extra` is ignored, dash_bord.dart:57-63); `go` from product_type.dart:366. A completed customer is bounced (router.dart:612). |
| Account tab, owner | `ui/pages/User/owner_storefront_page.dart:49` `OwnerStorefrontPage` | Tab in navigation_bar.dart:75 and tab.dart:104. Not `completedStoreOwner` -> `YouPage` (`:60-62`); store loading -> `_OwnerStorefrontPending` (`:73-75`); else owner header (`:152`, width branch `:165`) over storefront's `ProfileView(showBackButton: false, onRefreshStore:)` (`:127-131`). |
| `/AddProduct` (router.dart:938) | `_AddProductRouteGate` router.dart:335 -> `Widgets/Froms/product.dart:74` `AddProduct` | Gate: signed out -> SignInPage; no store -> `AddBusiness` (`:360`); no groups -> `ProductType` (`:372`). One composition in `MerchantFormFrame`, metrics switch at 900 (merchant_form_parts.dart:181-183). From edit_product_fileds.dart:228, empty_states.dart:272 (`go`). |
| `/EditProduct` (router.dart:1073) | `Widgets/Froms/edit_product_fileds.dart:91` `EditProductFields` | Manager grid: 2 columns in the 424 frame / `webGridColumns` in the web spine (`:139-145`, `:397-402`). The editor `_ProductEditor` (`:917`) is widget state, not a route (`:124-129`). From dashboard_actions.dart:58, dashboard_desktop_page.dart:269, product.dart:724, storefront's product_row.dart:276. |
| `/ProductType` (router.dart:996) | `Widgets/Froms/product_type.dart:59` `ProductType` | One composition, no back button (`:187-190`). From product.dart:464, product_row.dart:175 (storefront), gate router.dart:372. |
| `/EditStoreProfilePage` (router.dart:1062) | `_EditStoreProfileRoute` router.dart:383 -> `AddBusiness(storeModel:, isOnboarding: false, onComplete:)` | Dashboard composition add_business_from.dart:1526 (single layout, 550 cap, both widths). From owner_storefront_page.dart:298, settings_page.dart:121, dashboard_actions.dart:86, dashboard_desktop_nav.dart:110. |
| `/onboarding/business-setup` (router.dart:680) | accounts' `StoreSetupScreen` store_setup_screen.dart:19 -> `AddBusiness(isOnboarding: true)` | `OnboardingScaffold` (add_business_from.dart:763): 2i stacked / 4h value panel. |
| `/AddBusiness` (router.dart:898) | `AddBusiness()` | Dashboard composition with no model. Also rendered by storefront's profile_page.dart:44,103 (`StoreProfile`, router.dart:727). |
| `/ProductView` (router.dart:949) | `ui/store/products/product_view.dart:14` `ProductView` | No pusher anywhere in `lib`. Lists the whole marketplace (Known issue 8). |

## Map of the code
**Dashboard 2h (phone)** - `ui/store/`
- `dash_bord.dart` - `Dashboard` (width branch), `_MobileDashboard` (pull-to-refresh invalidates the stream `:108-112`), `_DashboardBody` (watches rank, movement, standing, orders `:143-166`), `_StoreUnavailable`.
- `components/dashboard_data.dart` - all derivations: `dashboardStoreProvider` `:32`, `dashboardOrdersProvider` `:49`, `dashboardOrdersToday` `:72`, `dashboardOpenOrders` `:114`, `DashboardStanding` `:134`, `dashboardStandingProvider` `:204`, `dashboardStandingFrom` `:229`, `dashboardHasInStoreService` `:277`, `dashboardBiggestGain` `:305`, number formatters `:288-341`.
- `components/dashboard_header.dart` - navy band: `_ModeRow`, `_LeaveBusinessMode` (pop or `go('/')` `:132-137`), `_IdentityRow`, `_LogoTile`.
- `components/dashboard_kpis.dart` - `DashboardKpis`: rank / score / orders-today tiles, `_MovementBadge`.
- `components/dashboard_climb.dart` - `DashboardClimbPanel`: rating weight (only below full strength `:112`), freshness, helpfulness bars, `_ClosingNote`.
- `components/dashboard_actions.dart` - "Run the store" grid: Add product, Orders (open badge), New post, Analytics, Edit profile, Tables (cafe only) `:54-94`.

**Dashboard 3c (desktop)** - `ui/store/web/`
- `dashboard_desktop_page.dart` - nav + content split (queue beside breakdown at inner >= 904, `:59-60`, `:138`), `_Masthead` (New post, Add product).
- `dashboard_desktop_nav.dart` - 236 navy rail: Overview, Orders, Reviews (`storeReviews` route), Analytics, Tables, Edit profile, Switch to shopping.
- `dashboard_desktop_kpis.dart` - four cards: rank (+tier, board size), score, orders today (+open count), reviews (+last 30 days).
- `dashboard_desktop_climb.dart` - breakdown in `RankedPanel`; rating-weight row kept at full strength; no sentiment bar (`:9-14`).
- `dashboard_desktop_orders.dart` - `DashboardDesktopOrders` (5 open orders, Accept on `pending`, else commerce's `StoreOrderStatusPill`), `_Amount` (goods only vs incl. delivery), `DashboardDesktopNewestReview`.
- `dashboard_desktop_data.dart` - `dashboardBoardSizeProvider` `:29`, `dashboardBoardCaption` `:40`, `dashboardTierLabel` `:62`, `DashboardQueueOrder` `:73`, `dashboardQueue` `:138`, `dashboardNewestReview` `:150`, `dashboardClosingNote` `:165`.

**Owner storefront** - `ui/pages/User/owner_storefront_page.dart`: `OwnerStorefrontPage`, `_OwnerStorefront`, `_OwnerHeader` (nested `Wrap`s), `_OwnerActions` (Dashboard, Edit store, Account `:288-306`), `_OwnerStorefrontPending`.

**Products** - `Widgets/Froms/`
- `product.dart` - `AddProduct`: basics, price + stock pair, group chips (`_buildGroupChooser` `:411`), fulfilment readout (`:503`), media, offer; `_onSave` `:693`, `_handleSubmit` `:738`.
- `edit_product_fileds.dart` - `EditProductFields` (search, group chips, grid), `_CategoryProductGrid` (filter `:433-440`, delete `:520`), `PremiumProductCard` `:569`, `_ProductEditor` (validation `:988-1003`, preview `:1119`, fulfilment chooser `:1219`, `_handleSave` `:1390`).
- `product_type.dart` - `ProductType`: four group fields, load + validator sync (`:96-129`), model panel (`:281`), `_onSave` `:343`.
- `merchant_form_parts.dart` - shared themed parts: `MerchantFormMetrics(+Scope)`, `MerchantFormFrame`, `MerchantSection`, `MerchantTextField`, `MerchantFieldPair`, `MerchantFieldHeading`, `MerchantNote`, `MerchantPanel(+Header)`, `MerchantChoiceChip`, `MerchantPanelAction`, `MerchantPrimaryButton`, `MerchantProgressLine`, `MerchantIconButton`, `kMerchant*` constants.
- `providers/product_provider.dart` - `ProductManager`/`productPro` (only the group selection is live), `ProductTypeManager`/`productTypePro` (`createProductType` `:123`).

**Store form** - `Widgets/Froms/add_business_from.dart` (2,376 lines)
- State + data path `:147-750`: populate (`_populateFromModel` `:252`, `_populateFromSnapshot` `:282`), location state machine (`_ensureLocationReady` `:364`), `_handleProcess` `:481`, `_uploadMedia` `:627`, navigation `:1449`, role switch `:1464`.
- Onboarding composition `:763-1447`: `_buildOnboardingForm` `:799`, grouped category chips `:955`, pin panel `:1048`, photo panel `:1201`, footer `:1307`; private parts `_StoreSetupSection`, `_StoreSetupField`, `_FieldHeading`, `_CategoryChip`, `_Panel`, `_PanelAction`, `_OnDarkMaterial` (`:1927-2376`).
- Dashboard composition `:1526-1917`: legacy `MyTextfiled`, `DropDown`, `CloudButton`.
- `Widgets/drop_down.dart` - `DropDown` (store category, English token value, localised label `:127-139`); `MapListOption` dead.
- `providers/store_porvider.dart` - `StoreManager`/`storeManagerProvider` `:464`: field setters, `resolveCurrentLocation` `:145`, `saveStoreDraft` `:335`, `updateStorePhoto` `:425`, `deleteStoreById` `:443`.

**Legacy in our folder** - `ui/store/products/product_view.dart` (unreachable marketplace grid), `edit_product.dart` and `map_dialog.dart` (dead).

## Save paths
**1. Add product** (`/AddProduct`)
1. Fields: controllers product.dart:84-93; group chip -> `productPro.changeProductType(TextNormalizer.normalizeForStorage(group))` `:478-480` (product_provider.dart:30); on load the store category is pre-selected if empty (`:185-199`).
2. Validate: `validateAll` with keys productName/description/price/quantity (`:140-147`; validator_provider.dart:257-275). Thresholds: name/description >= 4 chars, 0 < price <= 999999.99, 0 < quantity <= 9999 (validator_provider.dart:181-237).
3. `_handleSubmit` `:738`: store = `getStore(uid).first` (streams_providers.dart:167 -> `getOwnerStores`), English throw if none (`:743-745`). Photo -> `MediaUploaderHelper.uploadToSupabaseStorage(bucket 'product-images', object = sanitized file name, upsert false)` (`:756-763`; media_uploader.dart:812-850). Category = chip -> store category -> `'General'` (`:777-783`). Type = store `product_type` if DELIVERY/IN_STORE, else `resolveProductType(store.categories)` (`:787-791`; store_type_resolver.dart:12). Stock -> `quantity` and `stockCount` (`:802`, `:811-812`).
4. `ProductRepository.createProduct` (storefront) product_repository.dart:16 -> `ProductModel.toInsertMap` product.dart(Models):160 -> INSERT `products`: `id, store_id, name, description, price, quantity, stock_count, category, product_type, has_offer, is_active, is_available`, plus `original_price` if > 0 and `photo_url, store_name, store_photo_url, latitude, longitude, offer_text` only when non-empty (Models/product.dart:161-204). RLS `products_write_owner` (20260314_init_schema.sql:505-507).
5. After: snackbar, `_clearForm` (`:829`), `context.push('/EditProduct')` (`:724`).

**2. Edit product** (manager -> editor)
1. Load: `productEffectiveStock` = max(stock_count, quantity) (product_detail_data.dart:31) into the stock field (edit_product_fileds.dart:960); group `p.category`, fulfilment `p.productType` (`:963-964`).
2. Validate `:988-1003`: name >= 4, price > 0, stock >= 0 (0 allowed = sold out).
3. Optional upload to `product-images` (`:1418-1431`, returns early on failure).
4. `widget.product.copyWith(... quantity: stock, stockCount: stock, category, productType, photoUrl, updatedAt)` (`:1445-1458`) -> `updateProduct` product_repository.dart:230 -> `toInsertMap` + `updated_at` -> UPDATE `products` WHERE `id` (sent verbatim, db_service.dart:255).
5. Delete: confirm dialog -> `deleteProduct` product_repository.dart:318 (select, then hard DELETE). The grid refreshes through realtime -> event bus -> `productRow` (supabase_realtime_service.dart:45-48; streams_providers.dart:74-83; publication 20260317_enable_realtime_and_rankings.sql:43-44).

**3. Catalogue groups** (`/ProductType`)
1. Load `getStoreProductCategories` (streams_providers.dart:811, store `toMap` keys) into the controllers + `productTypePro` + validators (product_type.dart:96-129, listener `:173-177`).
2. Validate: slot 0 >= 4 chars, slots 1-3 empty or >= 4 (validator_provider.dart:168-179).
3. `ProductTypeManager.createProductType` product_provider.dart:123: `getOwnerStores(uid).first` (`:135-142`) -> `store.copyWith(productType0..3)` (`:146-151`) -> `StoreRepository.updateStore` store_repository.dart:352 -> `StoreModel.toMap` store.dart:54-78 -> full-row UPDATE `stores` (`business_name, city, category, phone, address, working_hours, photo_url, email, description, latitude, longitude, rating, review_count, product_type, "productType0".."productType3", updated_at`) WHERE `id`.
4. Errors are swallowed and never rethrown (product_provider.dart:125-128, 137-140, 157-161); the screen then shows success and `go('/Dashboard')` (product_type.dart:358-366). Known issue 2.

**4. Store (onboarding and dashboard compositions share one path)**
1. Fields -> `StoreManager` setters on change; category chip/DropDown -> `selectedCategoryProvider` (systems/providers.dart:45) + `changeCategorise` (add_business_from.dart:972-975; drop_down.dart:135-139).
2. `_handleProcess` `:481`: `_syncControllerToStore` `:618`; `validateAll` name/phone/address/city/hours/email (`:493-509`; name, address, city, hours >= 4; phone and email optional with regex, validator_provider.dart:141-157); category required `:516-520`; photo required `:522-525`.
3. Location: `_ensureLocationReady` `:540` -> `StoreManager.resolveCurrentLocation` store_porvider.dart:145 (device `location` plugin; web branch `:242`). Refuses without a non-zero pin (`:541-545`).
4. `saveStoreDraft` store_porvider.dart:335: requires name and city (`:341-347`); accounts' `UserRepository.ensureUserExists` (`:355`); `getOwnerStores` (`:357`); `product_type` from `resolveProductType(_category)` (`:359-361`).
   - Update: builds a fresh `StoreModel` keeping id, coordinates, category and groups, with `description: 'Store located in <city>'` (`:372-391`) -> `updateStore` (full row, as in path 3).
   - Create: new UUID, category or `'General'` (`:399-422`) -> `createStore` store_repository.dart:15 -> INSERT `stores` (`toMap`). RLS `stores_insert_owner`/`stores_update_owner` (init_schema.sql:495-498).
5. Photo: `_uploadMedia` `:627` -> bucket `store-images`, object `stores/<id>/store_image.<ext>`, upsert (`:452-455`, `:632-637`) -> URL + `?v=<epoch>` (`:465-470`, `:658`) -> `updateStorePhoto` store_porvider.dart:425 (`getStoreById` + `copyWith(photoUrl)` + `updateStore`).
6. Confirm: refresh `authUserProfileProvider(uid)`; must be `store_owner` with a store profile or throw (`:583-590`). Success -> `onComplete` or `go('/')` (`:1449-1462`).
7. Failure rollback only when the store was created in this attempt: remove the uploaded object and delete the store (`:595-610`).

## Providers
| Name | Type | Source | Watched / read by |
|---|---|---|---|
| `dashboardStoreProvider` | `Provider.autoDispose<AsyncValue<StoreModel?>>` over accounts' `appStoreStreamProvider` (auth_provider.dart:49, `stores` stream by `owner_id`) | dashboard_data.dart:32 | dash_bord.dart:92; dashboard_desktop_page.dart:68; owner_storefront_page.dart:64; commerce order_detail.dart:142 |
| `dashboardOrdersProvider` | `StreamProvider.autoDispose.family<List<Map>, String>` -> commerce `observeStoreOrders` (order_repository.dart:388) | dashboard_data.dart:49 | dash_bord.dart:165; dashboard_desktop_page.dart:72; invalidated dash_bord.dart:111, commerce order_fulfilment.dart:269 |
| `dashboardStandingProvider` | `Provider.autoDispose.family<AsyncValue<DashboardStanding>, String>` -> ranking `storeReviewsProvider` (review_providers.dart:14) -> `RealtimeRankingService.calculateExplainability` (realtime_ranking_service.dart:74) | dashboard_data.dart:204 | dash_bord.dart:164; dashboard_desktop_page.dart:126 |
| `dashboardBoardSizeProvider` | `Provider.autoDispose.family<int?, String?>` -> ranking `rankingStreamProvider(category ?? 'All')` | dashboard_desktop_data.dart:29 | dashboard_desktop_kpis.dart:209 |
| `storeRankStandingProvider` (storefront) | family on `(storeId, category)` | store_profile_data.dart:42 | dash_bord.dart:143; dashboard_desktop_page.dart:107 |
| `storeMonthlyMovementProvider` (storefront) | `FutureProvider.autoDispose.family` -> `get_monthly_movers` | store_profile_data.dart:105 | dash_bord.dart:157; dashboard_desktop_page.dart:119; only when `AppConfig.showMonthlyRankMovement` (off) |
| `storeReviewsProvider` (ranking) | `StreamProvider.family<List<Review>>` | review_providers.dart:14 | dashboard_data.dart:210; dashboard_desktop_orders.dart:500 |
| `productPro` | `ChangeNotifierProvider<ProductManager>`, not autoDispose | product_provider.dart:103 | product.dart:190,194,413,478,770,844; feed post_from.dart:415 (refresh) |
| `productTypePro` | `ChangeNotifierProvider<ProductTypeManager>` | product_provider.dart:166 | product_type.dart:109,167,357 |
| `storeManagerProvider` / alias `storeNotifer` | `ChangeNotifierProvider<StoreManager>`, not autoDispose | store_porvider.dart:464; alias change_notifiiers.dart:60 (commerce file); deprecated `storeProvider` streams_providers.dart:29 | add_business_from.dart:234,484,787,1538; drop_down.dart:61 |
| `validatorProvider` | global `ChangeNotifierProvider<ValidatorProvider>` | change_notifiiers.dart:68; class validator_provider.dart | product.dart:181; product_type.dart:124,168; add_business_from.dart:235,485,788,1539 |
| `selectedCategoryProvider` (pos file) | `StateProvider<String?>` | systems/providers.dart:45 | add_business_from.dart:274,309,516,789,973; drop_down.dart:62,137; product_type.dart:283 |
| `productRow` (platform) | `FutureProvider.autoDispose<List<ProductModel>>`: owner's first store -> `getStoreProducts`; event-bus refresh | streams_providers.dart:69 | product.dart:180; edit_product_fileds.dart:395 |
| `getStore` (platform) | `FutureProvider.autoDispose.family<List<StoreModel>, ownerId>` | streams_providers.dart:167 | product.dart:185,505,697,742; router.dart:352,400 |
| `getStoreProductCategories` (platform) | `FutureProvider.autoDispose<QuerySnapshot>` of owner stores' `toMap` | streams_providers.dart:811 | product.dart:412; product_type.dart:98,173,364; edit_product_fileds.dart:327 |
| `selectedStoreStream` (platform) | `FutureProvider.autoDispose.family` -> `getStoreById` | streams_providers.dart:341 | edit_product_fileds.dart:1166 |
| `onboardingStateProvider` (accounts) | | onboarding_providers.dart | owner_storefront_page.dart:54 |

## Data
| Object | Touched by |
|---|---|
| `products` INSERT / UPDATE / DELETE / SELECT | `createProduct` (product.dart:826), `updateProduct` (edit_product_fileds.dart:1460), `deleteProduct` (`:550`), `getStoreProducts` via `productRow` |
| `stores` SELECT | `appStoreStreamProvider` stream (auth_provider.dart:54-57); `getOwnerStores` (getStore, productRow, getStoreProductCategories, createProductType, saveStoreDraft); `getStoreById` (selectedStoreStream, updateStorePhoto) |
| `stores` INSERT / UPDATE / DELETE | `createStore` (store_porvider.dart:419); `updateStore` (store_porvider.dart:393,436; product_provider.dart:153); `deleteStore` rollback only (add_business_from.dart:607) |
| `stores.rating`, `review_count` | trigger-owned by `update_store_stats` (20260317_fix_top_ranks_and_rls.sql:77-102), but also written by every `toMap` update (Known issue 1) |
| `orders` (+ `_enrichOrders` joins) | read via `dashboardOrdersProvider`; status written only through commerce's `applyStoreOrderStatus` (dashboard_desktop_orders.dart:427) |
| `reviews`, ranking board, `get_monthly_movers` | read only, through ranking/storefront providers above |
| `users` | `ensureUserExists` (store_porvider.dart:355, accounts) |
| Storage `product-images` (public) | upload product.dart:757, edit_product_fileds.dart:1420; object = sanitized file name, no upsert |
| Storage `store-images` (public) | upload add_business_from.dart:632 (`stores/<id>/store_image.<ext>`, upsert); delete on rollback `:598`. Buckets init_schema.sql:657-658 |

## Contracts
### We depend on
- **storefront**: `ProductRepository` (create/update/delete/getStoreProducts), `StoreRepository` (create/update/delete/getOwnerStores/getStoreById), `ProductModel.toInsertMap/copyWith`, `StoreModel.toMap/copyWith/fromMap`, `productEffectiveStock` (product_detail_data.dart:31), `storeRankStandingProvider`, `storeMonthlyMovementProvider`, `StoreRankStanding`, `storePrimaryCategory`, `storePlace`, `localeInt` (store_profile_data.dart), `ProfileView(showBackButton, onRefreshStore)` (profile_view.dart:55,69).
- **commerce**: `OrderRepository.observeStoreOrders`; `order_fulfilment.dart` (`StoreOrderStatusPill`, `StoreOrderTarget`, `applyStoreOrderStatus`); `ShopperOrder`, `orderIsSettled`, `orderPriceNumerals` (orders_data.dart); `change_notifiiers.dart` (`storeNotifer`, `validatorProvider`).
- **ranking**: `storeReviewsProvider`, `Review`, `RealtimeRankingService.calculateExplainability`, `rankingStreamProvider`.
- **accounts**: `appStoreStreamProvider`, `currentUserIdProvider`, `authUserProfileProvider`, `authUserStateProvider`, `authProvider.switchRole`, `onboardingStateProvider`, `YouPage`, `UserRepository.ensureUserExists`, `OnboardingScaffold`.
- **discovery**: `localizedCategoryTitle` (category_theme.dart), `searchMatches` (search_text.dart), `RankedPanel`, `movementInk` (ranked_desktop_kit.dart).
- **platform**: `streams_providers.dart` (productRow, getStore, getStoreProductCategories, selectedStoreStream, authStateStraem), `MediaUploader`/`MediaUploaderHelper`, `ValidatorProvider`, `resolveProductType`, `store_categories.dart`, `TextNormalizer`, event bus, `AppConfig`, `SnackBarHelper`, `localization_helper`, legacy `MyTextfiled`/`CloudButton`.
- **pos**: `selectedCategoryProvider` in `systems/providers.dart`.
- **backend**: RLS `stores_*_owner`, `products_write_owner`; public buckets; realtime publication of `products`/`stores`; `update_store_stats` trigger.
- **lead (shared)**: router entries and gates (`_AddProductRouteGate`, `_EditStoreProfileRoute`), `AgoraTokens`, l10n, both shells.

### Others depend on us   (changing these needs a note in the report)
- **pos**: `merchant_form_parts.dart` (systems/edit_table_v2.dart:114): `MerchantFormFrame`, `MerchantSection`, `MerchantTextField`, `MerchantFieldPair`, `MerchantPanel(+Header)`, `MerchantPanelAction`, `MerchantPrimaryButton`, `MerchantProgressLine`, `MerchantIconButton`, `MerchantChoiceChip`, `MerchantNote`, `kMerchantControlGap` (with feed's use).
- **feed**: `merchant_form_parts.dart` (post_from.dart:47) and `productPro` (post_from.dart:415).
- **commerce**: `dashboardStoreProvider` (order_detail.dart:49,142, ownership gate) and `dashboardOrdersProvider` (order_fulfilment.dart:47,269).
- **accounts**: `AddBusiness(isOnboarding, onComplete)` (store_setup_screen.dart:19); pushes to `/Dashboard` (you_page.dart:611, account_desktop_rail.dart:432) and `/EditStoreProfilePage` (settings_page.dart:121).
- **storefront**: `AddBusiness()` (profile_page.dart:44,103); `/EditProduct`, `/ProductType` (product_row.dart:175,276); `/Dashboard` with extra (profile_radio.dart:44).
- **platform**: `storeManagerProvider` (change_notifiiers.dart:13,60; streams_providers.dart:8,29); `/AddProduct` (empty_states.dart:272).
- **lead / shells**: `OwnerStorefrontPage` const constructor; class names and constructors of `AddProduct`, `ProductType`, `EditProductFields`, `AddBusiness`, `Dashboard(storeInfo)`, `ProductView`.

## Rules and traps
- **Stock is one number in two columns.** Both forms write `quantity` and `stock_count` from one field (product.dart:802,811-812; edit_product_fileds.dart:1450-1451), `toInsertMap` writes `stock_count` unguarded (Models/product.dart:184-196), readers use `max` (product_detail_data.dart:31). Commerce and the checkout RPCs apply the same max; change all or none. `ProductManager.saveProduct` writes `quantity` only (product_provider.dart:54-72): dead, never wire it.
- **The add form cannot record stock 0** (`quantity > 0`, validator_provider.dart:223); the editor can (edit_product_fileds.dart:996-1000).
- **Groups are `products.category`; `products.product_type` is DELIVERY/IN_STORE.** The manager filters on `category` (edit_product_fileds.dart:437). Group chips come from every `productType*` key except bare `productType` (`:80-89`; product.dart:429-437). Rows filed under a legacy category show only under All. The dead `edit_product.dart` still has the old bug (`:240-245`, `:357`).
- **Group names are the owner's words**, stored as typed (normalised) and only passed through `localizedCategoryTitle`, which returns unknown strings verbatim (product.dart:473-477). Store categories are the English tokens from `store_categories.dart`; only the label is translated (drop_down.dart:127-133; add_business_from.dart:25-32).
- **Stores are written full-row.** `updateStore` sends `StoreModel.toMap` verbatim (store_repository.dart:352-362; db_service.dart:255), including `rating` and `review_count` (store.dart:69-70). Build updates by `copyWith` on a fetched row (product_provider.dart:146; store_porvider.dart:435), never a fresh `StoreModel` (store_porvider.dart:372-391 does; Known issue 1).
- **`toInsertMap` doubles as the UPDATE map and skips empty optional fields** (Models/product.dart:198-203), so clearing `offer_text` or `photo_url` on edit never reaches the column.
- **Owner storefront**: pass `showBackButton: false`, and refresh by invalidating `appStoreStreamProvider`, not the derived `dashboardStoreProvider` (owner_storefront_page.dart:116-131; same on dash_bord.dart:109,245). Use the owner-scoped `dashboardStoreProvider`, never `resolvedProfileStoreProvider`, which prefers the last store viewed (dashboard_data.dart:25-31).
- **The edit-product preview is `IgnorePointer` + `ExcludeSemantics`** (edit_product_fileds.dart:1131-1141). Keep it that way.
- **One global `ValidatorProvider` serves every form** (change_notifiiers.dart:68), and `validateAll` validates all 11 fields (validator_provider.dart:257-275). Errors are therefore gated on a `_submitted` flag (product.dart:109,288-291; add_business_from.dart:182; product_type.dart:81). A screen that pre-fills must also sync validators (product_type.dart:116-129; add_business_from.dart:317-324).
- **Two `selectedCategoryProvider`s.** Use `systems/providers.dart:45` (`String?`) and `hide` streams_providers.dart:1100 (`String`, 'All'), as add_business_from.dart:75-76 and product_type.dart:42-43 do.
- **`getStore` never self-invalidates**: keyed on owner id, while its listener compares `StoreUpdatedEvent.storeId` (a store id) (streams_providers.dart:171-176). It refreshes only by autoDispose.
- **`MediaUploader` does not resize images** (it only compresses video, media_uploader.dart:215-253), so store photos arrive camera-sized. Our remote images do not use the decode helpers yet (dashboard_header.dart:294; dashboard_desktop_nav.dart:291; edit_product_fileds.dart:767).
- **Store photo URL is version-stamped once at upload** (add_business_from.dart:457-470,658). The object path is fixed and upserted, so without the stamp the old picture stays cached.
- **Two compositions, two palettes**: onboarding paints `ink` roles in both themes and wraps `MediaUploader` in `_OnDarkMaterial` (add_business_from.dart:11-16,2342); the dashboard composition follows `colorScheme` (`:1516-1524`). `merchant_form_parts.dart` is the themed set (header `:12-21`).
- **Ledger (M-15)**: the score breakdown stays; monthly movement only behind `AppConfig.showMonthlyRankMovement` (dash_bord.dart:154-162; dashboard_desktop_page.dart:116-124). No sentiment bar, because nothing feeds it (dashboard_desktop_climb.dart:9-14). No rank tile and no "#-" for an unranked store (dashboard_kpis.dart:59-65). Tier: gold #1, silver #2-3 (dashboard_desktop_data.dart:62-66).
- **Accept appears only on `pending`** (dashboard_desktop_data.dart:125), and every status write goes through commerce's ladder (dashboard_desktop_orders.dart:419-432). Never add a second writer.
- **Tables are gated on the store's own category** (any comma segment equal to `coffee shops`, dashboard_data.dart:277-282), never on `cacheState`. Analytics needs the store id as `extra` (dashboard_actions.dart:76-81).
- **"Orders today" counts from local midnight** (`.toLocal()` is load-bearing, dashboard_data.dart:59-82).
- **Deliberate U+200E** before `#reference` at dashboard_desktop_orders.dart:277. Keep it. CLAUDE.md's list of deliberate marks does not include it.
- **Arrows** declare `matchTextDirection`; never swap them by hand (merchant_form_parts.dart:266-270; dashboard_header.dart:167-173).
- `AppLocalizations.of(context)!` is safe in dashboard files because the delegate is installed (main.dart:461).

## Dead code
Checked by import path (basenames clash: the live `ProductRow` is `lib/ui/pages/profile/product_row.dart:53`, used by profile_page.dart:247).
- `lib/ui/store/products/edit_product.dart`: nothing imports it. Holds `EditProduct`, `ResponsiveCard`, and a second `ProductRow` with the old DELIVERY/IN_STORE tab filter (`:240-245`, `:357`).
- `lib/ui/store/products/map_dialog.dart`: nothing imports it. A delivery-location dialog with hard-coded English (`:153`, `:179`).
- Dead symbols in live files: `MapListOption` (drop_down.dart:148-211); `ProductManager.saveProduct` and every setter except `changeProductType`/`clear` (product_provider.dart:15-33,39-88); `ProductProducttypProvider` (`:168-171`); `StoreManager.getLocationPro` `:135`, `getLocation` `:140`, `saveUserBusiness` `:318`, `saveStore` `:322`, `getUserStores` `:449`; `Dashboard.storeInfo` (dash_bord.dart:57-63).
- Live but unreachable: `/ProductView` (router.dart:949), which nothing pushes. The other importer of `dash_bord.dart` is storefront's `ui/WebUI/web_Profile.dart`, which nothing imports.

## Known issues
| # | Issue | Where | Status |
|---|---|---|---|
| 1 | Every store save through the store form resets `stores.rating` and `review_count` to 0 and overwrites `description` with "Store located in <city>". The fresh `StoreModel` carries no rating, count or description, and the full-row update writes all of them. The trigger restores rating and count only on the next review change. Readers: Search card rating (streams_providers.dart:992) and the ranking fallback (realtime_ranking_providers.dart:303-305) | store_porvider.dart:372-391,407; store.dart:66,69-70; db_service.dart:255; 20260317_fix_top_ranks_and_rls.sql:77-102 | open bug |
| 2 | Catalogue-group save reports success on failure: `createProductType` swallows no user / no store / exceptions (English event-bus text), and the screen then shows "saved" and goes to `/Dashboard` | product_provider.dart:125-128,137-140,157-161; product_type.dart:358-366 | open bug |
| 3 | Rank captions print the category token raw in Arabic (the Arabic "in" followed by "Fashion"); the header and nav were fixed, these were not | dashboard_kpis.dart:173-175; dashboard_desktop_data.dart:46-55 | open bug |
| 4 | The model panel on `/ProductType` reads `selectedCategoryProvider`, which is null unless the store form ran this session, so it always says "delivery" | product_type.dart:283-285; store_type_resolver.dart:13-16 | open bug |
| 5 | Remote store and product photos are decoded at full camera size in the dashboard logo tiles and the manager grid | dashboard_header.dart:294; dashboard_desktop_nav.dart:291; edit_product_fileds.dart:767 | open perf bug |
| 6 | Clearing offer text (or a photo) on edit does not persist | Models/product.dart:198-203; product_repository.dart:236 | open bug (storefront model) |
| 7 | English text shown verbatim: location resolver messages, `_handleSubmit` throws, repository exceptions | store_porvider.dart:154-298 -> add_business_from.dart:427-441,1073-1077; product.dart:740,744,727; add_business_from.dart:612 | open bug |
| 8 | `ProductView` reads Firestore-style keys (`photoUrl`, `name`, `productId`, `storeId`) off raw `products` rows (the adapter does not alias), so `Hero(tag: null)` and `Text(null)` throw. It also lists the whole marketplace, not this store | product_view.dart:114-115,195,205,224-225; streams_providers.dart:1074-1090; firestore_adapter.dart:53-61 | unreachable; delete or hand to storefront |
| 9 | "Add product" (grid tile, desktop masthead) opens the product manager, not the add form | dashboard_actions.dart:56-58; dashboard_desktop_page.dart:265-269 | open UX bug |
| 10 | `/ProductType` has no back button but is pushed from the add form and the profile; Save then `go('/Dashboard')`s, dropping the add form | product_type.dart:187-190,366; product.dart:464 | risk |
| 11 | The add form cannot list a product at stock 0 | validator_provider.dart:220-237 | decision needed |
| 12 | Store-form failure after updating an existing store (photo upload, role check) has no rollback; the row keeps the partial update | add_business_from.dart:552-610 | risk |
| 13 | One store per owner is assumed (`.first` from separate queries in four places) but not enforced: `stores.owner_id` has no unique constraint | product_provider.dart:135-142; store_porvider.dart:357-364; router.dart:363; init_schema.sql:57-82 | risk (backend) |
| 14 | Newest-review relative time is singular-only (`minutesAgo`/`hoursAgo`/`daysAgo`) | dashboard_desktop_orders.dart:553-567 | open bug (plurals) |
| 15 | The store form's dashboard composition is off-system (`MyTextfiled`, `CloudButton`, `Colors.green`) | add_business_from.dart:1671-1917 | cosmetic, no spec |
| 16 | Stale comments: top_ranks is "written only by a dev-only writer" (pg_cron writes it now); movers/helpful migrations described as unapplied (applied 2026-09-12) | dash_bord.dart:13-18; dashboard_kpis.dart:7-9; dashboard_desktop_kpis.dart:10-12; dashboard_desktop_climb.dart:15-19; dashboard_desktop_orders.dart:5-7 | cleanup |
| 17 | Each add pushes `/EditProduct` on top of the form, so the stack grows Add -> Manager -> Add -> ... | product.dart:724; edit_product_fileds.dart:228 | minor risk |

## Where to start for common changes
- **A product field**: `AddProduct._buildForm` product.dart:285 + `_handleSubmit` `:805`; editor edit_product_fileds.dart:1019 + `:1445`. The column list is storefront's `toInsertMap`; a new column is backend's.
- **The stock rule**: product.dart:802; edit_product_fileds.dart:960,996; `productEffectiveStock` (storefront); commerce's cart_repository and the RPCs (backend). Keep them in parity.
- **Catalogue groups**: product_type.dart; `createProductType` product_provider.dart:123; chips edit_product_fileds.dart:80, product.dart:411. Four slots are four columns; more needs backend.
- **A store field**: both compositions (add_business_from.dart:799 onboarding, `:1578` dashboard), `_populateFromModel` `:252`, `_syncControllerToStore` `:618`, the `StoreManager` setter, and both branches of `saveStoreDraft` (store_porvider.dart:372, `:402`); `StoreModel.toMap` is storefront's.
- **A KPI or climb term**: `DashboardStanding`/`dashboardStandingFrom` dashboard_data.dart:134/229, then dashboard_kpis.dart + dashboard_desktop_kpis.dart and dashboard_climb.dart + dashboard_desktop_climb.dart. The formula itself is ranking's.
- **A dashboard destination**: dashboard_actions.dart:54 and dashboard_desktop_nav.dart:64 (plus the masthead, dashboard_desktop_page.dart:255). Change all of them.
- **Owner header actions**: owner_storefront_page.dart:276.
- **Form look**: merchant_form_parts.dart. It also changes pos's table editor and feed's post composer; note it in the report.
