# Team `commerce` - reports

Append-only. Newest entry at the bottom.

## 2026-09-13 - Team formed: state of the lane
- **Built:** none - baseline
- **Fixed:** none - baseline
- **Planned:** (the lane's backlog, from CLAUDE.md open items and what the baseline read found; map: `docs/engineering/teams/commerce.md`)
  - `bug` - `/OrderDetail` never shows the shopper's phone. It reads `customer_phone` (order_detail.dart:579), which `_enrichOrders` never writes (order_repository.dart:827-829 sets only `customer_name`/`customer_email`). Checkout saves the phone to `users` precisely so the store can reach the shopper (checkout.dart:333-336). Fix is in our repository once backend confirms the store owner may read that column.
  - `bug` - The store is offered "Cancel order" at `out_for_delivery` (order_fulfilment.dart:103-115), but `marketplace_set_order_status` refuses cancel above `preparing` (20260912_order_status_ladder.sql:209-221). Align the client ladder with the server.
  - `bug` - `/OrderPage` cards print `_enrichOrders`' English placeholders raw (`'Customer'` makes the `l10n.customer` fallback at store/orders.dart:240-242 unreachable; `'Product not available'` passes `CommerceFallbacks.productName`, which only replaces blanks). The price is the goods-only `total_price` with no fee line or goods-only note (store/orders.dart:259-268), and the date is not localised (`:316-319`). Reuse `OrderMoney`, `orderStoreNameLabel`/`orderProductNameLabel` and `orderPlacedLabel`.
  - `bug` - Cart blocked reasons (cart_repository.dart:195,208,254-257,266,279) and repository failure messages (order_repository.dart:219-232,311-316) are hard-coded English and shown verbatim (checkout.dart:385-388; delivery_cart.dart:189-194). Return codes and localise at render. Needs strings from the lead (below).
  - `bug` - An inactive store only adds a warning client-side (cart_repository.dart:194-196), so Place order stays enabled and the RPC answers `store_closed`. Block the line as the server does.
  - `bug` - `OrderCard`'s status vocabulary (commerce_ui.dart:903-968) duplicates `orderStatusLabel` and lacks `refunded`/`returned`, which print as raw tokens on `/OrderPage`.
  - `bug` - Stale comments that now contradict the code, all in our files. `users USING (true)` (checkout_desktop.dart:26-29). "No delivery-fee column" (checkout_desktop.dart:44-46, show_order_summary.dart:8-14, delivery_cart.dart:28-30). Orders "sit at Placed as pending" (account_desktop_orders.dart:18-21; the RPC sets `confirmed`, add_order_delivery_fee.sql:429-435). `/OrderDetail` "English with deliveryFee = 0.0" (account_desktop_orders.dart:1093-1097). The stock_count guard (cart_repository.dart:413-418). "A recorded zero fee is shown" (order_detail.dart:15-18, orders_sections.dart:190-198; `_recordedAmount` turns 0 into null, orders_data.dart:385-392). Comment-only edits.
  - `risk` - Cart reads are N+1: two selects per line, re-run on every `cart_items` realtime event, each draining the retry queue and possibly writing prices (cart_repository.dart:146-209, 311-320). A candidate for the next speed fix, but behaviour must not change on the money path without a brief.
  - `risk` - `checkoutCart` charges the database cart while the screen shows the staged copy (add_order_delivery_fee.sql:230-236 vs checkout_data.dart:190-195). A cart edited on another device between staging and Place order is charged as the DB holds it. The server's price and stock checks limit the damage.
  - `risk` - The server accepts any non-negative client-computed `p_delivery_fee` (add_order_delivery_fee.sql:161-177). See Needs from the CTO.
  - `risk` - One location store under two names (`deliveryFeeProvider`, alias `deliveryFeeNotifierProvider` change_notifiiers.dart:226). Checkout's `clearLocation` clears Near me's location too (by design, change_notifiiers.dart:220-225). Worth one canonical name. The rename touches 11 discovery/storefront files, so it needs their sign-off.
  - `risk` - `checkout.dart:403` invalidates `userOrdersProvider`, which nothing watches (2f reads `getUserOrders`). Harmless now, and it misleads.
  - Cleanup (no behaviour change) - delete the 7 dead files and dead symbols listed under "Dead code" in the map, after the lead confirms. The biggest is `DeliveryManager` (change_notifiiers.dart:77-201), a second non-RPC order-write path.
  - `proposed feature - needs CTO approval` - Shopper-side cancel on 2f/4f. The RPC already allows the shopper to cancel up to `preparing` (order_status_ladder.sql:20-28); no UI offers it.
  - `proposed feature - needs CTO approval` - Split `delivery_address` into street/building + area, as spec 4c draws it (deferred, checkout_desktop.dart:36-37).
  - `proposed feature - needs CTO approval` - Server-side fee recomputation from store and customer coordinates, instead of trusting the client figure.
- **Needs from the lead:**
  - Strings (en + ar + getter) to localise the cart and checkout failure reasons by code: sold out / only N left (plural via `_countPhrase`), product unavailable, store closed, cart spans two stores, prices refreshed, checkout queued for retry, checkout failed. Exact keys will be proposed with the fix.
  - Review `checkoutCourierNote` (app_localizations.dart:1399-1400, "The order the store receives records the items; delivery is settled at the door."). With the fee migration applied, a priced order now records the fee too. The wording is not false but no longer the whole truth.
  - OWNERS review. `lib/helpers/change_notifiiers.dart` is mostly non-commerce providers imported by ~30 files: platform, with the alias at `:226` moved into `delivery_fee.dart`. `lib/ui/Notification/commerce_ui.dart` is generic widgets used by discovery, storefront and pos: platform. `lib/Models/cart_item_model.dart` is used only by pos (table_order_model.dart:3): pos. `lib/ui/pages/User/web/account_desktop_data.dart` (`AccountOrder`, `AccountOrdersSplit`, `accountOrderTotalProvider`) is order data for 4f and sits with accounts: commerce.
- **Needs from other teams:**
  - backend -> `20260912_protect_user_contact.sql` -> confirm the store owner of an order may read that shopper's `users.phone` (needed for Planned item 1). Consider `WITH CHECK` on `orders_user_access` so a shopper cannot PATCH `status` directly (order_status_ladder.sql:47-52).
  - messaging -> `notification_repository.dart:383-397` -> route the shopper's status notification to `/UserOrders` rather than the store-side `/OrderDetail`, and localise its body ("Your order is now $status" prints the raw token). Also `:318-324`: the new-order body is English and quotes the goods-only total.
  - pos -> `servicescoffee_shop_service.dart:587` -> status writes use `OrderRepository.updateOrderStatus` (a plain UPDATE). That is deliberate for the POS vocabulary (`ready`, `completed`), but tell us before relying on it for marketplace orders.
  - platform -> `helpers/streams_providers.dart:408` -> its `orderDetailProvider` shares a name with our unused one (order_cart_provider.dart:24). We will delete ours; flagging so nobody imports both.
- **Needs from the CTO:**
  - Enable the Geocoding API for the web Maps key (CLAUDE.md). Until then a typed address never prices delivery on web; only "Use my location" does (address_geocoder_web.dart:43-46).
  - Confirm the four 20260912 migrations are still applied on the live project. The code degrades either way: no fee recorded without the fee migration, direct UPDATE without the ladder RPC. This baseline did not verify the database state.
  - Decide whether the delivery fee stays client-priced (issue 9 in the map) or moves server-side (proposed above).
- **Files touched:** `docs/engineering/teams/commerce.md`, `docs/engineering/reports/commerce.md`
- **Verified:**
  - Read all 40 files the ownership checker lists.
  - Read the server functions `marketplace_checkout`, `marketplace_checkout_single_product` (20260912_add_order_delivery_fee.sql), `marketplace_set_order_status` (20260912_order_status_ladder.sql) and `marketplace_add_to_cart` (20260318_marketplace_reliability.sql) for argument names and the stock rule.
  - Resolved every importer of our basenames by path with `git grep` on import lines, and every reader of both location-provider names.
  - Read `git status` and `git diff` for our 7 modified files (localisation and arrow fixes only).
  - Found four CLAUDE.md statements the code contradicts:
    - "Two location stores": one store with two names since ba7feb78.
    - "/OrderDetail is English-only and adds deliveryFee = 0.0": fixed, committed.
    - "2f's receipt sheet prints Total with no goods-only note": it now captions `dashboardGoodsOnly`, orders_sections.dart:1196-1205.
    - "`l10n.error` has no English entry": it does, app_localizations.dart:240 in the `'en'` map.
- **Not verified:**
  - Runtime behaviour, visual rendering and RenderFlex overflow.
  - The live database state and the text of the `users` RLS policy after `protect_user_contact`.
  - Whether `OrderStage` in `systems/in_store_order_page.dart` is the same symbol as ours.
  - No analyze, build or test was run, per the rules.

## 2026-09-14 - Fix pass batch 2: shopper phone, cancel rule, localised cart and checkout messages, /OrderPage cards, inactive-store block
- **Built:** none
- **Fixed:**
  - **The store's order page never showed the shopper's phone.** `_enrichOrders` now fills `customer_phone` from the `users` row it already reads (backend confirmed the store owner of an order may read it). Empty when absent.
  - **Cancel was offered on orders out for delivery**, which the server refuses. `storeOrderCanCancel` now allows only `pending`, `''`, `confirmed`, `preparing`.
  - **Cart and checkout messages were hard-coded English.** The cart writes stable `availabilityCode`s (`store_closed`, `product_unavailable`, `insufficient_stock`, `mixed_store`) plus `availableStock`; `cartBlockedLabel` and `checkoutFailureLabel` in `checkout_data.dart` word them in the reader's language ("only N left" via `_countPhrase`). `checkoutBlockedReasonProvider` became `checkoutBlockedLineProvider` (still null exactly when every line can be ordered). Unmapped failure codes fall to `failedToPlaceOrder`.
  - **An inactive or missing store only warned**, leaving Place order enabled. It now blocks the line with `store_closed`, as the server does. (Buy now still relies on the server.)
  - **`/OrderPage` cards printed English placeholders as names, goods-only money with no note, and an unlocalised date.** `_enrichOrders` leaves unresolved order-level names empty (item-level placeholders kept for POS); cards use `orderProductNameLabel` / `l10n.customer`, `OrderMoney` and `orderPlacedLabel`. Unknown statuses (`refunded`, `returned`) are pre-worded by `orderStatusLabel`.
  - Stale comments corrected across checkout, cart, orders and order detail files.
- **Planned:** `bug` Buy now does not block a closed store or unavailable product on the client. `bug` the ladder offers Delivered on a `shipped` row, which the server does not rank. `risk` a blocked line with no reason would leave Place order enabled (not reachable today).
- **Needs from the lead:** 7 strings (added 2026-09-14 by the lead); map corrections for `teams/commerce.md`.
- **Needs from other teams:** platform -> `commerce_ui.dart` `OrderCard._statusPresentation`: add `refunded` / `returned` (or delegate labels to `orderStatusLabel`). storefront -> `product_detail_actions.dart:79` shows `addToCartSafe`'s English message; word it from the code. messaging -> `saveRoom` may now receive `storeName: ''`. pos -> enriched rows carry `customer_name: ''` when the user row is unreadable.
- **Needs from the CTO:** none
- **Files touched:** `order_repository.dart`, `cart_repository.dart`, `checkout/checkout_data.dart`, `checkout/checkout.dart`, `checkout/web/checkout_desktop.dart`, `checkout/widgets/product_widget.dart`, `checkout/widgets/show_order_summary.dart`, `User/delivery_cart.dart`, `User/orders_sections.dart`, `User/web/account_desktop_orders.dart`, `store/orders.dart`, `store/order_detail.dart`, `store/components/order_fulfilment.dart`
- **Verified:** team parse check (13 files) and invisible-character scan clean; server rules re-read for store closed, stock, cancel rank and phone access; every reader of the changed row keys checked. **Not verified:** runtime, rendering (the `/OrderPage` price label is longer), the live `users` policy returning `phone`.
