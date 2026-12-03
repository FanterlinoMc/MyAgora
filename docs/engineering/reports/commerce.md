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

## 2026-09-15 — Cart removals now leave the screen; navigation and feedback from cart to order
- **Built:** none. The success dialog's new **My orders** action uses the existing `/UserOrders` route and the existing `myOrders` string.
- **Fixed** (ranked by what a shopper notices):
  1. **Removed items stayed on screen.** Confirmed by reading the code. `getCart` (streams_providers.dart) is `CartRepository.observeCart`, a realtime `.stream(primaryKey: ['id']).eq('user_id', …)`, and `removeFromCart` is a plain DELETE. Supabase does not deliver a DELETE to a filtered subscription, so the `asyncMap` re-read never ran: "Item removed" showed and the line stayed. INSERTs carry the whole row, which is why adds appeared and only removals looked stuck. The fix is in `_CartPageState._removeFromCart` (delivery_cart.dart). After a successful delete it invalidates `getCart`, which re-subscribes the stream and re-reads the cart with a fresh SELECT, plus `cartItemsProvider`, `cartTotalProvider` and `cartItemCountProvider`. **The invalidation is the fix.** A new `_removed` set only guards against flicker: it hides the confirmed-deleted row during the frames before the re-read lands, and `_lines` drops the entry once a snapshot arrives without the row. One edge: if the re-read fails and the stream keeps its old value, the row stays hidden until the next successful cart event. That is harmless, because the row really is gone. `_pending` and `_awaiting` are unchanged. Hiding a row the server has confirmed deleted matches the cart `marketplace_checkout` walks, so no staged map is rebuilt. The stream itself is still blind to deletes; see Needs from other teams.
  2. **The shell's cart badge and the You tile kept counting items after an order was placed.** The brief expected checkout's invalidations to drop the badge, but they do not. `_CartButton` (tab.dart) watches `youCartItemCountProvider` (you_data.dart), which is derived from **`getCart`**, not `cartItemCountProvider`. `marketplace_checkout` deletes the cart server-side, and those DELETEs never reach that stream. `_placeOrder` now also invalidates `getCart` (the stream provider, per CLAUDE.md "Invalidating a derived Provider refreshes nothing") and `getUserOrders`, so the new order is listed without waiting on realtime.
  3. **After ordering, the shopper could not find the order.** `_showPlacedDialog` had one action, OK, which ran `popUntil(isFirst)` and left the shopper on whatever shell tab they started from, with no route to the order. From a cold `/CheckOut` (a typed URL, or Buy now as the first route) it popped nothing and left them on a checkout that had just emptied itself. The dialog now offers **OK**, which leaves checkout as before, and **My orders**, which runs `popUntil(isFirst)` and then `push('/UserOrders')`. With nothing to pop, the two actions use `go('/')` and `go('/UserOrders')` instead. That page (2f, or 4f at >=900) shows order *status*, with no tracking copy (M-16). Android back on the dialog used to close only the dialog and reveal the empty checkout; a `PopScope` now treats back as OK.
  4. **Desktop dead ends: empty, failed or loading cart and checkout had no way back at >=900.** Both desktop back controls live inside the composed body (`_CartDesktopHeading`, `CheckoutDesktop._Heading`), and both pages replaced that body with the unavailable state. Both now put their mobile header (`_CartHeader` / `_CheckoutHeader`, with the back box) above that state.
  5. **Leaving while Place order runs lost the confirmation.** The back arrow stayed live during the RPC. Leaving mid-flight hit `if (!mounted) return`, so the order was placed with no dialog, the staged cart was not cleared, and the cart still listed the ordered lines. The page now sets `PopScope(canPop: !_isPlacingOrder)`, and both back boxes go through `_onBack`, which does nothing while placing. Browser back on the web cannot be held this way.
  6. **"Saved, don't place it again" showed as a red error.** A `checkout_queued` result is now `SnackBarHelper.warning`, shown for 6 s. The queued payload and the button state are unchanged.
  7. **Remove failures printed the raw exception** (`'${l10n.error}: $error'`). The page now shows `l10n.failedToRemoveItem` and logs the error. **That key has an `ar` entry but no `en` entry**, so English shows a blank until the lead adds it (table below). The gate cannot see this, because `app_localizations.dart` is unchanged.
  - **Checked and found fine:** double submit is covered: `CheckoutPlaceOrderButton` disables and spins on `isPlacing`, and both compositions pass it. Snackbars do not stack: `SnackBarHelper.show` hides the current one first. A blocked checkout disables the button and states the reason above it on the cart, 2e and 4c. Quantity 0 never reaches `removeFromCart` from the cart: `_setQuantity` refuses values below 1 and minus is disabled at 1. `removeFromCartProvider`, `clearCartProvider` and `updateCartQuantityProvider` (order_cart_provider.dart) have no live callers and were left as they are.
- **Planned:**
  - `bug`, needs a device check: cart to checkout is a `MaterialPageRoute` (`_proceedToCheckout`), so the web URL stays `/CartPage`. Browser back from checkout probably skips the cart. The fix would be `context.push('/CheckOut')`, which is safe because the staged state lives in a non-autoDispose provider. It is not changed yet because the effect is unverified. (Map issue 16.)
  - `risk`: after `checkout_queued`, Place order stays live. For a cart order a retap is refused once the queue drains, because the cart is empty by then. Holding the button would be a money-path behaviour change, **proposed — needs CTO approval**. (Map issue 17.)
  - `perf`: `_notifyStore` is awaited before the dialog appears, which adds one round trip to the spinner. Running it unawaited might be safe, but that is not verified: `sendNewOrderNotification` (messaging) was not read.
- **Needs from the lead:**
  | getter | kind | en | ar | used at |
  |---|---|---|---|---|
  | `failedToRemoveItem` | get | Couldn't remove the item. Try again. | (already present: فشل في إزالة العنصر من سلة التسوق) | delivery_cart.dart `_CartPageState._removeFromCart` |

  Only the `'en'` map entry is missing. The getter (app_localizations.dart ~:4737) and the `'ar'` entry (~:2488) exist.
- **Needs from other teams:**
  - platform → `lib/helpers/streams_providers.dart` `getCart` / commerce `observeCart`: the filtered stream cannot see DELETEs. The invalidations are a workaround. A cure is an unfiltered channel on DELETE that refetches, or relying on RLS instead of `.eq`. Tell us before changing it, because the cart page's `_removed` pruning assumes snapshots eventually drop deleted rows.
  - backend → `cart_items` `REPLICA IDENTITY FULL` would let DELETE payloads carry `user_id`. Weigh it against realtime RLS cost.
  - storefront → `product_detail_actions.dart` `addProductToCart` still shows `result.error?.message` (English) and uses a raw `SnackBar`. Carried over from 2026-09-14.
- **Needs from the CTO:** none
- **Files touched:** `lib/ui/pages/User/delivery_cart.dart`, `lib/ui/checkout/checkout.dart`, `docs/engineering/teams/commerce.md`, `docs/engineering/reports/commerce.md`
- **Verified:**
  - `bash tool/team_verify.sh --team commerce lib/ui/pages/User/delivery_cart.dart lib/ui/checkout/checkout.dart`:
    ```
    == 2 file(s) for commerce
    ok    every file is commerce's
    ok    2 Dart file(s) parse
    ok    invisible characters: 2/2 files add none
    ok    strings: 50 uses checked against 1512 AppLocalizations members, 0 missing
    ok    l10n: app_localizations.dart unchanged from HEAD
    ok    468  total
    PASS
    ```
  - Read the chain `_CartButton` → `youCartItemCountProvider` → `getCart` → `observeCart`.
  - Read the queued result (order_repository.dart `failure(code: 'checkout_queued')`).
  - `myOrders`, `ok` and `failedToRemoveItem` getters exist; `myOrders` and `ok` are in both maps.
  - Flutter is 3.44.6, so `onPopInvokedWithResult` is used, not the deprecated `onPopInvoked`.
- **Not verified:**
  - Nothing was run. Type errors are unchecked; `flutter analyze` is the lead's.
  - Runtime and rendering: the two-button dialog in Arabic at a raised text scale, and the desktop unavailable header at 1440.
  - That go_router 14.8.1 applies `push('/UserOrders')` correctly straight after an imperative `popUntil`.
  - That Supabase really drops these DELETEs on this project: inferred from the documented filtered-subscription behaviour and the symptom, not observed.

## 2026-09-15 — Second pass: Place order held after a queued checkout; cart hears deletes from elsewhere; cart opens /CheckOut by route
- **Built:** none. Item 1 was approved by the CTO ("fix what's open"); items 2 and 3 are bug fixes.
- **Fixed:**
  1. **Place order stayed live after `checkout_queued`** (map issue 17). After "No connection, your order is saved", a second tap could place a second order once the network came back. `_CheckOutState` now has `_isQueued`, set in the `checkout_queued` branch of `_placeOrder` before `finally` clears `_isPlacingOrder`, so the button never flashes live. While `_isQueued` is set, `onPlaceOrder` is null and `_placeOrder` returns at its guard. `CheckoutPlaceOrderButton` gains an optional `isQueued` (default false), threaded `ShowOrderSummary` / `CheckoutDesktop` → `_Summary` → `CheckoutTotals` → button, so 2e and 4c both show it. The queued button is disabled and shows a clock glyph plus `checkoutPlaceOrderQueued` as both its text and its semantics label. The flag is State-local, so it clears when the shopper leaves checkout. The warning snackbar stays. What is charged, stored, validated or queued is unchanged, and so is the idempotency key. The cart's own button is untouched.
  2. **Deletes from elsewhere never reached the cart** (map issue 15, the remaining half). `CartRepository.observeCart` is now a per-listener `StreamController`. `onListen` does two things:
     - It listens to the existing `.stream().eq('user_id')`.
     - It opens an **unfiltered** channel, `cart_items_deletes:<uuid>`, with `onPostgresChanges(event: delete, schema: 'public', table: 'cart_items')`. The callback reads `payload.oldRecord['id']` and triggers a re-read only if that id is in `heldIds`, the `id`s of the last successful snapshot. `id` is the key because `toQuerySnapshotAdapter` makes `map['id']` the `doc.id` the cart page uses. Other users' deletes cause no read.

     A delete that arrives while a read is in flight and is not held is remembered for that read only. If the read returns that row, one more read follows, which closes the race where the SELECT ran just before the delete committed. Reads are serialised: a trigger during a read asks for one more read afterwards. Before, `asyncMap` serialised them, and `getCartItemsSnapshot` writes. The channel is additive. A `channelError` / `timedOut` status, or a throw while creating it, is logged and the stream behaves as before. `onCancel`, and the inner stream ending, cancel the inner subscription and `removeChannel` the channel. Nothing is added after close. The public shape is unchanged: `Stream<List<Map<String, dynamic>>>`, one list per read, errors forwarded, and done when the inner stream is done. `getCart` and its readers are untouched. `_removed` in delivery_cart.dart stays consistent: the channel only makes snapshots drop deleted rows sooner, which is what its pruning assumes. The `ref.invalidate(getCart)` calls in `_removeFromCart` and `_placeOrder` are **kept** (comments updated), because the channel is not verified live.
  3. **Browser back from checkout likely skipped the cart** (map issue 16). `_proceedToCheckout` now calls `context.push('/CheckOut')` instead of pushing a `MaterialPageRoute`, the same way Buy now does. Confirmed by reading:
     - router.dart `/CheckOut` builds `const CheckOut()` in a `CustomTransitionPage`.
     - `cartCheckoutProvider` (streams_providers.dart) and `directCheckoutProvider` (direct_checkout_provider.dart) are plain `StateNotifierProvider`s, so the staging survives the push.
     - Every live opener of `/CartPage` uses `context.push` / `router.push`, so checkout lands on a page stack, not above a pageless route.

     The now-unused `checkout.dart` import in delivery_cart.dart is removed. The `_leaveCheckout` and `_proceedToCheckout` docs are corrected. `_showPlacedDialog`'s `popUntil(isFirst)` now runs for a cart order on the same stack shape it already ran on for Buy now. No router change.
- **Planned:**
  - `verify`: a signed-in device check of the delete channel. Remove a line on a second device, then place an order from the cart, and watch the badge drop without the invalidations. If it works, the `getCart` invalidations can go.
  - `perf`, carried over: `_notifyStore` is awaited before the dialog.
- **Needs from the lead:**
  | getter | kind | en | ar | used at |
  |---|---|---|---|---|
  | `checkoutPlaceOrderQueued` | get | Order saved, sends when online | الطلب محفوظ، يُرسل عند الاتصال | show_order_summary.dart `CheckoutPlaceOrderButton.build` |

  Route: none. Router: no change needed.
- **Needs from other teams:**
  - platform → none required. `getCart` (streams_providers.dart) is unchanged, and the cure now lives in `observeCart`. This supersedes the 2026-09-15 request.
  - backend → drop the `REPLICA IDENTITY FULL` ask from the last entry. Please confirm `cart_items` is in the `supabase_realtime` publication (the filtered stream suggests so), because the delete channel depends on it.
- **Needs from the CTO:** none
- **Files touched:** `lib/ui/checkout/checkout.dart`, `lib/ui/checkout/widgets/show_order_summary.dart`, `lib/ui/checkout/web/checkout_desktop.dart`, `lib/services/supabase/database/repositories/cart_repository.dart`, `lib/ui/pages/User/delivery_cart.dart`, `docs/engineering/teams/commerce.md`, `docs/engineering/reports/commerce.md`
- **Verified:**
  - `bash tool/team_verify.sh --team commerce lib/services/supabase/database/repositories/cart_repository.dart lib/ui/checkout/checkout.dart lib/ui/checkout/widgets/show_order_summary.dart lib/ui/checkout/web/checkout_desktop.dart lib/ui/pages/User/delivery_cart.dart`:
    ```
    == 5 file(s) for commerce
      ok    every file is commerce's
      ok    5 Dart file(s) parse
      ok    invisible characters: 5/5 files add none
      FAIL  missing string getter `checkoutPlaceOrderQueued`, used at lib/ui/checkout/widgets/show_order_summary.dart:419
      ok    strings: 72 uses checked against 1514 AppLocalizations members, 1 missing
      ok    l10n: keys en 1529 -> 1530, ar 1573 -> 1574; Arabic characters 29217 -> 29240 (+23); parity en-only 11 -> 11, ar-only 55 -> 55
      ok    468  total
    FAIL
    ```
    The one FAIL is the string requested above; the gate was re-run after a final comment-only edit to cart_repository.dart, with the same result. **The l10n line is not ours:** `git diff HEAD -- lib/l10n/app_localizations.dart` shows only `readyToStartSelling` added to both maps, uncommitted, not by this team. `checkoutPlaceOrderQueued` does not exist under that or any similar name.
  - Address edits after a queue keep the hold: `_onAddressChanged` and `_useMyLocation` call `setState` but never touch `_isQueued`, and `onPlaceOrder` is recomputed from it on every build, so a rebuilt checkout still shows the saved state.
  - A DELETE that is neither held nor seen during a read is dropped by design; this is commented in `observeCart` so it is not "fixed" later.
  - The channel API was read from the pub cache: realtime_client 2.7.0 (`RealtimeChannel.onPostgresChanges`, `subscribe` callback `RealtimeSubscribeStatus {subscribed, channelError, closed, timedOut}`, `PostgresChangePayload.oldRecord`, `RealtimeClient.channel` prefixes `realtime:`). Also read: supabase 2.10.2 (`SupabaseClient.removeChannel`; the stream builder's own channel and topic `schema:table:n`, so our uuid topic cannot collide), and that `supabase_flutter` re-exports realtime_client.
  - `toQuerySnapshotAdapter` keys `doc.id` off `map['id']`. `failedToRemoveItem` now has its `'en'` entry.
- **Not verified:**
  - Nothing was run. Type errors are unchecked; `flutter analyze` is the lead's.
  - **That an unfiltered DELETE subscription delivers this user's deletes on this project.** It rests on Supabase's documented behaviour (RLS is not applied to DELETE payloads, which carry the primary key). Not observed, so this entry does not claim the stale-line bug is fixed on a device.
  - Rendering: the queued label with its glyph in Arabic at a raised text scale (the `FittedBox` scales it down) on the 50h and 52h buttons.
  - Browser back from checkout to the cart on the web build.
  - Realtime cost: each open cart adds one channel that receives every user's `cart_items` DELETE ids.

## 2026-09-15 — Shopper-side cancel on 2f, 4f and the receipt sheet (STATUS §1.8 item 4)
- **Built:**
  - **"Cancel order" for the shopper**, shown only while the order is `pending` or `confirmed` (`ShopperOrder.canShopperCancel`, orders_data.dart). `''` is excluded on purpose: the server ranks a literal empty status NULL and would refuse it.
  - **One shared leaf, `OrderCancelAction`** (orders_sections.dart), so 2f and 4f cannot disagree. It appears in three places, each on its own full-width line:
    - under the 2f card's action pair (`_CardActions`)
    - under 4f's pair (`AccountOrderActions`, expand form; the compact form only lists settled orders)
    - at the foot of the receipt sheet (`_OrderDetailsSheet`), which closes on success because it renders a snapshot. The shopper has no order-detail route, so this sheet is their detail view.
  - **Flow:**
    - a confirm dialog, `_ShopperCancelDialog`
    - then `OrderRepository.setOrderStatus(status: 'cancelled')`, the existing RPC with its existing PGRST202/PGRST203/42883 fallback
    - on success, `getUserOrders` (the source stream) is invalidated through a `ProviderContainer` captured before the awaits, plus an "Order cancelled" snackbar
    - on failure, a snackbar and a log line: `order_already_shipped`/`order_finalized` give "can no longer be cancelled", anything else gives "could not cancel"
  - **Double taps:** `_busy` shows a spinner and disables the tap while the call runs, and `_asking` stops a second dialog from stacking. Each leaf is keyed by order id, so its State never moves to another order.
  - **Permission, checked before building:** `marketplace_set_order_status` admits the order's own shopper and refuses cancel only above `preparing`. Evidence: 20260912_order_status_ladder.sql:20-28 (header), :152 (`v_is_shopper`), :160-172 (shopper or owner), :207-221 (rank > 2 refused). It is the latest and only migration that defines the function. The server also allows cancel at `preparing`; the UI keeps to the brief's `pending`/`confirmed`.
- **Fixed:** none. Three findings answer the brief's questions and correct one premise:
  - **`_notifyStore` is already awaited** (checkout.dart:444, `await _notifyStore(...)`). STATUS §3 lists the *await* as the open item (an extra round trip before the placed dialog), not a missing await. Checkout is untouched this batch, so nothing was changed. STATUS/brief wording should be corrected.
  - **The store is not notified of a cancel, server-side or client-side.**
    - Server: `marketplace_set_order_status` writes only `orders` (ladder.sql:256-265). The only trigger on `orders` is `set_orders_updated_at` (20260318_marketplace_reliability.sql:179).
    - Client: no existing path can send it. In `marketplace_create_notification`, the `orderstatusupdate` branch requires the recipient to be the order's shopper (20260914_fix_notification_rpc_types.sql:198) and the sender to be the store owner (:212). `sendOrderStatusUpdateNotification` from a shopper would therefore raise 42501.
    - The `neworder` branch (:158, :172) would admit shopper-to-owner, but typing a cancellation as "New order" is false, so it was not used.
    - The store sees the change in its realtime queue (`getStoreOrders`/`dashboardOrdersProvider`). Map issue 18.
  - **Stock:** there is nothing to restore. No migration contains `UPDATE products`, so checkout never decrements stock, and the status function does not touch it. No client write was added.
- **Planned:**
  - `feature`: once backend and messaging land the notification below, `OrderCancelAction._cancel` awaits the send after the invalidation, in its own guard. It would be logged and not shown as a failed cancel, the same as `applyStoreOrderStatus`, because the cancel has already happened.
  - `cleanup`: delete the seven dead files once permitted (see Needs from the lead).
  - **proposed — needs CTO approval:** widen the shopper gate to `preparing`, which the server already allows, if the CTO wants parity with the store's Cancel.
- **Needs from the lead:**
  | getter | kind | en | ar | used at |
  |---|---|---|---|---|
  | `ordersCancelBody` | get | This cannot be undone. If you still want these items, you will need to place a new order. | لا يمكن التراجع عن ذلك. إذا كنت ما زلت تريد هذه المنتجات، فستحتاج إلى تقديم طلب جديد. | orders_sections.dart `_ShopperCancelDialog.build` |
  | `ordersCancelDone` | get | Order cancelled | تم إلغاء الطلب | orders_sections.dart `_OrderCancelActionState._cancel` (success snackbar) |
  | `ordersCancelFailed` | get | Could not cancel the order. Check your connection and try again. | تعذّر إلغاء الطلب. تحقّق من الاتصال وحاول مرة أخرى. | orders_sections.dart `_OrderCancelActionState._cancel` (refused or thrown) |
  | `ordersCancelTooLate` | get | This order can no longer be cancelled. Chat with the store instead. | لم يعد بالإمكان إلغاء هذا الطلب. تواصل مع المتجر بدلًا من ذلك. | orders_sections.dart `_OrderCancelActionState._cancel` (`order_already_shipped`, `order_finalized`) |

  Reused as-is: `storeOrderCancelAction` (button and confirm), `storeOrderCancelTitle` ("Cancel this order?"), `storeOrderKeepOrder`. `storeOrderCancelBody` and `storeOrderStatusFailed` are in the store's voice and were not reused.

  **Rule 11 deletions (the permission classifier refused `rm`):**
  - Delete these seven files, proven dead: no `import`/`export`/`part` names any of them by path; the only hit is a commented import at `lib/providers/order.dart:5`.
    - `lib/Models/checkout_form_state.dart`
    - `lib/Models/delivery_model.dart`
    - `lib/Models/order.dart`
    - `lib/Widgets/Froms/check_from.dart`
    - `lib/Widgets/order_status_button.dart`
    - `lib/providers/checkout_state.dart`
    - `lib/providers/delivery_provider.dart`
  - Remove their OWNERS rows (lines 184, 185, 187, 189, 196, 197, 198), then run `bash tool/check_team_ownership.sh`.
  - Keep `lib/providers/order.dart`, which `change_notifiiers.dart:10` imports.
  - Rule 11 has a team edit OWNERS, while README §Changing the team map reserves OWNERS to the lead; flagging it for the lead.

  Routes, tokens: none.
- **Needs from other teams:**
  - **backend** → a new migration restating `marketplace_create_notification` with the same six parameters (CREATE OR REPLACE, so no overload) and one more `CASE` arm before `ELSE`. It lets the order's shopper notify the store owner, only once the order really is cancelled:
    ```sql
          WHEN 'ordercancelled' THEN
            v_order_id := NULLIF(COALESCE(p_data->>'order_id', p_data->>'orderId', ''), '')::uuid;
            IF v_order_id IS NULL THEN
              RAISE EXCEPTION 'order_cancel_notification_forbidden' USING ERRCODE = '42501';
            END IF;
            SELECT * INTO v_order FROM public.orders WHERE id = v_order_id;
            IF NOT FOUND
               OR v_order.user_id IS DISTINCT FROM auth.uid()::text
               OR lower(COALESCE(v_order.status, '')) <> 'cancelled' THEN
              RAISE EXCEPTION 'order_cancel_notification_forbidden' USING ERRCODE = '42501';
            END IF;
            SELECT CASE
                     WHEN owner_id ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
                       THEN owner_id::uuid
                     ELSE NULL
                   END
              INTO v_store_owner_id
            FROM public.stores
            WHERE id = v_order.store_id;
            IF v_store_owner_id IS NULL OR v_store_owner_id <> p_user_id THEN
              RAISE EXCEPTION 'order_cancel_notification_forbidden' USING ERRCODE = '42501';
            END IF;
    ```
  - **messaging** → three changes:
    1. `lib/Models/notification_model.dart`: add `NotificationType.orderCancelled` and its parse case beside `orderStatusUpdate` (~:420-426). Every exhaustive `switch` on the enum must gain the case: notification_tile.dart, notification_snackbar.dart, notification_overlay.dart, chat_sections.dart, notifications_page.dart, notification_provider.dart, local_notification_service.dart.
    2. `lib/services/supabase/database/repositories/notification_repository.dart`: add, after `sendOrderStatusUpdateNotification`:
       ```dart
       /// To the store owner, when the shopper cancelled their own order.
       /// Returns false when the store has no valid owner id. Throws when the
       /// write fails.
       Future<bool> sendOrderCancelledByShopperNotification({
         required String storeId,
         required String orderId,
         required String orderNumber,
       }) async {
         final store = await _storeRepository.getStoreById(storeId);
         final ownerId = store?.ownerId.trim() ?? '';
         if (!_isValidUuid(ownerId)) return false;
         await createNotification(
           notificationId: '${orderId}_cancelled_by_shopper',
           userId: ownerId,
           title: 'Order $orderNumber cancelled',
           body: 'The shopper cancelled this order.',
           type: NotificationType.orderCancelled.name,
           relatedEntityId: orderId,
           routeName: '/OrderDetail',
           routeParams: {'extra': orderId},
           data: {
             'order_id': orderId,
             'order_number': orderNumber,
             'store_id': storeId,
             'status': 'cancelled',
           },
         );
         return true;
       }
       ```
    3. Localised inbox and banner copy for the new type, routed to the store-side `/OrderDetail`.

    Commerce then calls the method from `OrderCancelAction._cancel`. The RPC lowercases `p_type` (fix_notification_rpc_types.sql:72), so `orderCancelled` matches `'ordercancelled'`.
- **Needs from the CTO:** none now. Applying backend's notification migration, once it is written, is the next one.
- **Files touched:** `lib/ui/pages/User/orders_data.dart`, `lib/ui/pages/User/orders_sections.dart`, `lib/ui/pages/User/web/account_desktop_orders.dart`, `docs/engineering/teams/commerce.md`, `docs/engineering/reports/commerce.md`. Deleted: none (refused, see above).
- **Verified:**
  - `bash tool/team_verify.sh --team commerce lib/ui/pages/User/orders_data.dart lib/ui/pages/User/orders_sections.dart lib/ui/pages/User/web/account_desktop_orders.dart`:
    ```
    == 3 file(s) for commerce
      ok    every file is commerce's
      ok    3 Dart file(s) parse
      ok    invisible characters: 3/3 files add none
      FAIL  missing string getter `ordersCancelBody`, used at lib/ui/pages/User/orders_sections.dart:1223
      FAIL  missing string getter `ordersCancelDone`, used at lib/ui/pages/User/orders_sections.dart:1127
      FAIL  missing string getter `ordersCancelFailed`, used at lib/ui/pages/User/orders_sections.dart:1099, lib/ui/pages/User/orders_sections.dart:1109
      FAIL  missing string getter `ordersCancelTooLate`, used at lib/ui/pages/User/orders_sections.dart:1098
      ok    strings: 76 uses checked against 1548 AppLocalizations members, 4 missing
      ok    l10n: app_localizations.dart unchanged from HEAD
      ok    469  total
    FAIL
    ```
    The four FAILs are exactly the four getters requested above. The `owners` line (469 total) passed **with the seven dead files still on disk and in OWNERS**, so the count drops to 462 once the lead deletes them.
  - `ref.localizedStyle` inside `_OrderCancelActionState.build` is valid: `LocalizationExtension` is `on WidgetRef` (localization_helper.dart:57), and `ConsumerState.ref` is a `WidgetRef`.
  - Capturing `ProviderScope.containerOf(context, listen: false)` before the awaits (instead of `ref.invalidate` afterwards, as `applyStoreOrderStatus` does) follows an existing pattern: product_detail_actions.dart:150, you_sections.dart:497, chat_screen.dart:210, store_setup_screen.dart:25. It lets the invalidation run even if realtime has already disposed the leaf.
  - The error codes the UI maps are the server's own: `order_finalized` (ladder.sql:200) and `order_already_shipped` (:216). The repository's failure codes (`order_status_failed`, `order_not_updated`) fall to "could not cancel".
  - `setOrderStatus` documents that it never throws (order_repository.dart:424); the leaf still catches, so the spinner cannot stick silently.
  - `AppLogger.warning(String, [error, stackTrace])` and `AppLogger.error` signatures were read (app_logger.dart:27,31).
  - Unmigrated database: the fallback `_setOrderStatusDirectly` is a plain UPDATE that `orders_user_access` (init_schema.sql:523) admits for the order's `user_id`, and it fails when no row comes back. That path has no rank check (map issue 19).
- **Not verified:**
  - Nothing was run; type errors are unchecked, and `flutter analyze` is the lead's. Specifically unchecked: `ProviderScope.containerOf(context, listen: false)`, `SizedBox.square`, and `Semantics(enabled:)` in this Flutter version.
  - Rendering: the full-width Cancel line on the 2f card at 320 (assumed ~256 inner width, `mobilePageInset` not measured), in Arabic at a raised text scale, and at the foot of the sheet.
  - A signed-in cancel on a device: the RPC path, the row moving to Completed, and the sheet closing.
  - Whether realtime disposes the leaf before `invalidate` runs. The container is captured to make that safe, but it was not observed.

## 2026-09-16 — Client side of the server-priced delivery fee and the two-part address (STATUS §1.8 features 6 and 7)
- **Built:**
  - **Checkout sends the 20260916 parameters** (`order_repository.dart`). `checkoutCart` and `checkoutSingleProduct` take `deliveryLat`, `deliveryLng`, `deliveryStreet` and `deliveryArea`, and still send `p_delivery_address` (the combined text) and the client `p_delivery_fee`/`p_delivery_distance_km`.
    - `_checkoutParamSets` builds three parameter sets, newest first: **0916** (everything), **0912** (base plus client fee and distance), **pre-0912** (base). A set with the same names as the one before is dropped, so a pickup is one call.
    - `_rpcNewestSignature` walks the sets. It moves to the next one only on `_isMissingFunctionSignature` (PGRST202/PGRST203/42883). Any other error, or a rejection of the last set, is rethrown as before. This replaces the old two-step retry and its `pricedDelivery` guard. That guard would have rethrown an unpriced delivery that carried the new address halves on the live 0912 database.
    - `_deliveryPointParams` sends lat and lng both or neither, and only when both are finite and non-zero. NaN cannot be JSON-encoded, and 0 is the schema's "no location".
    - **Retry queue:** the `checkout` payload stores `delivery_lat`, `delivery_lng`, `delivery_street` and `delivery_area`, each only when non-null. `_registerRetryHandler` reads the numbers back as `num?`, so absent stays absent and a replay walks the same signatures with the same inputs. A payload queued by an older build replays as it was sent.
  - **Two address fields on 2e and 4c** (`checkout_shipping.dart` `CheckoutAddressStep`, shared by both compositions):
    - **Street:** labelled with the existing `checkoutAddressHint` ("Street, building, floor" / "الشارع، المبنى، الدور", the spec's "Street and building"). It opens at one line and grows to three, with `TextInputType.streetAddress` and a Next action, so no line break goes into the address. `maxLength` 200.
    - **Area:** labelled with the new `checkoutAreaLabel`. `maxLength` 100.
    - `CheckoutTextField` gained `maxLength` with a `buildCounter` that returns null, so there is no counter and no reserved row.
    - Validation follows the contact step: one `_addressError` slot plus a snackbar on Place order. A missing street gives `pleaseEnterYourDeliveryAddress`; a missing area gives the new `checkoutAreaRequired`. The step shows its tick only when both are filled.
    - `_combinedAddress` (`street, area`, the parts present) is what `_onAddressChanged` geocodes and compares with `customerAddressInput`, so typing the area re-locates the whole address. It is also what is sent as `p_delivery_address`, the same text the 0916 server builds.
  - **Where a single address goes:** checkout has no saved or last-order address prefill; only name and phone are seeded from `users`. The one single-line source is "Use my location". Its reverse-geocoded line goes whole into **Street**, and only when both fields are empty and the line fits in 200 characters. Area is left for the shopper: no rule splits a formatted address reliably, and a server given only a street records only a street.
  - **Placed dialog shows the server's figures** (`checkout.dart`):
    - `_PlacedFigures.from(order, money)` reads `total_price`, `delivery_fee`, `delivery_distance_km` and `amount_due` from the RPC's `data`. Both 0912 and 0916 return them.
    - It falls back to the pre-placement `CheckoutMoney` only when `total_price` or `amount_due` is absent.
    - A returned fee counts as recorded when the distance is non-null or the fee is above 0. A bare 0 (`orders.delivery_fee` is `NOT NULL DEFAULT 0`) shows `checkoutFeePending` plus `checkoutTotalNotFinal`, never "free".
    - The rows are `_PlacedMoneyRow`, deliberately not `CheckoutMoneyRow`, whose `LayoutBuilder` cannot size inside an `AlertDialog`.
    - **Receipt:** the 2f/4f receipt needs no change, and `orders_sections.dart` was not touched. It renders `ShopperOrder.grandTotal` = `total_price` + the stored `delivery_fee` (orders_data.dart:146, :197), which is the server's figure by construction.
  - **No "estimate" label** before placing. The client and the 0916 server run the same formula (5 EGP per straight-line km) on the same coordinates, store row first on both paths now. When both ends are located the figures agree, to below a millionth of a piastre per backend. When they are not, `checkoutTotalNotFinal` already says so.
  - **Header comments** that promised "no money on the confirmation" or a single address field were rewritten: checkout.dart, show_order_summary.dart, checkout_desktop.dart and checkout_shipping.dart.
- **Fixed:**
  - **Buy now priced the screen from the product row's coordinates**, while the RPCs use `COALESCE(store, product)` per field (map issue 20). `stores.latitude/longitude` are nullable (init_schema.sql:66-67), and `StoreModel.fromMap` turns NULL into 0.
    - New `CartRepository.getStoreCoordinates` reads the raw `latitude,longitude` row.
    - `checkoutStoreLatLngProvider`'s Buy now branch now uses the store field, and the product field only where the store's is NULL.
    - While the read is in flight the store counts as unlocated, and the new `checkoutStoreLocatingProvider` makes the fee row say `checkoutFeePending` instead of "this store has no location". If the read fails, the product's coordinates are used, as before.
    - `direct_checkout_provider.dart` is unchanged: `ProductModel` has no store coordinates to put there.
  - **`OrderRepository.createOrder` wrote `latitude`/`longitude`**, which `orders` does not have: init_schema.sql:172-185, and a grep of every migration shows those columns only on `products`, `delivery_products` and `in_store_products`. The keys went in unconditionally, even as null, so every call would fail with PGRST204.
    - **Real, but unreachable.** `createOrderProvider` (order_cart_provider.dart:33) has no reader. `DeliveryManager.placeOrder` (change_notifiiers.dart:147) is reached only through `getDelivery` (:201), which nothing reads.
    - Fixed by dropping the keys and the two unused parameters (no caller passes them). `updateOrderDelivery` wrote the same phantom columns, has no caller, and was fixed the same way. **No platform diff is needed.**
  - `checkoutFailureLabel` needed no new strings: `delivery_address_too_long` is unreachable (both fields enforce the limits, and the Use my location write is capped), and so is `invalid_delivery_location` (the point comes from the device or geocoder, and non-finite values are dropped). Both fall to the generic sentence, which is documented there.
- **Planned:**
  - `cleanup`: delete the seven dead files once permitted (below). Also delete `createOrder`, `createOrderProvider`, `updateOrderDelivery` and `DeliveryManager`/`getDelivery` rather than keep patching dead money-path code. The last is in platform's file.
  - **proposed — needs CTO approval:** after "Use my location", the fee (client, and 0916 server alike) stays measured from the device fix even if the shopper then types a different street (map issue 22, by design since 2026-09-14). Now that the server prices from that point, decide whether a typed street should re-locate it.
- **Needs from the lead:**
  | getter | kind | en | ar | used at |
  |---|---|---|---|---|
  | `checkoutAreaLabel` | get | Area | المنطقة | checkout_shipping.dart `CheckoutAddressStep.build` (area field label) |
  | `checkoutAreaRequired` | get | Please enter the area | يرجى إدخال المنطقة | checkout.dart `_placeOrder` (address check, error under the step and snackbar) |

  Reused as-is: `checkoutAddressHint` (street label), `pleaseEnterYourDeliveryAddress` (street missing), `checkoutSubtotal`, `deliveryFee`, `total`, `checkoutFeePending`, `checkoutTotalNotFinal` (dialog, and the store-loading fee note).

  **Rule 11 deletions (the permission classifier refused `rm` again):**
  - Delete these seven files, re-proven dead today: no `import`/`export`/`part` names any of them by path, no relative `import 'order.dart'` exists, and the only hit is a commented import at `lib/providers/order.dart:5`.
    - `lib/Models/checkout_form_state.dart`
    - `lib/Models/delivery_model.dart`
    - `lib/Models/order.dart`
    - `lib/Widgets/Froms/check_from.dart`
    - `lib/Widgets/order_status_button.dart`
    - `lib/providers/checkout_state.dart`
    - `lib/providers/delivery_provider.dart`
  - Remove their OWNERS rows; today they are lines 170, 171, 173, 175, 182, 183 and 184.

  Routes, tokens: none.
- **Needs from other teams:** none required. For **backend**'s information, the client now matches contract A: it sends the pair only when finite and non-zero, and the halves trimmed and non-empty. 0916 can be applied once this release is live, as its own note says.
- **Needs from the CTO:** apply `20260916_checkout_server_fee_and_address.sql` only **after** the release carrying this change is deployed. Before that, the deployed app sends no coordinates and every delivery would be recorded unpriced.
- **Files touched:**
  - `lib/services/supabase/database/repositories/order_repository.dart`
  - `lib/services/supabase/database/repositories/cart_repository.dart`
  - `lib/ui/checkout/checkout.dart`
  - `lib/ui/checkout/checkout_data.dart`
  - `lib/ui/checkout/widgets/checkout_shipping.dart`
  - `lib/ui/checkout/widgets/show_order_summary.dart` (header comment only)
  - `lib/ui/checkout/web/checkout_desktop.dart` (header comment only)
  - `docs/engineering/teams/commerce.md`
  - `docs/engineering/reports/commerce.md`
  - Deleted: none (refused, see above). `orders_sections.dart` was not touched.
- **Verified:**
  - `bash tool/team_verify.sh --team commerce` on the seven Dart files:
    ```
    == 7 file(s) for commerce
      ok    every file is commerce's
      ok    7 Dart file(s) parse
      ok    invisible characters: 7/7 files add none
      FAIL  missing string getter `checkoutAreaLabel`, used at lib/ui/checkout/widgets/checkout_shipping.dart:235
      FAIL  missing string getter `checkoutAreaRequired`, used at lib/ui/checkout/checkout.dart:361
      ok    strings: 87 uses checked against 1562 AppLocalizations members, 2 missing
      ok    l10n: app_localizations.dart unchanged from HEAD
      FAIL  UNOWNED: lib/Models/opening_hours.dart
      FAIL  UNOWNED: lib/Models/search_page.dart
    FAIL
    ```
    The two string FAILs are exactly the two getters requested above. The two UNOWNED FAILs are not this task's: `git status --short lib/Models/` shows both as untracked (`??`), this task created no file, and the working copy of OWNERS now maps them to **storefront** (OWNERS:139-140). They were storefront's in-flight additions, whose OWNERS rows landed after that run.
  - After a doc-comment-only edit (the dedup invariant in `_checkoutParamSets`), the gate was re-run on `order_repository.dart`: `ok every file is commerce's`, `ok 1 Dart file(s) parse`, `ok invisible characters: 1/1 files add none`, `ok strings: 0 uses … 0 missing`, `ok l10n: app_localizations.dart unchanged from HEAD`, `ok 462 total`, **PASS**. The owners check passes now.
  - The money path was re-read after editing, one branch at a time.
    - Live 0912 database:
      - priced delivery: `[0916 set] -> PGRST202 -> [base + client fee/distance]` records the client fee and the combined address
      - unpriced delivery with both halves: `[base + halves] -> [base]`
      - pickup: one call
      - a queued replay: the same walk
    - 0916 database: the first set succeeds, and the server's figures reach the dialog.
    - Before 0912: the walk ends at base, as today.
  - `_dbService.rpc` rethrows the original `PostgrestException` (db_service.dart:391-399), so the signature check still sees the code.
  - `cartRepositoryProvider` exists (repository_providers.dart:36), and none of that file's provider names collides in checkout_data.dart.
  - Every caller of the changed APIs was grepped.
    - `CheckoutAddressStep` is built only in `_steps`.
    - `checkoutCart` is also called by the dead `placeMultipleOrders`, with unchanged named parameters.
    - `createOrder(` has three hits. Two are `OrderRepository.createOrder`: order_cart_provider.dart:36 and change_notifiiers.dart:147, and neither passes `latitude`/`longitude`. The third, `lib/systems/In_store_cart.dart:630`, is `service.createOrder` on pos's coffee-shop service, a different class, so it is not a caller.
  - **No address prefill exists to route.**
    - `_seedContact` reads only `name` and `phone`.
    - `lib/Models/user.dart` has no `address` field or key.
    - The `users` table (init_schema.sql:22) has no address column; the one `address` column in that file, :69, belongs to `stores`.
    - Under `lib/ui/pages/User/`, the only address read is `orders_data.dart:187` (`delivery_address` for display).
    - No last-order address is read into checkout.
- **Not verified:**
  - Nothing was run, so type errors are unchecked and `flutter analyze` is the lead's. Unchecked in this Flutter version: `TextField.buildCounter`'s signature, `TextInputType.streetAddress` with `maxLines` 3, and `Row` baseline alignment inside the dialog's intrinsic sizing.
  - Rendering was not checked: the two fields on a 320 phone and on 4c at 900, in Arabic at a raised text scale, and the dialog's money rows.
  - No signed-in checkout was made against either signature, and 0916 is not applied.
  - That PostgREST answers PGRST202 (not PGRST204 or something else) for unknown parameter names comes from backend's contract, not a probe.

## 2026-09-16 — Buy now blocks a closed store before checkout; the store ladder no longer offers a move the server refuses (STATUS §3)
- **Built:** none
- **Fixed:**
  - **Buy now went all the way to Place order on a closed store.** Cause: the direct-checkout line is built from a `ProductModel` (`DirectCheckoutNotifier.setProduct`), which has no store status, so `checkoutBlockedLineProvider` never found a block there. The cart path blocks through `getCartItemsSnapshot`'s `availabilityCode`. Fix:
    - Checkout already reads Buy now's store row for its coordinates. That read, `CartRepository.getStoreCoordinates`, is renamed `getStoreCheckoutRow` and now also selects `is_active`. The column is in the base schema (`BOOLEAN NOT NULL DEFAULT TRUE`, 20260314_init_schema.sql:76), so naming it cannot fail on an unmigrated database, and no fallback is needed.
    - In `checkoutLinesProvider`, the direct branch watches that row. When it reads `is_active == false`, the line gets the cart's own block: `isCheckoutBlocked`, `cartBlockStoreClosed`, and a new shared constant `cartStoreClosedReason`, which the cart snapshot now uses too.
    - Downstream nothing changed. Place order is disabled on the first build that has the row. `cartBlockedLabel` shows the cart's sentence (`cartBlockedStoreClosed`) on the totals bar, the mobile line row and the desktop summary. The RPC is never reached.
    - This is the test both RPCs apply: `IF NOT FOUND OR v_store.is_active = FALSE` (20260912_add_order_delivery_fee.sql:641 for single product, `:266` for the cart).
    - Only a row that says `false` blocks. While the row is loading, if the read fails, or if no row comes back, the line stays orderable. Place order then shows the server's refusal: `store_unavailable`, which `checkoutFailureLabel` already words as `cartBlockedStoreClosed`.
    - This differs on purpose from the cart, which also blocks when it cannot find the store row.
    - Buy now still does not pre-check stock or product availability (the brief was the store only).
  - **The store's ladder offered "Delivered" on a `shipped` order.** Cause: `storeOrderNextStatus` treated `shipped` as an alias of `out_for_delivery`. The server's rules, from `marketplace_set_order_status`, which only 20260912_order_status_ladder.sql defines (`:78-295`; no later migration restates it):
    - `order_status_rank` (`:59-72`) ranks pending 0, confirmed 1, preparing 2, out_for_delivery 3, delivered 4, and any other word NULL.
    - Re-sending the current status is a no-op success (`:175-190`).
    - A delivered or cancelled order cannot change (`:193-205`).
    - `cancelled` is refused when the current rank is NULL or above 2 (`:207-221`).
    - A forward move is store-owner only (`:224-236`), and is refused when the current rank is NULL or the target rank is not higher (`:238-250`).
    - So, per status:
      | current | server accepts | offered now |
      |---|---|---|
      | pending | any higher rank; cancelled | confirmed; cancel |
      | confirmed | preparing / out_for_delivery / delivered; cancelled | preparing; cancel |
      | preparing | out_for_delivery / delivered; cancelled | out_for_delivery (delivery) or delivered (pickup, unrecorded); cancel |
      | out_for_delivery | delivered | delivered |
      | delivered, cancelled | nothing | nothing |
      | `shipped`, `ready`, `completed`, `processing`, `''`, any other | nothing (rank NULL) | nothing (was: Delivered for `shipped`; confirm + cancel for `''`) |

    Fix: the `shipped` and `''` cases are removed from `storeOrderNextStatus`, and `''` from `storeOrderCanCancel`. `''` is always a literal empty string, never a coalesced NULL, because `orders.status` is `NOT NULL DEFAULT 'pending'` (init_schema.sql:177). The old comment said the two could not be told apart. The ladder still offers one step at a time; the server's longer forward jumps stay unoffered, as before. All three store surfaces take their actions from these functions:
    - `/OrderDetail`'s `StoreOrderLadder` shows `storeOrderNoNextStep`.
    - 3c's `StoreOrderStatusPill` (desktop dashboard) becomes the read-only pill.
    - `/OrderPage`'s card calls `storeOrderNextStatus` directly and falls back to `ordersDetailsTitle`, which opens the order.
    - Merchant's `_AcceptButton` replaces the pill only when `status == 'pending'` (dashboard_desktop_data.dart:130), so it cannot appear on a `shipped` order. Nothing is needed there.
    - The `shipped` status is still displayed everywhere it was (`orderStatusLabel`, `orderTrackOf`, `_orderCardStatuses`).
- **Planned:** none new. Still open for this area: issue 18 (store not notified of a shopper cancel) and the dead files below.
- **Needs from the lead:**
  - Strings: none. Both fixes reuse existing getters (`cartBlockedStoreClosed`, `storeOrderNoNextStep`, `ordersDetailsTitle`). The gate lists 0 missing.
  - Rule 11: seven dead commerce files, re-proven dead this pass. No `import`/`export`/`part` names them by path. No same-directory import names them by bare filename (grep exit 1). The only `order.dart` import is change_notifiiers.dart:10, which is the live `providers/order.dart`. Deleting was refused twice before (2026-09-15, 2026-09-16), so it was not retried. Please delete each file with its OWNERS row:
    - `lib/Widgets/order_status_button.dart` (OWNERS:169)
    - `lib/Widgets/Froms/check_from.dart` (170)
    - `lib/providers/checkout_state.dart` (172)
    - `lib/providers/delivery_provider.dart` (174)
    - `lib/Models/checkout_form_state.dart` (181)
    - `lib/Models/delivery_model.dart` (182)
    - `lib/Models/order.dart` (183)
  - STATUS §3: both commerce rows ("Buy now does not block a closed store", "`shipped` ladder") can close once committed.
- **Needs from other teams:**
  - **storefront** (`lib/ui/store/products/components/product_detail_actions.dart`, `buyProductNow`), optional: checkout now blocks a closed store, but Buy now still opens `/CheckOut` first. Blocking at tap time would need the product page's store status, which storefront owns. This is not needed for correctness. The separate storefront row (Add to cart on an inactive store) is unaffected.
- **Needs from the CTO:** none
- **Files touched:**
  - `lib/ui/store/components/order_fulfilment.dart`
  - `lib/services/supabase/database/repositories/cart_repository.dart`
  - `lib/ui/checkout/checkout_data.dart`
  - `docs/engineering/teams/commerce.md`
  - `docs/engineering/reports/commerce.md`
- **Verified:**
  - `bash tool/team_verify.sh --team commerce lib/ui/store/components/order_fulfilment.dart lib/services/supabase/database/repositories/cart_repository.dart lib/ui/checkout/checkout_data.dart`:
    ```
    == 3 file(s) for commerce
    == lane
      ok    every file is commerce's
    == parse
      ok    3 Dart file(s) parse
    == strings and invisible characters
      ok    invisible characters: 3/3 files add none
      ok    strings: 33 uses checked against 1605 AppLocalizations members, 0 missing
      ok    l10n: app_localizations.dart unchanged from HEAD
    == owners
      ok    465  total
    PASS
    ```
  - `getStoreCoordinates` has no remaining reference in `lib`. `getStoreCheckoutRow` and `cartStoreClosedReason` are referenced only from cart_repository.dart and checkout_data.dart.
  - Every store-side caller of the ladder was grepped: `storeOrderNextStatus` (orders.dart:187), `StoreOrderTarget.transitions` (the pill and the ladder), `StoreOrderStatusPill` (dashboard_desktop_orders.dart:315). pos does not use these functions.
  - `storeOrderActionLabel(` has three callers: orders.dart:203 (`nextStatus`), and the two `for (final status in transitions)` loops in order_fulfilment.dart (the pill and `StoreOrderLadder`). All three draw from the narrowed functions, so `shipped` is never passed as an action.
  - `bash tool/team_verify.sh --team commerce --list` lists exactly the three Dart files above, so the gate run covers them all. The map and report are outside the lane. A Node scan of both, built from integer code points (below U+0020 except tab/CR/LF, U+200B–U+200F, U+202A–U+202E, U+2066–U+2069), found none in either.
- **Not verified:**
  - Nothing was run beyond the gate. Type errors are for the lead's `flutter analyze`.
  - Not tested signed-in:
    - Buy now on a store with `is_active = false`.
    - A `shipped` order on `/OrderDetail`, `/OrderPage` and 3c.
  - Rendering of the blocked Buy now line was not checked. It reuses the cart's existing blocked row on both compositions.
  - Unmigrated database: `_setOrderStatusDirectly` (a plain UPDATE) would have accepted `shipped → delivered` and `'' → confirmed`. Removing those offers loses a path that only works without the ladder migration, which CLAUDE.md records as applied (all `20260912_*`).
  - A store row could come back from the database without a `status` key. `StoreOrderTarget.fromRow` would read that as `''`, and it now gets no ladder where it used to get Confirm. Rows come from `orders` selects, which include `status`, so this was not probed.

## 2026-09-17 — Wave B: whole-pound fee, delivery location required, typed street re-locates, verified direct status fallback
- **Built:**
  - Delivery fee rounded to the nearest 1 EGP, halves up: `calculateDeliveryFee` returns `(baseFee + distanceKm * 5.0).roundToDouble()` (base 0), matching `round((km * 5.0)::numeric)` in 20260918_checkout_rounding_location.sql (`lib/providers/delivery_fee.dart`). Its only caller is `DeliveryFeeNotifier.deliveryFee`, which feeds `checkoutMoneyProvider`. The address step's fee row, the totals bar and the confirmation all print through `MoneyText` -> `latinPrice`, which drops `.00`, so they show whole pounds with no formatting edit. The total can still carry the goods' decimals. The distance stays unrounded. On a 0912 database the recorded client fee is now whole too. `formattedDeliveryFee` (no caller) now prints 0 decimals.
  - Client-side block for `delivery_location_required`: `_placeOrder` (`lib/ui/checkout/checkout.dart`) stops before the RPC when the order is a delivery, the store is located (`checkoutStoreLatLngProvider` non-null: store row first, product per field, non-zero) and there is no shopper point. It shows `checkoutDeliveryLocationRequired` under the address fields (where "Use my location" is) and as a snackbar. A store still being read, or one with no location, is not blocked, because the server places that order unpriced.
  - Server refusal mapped: `checkoutFailureLabel` maps `delivery_location_required` to the same string (`lib/ui/checkout/checkout_data.dart`), and `_placeOrder` also puts it in `_addressError`. The shopper stays on checkout and nothing is cleared.
  - Typed street re-locates (CTO decision): `_onAddressChanged` now clears the shopper's point on any typed edit when the point came from the device, as well as when the text differs from the last lookup. It then re-geocodes after the 800 ms debounce. If the lookup fails, the point stays cleared: the fee row shows the existing reason (`checkoutAddressLookupUnavailable` on web) and Place order asks for a location. "Use my location" still sets the point directly. Its programmatic street fill does not fire `onChanged`, so it keeps the fix it came from.
- **Fixed:**
  - `OrderRepository._setOrderStatusDirectly` counted any returned row as success. Once 20260918_order_status_server_only.sql is applied, its trigger silently keeps the old status and still returns the row, so a refused change would have been reported as done. It now succeeds only when the returned row's `status` (trimmed, lowercased) equals the requested status. Otherwise it returns `order_not_updated` ("The order status was not changed."). Both callers (`applyStoreOrderStatus`, `OrderCancelAction`) already word unknown codes with their generic failure, so no new string was needed.
  - Item 3 (confirmation prefers the server's `delivery_fee` / `amount_due`) was already in place. `_PlacedFigures.from` now takes each server figure on its own when present, instead of requiring both `total_price` and `amount_due`. A response that carries `total_price` but no `delivery_fee` key (a server older than 20260912) now shows the fee as not recorded (`checkoutFeePending` plus `checkoutTotalNotFinal`). The old code showed the screen's fee there, which that server never stored. When the response carries no money at all, the screen's figures are used, as before. A priced fee of 0 (a few metres, rounded down) keeps its distance and reads as 0, not as unpriced.
  - Stale comments updated: the checkout header's formula note, `checkoutFailureLabel`'s doc, and the `CustomerLocationSource` doc.
- **Planned:** none new. Delete the dead status writers `cancelOrder` and `createOrder` together with the rest of the map's dead-code list once the lead can do the deletion (the permission classifier refused it before).
- **Needs from the lead:**
  | getter | kind | en | ar | used at |
  |---|---|---|---|---|
  | `checkoutDeliveryLocationRequired` | get | Set your delivery location to place this order: tap Use Current Location, or type a street and area we can find. | حدّد موقع التوصيل علشان تكمّل الطلب: اضغط «استخدم الموقع الحالي»، أو اكتب شارع ومنطقة نقدر نلاقيهم. | checkout.dart `_placeOrder`; checkout_data.dart `checkoutFailureLabel` |
- **Needs from other teams:**
  - **pos** (`lib/systems/servicescoffee_shop_service.dart` `updateOrderStatus`, used by `wall_display.dart`, `table_management_grid.dart` and `clearTable`): these still go through commerce's `OrderRepository.updateOrderStatus`, a direct `orders.status` UPDATE with `returnData: false`. They must move to `pos_set_order_status` before 20260918_order_status_server_only.sql is applied, or every till status tap silently does nothing. If pos wants a repository method for that RPC, commerce can add it on request.
- **Needs from the CTO:**
  - Apply 20260918_checkout_rounding_location.sql only after the release carrying this pass is live. The live build (db64da33) does not know `delivery_location_required` by name and shows the generic failure.
  - Apply 20260918_order_status_server_only.sql only after the pos release that calls `pos_set_order_status`.
  - Enable the Geocoding API on the web Maps key. Until then, on web, any typed address edit made after "Use my location" clears the point, and the shopper must tap "Use my location" again after typing. That works, because the text is kept and the point is restored.
- **Item 5, direct writers of `orders.status` (report):** there is no shopper-side writer. Shopper cancel goes through `setOrderStatus` -> `marketplace_set_order_status`. The direct writers in commerce's files are all in `order_repository.dart`:
  - `updateOrderStatus`: live for the pos till, plus the dead `updateOrderStatusProvider` in `order_cart_provider.dart`.
  - `cancelOrder`: no caller.
  - `createOrder`: an INSERT with `status`, no caller.
  - `_setOrderStatusDirectly`: the RPC-missing fallback, now verified.
- **Files touched:**
  - `lib/providers/delivery_fee.dart`
  - `lib/ui/checkout/checkout.dart`
  - `lib/ui/checkout/checkout_data.dart`
  - `lib/services/supabase/database/repositories/order_repository.dart`
  - `docs/engineering/teams/commerce.md`
  - `docs/engineering/reports/commerce.md`
- **Verified:**
  - `bash tool/team_verify.sh --team commerce lib/providers/delivery_fee.dart lib/ui/checkout/checkout.dart lib/ui/checkout/checkout_data.dart lib/services/supabase/database/repositories/order_repository.dart`:
    ```
    == 4 file(s) for commerce
    == lane
      ok    every file is commerce's
    == parse
      ok    4 Dart file(s) parse
    == strings and invisible characters
      ok    invisible characters: 4/4 files add none
      FAIL  missing string getter `checkoutDeliveryLocationRequired`, used at lib/ui/checkout/checkout.dart:385, lib/ui/checkout/checkout_data.dart:512
      ok    strings: 46 uses checked against 1612 AppLocalizations members, 1 missing
      ok    l10n: keys en 1628 -> 1632, ar 1672 -> 1676; Arabic characters 32214 -> 32322 (+108); parity en-only 11 -> 11, ar-only 55 -> 55
    == owners
      ok    399  total
    FAIL
    ```
    The one FAIL is the string requested above. The l10n line (+4 keys) is not commerce's edit: `app_localizations.dart` was changed in the shared tree by another batch or the lead while this ran. An earlier run of the gate, before that change, printed `l10n: app_localizations.dart unchanged from HEAD` with the same single FAIL.
  - Invisible-character scan of `docs/engineering/teams/commerce.md` and `docs/engineering/reports/commerce.md` (Node, built from integer code points: below U+0020 except tab/CR/LF, U+200B-U+200F, U+202A-U+202E, U+2066-U+2069): 0 in each.
  - `delivery_location_required` arrives as `success: false` inside a normal RPC answer (`MarketplaceOperationResult.fromMap`). `_isMissingFunctionSignature` only sees a thrown `PostgrestException`, so it can never trigger the older-signature walk.
  - `setManualAddress` and `setCustomerLocation` have no callers in `lib`, so no other path keeps a stale point.
  - Nothing else in `lib` calls `calculateDeliveryFee`. External teams use `calculateDistanceKm` and the notifier, which are unchanged.
- **Not verified:**
  - Nothing beyond the gate was run: no analyze, no device, no signed-in checkout.
  - Queued replays: a delivery checkout queued offline by the live build (db64da33) for a located store may hold no `delivery_lat`/`delivery_lng`. If it replays after 20260918 is applied, the background retry handler gets `delivery_location_required`, and there is no screen to ask for a location. Applying the migration only after this release is live covers it.
  - Rendering of the new note under the address fields was not checked. It is the existing `_StepNote` slot.
  - Rounding parity between Dart and SQL was checked by reading only (both break ties away from zero), not by running both.
  - Stricter than the server on an unmigrated or 0916 database: a delivery to a located store without a shopper point used to be placed unpriced. The client now holds it on checkout until a location is set. This matches the 0918 server and the CTO decision.

## 2026-09-17 — Fix pass D: dead order code deleted; pos rows removed from the map
- **Built:** none
- **Fixed:** Dead order writers removed from commerce files. Each symbol was grepped as a whole word across `lib/` and `test/` and every hit was resolved to the symbol it names (tear-offs, `ref.watch`/`read`/`invalidate` and `show` imports included; none exist).

  | Symbol | Callers found | Result |
  |---|---|---|
  | `OrderRepository.cancelOrder` | none (definition only) | deleted |
  | `createOrderProvider` (+ `CreateOrderParams`, used only by it) | none | deleted |
  | `updateOrderStatusProvider` (+ `UpdateOrderStatusParams`, used only by it) | none | deleted |
  | `OrderRepository.createOrder` | `order_cart_provider.dart` `createOrderProvider` (deleted this pass); `lib/helpers/change_notifiiers.dart` `DeliveryManager.placeOrder` (platform's file, dead). Other `createOrder` hits are a different symbol, pos's `CoffeeShopService.createOrder` (servicescoffee_shop_service.dart, called from In_store_cart.dart), or comments (In_store_cart.dart, in_store_order_page.dart, app_localizations.dart, orders_data.dart, order_detail.dart) | **kept**: deleting it would break compilation of platform's file |
  | `OrderRepository.updateOrderStatus` | pos `CoffeeShopService` | kept, per brief |
  | `DeliveryManager.placeOrder` (change_notifiiers.dart) | none; `getDelivery`, the only way to build `DeliveryManager`, has no reader in `lib/` or `test/` | dead; owner **platform** (OWNERS `lib/helpers/`), not touched |
  | `DeliveryManager.changeOrderStatus` (change_notifiiers.dart) | none | dead; owner **platform**, not touched |

  No imports became unused: `order_cart_provider.dart` still uses `repository_providers.dart` in its other providers, and `order_repository.dart` still uses every import. Map: removed the "Lost to pos: `cart_item_model.dart`" note, the "Correction from pos" note about the same deleted files, and `ItemCustomization` from the pos contract row (pos files deleted in da0d199c). Updated the dead-symbols list and issues 21 and 23, and moved the stamp.
- **Planned:** delete `OrderRepository.createOrder` once platform removes `DeliveryManager`/`getDelivery`. The remaining dead providers in `order_cart_provider.dart` (`storeOrdersProvider`, `orderDetailProvider`, `orderStreamProvider`, `storeOrderStatsProvider`) and the repository's `updateOrderDelivery`, `getPendingOrders` and `getStoreOrderStats` can go in a later pass if the lead hands them over.
- **Needs from the lead:** none
- **Needs from other teams:** platform → `lib/helpers/change_notifiiers.dart` → delete `DeliveryManager` and `getDelivery` (dead: no reader). It is the last reference to `OrderRepository.createOrder`, a direct `orders` INSERT that bypasses the checkout RPCs.
- **Needs from the CTO:** none
- **Files touched:**
  - `lib/services/supabase/database/repositories/order_repository.dart`
  - `lib/providers/order_cart_provider.dart`
  - `docs/engineering/teams/commerce.md`
  - `docs/engineering/reports/commerce.md`
- **Verified:**
  - `bash tool/team_verify.sh --team commerce lib/providers/order_cart_provider.dart lib/services/supabase/database/repositories/order_repository.dart docs/engineering/teams/commerce.md docs/engineering/reports/commerce.md`:
    ```
    == 4 file(s) for commerce
    == lane
      ok    every file is commerce's
    == parse
      ok    2 Dart file(s) parse
    == strings and invisible characters
      ok    invisible characters: 4/4 files add none
      ok    strings: 0 uses checked against 1622 AppLocalizations members, 0 missing
      ok    l10n: keys en 1640 -> 1642, ar 1684 -> 1686; Arabic characters 32633 -> 32660 (+27); parity en-only 11 -> 11, ar-only 55 -> 55
    == owners
      ok    394  total
    PASS
    ```
    The l10n line is not from this pass: commerce did not edit `app_localizations.dart`. Another batch changed it in the shared tree. An earlier run of the gate on the two Dart files and the map printed `l10n: app_localizations.dart unchanged from HEAD` and PASS.
  - After the edit, a whole-word grep of `cancelOrder|createOrderProvider|updateOrderStatusProvider|CreateOrderParams|UpdateOrderStatusParams` across `lib` and `test` finds nothing.
- **Not verified:** no `flutter analyze` was run (not allowed). The gate only checks that the files parse, so a reference the grep missed would show up only in analyze. None is expected.

## 2026-09-24 — One writer for the customer's status notification: why the client's stays, and what would let it go

- **Built:** none.
- **Fixed:** nothing in behaviour, deliberately. The brief was to make `applyStoreOrderStatus`'s own `sendOrderStatusUpdateNotification` call conditional, so that applying backend's `20260924_notify_customer_on_order_status.sql` (AFTER UPDATE trigger on `orders`, writing the customer's notification inside the status change) cannot show the shopper the same change twice. **No honest, cheap condition exists in this session, so the write is unchanged and the reasoning is now in the code** (`lib/ui/store/components/order_fulfilment.dart`: a new "WHY THIS CLIENT-SIDE WRITE IS STILL HERE (2026-09-24)" block on the doc comment above `applyStoreOrderStatus`, replacing the old paragraph that only explained the guard, plus a five-line marker on the `if (target.customerId.isNotEmpty)` block).
  - **The brief's first suggestion is impossible, from primary source.** `notifications` carries exactly one policy, `notifications_own` — `FOR ALL USING (auth.uid() = user_id)` (`20260314_init_schema.sql:584`, RLS enabled at `:459`). The actor at this screen is the store owner, never the order's customer, so a post-write probe for a row with `data.source = 'orders_status_trigger'` (or any row for that order and status) returns **zero rows whether or not the trigger wrote one**. It would latch "not applied" forever: today's behaviour would be preserved, but the double would become permanent once the migration is applied — the opposite of the goal. `notification_repository.dart`'s reads are plain `select`s under that policy; there is no SECURITY DEFINER read path to borrow.
  - **Probing the function instead is a guess, not a detection.** `notify_customer_on_order_status()` has `EXECUTE` revoked from `anon`/`authenticated`/PUBLIC and returns `trigger`, so whether PostgREST answers PGRST202 (absent), 42501 (present, forbidden) or nothing at all is unverifiable from here — teams may not run SQL, and the Supabase MCP was not used.
  - **A hand-flipped constant was considered and rejected.** `const triggerApplied = false`, flipped in the release that applies the file, gives one writer only while the flag matches the database. Deploy-before-apply then yields **no notification at all**, and silence is undetectable where a double is obvious. The brief's own rule — the failure mode may be two, never none — rules it out, and the repo's house rule is runtime detection (PGRST202/203/42883), not a boolean a human must remember.
  - **Writing the notification *before* the status write was rejected.** It would land inside the trigger's 2-minute dedupe window and so suppress the trigger's row, giving exactly one notification in both worlds with no detection at all — but it tells the shopper about a change that may then fail to commit, and RLS gives the store no way to retract it. It would also demote the trigger on the one path that already worked, losing `previous_status`, `store_name` and `table_id`, against backend's intent.
  - **What the CTO would see if 0924 is applied before the collapse below exists:** for every status step taken from the store's order screen or `/OrderDetail`, the shopper's list shows **two rows** — the trigger's (written first, inside the UPDATE, random id) and this screen's (`ON CONFLICT (id)` on a v5 id derived from `<orderId>_<status>`, so no collision). The reader collapses nothing: `_dedupeRaw` / `_dedupeModels` key on `id` alone. **The cancel case is worse than a plain double:** with the migration's `-- APPLY GATE` line unchanged, a cancel the *store* made produces this screen's `orderStatusUpdate` row (correct copy, via `notificationOrderStatusBody`) *and* the trigger's `orderCancelled` row, which `notificationBodyOf` renders to the shopper as "The shopper cancelled this order." One right, one wrong, in the same list. Every other status writer (the café till, `pos_close_tab` / `pos_cancel_tab`, the dashboard, a hand fix) gains its first notification and is never doubled.
  - Unchanged, as briefed: the status write and its unmigrated fallback, the three invalidations, both snackbars, the cancel confirmation dialog, and the rule that a notification failure is never reported as a failed status change (the `try`/`catch (_)` around the send). `sendOrderCancelledByShopperNotification` in `orders_sections.dart` was not touched.
- **Planned:** delete the notification block from `applyStoreOrderStatus` in the first batch after either collapse below is live, and drop this report's caveat from the map's step 11. Nothing else on this path.
- **Needs from the lead:** none. No new string (the strings artifact `%TEMP%\order_notif_commerce_strings.json` was written as `[]`), no token, no route, no shared-file edit, no OWNERS change.
- **Needs from other teams:** one of these two is what lets the client write go; both collapse the pair without any chance of "no notification", and both also cover app builds already in the field, which no edit in this file can.
  - **backend → `marketplace_create_notification`:** their own **proposed — needs CTO approval** dedupe arm (reports/backend.md, 2026-09-24), returning the existing row instead of inserting a near-duplicate. Commerce seconds it with the RLS evidence above: client-side detection is not possible, so the collapse must be in the database or on read. Backend's note that it must ship as one file with `20260916_notify_store_on_shopper_cancel.sql`'s arm still holds. A cheaper variant, if the arm is unwanted: expose the trigger's own existence probe as a SECURITY DEFINER function (the order's store owner may ask "is there already a notification for this order and status?"), and this file will gate the write on it, walking down on PGRST202/203/42883 exactly like every other RPC — but that is backend's call, and the client half was not written on spec.
  - **messaging → `notification_repository.dart` (`_dedupeRaw` / `_dedupeModels`):** dedupe the shopper's list on (type family `orderStatusUpdate`/`orderCancelled`, `data.order_id`, `data.status`), not `id` alone. It only merges rows on read, never suppresses a write, so it cannot cause a missing notification. Messaging is in that file this batch — the lead arbitrates; commerce did not edit it.
  - **messaging → `chat_sections.dart`:** backend's APPLY GATE on `notificationOrderCancelledBody` stands, and the point above about a store cancel showing one correct and one store-facing row is a second reason it is a gate, not a nice-to-have.
- **Needs from the CTO:** before applying `supabase/migrations/20260924_notify_customer_on_order_status.sql`, know that commerce cannot retire the client write blind: while it is applied and neither collapse above is live, store-side status steps notify the shopper **twice** (and a store cancel shows one wrong body). Applying it is still a net gain — the café till, `pos_close_tab` / `pos_cancel_tab`, the dashboard and hand fixes notify the customer for the first time — but the double is the price until backend's arm or messaging's read-side dedupe ships.
- **Answer to the brief's question 5:** `NotificationRepository.sendOrderStatusUpdateNotification` **keeps a caller after this block eventually goes**, but only through messaging's own diagnostics page: `lib/ui/pages/notification_test_page.dart:246` (messaging's, OWNERS:200), which is routed (`router.dart:46,1184` builds `NotificationTestPage`). The other reference, `NotificationActions.sendOrderStatusUpdateNotification` (`lib/providers/notification_provider.dart:1762`), is a pass-through whose only other caller is the block described here. So the chain stays alive through that test page, and whether the page itself should live is messaging's to judge — not commerce's. Nothing in messaging's files was edited.
- **Files touched:**
  - `lib/ui/store/components/order_fulfilment.dart` (doc comment above `applyStoreOrderStatus`, plus an in-body marker on the notification block; no code change)
  - `docs/engineering/teams/commerce.md` (step 11 records the two writers and the condition for deleting one)
  - `docs/engineering/reports/commerce.md` (this entry)
- **Verified:** gate, on all four changed paths (`bash tool/team_verify.sh --team commerce lib/ui/store/components/order_fulfilment.dart docs/engineering/teams/commerce.md docs/engineering/reports/commerce.md`, with the strings artifact outside the tree):
  ```
  == lane
    ok    every file is commerce's
  == parse
    ok    1 Dart file(s) parse
  == strings and invisible characters
    ok    invisible characters: 3/3 files add none
    ok    strings: 17 uses checked against 1873 AppLocalizations members, 0 missing
    ok    l10n: keys en 1885 -> 1897, ar 1929 -> 1941; Arabic characters 38128 -> 38267 (+139); parity en-only 11 -> 11, ar-only 55 -> 55
  == owners
    ok    422  total
  PASS
  ```
  **The l10n line is not from this pass:** commerce added no string and did not touch `app_localizations.dart`; another team's batch changed it in the shared tree between two runs of the gate (an earlier run, before those keys landed, printed `app_localizations.dart unchanged from HEAD` and the same PASS). Both languages moved by the same 12 keys and parity did not get worse.
  Read at source rather than assumed: `notifications_own` and the RLS enable (`20260314_init_schema.sql:459,584`); that every notification read in `notification_repository.dart` is a plain `select` under it; that `_dedupeRaw` / `_dedupeModels` key on `id`; that the client id is `Uuid.v5(NAMESPACE_URL, '<orderId>_<status>')` (`_normalizeNotificationId`) while the trigger writes `gen_random_uuid()`; and the trigger's one-sided dedupe window, the `data` contract and the APPLY GATE, from the migration header and reports/backend.md.
- **Not verified:** no SQL was run and no Supabase MCP tool used, so the RLS claim is read from the migration that defines the policy, not from the live database; no `flutter analyze` (not allowed) — the change is comment-only and the file parses; the double itself has not been seen on screen, because the migration is not applied.

## 2026-11-22 — Redesign screens pass
- **Built:** the shopper's Orders (2f phone, 4f desktop), the cart, checkout (2e/4c) and the store-side order pages, in the redesign palette (`docs/design/redesign/screens/orders.html`, `shared/components.css`). The live layouts, element order and behaviour are unchanged. Delivery, the fee, server pricing, cancel and every status stay.
  - **Status steps:** a new public `OrderStatusSteps` in `orders_sections.dart` is the redesign's `.ma-steps`. Each stage is drawn in one of three states. *Done* is a 32px primary dot with an `onPrimary` check. *Current* is a 2px primary ring, 4px of the surface, then a 6px primary ring, with a bold label. *Upcoming* is a 2px `outline` ring with a muted label. Connectors are 2px, primary out of a done step. When the order reached its last stage, every step is done.
    - It paints `orderTrackOf` only, so the stages are still the statuses the business records: Placed · Confirmed · Preparing · On the way · Delivered, or Placed · Confirmed · Preparing · Picked up. A cancelled or closed order still gets its sentence.
    - There is no tracking copy (M-16).
    - It is vertical on the 2f card, horizontal in 4f's timeline block (label size kept at 10.5 so "Preparing" fits 76px), and newly also in the receipt sheet: a "Status" eyebrow over the steps on a `surfaceContainer` inset, as the prototype's order-details view has.
  - **Status pill:** a new public `OrderStatusPill` replaces the private copies in 2f and 4f. In flight it is `primaryContainer` with `primary` text, settled it has an `outline` edge with muted text, and cancelled it has an `error` edge.
- **Fixed:** none (presentation only).
- **Files changed:**
  - `lib/ui/pages/User/orders_sections.dart` — flat white card (`surfaceContainerLow`, 1px hairline, r16); public `OrderStatusPill` and `OrderStatusSteps` (replace `_StatusPill`, `_StageConnector`, `_TrackStage` and two unused consts); action buttons in `primary`/`outline` roles; "Write a review" is secondary with a pen glyph; Cancel order is the danger button (error ink, `outline` edge); receipt sheet on `surfaceContainerLow` with the status steps added.
  - `lib/ui/pages/User/orders.dart` — Active/Completed tray on `surfaceContainer`; the selected segment is the card surface with a 1px plum ring and plum text (not a plum fill); empty-state glyph in a 64px mint-tint disc (`secondaryContainer`); Try again in `primary`/`onPrimary`.
  - `lib/ui/pages/User/web/account_desktop_orders.dart` — cards and compact rows white with r16; timeline block `surfaceContainer` (no opacity); uses the shared pill and steps (private `_StatusPill`, `_Stage` and `_stageLabelGap` deleted); buttons in the new roles; "Write a review" secondary.
  - `lib/ui/pages/User/delivery_cart.dart` — item card, desktop summary and pinned bar on `surfaceContainerLow`; Checkout is the screen's one `primary` fill; header contract comment updated.
  - `lib/ui/checkout/widgets/show_order_summary.dart` — pinned bar on `surfaceContainerLow`; Place order is the `primary` fill with `onPrimary` text (spinner muted on the disabled fill).
  - `lib/ui/checkout/widgets/checkout_step.dart` — step card on `surfaceContainerLow`; a complete badge is a `primary` fill with an `onPrimary` check, an open one an `outline` ring.
  - `lib/ui/checkout/widgets/cart_product_widget.dart`, `lib/ui/checkout/web/checkout_desktop.dart` — cards on `surfaceContainerLow`.
  - `lib/ui/store/components/order_fulfilment.dart` — `_statusPillPaint`/`_statusPillDecoration` give `StoreOrderStatusPill` (merchant's 3c queue too) and `StoreOrderLadder` the same three pill looks as 2f (error edge for cancelled, refunded and returned, which is `ShopperOrder.isCancelled`'s set); the advance rung is `primary`/`onPrimary`, cancel an error-ink button on an `outline` edge.
  - `lib/ui/store/order_detail.dart` — `_Card` is a flat container (white, hairline, r16) instead of platform's `CloudCard` (shadow, hover scale); `card.dart` import removed.
- **New l10n keys:** none. Every label uses an existing getter (`orderStatus`, `writeReview`, `storeChatAction`, `details`, the tray and stage labels).
- **Not built from the prototype, and why:**
  - **Removed on purpose by the brief:** the prototype's pickup-only ladder, its "Pickup at {business} · [Area]" line and its "must not appear" list. Delivery, its fee and On the way stay.
  - **Needs data or a route we don't have:** the order-details view as its own URL (`?id=`) needs a router change, so the live sheet stays. The category pill on the receipt has no category on the order row.
  - **Not commerce's:** the Discover "Your order" banner and Orders moving into Account are discovery's, accounts' and the lead's.
  - **Not built for scope:** the "{business} updates this status" note under the steps would be a new string and is not needed. The steps are not added to the store's `/OrderDetail` (palette only there, as briefed).
  - **Deviation:** "Write a review" is secondary, not plum. The prototype's single plum assumed one picked-up order; a Completed tab with several delivered orders would show one plum fill per card. The orders page now has no filled primary except Try again on the error state.
- **Planned:** none.
- **Needs from the lead:** no strings or routes. One token, optional and app-wide: `lib/Widgets/design_tokens.dart` `darkScheme.surfaceContainer` `Color(0xFF162F24)` -> `Color(0xFF1A3529)`, so the dark theme's inset role matches the prototype's dark `--surface-2`. Light `--surface-2` (#EDF4EF) already equals `lightScheme.surfaceContainer`, so commerce uses `surfaceContainer` for trays and insets. Until the change, dark insets are one step darker than the prototype.
- **Needs from other teams:**
  - platform → `lib/ui/Notification/commerce_ui.dart` `OrderCard` (drives the store's `/OrderPage` list): it still uses the old accent fills and its own status vocabulary (known issue 8). It needs the same pill looks (plum tint in flight, `outline` settled, error cancelled), a white flat card and the primary roles.
  - platform → `lib/Widgets/card.dart` `CloudCard` still carries a shadow and a hover scale, against the redesign's flat cards. Any page still on it (commerce no longer is) keeps that.
  - merchant → FYI only: `StoreOrderStatusPill` in 3c's queue changed colour (paint only, same API).
- **Needs from the CTO:** none.
- **Files touched:** `lib/ui/pages/User/orders.dart`, `lib/ui/pages/User/orders_sections.dart`, `lib/ui/pages/User/web/account_desktop_orders.dart`, `lib/ui/pages/User/delivery_cart.dart`, `lib/ui/checkout/web/checkout_desktop.dart`, `lib/ui/checkout/widgets/cart_product_widget.dart`, `lib/ui/checkout/widgets/checkout_step.dart`, `lib/ui/checkout/widgets/show_order_summary.dart`, `lib/ui/store/components/order_fulfilment.dart`, `lib/ui/store/order_detail.dart`, `docs/engineering/teams/commerce.md`, `docs/engineering/reports/commerce.md`.
- **Verified:** `bash tool/team_verify.sh --team commerce <the 10 Dart files>`:
  ```
  == 10 file(s) for commerce
  == lane
    ok    every file is commerce's
  == parse
    ok    10 Dart file(s) parse
  == strings and invisible characters
    ok    invisible characters: 10/10 files add none
    ok    strings: 176 uses checked against 1921 AppLocalizations members, 0 missing
    ok    l10n: app_localizations.dart unchanged from HEAD
  == owners
    ok    428  total
  PASS
  ```
  No money, stock, status-ladder, RPC or provider code was touched; `orderTrackOf`, `orderStatusLabel`, `OrderMoney`, `OrderAmount`, `MoneyText` and every public signature are unchanged. The deliberate U+200E in `account_desktop_orders.dart` is untouched (the gate reports no invisible-character change). No new `withOpacity`: one was replaced one-for-one (the 3c pill's chevron) and three were dropped (the 2f tray, 4f's timeline block, the ladder's cancel edge).
- **Not verified:** no `flutter analyze` or build (not allowed this pass), so type errors are checked only by reading. The places to look first are the Dart 3 record return of `_statusPillPaint`, the exhaustive `switch` in `_StepDot.build`, and `IntrinsicHeight` in `_VerticalStep`. Nothing was rendered: the step dot sizes, the 76px horizontal stages in Arabic, and the vertical card height on a 320 phone (32px dots × 5 plus 20px gaps make the 2f card taller than before) need a look on a device in both themes.

## 2026-11-22 — Redesign screens pass: the shopper's order page
- **Built:** the shopper's order details as their own page, `ShopperOrderPage` (`lib/ui/pages/User/order_page.dart`, constructor `const ShopperOrderPage({super.key, required String orderId})`), from the redesign's `orders.html` order-details view. Phone (<900: 2f's 424 frame, 2f's header with back + "Order details", one flat card) and desktop (>=900: one card at max 760 under its own back heading, steps horizontal as in 4f). The body is `OrderDetailsContent` in `orders_sections.dart`: the old receipt sheet's rows moved over unchanged (reference, placed, status, address, payment, steps, items, money via `OrderMoney`/`OrderAmount`, cancel), plus a store row on top (the name, then Chat, or Write a review once delivered, on its own full-width line, because beside the name "Write a review" ellipsised even at 424; under 2f's card rule: hidden with no real store and on the shopper's own store), a status pill instead of the bare word, a Pickup row naming the store on an in-store order, and the card's closed sentence where a cancelled order has no steps. Loading by id uses the shopper's own live stream `getUserOrders` and picks the row by id. It does not use `OrderRepository.getOrderById`, which filters by id alone, so a store owner opening a link to an order at their store would get the shopper's view, Cancel included. From the list the stream is cached, so the page draws at once; a cold link subscribes fresh. A status change or the shopper's own cancel redraws the page (no pop on cancel). An unknown id, another account's order or a signed-out visit shows "not found" with a My orders button (`go('/UserOrders')`). Back is `canPop ? pop : go('/UserOrders')`. 2f's Details, 4f's Details (`_openDetails`) and 2f's `?orderId=` focus now call `openShopperOrderPage` (path built once by `shopperOrderPath`). The focus still waits for the snapshot to hold the id and switches tab, then pushes the page over the list, so back lands on the list. The bottom sheet (`showOrderDetailsSheet`, `_OrderDetailsSheet`) is deleted. 2f's private `_openChat` is now the public `openOrderStoreChat`.
- **Fixed:** none
- **Planned:** fold 4f's private copy of the chat call into `openOrderStoreChat` (dropping it now would leave imports to prove unused without analyze).
- **Needs from the lead:**
  - Route `/UserOrders/:orderId`, name `ShopperOrder`, building `ShopperOrderPage(orderId: state.pathParameters['orderId'] ?? '')` (import `../ui/pages/User/order_page.dart`). Until it lands, every Details button pushes a path with no route.
  - **`/UserOrders?orderId=`: do not redirect.** `UserOrders` now pushes the page itself once the snapshot holds the id, so back returns to the list. A redirect would leave nothing under the page, and the notifications that route to `UserOrders` use the same path. A redirect would still work, but it would lose that.
  - Sign-in: nothing to add. The router's guard is an allow-list (`isPublicAppPath`), so `/UserOrders/<id>` is protected by default and is sent to sign-in with its return path. Keep it off that list.
  - OWNERS row: `lib/ui/pages/User/order_page.dart  commerce` (the directory default gives it to accounts, hence the lane FAIL below).
  - Strings:
    | getter | kind | en | ar | used at |
    |---|---|---|---|---|
    | `orderPageNotFoundTitle` | get | We couldn't find this order | مش لاقيين الطلب ده | order_page.dart `_OrderState` |
    | `orderPageNotFoundBody` | get | It may belong to another account, or it was removed. All your orders are in My orders. | ممكن يكون تبع حساب تاني أو اتشال. كل طلباتك موجودة في طلباتي. | order_page.dart `_OrderState` |
- **Needs from other teams:** none
- **Needs from the CTO:** none
- **Not built from the prototype:** the category pill beside the store name (`ShopperOrder` carries no category), and the link on the store name (the order row has no route-ready store reference that this pass checked). The desktop page has no account rail: `AccountDesktopPage` is accounts', and the page stands alone like checkout. No raw hex; every colour is a theme role.
- **Files touched:** `lib/ui/pages/User/order_page.dart` (new), `lib/ui/pages/User/orders_sections.dart`, `lib/ui/pages/User/orders.dart`, `lib/ui/pages/User/web/account_desktop_orders.dart`, `docs/engineering/teams/commerce.md`, `docs/engineering/reports/commerce.md`
- **Verified:** `bash tool/team_verify.sh --team commerce` on the four Dart files:
  ```
  FAIL  lib/ui/pages/User/order_page.dart is not commerce's (fine only if the brief handed it over)
  ok    4 Dart file(s) parse
  ok    invisible characters: 4/4 files add none
  FAIL  missing string getter `orderPageNotFoundBody`, used at lib/ui/pages/User/order_page.dart:325
  FAIL  missing string getter `orderPageNotFoundTitle`, used at lib/ui/pages/User/order_page.dart:324
  ok    strings: 99 uses checked against 1994 AppLocalizations members, 2 missing
  ok    l10n: app_localizations.dart unchanged from HEAD
  ok    437  total
  ```
  The three FAILs are the requested OWNERS row and the two requested strings. `showOrderDetailsSheet` has no reference left in `lib/` (grep). No money, stock, status or RPC code changed: `OrderMoney`, `OrderCancelAction`'s write and `orderTrackOf` are untouched, and only `onCancelled` (now unused) lost its caller.
- **Not verified:** no analyze or build (not allowed this pass), so types and imports were checked by reading only. Nothing was rendered: the store row at 320 in Arabic (the name on two lines, then the full-width action), the horizontal steps inside the 760 card, and the not-found state need a look on a device. The cold-link path depends on the lead's route and on the router's existing sign-in redirect, neither of which this pass could exercise. A cold link opened while the session is still restoring is untested: `getUserOrders` emits an empty snapshot while `userId` is null, so if it does not rebuild once auth resolves, the page would stay on "not found". The list shows "no orders yet" in the same case today, so this is not a regression.

## 2026-11-30 — Redesign: Checkout and the store's order list (/OrderPage); review gate by store ownership
- **Built:** the two screens the redesign never reached, in place, phone (<900) and desktop (>=900) in the same files. No new files, no new strings.
  - **`/OrderPage`** (`lib/ui/store/orders.dart`), the owner space's Orders destination. Before: `AdaptiveAppBar` with a centred title and **no way back** (it does not imply a leading button), then a full-width list padded 16 at every width. Now, element by element in the live order: (1) header `_OrdersHeader` at the head of the body, the shopper order page's shape: a 34 hairline box with `chevron_left_rounded` (mirrors in RTL) inside a 44 tap area, then "Store orders" (`fixBStoreOrdersTitle`) at displayMobile22 / displayWeb28; back = `canPop ? pop : go('/')`. (2) The one list of `OrderCard`s, unchanged in content and actions (next-rung primary, Details secondary), on the paper `surface`. Phone: 2f's 424 frame, `mobilePageInset` 18, 16 between cards. Desktop: one centred column, max 760 (the shopper order page's width), `webContentInset` 32; still one list, never a grid. (3) Empty / loading / error states as before, the skeleton now inside the same insets. (4) The card's order reference is now `ShopperOrder.shortReference` (a long `order_number` by its last six), the `#` the shopper's card shows, so owner and shopper read out the same reference; a row with no `order_number` falls back to the old chain. Option **(a)**: `OrderCard` is kept (no store-side card exists in this lane; `OrderCard2f`/`AccountOrderCard` carry shopper actions), with the asks for platform below.
  - **`/CheckOut`** (`checkout.dart`, `web/checkout_desktop.dart`, `widgets/*`). Every element stays, in its order: header (back, "Checkout", item count) / item card / numbered steps (contact, address + fee, payment) / pinned totals with Place order (phone) or form column + pinned summary (desktop), and the confirmation dialog. Restyled:
    - Back control (2e header and 4c heading): was a tinted `surfaceContainerHighest @ 50%` box with `arrow_back`; now one shared `CheckoutBackButton` (in `checkout_desktop.dart`), the order page's transparent hairline box + chevron in a 44 tap area.
    - Step cards: title 15 -> 17 (the order page's section heads); phone card radius 14 -> 16 (the shopper card's). Badge unchanged (primary fill done, outline ring open).
    - Fields (`CheckoutTextField`): the merchant forms' field. Label now stands **above** the field at 16 medium (was a floating label inside it); field text 13.5 -> 16; fill `surfaceContainerLow` (was `surfaceContainerHighest @ 40%`), edge `outline` (was the hairline), focus ring `colorScheme.primary` (was the fixed `accentOn`), radius 11 -> 12, pad 12 -> 16 horizontal, floor 44/46 -> 48 on both compositions. `maxLength` 200/100, the hidden counter, min/max lines, `textDirection` and `onChanged` are untouched.
    - "Edit" / "Use my location": `colorScheme.primary` (was `accentOn`), 12 -> 14 semibold, still a 44 target.
    - Notes (errors, "type your street", the fee's reason, the distance line, "total not final", the blocked reason, the courier note, 4c's placed note): 11.5 -> 14, the redesign's floor. Contact summary: label 11.5 -> 14 in a 96 column (was 84), value 13.5 -> 16. Payment sentence 13.5 -> 16; its glyph `primary`.
    - Item rows: name 14 -> 15 (2f's), meta 11.5 -> 14, the line total in `onSurface` (was plum `accentOn`; plum is for actions, the shopper side prints money in ink).
    - Pinned totals: the three notes inside `CheckoutTotals` (not final, blocked reason, courier note) are capped at text scale 1.3 (`_noteScaler`, the ceiling `MoneyText` already uses), because they sit in the `bottomNavigationBar` slot whose height comes out of the body.
    - Place order: still the screen's ONE plum button; radius 13 -> 12 (`--radius-md`); disabled fill `onSurface @ 12%` (was `disabledColor @ 20%`, which ignores a custom theme).
    - Type roles live in `checkout_metrics.dart` (`checkoutBodyStyle`, `checkoutSmallStyle`, `checkoutLabelStyle`, `checkoutActionStyle`, `checkoutFieldMinHeight`), the merchant forms' values restated, not imported.
  - **Review/chat gate on the shopper's order surfaces** (lead's addition): 2f's `_CardActions`, the order page's `OrderDetailsContent` store row (both `orders_sections.dart`) and 4f's `AccountOrderActions` (`web/account_desktop_orders.dart`) now decide the store action from ranking's `storeOwnershipProvider(order.storeId)` (review_providers.dart) instead of `orderOwnStoreIdProvider`, which knew only an owner's first store. The action (Write a review once delivered, else Chat) shows only when the row reads `StoreOwnership.notOwner`; while `unknown` it is hidden, so nothing flashes; for the owner it stays hidden as before. Nothing else on those cards changed. `orderOwnStoreIdProvider` (orders_sections.dart) now has no reader; left in place (public, no warning) and removed from 4f's `show` list.
  - Delivery is kept exactly as it behaves (delivery + pickup, address step only when a line needs delivery).
- **Fixed:** `/OrderPage` had no back control on a pushed page (redesign rule: every screen has a visible way back). Checkout's plum was the fixed `accentOn`, so today's colour themes did not reach its links, focus ring or payment glyph.
- **Planned:** once platform lands the `OrderCard` changes below, delete `_orderCardStatuses` in orders.dart and pass `OrderStatusPill(order: ShopperOrder.fromRow(orderData))`.
- **Needs from the lead:** none (no strings, tokens, routes or OWNERS rows; no new files).
- **Needs from other teams:**
  - **platform -> `lib/ui/Notification/commerce_ui.dart` `OrderCard`** (known issue 8), so `/OrderPage` matches the shopper's order card:
    1. Add an optional `Widget? status` slot that replaces the built-in pill when given. orders.dart will pass commerce's `OrderStatusPill` (orders_sections.dart), so the words and looks are `orderStatusLabel`'s by construction. Until then, in `_statusPresentation`: `pending` must read `l.pending` (today `l.processing`; `processing` may keep it), and `refunded`/`returned` take the closed look with `l.ordersStatusRefunded`/`l.ordersStatusReturned`. Today orders.dart hands those two over already worded, so they fall to `default` and wear the plum in-flight tint.
    2. Make the primary action nullable (`String? primaryActionLabel`, `VoidCallback? onPrimaryAction`) and draw nothing when null. With no rung to take (delivered, cancelled, or a viewer who does not own the store) the card shows two buttons that both open the order ("Order details" + "Details").
    3. Replace `CloudCard` with the shopper card's flat box: `surfaceContainerLow`, 1px `hairlineOn` border, r16, no shadow; header (order + pill) then a hairline rule, as `OrderCard2f`'s header.
    4. Photo: a 56 square r13 thumb beside the text at every width (the shopper card's `_Thumb`). Today, under 420 (every phone, since the frame is 424 - 36 = 388) it is a full-width 96-high block above the text.
    5. Type and colour roles: `headingSmall`/`bodyLarge`/`bodyMedium`/`bodySmall` and `onSurface.withOpacity(0.68/0.72)` -> `AgoraTokens.localized` styles with `onSurface`/`onSurfaceVariant`; the price in `onSurface` (today `primary`, w800); the address box `surfaceContainer` is fine. Reference "Order #…" in `AgoraTokens.numerals` (Western digits, LTR).
    6. Buttons: keep the tonal primary (`primaryContainer`) and outlined secondary, 48 high, radius `AgoraTokens.r12`; `arrow_forward_rounded` already mirrors.
- **Needs from the CTO:** none (delivery vs pickup-only stays undecided; checkout keeps both).
- **Files touched:** `lib/ui/store/orders.dart`, `lib/ui/checkout/checkout.dart` (only `_CheckoutHeader` and one header-comment line), `lib/ui/checkout/web/checkout_desktop.dart`, `lib/ui/checkout/widgets/checkout_metrics.dart`, `lib/ui/checkout/widgets/checkout_payment.dart`, `lib/ui/checkout/widgets/checkout_shipping.dart`, `lib/ui/checkout/widgets/checkout_step.dart`, `lib/ui/checkout/widgets/product_widget.dart`, `lib/ui/checkout/widgets/show_order_summary.dart`, `lib/ui/pages/User/orders_sections.dart` (the two gates and one import only), `lib/ui/pages/User/web/account_desktop_orders.dart` (the gate, one import, one `show` name), `docs/engineering/teams/commerce.md`, `docs/engineering/reports/commerce.md`
- **Verified:** gate on the 11 Dart files:
  ```
  == 11 file(s) for commerce
    ok    every file is commerce's
    ok    11 Dart file(s) parse
    ok    invisible characters: 11/11 files add none
    ok    strings: 176 uses checked against 2142 AppLocalizations members, 0 missing
    ok    l10n: keys en 2168 -> 2178, ar 2212 -> 2222; Arabic characters 43529 -> 43695 (+166); parity en-only 11 -> 11, ar-only 55 -> 55
    ok    444  total
  PASS
  ```
  (the l10n movement is the lead's uncommitted strings; this pass did not touch `app_localizations.dart`). `C:/src/flutter/bin/dart.bat analyze` on the same 11 files: `No issues found!`.
  Frozen code, against a pre-edit snapshot (all these files were clean against HEAD before the pass):
  ```
  == untouched whole files (git diff --stat HEAD: empty for checkout_data.dart, money_text.dart, order_repository.dart, order_fulfilment.dart, orders_data.dart, delivery_fee.dart)
  cmp: 5 files identical   (checkout_data, money_text, order_repository, order_fulfilment, orders_sections before the gate edit)
  same (207 lines): checkout.dart Future<void> _placeOrder(
  same (20 lines): checkout.dart Future<void> _notifyStore(
  same (44 lines): checkout.dart void _onAddressChanged(
  same (44 lines): checkout.dart Future<void> _useMyLocation(
  same (107 lines): checkout.dart void _showPlacedDialog(
  same (14 lines): checkout.dart void _syncStoreLocation(
  same (20 lines): checkout.dart void _seedContact(
  same (75 lines): checkout.dart Widget build(BuildContext context) {
  same: class _PlacedFigures
  same: orders.dart Future<void> _advance(
  same: orders.dart String _resolveStatus(
  same: orders.dart String _resolvePriceLabel(
  same: orders.dart String _resolveProductName(
  same: orders.dart String _resolveAddress(
  same-ownership     (orders.dart: listedStore .. manageableStoreId)
  same-card-block    (orders.dart: StoreOrderTarget.fromRow .. OrderCard(... onSecondaryAction))
  same-listen        (orders.dart: ref.listen getStoreOrders snackbar)
  same-OrderMoney    (orders_sections.dart class OrderMoney, after the gate edit)
  git diff -U0 HEAD lib/ui/checkout/checkout.dart:
  @@ -8 +8,2 @@
  @@ -1113,27 +1114,3 @@ class _CheckoutHeader extends ConsumerWidget {
  ```
  No `if` in `CheckoutTotals`, `CheckoutAddressStep` or `_unpricedReason` changed; the bare `bottomNavigationBar` and `heightFactor: 1` are untouched. account_desktop_orders.dart holds one U+200E before and after (the deliberate order-reference mark); its hunks are the import, the `show` list and `AccountOrderActions` only.
- **Not verified:** nothing was rendered. Width arithmetic only: at 360 a phone step is 296 inside; badge + title 17 + "Use my location" 14 exceed it in English, so the action drops to its own run (the existing `Wrap`); the contact summary leaves the value 190 (phone ~120). Pinned bar, Arabic at 360 x 640 (bar inner width 288, courier note ~3 lines at 14): priced and not blocked ~245 px at scale 1.0 and ~305 at 1.3; unpriced plus a blocked reason ~340 at 1.0 and ~455 at 1.3, leaving ~105 px of scrolling body. Past 1.3 the notes stop growing (money labels and figures keep their earlier caps); the bar was ~200-260 before this pass. The ownership gate depends on `selectedStoreStream` per order's store (one stream per distinct store in the list), not checked signed-in, and an owner's view of their own store's order was not exercised. /OrderDetail prints the full `order_number` while /OrderPage's card now prints the short one: the shopper side's own card/details pattern. `OrderCard` at 388 still draws its full-width photo until platform's change.
- **Follow-up, same day (platform's new `OrderCard` API landed):** `lib/ui/store/orders.dart` only. (a) Each card gets `statusPill: OrderStatusPill(order: ShopperOrder.fromRow(orderData))`, the shopper side's pill, so words and looks are `orderStatusLabel`'s; `_orderCardStatuses` is deleted (no reader), and `_resolveStatus` now hands the card the worded label (read only by its built-in pill). (b) No next rung (settled, cancelled, or a viewer who does not own the store): `primaryActionLabel`/`onPrimaryAction` are null, so the card shows Details alone across the row; the `ordersDetailsTitle` fallback is gone. (c) While an order's write is in flight `onPrimaryAction` is null: the new `_advanceFromCard` calls `_advance` unchanged and rebuilds on either side (`_advance` adds the id to `_busyOrderIds` before its first `await`), so the card drops its primary until the write settles; with this API that means the button disappears for the write's duration rather than greying out. (d) Stale comments on the deleted set, the busy guard and the primary fallback rewritten. Verified: `same: Future<void> _advance(` and `same: String _resolvePriceLabel(` against the pre-pass snapshot; gate on orders.dart `PASS` (parse ok, invisible characters 1/1 add none, strings 18 uses 0 missing, owners ok); `dart analyze lib/ui/store/orders.dart lib/ui/Notification/commerce_ui.dart`: `No issues found!`. Not verified: rendered; the button vanishing mid-write may read as a jump on a device. Known issue 8 is closed on the commerce side.
- **Follow-up, same day: a delivery's store work ends at the courier hand-off** (CTO, 2026-11-30: "make the delivery process simple cause there is a whole delivery app for agents"). Client-side only; no migration (the 0912 ladder already has `out_for_delivery`, bars cancel from it and allows any forward move).
  - **Built:** `lib/ui/store/components/order_fulfilment.dart` only. `storeOrderNextStatus`: at `out_for_delivery` a *delivery* is offered nothing (pickup/unrecorded keep out_for_delivery -> delivered, so they are not stranded). `storeOrderActionLabel`: the out_for_delivery rung reads `orderHandToCourier` (only a delivery is ever offered it). New `storeOrderHandedToCourier(status, type)` (delivery type at `out_for_delivery` or legacy `shipped`); `StoreOrderLadder` shows `orderCourierTakesOver` instead of `storeOrderNoNextStep` when it is true (owner only, inside the existing `canManage` block). `shipped` stays in `default` (null): the server ranks it NULL, so routing it into the out_for_delivery case would bring back known issue 2 for unrecorded rows. `/OrderPage` (`orders.dart`) and merchant's 3c pill read the same functions, so the card's primary and the pill menu change with no edit there. `_advance`, `applyStoreOrderStatus`, the RPC call and its fallback are untouched.
  - **Delivery vs pickup:** `orderFulfilmentTypeOf` (unchanged): `order_type` `'delivery'` -> delivery, `'in_store'`/`'pickup'` -> pickup, anything else -> unrecorded. `orders.order_type` is `NOT NULL DEFAULT 'delivery'` (20260318_marketplace_reliability.sql:29), so pre-0318 rows read as delivery.
  - **What the store sees** (owner; a non-owner sees the pill only): delivery — pending: Mark confirmed + Cancel; confirmed: Mark preparing + Cancel; preparing: **Hand to courier** + Cancel; out_for_delivery / shipped: no button, /OrderDetail note "The courier app takes it from here…", list card Details only. Pickup — pending/confirmed as above; preparing: Mark collected + Cancel; out_for_delivery (not reachable from this ladder): Mark collected; shipped: no button, `storeOrderNoNextStep`. Unrecorded — preparing: Mark as delivered + Cancel; out_for_delivery: Mark as delivered (today's); shipped: `storeOrderNoNextStep`.
  - **Shopper side:** checked, unchanged. No shopper surface offers a delivered action (the only shopper write is `OrderCancelAction`, `cancelled` only); out_for_delivery still reads "Out for delivery" with no tracking copy. **Checkout:** unchanged; `checkoutCourierNote` already says the shopper pays the courier at the door and promises nothing about the store delivering.
  - **Fixed:** none.
  - **Planned:** none from commerce. Consequence to know (not fixed, by brief): until the courier app writes `delivered` (M-16), every delivery order stops at `out_for_delivery`, so it stays in the shopper's Active tab and You-tab count (`settledOrderStatuses` / `orderIsSettled`) and never offers "Write a review" (`ShopperOrder.canReview` needs delivered/completed); on the owner side it stays in merchant's open-order count (`_settledOrderStatuses` in `dashboard_data.dart`, which mirrors the shopper set). Pickups are unaffected.
  - **Needs from the lead:** `CLAUDE.md` Founder decisions item 2 (~:473) still reads "Until then the **store** marks out-for-delivery and delivered"; suggested: "Until then the **store** marks out-for-delivery ("Hand to courier") on a delivery, which ends its work, and collected on a pickup; the courier app sets delivered (CTO, 2026-11-30)." No hit in `docs/PRODUCT_SCOPE.md` or `MARKETING_BRIEF.md`. Optional: `storeOrderMarkOutForDelivery` now has no reader in `lib/` and can be dropped from `app_localizations.dart` (en, ar, getter) at the next strings pass.
  - **Needs from other teams:** none (merchant's 3c pill in `dashboard_desktop_orders.dart` picks this up through `StoreOrderStatusPill`; no edit needed).
  - **Needs from the CTO:** a decision on the consequence above: when does a handed-off delivery count as done, for the shopper (Completed tab, review offered) and the store (open-order count)? Today's code keeps it open on both sides, with no review, until something writes `delivered`.
  - **Files touched:** `lib/ui/store/components/order_fulfilment.dart`; `docs/engineering/teams/commerce.md` (stamp, "Store orders" row, new ladder trap, M-16 trap).
  - **Verified:** gate `bash tool/team_verify.sh --team commerce lib/ui/store/components/order_fulfilment.dart`: lane ok; parse ok (1 file); invisible characters 1/1 add none; strings 18 uses against 2144 members, 0 missing; l10n en 2168 -> 2180, ar 2212 -> 2224, Arabic 43529 -> 43748 (+219), parity 11/55 unchanged (the lead's uncommitted strings, not this pass); owners ok; **PASS**. `C:/src/flutter/bin/dart.bat analyze lib/ui/store/components/order_fulfilment.dart`: `No issues found!`. `orders.dart` and `order_detail.dart` were not edited: their only ladder calls (`storeOrderNextStatus`/`storeOrderActionLabel` at orders.dart:193-221, `StoreOrderLadder` at order_detail.dart:176) take the change as is. The only other mention of `storeOrderNextStatus` is a comment in pos's cafe_till_core.dart.
  - **Not verified:** nothing rendered; no signed-in walk of the ladder. The note's length in Arabic on /OrderDetail at 320 (it is a wrapping `Text`, so it cannot overflow).

## 2026-12-03 — lead — dead `saveCart()` removed
- The legacy `saveCart()` in `lib/providers/order.dart` (threw `UnimplementedError`, body commented out, no callers) is deleted. The café cart's `CoffeeShopService.saveCart` is a different method and untouched.
