# Team `commerce` - Commerce & Orders
> Agent `eng-commerce` - report `docs/engineering/reports/commerce.md` - files: `bash tool/check_team_ownership.sh commerce` (40 files)
> Last verified against the code: 2026-09-15 at commit db98380b, plus the uncommitted second 2026-09-15 pass (queued hold, cart delete channel, cart -> `/CheckOut` route). Only the `/CheckOut` row, steps 2, 3 and 9, the `getCart` row, the delete and idempotency traps and known issues 15-17 were re-checked; other line numbers are older hints, grep the symbol.

> **Ownership changes 2026-09-14** (lead's OWNERS review; the file count above predates them, run the checker for today's):
> - **Gained:** `lib/ui/pages/User/web/account_desktop_data.dart` (`AccountOrder`, `AccountOrdersSplit`, `accountOrderTotalProvider`), from accounts. Its current description is in `teams/accounts.md`.
> - **Lost to platform:** `lib/ui/Notification/commerce_ui.dart` (generic widgets used by several teams) and `lib/helpers/change_notifiiers.dart`. The `deliveryFeeNotifierProvider` alias still lives in `change_notifiiers.dart` until someone moves it into `delivery_fee.dart`.
> - **Lost to pos:** `lib/Models/cart_item_model.dart`. Its only importer is `table_order_model.dart`.
> - **Correction from pos (lead-applied):** any row below saying pos depends on commerce's `ItemCustomization` is wrong. `ItemCustomization` is pos's own dead code (`table_order_model.dart` → `cart_item_model.dart`), and no live pos code uses it.
>
> Rows about the lost files below are kept as reference.

> **Fix pass 2026-09-14** (details in `reports/commerce.md`; the body below predates it, and line numbers may have shifted):
> - Changed: `_enrichOrders` fills `customer_phone` and leaves unresolved order-level names empty; `storeOrderCanCancel` matches the server (up to `preparing`); the cart writes `availabilityCode` / `availableStock` and blocks inactive stores; `cartBlockedLabel` and `checkoutFailureLabel` (`checkout_data.dart`) localise blocks and failures; `checkoutBlockedReasonProvider` is now `checkoutBlockedLineProvider`; `/OrderPage` cards use `OrderMoney`, `orderPlacedLabel` and the name label helpers.
> - Known issues 1-5 and 13 are fixed (5 for the cart path); 8 waits on platform.

## Mission
Everything between "add to cart" and "the order is delivered": the cart, checkout 2e (phone) / 4c (desktop), the delivery fee and the customer's location (including geocoding), the shopper's order history 2f / 4f, and the store's order list, detail page and fulfilment ladder. Money path: presentation may change, behaviour may not unless briefed (README rule 5).

## Entry points
| Route | File | What the user sees |
|---|---|---|
| `/CartPage` (router.dart:757) | `ui/pages/User/delivery_cart.dart:207` `CartPage` | Cart with quantity stepper, subtotal "goods only". <900: 424 frame + pinned bar; >=900: list + 400 summary (`:527`). Pushed from you_sections.dart:89, user_profile.dart:336, account_desktop_rail.dart:105, tab.dart:662, product_grid.dart:267, product_detail_actions.dart:90 |
| `/CheckOut` (router.dart:1029) | `ui/checkout/checkout.dart:117` `CheckOut` | 2e: item card + numbered steps (contact, address+fee, payment) + pinned totals. >=900 (`:519`) hands the same steps to `web/checkout_desktop.dart:108` (4c). Reached from the cart (`_proceedToCheckout`) and from Buy now (product_detail_actions.dart `context.push`) by `context.push('/CheckOut')`; the route builds `const CheckOut()` |
| `/UserOrders` (router.dart:1040) | `ui/pages/User/orders.dart:49` `UserOrders` | 2f: Active/Completed tabs of `OrderCard2f`. >=900 returns accounts' `AccountDesktopPage(showBack: true)` (`:75-77`), which draws our `account_desktop_orders.dart` cards (4f) |
| `/OrderPage` (router.dart:916) | `ui/store/orders.dart:18` `OrderPage` | Store's order list (`OrderCard` from commerce_ui.dart:682), primary button = next status rung. From dashboard_actions.dart:63, dashboard_desktop_nav.dart:74, dashboard_desktop_orders.dart:221 |
| `/OrderDetail` extra=orderId (router.dart:927) | `ui/store/order_detail.dart:52` `OrderDetailPage` | Store-side order page: header, `StoreOrderLadder`, items, customer, money. From store/orders.dart:135, dashboard_desktop_orders.dart:260, the new-order notification (notification_repository.dart:327) and the shopper's status notification (`:396`) |
| 3c queue (merchant) | `ui/store/components/order_fulfilment.dart:354` `StoreOrderStatusPill` | Status pill + menu inside dashboard_desktop_orders.dart:315 |

## The money path
1. **Add to cart** - storefront's product_detail_actions.dart:57-90 / discovery's product_grid.dart:199-236 -> `CartRepository.addToCartSafe` cart_repository.dart:68 -> RPC `marketplace_add_to_cart` (`:90-98`). Transient error -> retry queue `add_to_cart` (`:109-131`). Server: mixed store rejected (20260318_marketplace_reliability.sql:338), stock `<= 0` rejected (`:357`), quantity capped at stock (`:382`, `:390`).
2. **Cart read** - `getCart` streams_providers.dart:541 -> `observeCart` re-runs `getCartItemsSnapshot` on every change the filtered `.stream().eq('user_id')` hears, and on any DELETE heard by a second, unfiltered channel whose `oldRecord['id']` is a row it last emitted (reads serialised; channel removed on cancel). `getCartItemsSnapshot`: drains retry queue (`:146`), selects product + store per line (`:164-190`), rewrites a changed price (`:200-209`), computes stock (`:212-216`), `isCheckoutBlocked` + English `availabilityReason` (`:252-257`), mixed-store block (`:263-281`). CartPage sorts by `created_at` (delivery_cart.dart:386-408); quantity writes are a direct UPDATE (`updateCartItemQuantity` cart_repository.dart:322), gated by `_awaiting` until the stream confirms (delivery_cart.dart:237, `:324-338`); Checkout disabled per `:514-519`.
3. **Staging** - `_proceedToCheckout` delivery_cart.dart:349-372 writes the stream's raw maps to `cartCheckoutProvider` (streams_providers.dart:903, notifier cart_checkout_provider.dart:11), clears `directCheckoutProvider`, then `context.push('/CheckOut')` (both providers are non-autoDispose, so the staging survives the push). Buy now: clears staged cart, `DirectCheckoutNotifier.setProduct` direct_checkout_provider.dart:8 (quantity always 1, `:17`).
4. **Lines** - `checkoutLinesProvider` checkout_data.dart:188-212: staged -> direct -> `cartItemsProvider` (order_cart_provider.dart:119). Store coordinates `checkoutStoreLatLngProvider` `:219-232`, rejected if either is 0 (`:168-173`), pushed into the notifier post-frame (checkout.dart:191-204).
5. **Fee** - `DeliveryFeeNotifier` providers/delivery_fee.dart:47. Haversine `calculateDistanceKm` `:311-319`; `calculateDeliveryFee` = 0 base + **5 EGP per straight-line km** (`:323-327`). `checkoutMoneyProvider` checkout_data.dart:280-306 fills `deliveryFee`/`distanceKm` only when a line needs delivery AND both ends are non-zero (`:294-297`); otherwise null, and totals say "not final" (show_order_summary.dart:188-196). Customer end: typed address, 800 ms debounce (checkout.dart:114, `:209-246`) -> `setCustomerAddressBySearch` delivery_fee.dart:101 -> `geocodeAddress` services/geocoding/address_geocoder.dart:29 (io: `package:geocoding`, locale `xx_EG`; web: `google.maps.Geocoder`, region `eg`). Or "Use my location" checkout.dart:248 -> `getCurrentLocation` delivery_fee.dart:144 -> `reverseGeocode` fills the empty field (`:194-199`, checkout.dart:267-272).
6. **Place order** - `_placeOrder` checkout.dart:287-415: name/phone/address/sign-in checks (`:300-321`); saves name+phone to `users` via accounts' `updateUser` (`:333-339`, failure ignored); `order_type` = `delivery` if any line is delivery else `in_store` (`:346`); direct vs cart (`:349-350`); `paymentMethod: 'cash'`; fee and distance passed through nullable (`:353-377`).
7. **Repository** - `OrderRepository.checkoutCart` order_repository.dart:125-234: new UUID idempotency key per call (`:135`); base params `:144-151`; `p_delivery_fee`/`p_delivery_distance_km` only if non-null (`:159-161`). `checkoutSingleProduct` `:238-317` (adds `p_product_id`, `p_quantity`; no retry queue).
   - Fee migration missing -> `PostgrestException` PGRST202/PGRST203/42883 or "could not find the function" text (`_isMissingFunctionSignature` `:645-659`) -> same call without the fee params (`:164-185`, `:282-297`). Order stored with no fee.
   - Transient (08006, 57014, socket/network/timed out, `:661-674`) -> retry queue `checkout` with the same key (`:195-225`), returns `checkout_queued`; handler `:29-52`.
   - Otherwise English `checkout_failed` (`:228-232`), shown verbatim (checkout.dart:385-388).
8. **Server** - `marketplace_checkout` 20260912_add_order_delivery_fee.sql:113-500: auth (`:141`), fee/distance validity (`:161-195`), idempotency (`:197-207`), delivery needs address (`:209-222`), pickup forces fee 0 (`:226-228`), walks cart `ORDER BY created_at FOR UPDATE` (`:230-236`), deleted product / closed store / mixed store / stock / changed price each return stale or error (`:245-331`), `total_price` = goods only (`:333`, `:381`), inserts `orders` as `pending` + `order_items` + `user_orders` + `store_orders`, then **UPDATEs to `confirmed`** (`:429-435`), deletes the cart (`:437`), returns `id, order_number, status, store_id, total_price, delivery_fee, delivery_distance_km, amount_due, item_count` (`:439-457`). Single product `:506-816`, same shape, does not touch the cart.
9. **After success** - `_placeOrder` in checkout.dart: clears staged/direct state; invalidates `getCart` (the shell badge and You tile derive from it, and its filtered stream never sees the server's cart DELETEs), `getUserOrders`, the three cart Future providers and `userOrdersProvider`; `_notifyStore` (sends goods-only `total_price`); then `_showPlacedDialog`: order number only, **OK** (`popUntil(isFirst)`) or **My orders** (`popUntil(isFirst)` + `push('/UserOrders')`); from a cold `/CheckOut` with nothing to pop, `go('/')` / `go('/UserOrders')`. System back on the dialog means OK (`PopScope`). While placing, `PopScope(canPop: false)` and `_onBack` hold the page. A `checkout_queued` result is a warning snackbar, not an error, and sets `_isQueued`: Place order is held (null callback + `_placeOrder` guard) and `CheckoutPlaceOrderButton(isQueued:)` shows `checkoutPlaceOrderQueued` on both compositions until the State is disposed.
10. **Order rows -> views** - Shopper: `getUserOrders` streams_providers.dart:379 -> `observeUserOrders` order_repository.dart:359 -> `_enrichOrders` `:676-850` (joins order_items, deliveries, stores, users, products by id). `ShopperOrder.fromRow` orders_data.dart:148-200; `_recordedAmount` `:385-392` turns absent/null/0 into null; `OrderMoney` orders_sections.dart:163-211; `orderTrackOf` `:126-153`; card `:232`, receipt sheet `:1074-1212`; 4f `AccountOrderCard` account_desktop_orders.dart:115, compact row `:852`. Store: `getStoreOrders` streams_providers.dart:391 -> `observeStoreOrders` order_repository.dart:388; `/OrderDetail` -> `orderDetailProvider` streams_providers.dart:408 -> `getOrderById` order_repository.dart:319; money card order_detail.dart:628-683.
11. **Status** - `applyStoreOrderStatus` order_fulfilment.dart:227-300 -> `OrderRepository.setOrderStatus` order_repository.dart:425 -> RPC `marketplace_set_order_status` (20260912_order_status_ladder.sql:78). Ladder migration missing -> `_setOrderStatusDirectly` `:468-505` (plain UPDATE, success only if a row came back `:480`). Then invalidates `dashboardOrdersProvider`, `orderDetailProvider`, `getStoreOrders`, and notifies the shopper (messaging).

## Map of the code
**Checkout (2e/4c)** - `ui/checkout/`
- `checkout.dart` - `CheckOut` state: controllers, debounce, location, `_placeOrder`, `_steps`; mobile/desktop scaffolds.
- `checkout_data.dart` - `CheckoutLine`, `CheckoutMoney`, `checkoutLinesProvider`, `checkoutStoreLatLngProvider`, `checkoutMoneyProvider`, `checkoutBlockedReasonProvider`; `latinPrice`/`latinInt`/`localeCount`/`localeDistance`.
- `web/checkout_desktop.dart` - 4c two-column layout only; no money logic.
- `widgets/checkout_shipping.dart` - `CheckoutContactStep`, `CheckoutAddressStep` (fee row, unpriced reasons `:252-268`), `CheckoutTextField`.
- `widgets/show_order_summary.dart` - `ShowOrderSummary` bar, `CheckoutTotals`, `CheckoutMoneyRow`, `CheckoutPlaceOrderButton` (shared by 2e and 4c; the cart has its own `_CheckoutButton`). `isQueued` threads `ShowOrderSummary`/`CheckoutDesktop` -> `CheckoutTotals` -> the button, defaulting to false.
- `widgets/checkout_step.dart` (`CheckoutStep`), `checkout_metrics.dart` (`CheckoutMetrics` mobile/desktop), `checkout_payment.dart` (cash only), `cart_product_widget.dart` + `product_widget.dart` (`CheckoutProductRow`), `money_text.dart` (`MoneyText`).

**Cart** - `ui/pages/User/delivery_cart.dart` (`CartPage`, `_CartLine`, `_QuantityStepper`, `_CartTotals`).

**Delivery fee and location** - `providers/delivery_fee.dart` (`DeliveryFeeNotifier`, `CustomerLocationSource`, `DeliveryLocationIssue`, `deliveryFeeProvider`); `services/geocoding/address_geocoder.dart` (conditional import), `address_geocoder_io.dart`, `address_geocoder_web.dart`, `geocode_types.dart` (`GeoPoint`, `GeocodeResult`, `GeocodeFailure`, `joinAddressParts`, `withoutTrailingCountry`).

**Shopper orders (2f/4f)** - `ui/pages/User/orders.dart` (`UserOrders`), `orders_data.dart` (`ShopperOrder`, `OrdersPartition`, `orderIsSettled`, `settledOrderStatuses`, `orderPriceNumerals`, `orderPlacedLabel`), `orders_sections.dart` (`OrderCard2f`, `OrderMoney`, `orderTrackOf`, `showOrderDetailsSheet`, `orderStatusLabel`, `orderOwnStoreIdProvider`, placeholder mappers), `web/account_desktop_orders.dart` (`AccountOrderCard`, `AccountCompactOrderRow`, `AccountOrderActions`).

**Store orders** - `ui/store/orders.dart` (`OrderPage`), `order_detail.dart` (`OrderDetailPage`), `components/order_fulfilment.dart` (`storeOrderNextStatus`, `storeOrderCanCancel`, `StoreOrderTarget`, `applyStoreOrderStatus`, `StoreOrderStatusPill`, `StoreOrderLadder`).

**Data layer** - `services/supabase/database/repositories/order_repository.dart` (`OrderRepository`), `cart_repository.dart` (`CartRepository`); `providers/cart_checkout_provider.dart` (`CartCheckoutProvider`), `direct_checkout_provider.dart`, `order_cart_provider.dart` (Future providers, mostly unused), `providers/order.dart` (legacy `CartProvider`).

**Shared widgets living here** - `ui/Notification/commerce_ui.dart`: `CommerceFallbacks`, `AdaptiveRemoteImage`, `EmptyStateWidget`, `LoadingSkeleton`, `RatingBadge`, `ProductCard`, `StoreCard`, `OrderCard`, `SectionHeader`.

**Mixed legacy provider file** - `helpers/change_notifiiers.dart`: `deliveryFeeNotifierProvider` alias (`:226`), legacy `cartNotifer` (`:55`), dead `DeliveryManager`/`getDelivery` (`:77-201`); the rest (`cacheState`, `validatorProvider`, `storeNotifer`, `postNotifire`, `clowdLink`, `sendMessageNotifer`, `likeProvider`) is not commerce.

## Providers
| Name | Type | Source | Watched / read by |
|---|---|---|---|
| `deliveryFeeProvider` | `ChangeNotifierProvider<DeliveryFeeNotifier>` | delivery_fee.dart:330 | checkout.dart:198,210,254; checkout_data.dart:293; checkout_shipping.dart:181 |
| `deliveryFeeNotifierProvider` | alias of the same instance | change_notifiiers.dart:226 | store_stat_tiles.dart:65; ranked_board.dart:25; stores_grid.dart:56; discover_page.dart:58; ranked_desktop_page.dart:68,311; near_me_data.dart:184; near_me_no_location.dart:602,619,634; near_me_page.dart:181,333; search_providers.dart:76,282; detail_page.dart:174; product_detail_desktop.dart:104 |
| `checkoutLinesProvider` | `Provider.autoDispose<AsyncValue<List<CheckoutLine>>>` | checkout_data.dart:188 | checkout.dart:292,501; checkout_data.dart:282,314 |
| `checkoutStoreLatLngProvider` | `Provider.autoDispose<List<double>?>` | checkout_data.dart:219 | checkout.dart:498; checkout_shipping.dart:180 |
| `checkoutMoneyProvider` | `Provider.autoDispose<CheckoutMoney>` | checkout_data.dart:280 | checkout.dart:295,503; checkout_shipping.dart:179; show_order_summary.dart:161; checkout_desktop.dart:343 |
| `checkoutBlockedReasonProvider` | `Provider.autoDispose<String?>` | checkout_data.dart:313 | checkout.dart:502 |
| `cartCheckoutProvider` | `StateNotifierProvider<CartCheckoutProvider, List<Map>>` | streams_providers.dart:837 (platform file) | delivery_cart.dart:365; checkout.dart:349,398; checkout_data.dart:190,220; product_detail_actions.dart:87,105 |
| `directCheckoutProvider` | `StateNotifierProvider<DirectCheckoutNotifier, Map?>` | direct_checkout_provider.dart:35 | checkout.dart:350,399; checkout_data.dart:197,223; delivery_cart.dart:367; product_detail_actions.dart:86,106 |
| `getCart` | `StreamProvider.autoDispose<QuerySnapshot>` | streams_providers.dart:607 (platform) | delivery_cart.dart (`build`; invalidated by retry, `_removeFromCart`); invalidated by checkout.dart `_placeOrder`; accounts' you_data.dart `youCartItemCountProvider`, which feeds the shell badge (tab.dart `_CartButton`) and the You cart tile. The filtered stream receives no DELETE; `observeCart`'s unfiltered delete channel covers that but is **not verified live**, so the cart and checkout delete paths still invalidate it |
| `cartItemsProvider` / `cartTotalProvider` / `cartItemCountProvider` | `FutureProvider.family.autoDispose` | order_cart_provider.dart:119,128,206 | checkout_data.dart:210,229 (items only); invalidated checkout.dart:400-402,659 and product_grid.dart:234-236 |
| `userOrdersProvider` | `FutureProvider.family` | order_cart_provider.dart:6 | nothing watches it; only invalidated at checkout.dart:403 |
| `getUserOrders` | `StreamProvider.autoDispose<QuerySnapshot>` | streams_providers.dart:379 (platform) | orders.dart:70,110,261; account_desktop_data.dart:87; also you_data, account_desktop_page, account_desktop_rail |
| `getStoreOrders` | `StreamProvider.autoDispose<QuerySnapshot>` | streams_providers.dart:391 (platform) | store/orders.dart:56,71,187; invalidated order_fulfilment.dart:272 |
| `orderDetailProvider` (live) | `FutureProvider.autoDispose.family` -> `List` | streams_providers.dart:408 (platform) | order_detail.dart:134; invalidated order_fulfilment.dart:271 |
| `orderOwnStoreIdProvider` | `Provider.autoDispose<String>` | orders_sections.dart:221 | orders_sections.dart:881; account_desktop_orders.dart:1033 |
| `dashboardStoreProvider` / `dashboardOrdersProvider` | merchant | dashboard_data.dart:32,49 | order_detail.dart:142 / invalidated order_fulfilment.dart:269 |
| `resolvedProfileStoreProvider` | platform | streams_providers.dart:147 | store/orders.dart:80 (ownership gate) |
| `cartNotifer` | `ChangeNotifierProvider<CartProvider>` legacy | change_notifiiers.dart:55 | product_grid.dart:141; product_text_view.dart; profile_textrow.dart |

## Data
| Object | Names | Touched by |
|---|---|---|
| RPC `marketplace_add_to_cart` | `p_user_id, p_product_id, p_quantity, p_idempotency_key` | `addToCartSafe` cart_repository.dart:90 |
| RPC `marketplace_checkout` | `p_user_id, p_order_type, p_delivery_address, p_payment_method, p_notes, p_idempotency_key, p_delivery_fee, p_delivery_distance_km` (last two DEFAULT NULL, old 6-arg signature dropped at add_order_delivery_fee.sql:105) | `checkoutCart` order_repository.dart:155 |
| RPC `marketplace_checkout_single_product` | `p_user_id, p_product_id, p_order_type, p_quantity, p_delivery_address, p_payment_method, p_notes, p_idempotency_key, p_delivery_fee, p_delivery_distance_km` | `checkoutSingleProduct` order_repository.dart:273 |
| RPC `marketplace_set_order_status` | `p_order_id, p_status` | `setOrderStatus` order_repository.dart:430 |
| `cart_items` | select/update/delete, realtime stream | cart_repository.dart:148,201,312,332,350,381 |
| `orders` | select, stream, direct status UPDATE, legacy insert | order_repository.dart:321,349,360,379,389,403,474,89 |
| `order_items`, `deliveries`, `stores`, `users`, `products` | `inFilter` reads in `_enrichOrders` | order_repository.dart:699-729 |
| `products`, `stores` | per-line reads | cart_repository.dart:164,186 |
| `user_orders`, `store_orders` | legacy insert | order_repository.dart:91-101 (`createOrder`, no live caller) |
| `users` (name, phone) | written at checkout | checkout.dart:334-336 via accounts' `UserRepository.updateUser` |

`orders.delivery_fee` is `NOT NULL DEFAULT 0`, `delivery_distance_km` nullable (add_order_delivery_fee.sql:53-55). `total_price` stays goods-only (`:13-18`).

## Contracts
### We depend on
- **backend**: the four RPCs above and their migrations; `services/marketplace/` (`MarketplaceOperationResult`, `MarketplaceRetryQueueService`, `RealtimeMerge`); `SupabaseDBService`.
- **platform**: `helpers/streams_providers.dart` (`getCart`, `getUserOrders`, `getStoreOrders`, `cartCheckoutProvider`, `orderDetailProvider`, `resolvedProfileStoreProvider`), `media_url_resolver`, `remote_image_decode`, `snackbar_helper`, `localization_helper`, `Widgets/card.dart`, `adaptive_appbar`.
- **accounts**: `appUserStreamProvider`/`appStoreStreamProvider` (auth_provider.dart:33,49), `currentUserIdProvider` (supabase_auth_providers.dart:12), `UserRepository.updateUser/ensureUserExists`, `AccountDesktopPage` + `account_desktop_data.dart` (`AccountOrder`) for 4f.
- **merchant**: `dashboardStoreProvider`, `dashboardOrdersProvider` (dashboard_data.dart:32,49).
- **messaging**: `sendNewOrderNotification` (notification_repository.dart:300), `sendOrderStatusUpdateNotification` (`:383`), chat `saveRoom` + `ChatPageArgs`.
- **ranking**: `WriteReviewSheet.show`. **storefront**: `ProductModel` (direct_checkout_provider.dart:3), `localeInt` (order_detail.dart:46).
- **lead (shared)**: l10n keys, `AgoraTokens`, router entries, `orderRepositoryProvider`/`cartRepositoryProvider` (repository_providers.dart:32,36).

### Others depend on us   (changing these needs a note in the report)
- **discovery + storefront**: `DeliveryFeeNotifier` API (`getCurrentLocation`, `setCustomerAddressBySearch`, `customerLat/Lng`, `CustomerLocationSource`), `calculateDistanceKm`, and the alias name; direct importers: store_profile_data.dart, ranked_formatting.dart, near_me_data.dart, near_me_no_location.dart, near_me_page.dart, search_providers.dart, product_detail_data.dart, map_dialog.dart.
- **discovery/storefront/pos**: `commerce_ui.dart` widgets (`AdaptiveRemoteImage`, `EmptyStateWidget`, `StoreCard`, `RatingBadge`, `CommerceFallbacks`) in stores_grid, top_ranks_section, product_card, search_result_card, detail_page, product_detail_desktop, In_store_cart, menu_grid, optimize_widgets.
- **storefront**: `CartRepository.addToCartSafe/isProductInCart`, `directCheckoutProvider`, `/CartPage`, `/CheckOut` (product_detail_actions.dart:57-107). **discovery**: `CartRepository.addToCart` wrapper, cart Future providers, `cartNotifer` (product_grid.dart).
- **pos**: `OrderRepository.getOrderById/observeStoreOrders/getStoreOrders/updateOrderStatus` (servicescoffee_shop_service.dart:21,392-642); `MoneyText`, `latinInt`, `latinPrice`, `localeCount` in 7 `lib/systems` files; `ItemCustomization` (table_order_model.dart:3); `orderPriceNumerals` (analytics_dashboard.dart:129).
- **merchant**: `order_fulfilment.dart` (`StoreOrderStatusPill`, `StoreOrderTarget`, `applyStoreOrderStatus`) and `ShopperOrder`/`orderIsSettled` in dashboard_desktop_orders.dart and dashboard_desktop_data.dart.
- **accounts**: `ShopperOrder`, `orderIsSettled` (you_data.dart:20, account_desktop_data.dart:23, account_desktop_page.dart:59), `account_desktop_orders.dart` (account_desktop_page.dart:61).
- **messaging**: `orderLocaleInt`, `orderPriceNumerals`, `orderStatusLabel` (notifications_page.dart:96-97).
- **everyone**: ~30 files import `change_notifiiers.dart` for non-commerce providers.

## Rules and traps
- **(0,0) is not a location.** Store and product lat/lng default 0.0; every check is non-zero, never just non-null (checkout_data.dart:168-173, `:294-297`; checkout.dart:14-18). Notifier getters return 0 for null (delivery_fee.dart:67-70) and `distanceKm` returns 0.0 when unknown (`:257-266`).
- **A null fee is not free.** Never `?? 0` on the way out (checkout.dart:353-358); the repository omits null params (order_repository.dart:159-161, retry payload `:209-211`). On the way in, absent/null/0 all read as "no fee recorded" (orders_data.dart:385-392). Comments at order_detail.dart:15-18 and orders_sections.dart:190-198 claim a recorded zero is shown; the code makes that impossible.
- **`total_price` is goods only**; the grand total is computed in Dart (`ShopperOrder.grandTotal` orders_data.dart:146).
- **One location store, two names.** Since ba7feb78 `deliveryFeeNotifierProvider` is an alias (change_notifiiers.dart:226). Checkout's `clearLocation` (checkout.dart:223,239) clears Near me's location too (change_notifiiers.dart:220-225). CLAUDE.md's "Two location stores" entry is out of date.
- **A device fix survives address edits**; a searched address does not (checkout.dart:227-239). Web geocoder latches `REQUEST_DENIED` for the session (address_geocoder_web.dart:20,43-46); io maps `MissingPluginException` to unavailable (address_geocoder_io.dart:41-42). Until the Geocoding API is on, web prices delivery only from "Use my location".
- **Stock rule parity:** client `max(stock_count, quantity)` (cart_repository.dart:428-432) = server `GREATEST(COALESCE(stock_count,0),COALESCE(quantity,0))` (reliability.sql:352-355; add_order_delivery_fee.sql:296-299, `:655-658`). Change both or neither. Add-to-cart caps quantity server-side (reliability.sql:382,390), but the cart stepper writes a direct UPDATE (cart_repository.dart:332) with no cap. An over-stock quantity shows only as `isCheckoutBlocked`, and the checkout RPC rejects it (`:301-313`). The cart-repository comment about a `stock_count` insert guard (`:413-418`) is stale; product.dart:184-196 says the guard is gone.
- **Client blocks less than the server:** an inactive store is only a warning (cart_repository.dart:194-196) while the RPC returns `store_closed` (add_order_delivery_fee.sql:266-278); checkout_data.dart:102-104 overstates it.
- **Never a bare `Center` in `bottomNavigationBar`** - `heightFactor: 1` is load-bearing (checkout.dart:53-73; show_order_summary.dart:87-95; delivery_cart.dart:631-642).
- **One money path, two compositions.** Steps and `_placeOrder` live in the State; the desktop file must hold no money logic (checkout.dart:40-48; checkout_desktop.dart:8-16). Watch providers in `build`, above `LayoutBuilder` (checkout.dart:48-51; orders.dart:61-71).
- **Staged maps are the charge basis**: do not rebuild `_CartLine.raw` (delivery_cart.dart:157-163). But `checkoutCart` charges the DB cart, not the staged copy (add_order_delivery_fee.sql:230-236).
- **Status ladder parity:** client is one step at a time and offers Cancel through `out_for_delivery` (order_fulfilment.dart:79-115). Server allows forward jumps and refuses cancel above `preparing` (order_status_ladder.sql:207-221). New orders arrive as `confirmed`, not `pending` (add_order_delivery_fee.sql:429-435); account_desktop_orders.dart:18-21 says otherwise.
- **Ownership gate, two sources:** `/OrderDetail` uses `dashboardStoreProvider` (order_detail.dart:142,155-157); `/OrderPage` uses `resolvedProfileStoreProvider.ownerId` (store/orders.dart:80-87). RLS still lets a shopper PATCH their order's status directly (order_status_ladder.sql:47-52).
- **M-16: status yes, tracking no.** The store writes the ladder now; a courier app takes it later (`deliveries.driver_id`). No "track" copy or tracking glyph: store/orders.dart:138-144, commerce_ui.dart:868-871, orders_sections.dart:860-872 (chat replaces "Track order"). `orderTrackingComingSoon` must stay unused.
- **Placeholder mapping is by exact English string** (orders_sections.dart:1405-1435 vs order_repository.dart:777,788,816,825,827). Change one, change both.
- **Two `orderDetailProvider`s**: streams_providers.dart:408 (live, returns List) and order_cart_provider.dart:24 (unused, returns Map?). checkout.dart imports both files (`:85`, `:90`), so using the name there is an ambiguous-import error.
- **Prices in Western digits**: `latinPrice` is copied in three files that must move together (checkout_data.dart:39-45). Arrows use `matchTextDirection`; never swap by hand (orders.dart:138-141).
- **Idempotency is per call**, not per tap: double submit is stopped by `_isPlacingOrder` (the button disables and spins through `CheckoutPlaceOrderButton.isPlacing` on both compositions) and, after a `checkout_queued` result, by `_isQueued` for the rest of the visit. `_isQueued` is State-local on purpose; do not persist it.
- **The filtered cart stream never hears a delete; a second channel does.** `observeCart`'s `.stream().eq('user_id')` gets no DELETE (PK-only old record under RLS). Alongside it, an unfiltered `onPostgresChanges(event: delete)` channel re-reads only when the deleted `id` is in `heldIds` (the last snapshot), or was deleted while a read was in flight and that read returned it. It is additive: a channel error is logged and the stream behaves as before. Not verified live, so the cart page still hides a deleted row (`_CartPageState._removed`, pruned in `_lines`) and invalidates `getCart`, and checkout still invalidates `getCart`. A new delete path should do the same until the channel is confirmed on a device.
- **Desktop back controls live inside the composed body** (`_CartDesktopHeading`, `CheckoutDesktop._Heading`), so both pages put the mobile header above their loading/empty/failed state at >=900. Keep that when restructuring.

## Dead code
Files nothing imports (checked by path; `table_order_model.dart` matching `OrderModel` is `TableOrderModel`):
- `lib/Models/checkout_form_state.dart` - card-form controllers, `checkoutFormProvider`.
- `lib/Models/delivery_model.dart` - `DeliveryModel`, `OrderItem`.
- `lib/Models/order.dart` - Firestore `OrderModel`, `CartModel` (basename clashes with live `providers/order.dart`).
- `lib/Widgets/Froms/check_from.dart` - three global `TextEditingController`s never disposed (`:14-16`).
- `lib/Widgets/order_status_button.dart` - writes `'pickedUp'`/`'Complated'` into `cacheState` (`:22-46`).
- `lib/providers/checkout_state.dart` - `processOrder` is a 2 s fake (`:97`).
- `lib/providers/delivery_provider.dart` - assigns the shopper as driver (`:31`).

Dead symbols in live files: `DeliveryManager`/`getDelivery` (change_notifiiers.dart:77-201, a non-RPC order write that smuggles the fee into `notes` `:128-130`); `UserRoleProvider`/`isChangeUserNotifer` (`:21-50`); commented `OrderProvider` and throwing `saveCart` (providers/order.dart:1-80, `:188-191`); in order_cart_provider.dart every provider except the three cart ones (`userOrdersProvider` is only invalidated); `OrderRepository.createOrder`, `updateOrderDelivery`, `cancelOrder`, `getPendingOrders`, `getStoreOrderStats` (counts cancelled as revenue `:605-608`), `createDelivery`/`getDeliveryByOrderId`/`updateDeliveryStatus` (dead callers only); `CartRepository.getCartTotal`/`getCartCount`; `OrderStage`/`OrderProgress`/`ShopperOrder.progress` (orders_data.dart:26-37, `:228-250`, superseded by `orderTrackOf`; a same-named symbol appears in systems/in_store_order_page.dart, so check it before deleting).

## Known issues
| # | Issue | Where | Status |
|---|---|---|---|
| 1 | `/OrderDetail` never shows the shopper's phone: reads `customer_phone`, which `_enrichOrders` never sets (only name/email) | order_detail.dart:579; order_repository.dart:827-829 | open bug |
| 2 | Store offered "Cancel" at `out_for_delivery`; server refuses, owner sees "Could not update" | order_fulfilment.dart:103-115; order_status_ladder.sql:209-221 | open bug |
| 3 | `/OrderPage` card: `'Customer'`/`'Product not available'` English placeholders printed raw (the `l10n.customer` fallback is unreachable); price is goods-only `toStringAsFixed(2)` with no fee or note; date unlocalised | store/orders.dart:219-242, 259-268, 316-319; order_repository.dart:816,827 | open bug |
| 4 | Cart blocked reasons and repository/RPC failure messages are English, shown verbatim | cart_repository.dart:195,208,254-257,266,279; order_repository.dart:219-232,311-316; checkout.dart:385-388 | open bug |
| 5 | Inactive store not blocked client-side; Place order fails at the server | cart_repository.dart:194-196 | open bug |
| 6 | Shopper's status notification deep-links to the store-side `/OrderDetail`; body is raw English status | notification_repository.dart:392-397 (messaging) | open bug, needs messaging |
| 7 | New-order notification quotes goods-only total, English | checkout.dart:431; notification_repository.dart:318-324 | open bug, needs messaging |
| 8 | `OrderCard` status vocabulary duplicates `orderStatusLabel` and lacks `refunded`/`returned` (prints raw token) | commerce_ui.dart:903-968; orders_sections.dart:1343-1376 | open bug |
| 9 | Server trusts the client-computed fee (any non-negative value) | add_order_delivery_fee.sql:161-177; checkout_data.dart:303 | risk |
| 10 | Shopper can PATCH own order status via RLS; POS status writes bypass the RPC's validation | order_status_ladder.sql:47-52; order_repository.dart:399-409 | risk (backend/pos) |
| 11 | Cart read is N+1 (2 selects per line), re-run on every `cart_items` event, drains the retry queue and writes inside a read | cart_repository.dart:146-209, 311-320 | perf risk |
| 12 | Checkout charges the DB cart, not the staged lines on screen | add_order_delivery_fee.sql:230-236; checkout.dart:370 | risk |
| 13 | Stale comments contradict code: users `USING (true)` (checkout_desktop.dart:26-29), "no fee column" (checkout_desktop.dart:44-46, show_order_summary.dart:8-14, delivery_cart.dart:28-30), orders stay `pending` (account_desktop_orders.dart:18-21), `/OrderDetail` English with `deliveryFee = 0.0` (account_desktop_orders.dart:1093-1097), stock guard (cart_repository.dart:413-418) | as listed | open cleanup |
| 14 | Web: typed addresses cannot price delivery until the Geocoding API is enabled | address_geocoder.dart:10-17 | blocked on CTO |
| 15 | Removed cart lines stayed on screen, and the shell badge kept counting ordered items (filtered stream gets no DELETE) | delivery_cart.dart `_removeFromCart`; checkout.dart `_placeOrder` | fixed 2026-09-15 client-side; deletes from other devices / the server covered by `observeCart`'s delete channel (second pass), not verified live |
| 16 | Cart -> checkout was a `MaterialPageRoute`, so on web the URL stayed `/CartPage` and browser back from checkout likely skipped the cart | delivery_cart.dart `_proceedToCheckout` | fixed 2026-09-15 (`context.push('/CheckOut')`); browser back not checked on a device |
| 17 | After a `checkout_queued` result Place order stayed live | checkout.dart `_placeOrder`, `_isQueued` | fixed 2026-09-15 (held with a saved state until checkout is left) |

## Where to start for common changes
- **Fee formula**: `calculateDeliveryFee` delivery_fee.dart:323; then `checkoutMoneyProvider` checkout_data.dart:280. Server does not recompute (issue 9).
- **A new checkout field or step**: `_steps` checkout.dart:616 and `checkout_shipping.dart`; both compositions get it automatically.
- **What is sent to the RPC**: `_placeOrder` checkout.dart:287 -> order_repository.dart:125/238; parameter changes need backend's migration and a missing-signature fallback.
- **Blocked / stock rules**: cart_repository.dart:212-257 plus the RPCs (backend), kept in parity.
- **Order money display**: `ShopperOrder.fromRow` orders_data.dart:148 and `OrderMoney` orders_sections.dart:163 (used by 2f, 4f, `/OrderDetail`, merchant's 3c).
- **A new order status**: `storeOrderNextStatus` order_fulfilment.dart:79, `orderStatusLabel`/`orderTrackOf` orders_sections.dart:1343/126, `OrderCard._statusPresentation` commerce_ui.dart:903, `settledOrderStatuses` orders_data.dart:323, and backend's `order_status_rank`.
- **What the store sees on an order**: `_enrichOrders` order_repository.dart:676, then order_detail.dart cards.
- **Geocoding behaviour**: `services/geocoding/*`; failure wording is `DeliveryLocationIssue` delivery_fee.dart:25 -> checkout_shipping.dart:252.
- **Cart quantity/remove**: `_CartPageState._removeFromCart`, `_setQuantity`, `_removed`, `_awaiting` in delivery_cart.dart.
- **Where the shopper lands after ordering**: `_showPlacedDialog` in checkout.dart.
