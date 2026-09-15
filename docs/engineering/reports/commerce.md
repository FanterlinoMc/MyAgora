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
