# Team `pos` - reports

Append-only. The newest entry is at the bottom.

## 2026-09-14 - Team formed: state of the lane
- **Built:** none - baseline
- **Fixed:** none - baseline
- **Planned:** (path:line detail for each is in `docs/engineering/teams/pos.md`, Known issues and Rules)
  1. `bug` - The wall display is still empty on the owner's path. `7641b835` added the owner fallback to `allActiveOrdersProvider` (`providerstable_providers.dart:251-253`), but `WallDisplayMode.build` still shows "no store open" whenever `currentStoreProvider` is null (`wall_display.dart:235,254-258`). Only a QR menu or a deep link writes that provider. Plan: gate on the store the provider resolved, not on `currentStoreProvider`. Ours alone.
  2. `bug` - The notification panel on `/ManageTables` never fires. It returns early on a null `currentStoreProvider` (`notification_panel.dart:34-35`), and it calls `ref.listen` from `didChangeDependencies` (`:37`). flutter_riverpod 2.6.1 asserts against that (`consumer.dart:599-601`) and closes such listeners at the next build (`:534-537`). Plan: listen in `build`, and use the same owner fallback as item 1. Ours alone.
  3. `risk` - The QR token is never checked. `MenuScreenV2.qrToken` is unused (`menue_screens.dart:69`); `validateQr`, `regenerateTableQr` and `disableTableQr` have no caller (`servicestable_service.dart:246,276,298`). Any store id + table id pair can order into a table, and a leaked code cannot be revoked. The token also sits in world-readable `tables.metadata` (`tables_select_all`, init:593-594), so a client-side check alone is not enough: this needs backend, and a CTO decision on enforcement.
  4. `bug` - A second customisation of the same drink cannot be added. The plain insert at `servicescoffee_shop_service.dart:201-219` hits UNIQUE `(user_id, product_id)` (reliability.sql:127-128), raises 23505, and the sheet shows "could not add" (`optimize_widgets.dart:584-592`). Needs backend (their item 9).
  5. `risk` - POS cart rows live in the marketplace `cart_items`, with the same product ids (in-store products mirror `products` by id, `20260321_sync_product_mirrors.sql:147`). Nothing outside `lib/systems` and analytics references `pos_in_store`. A table line can therefore show in the shopper's `/CartPage` and be charged by `marketplace_checkout`, and it blocks a real marketplace add of that product. This is traced from the code and commerce's map, not reproduced. Needs commerce and backend.
  6. `proposed feature - needs CTO approval` - One SECURITY DEFINER RPC for in-store orders (backend's item 10). It would merge rounds server-side, price lines from `in_store_products`/`products` rather than the client's `cart_items.price`, and write `orders` + `order_items` + `table_orders` + `tables` in one transaction. Today `total_price` is computed on the client from prices the guest's own session wrote (`:209`, `:416`); `order_items`/`user_orders`/`store_orders` writes are RLS-denied and swallowed (`:771-800`); guest `tables` writes silently no-op (`:483`); and `table_orders` stays world-writable only so guests can write it. The app would keep the current path as a fallback while the RPC is unapplied (README rule 8).
  7. `bug` (money path, needs a brief) - Round 2 after a price change merges the new units into the old line at the OLD unit price (`:1145-1149`). Plan: include the unit price in the merge key, so a repriced product becomes its own line.
  8. `risk` (money path, needs a brief) - Every send rewrites `orders.user_id` to the sender (`:423`). When the till adds a round to a guest's order, the guest loses sight of it under RLS. Plan: keep the existing `user_id` when the row exists.
  9. `bug` - When one of several open orders closes, `active_order_id` is set to the order just closed (`:607-613`). `table_orders.created_at` is rewritten on every write (`:845`).
  10. `bug` (low priority) - The table page redirects unconditionally, even for a missing table (`table_page_v2.dart:86-133`). CLAUDE.md lists this as open; confirmed. Few guests can hit it: nothing in `lib/` produces a `/table/` link (`DeepLinkService.generateTableLink` has no caller, and printed QRs go to `/cloudehub/menu`).
  11. `bug` - No table field can be cleared (`providerstable_providers.dart:140-154`, `servicestable_service.dart:142-153`). CLAUDE.md lists this as open; confirmed.
  12. `bug` - The Split button does nothing: `splitOrder` is a stub that returns null (`servicescoffee_shop_service.dart:656`, `table_management_grid.dart:2141`). Plan: hide it until the feature exists (render nothing we cannot source).
  13. `bug` - Signing in from the POS cart loses the table: `context.go('/SignInPage')` has no return location (`In_store_cart.dart:166`). `out_of_order` is counted and drawn, but the editor cannot set it (`edit_table_v2.dart:659-661`).
  14. `risk` - The order status vocabulary clashes with the marketplace. POS writes `pending/preparing/ready/completed` straight to `orders.status` through commerce's unchecked `updateOrderStatus` (`order_repository.dart:399-409`). `ready` and `completed` have no rank in `order_status_rank` (`20260912_order_status_ladder.sql:59-72`). Commerce's store screens offer `confirmed` after POS `pending`, and nothing after `ready` (`order_fulfilment.dart:79-98`). POS reads `out_for_delivery`/`refunded` as `pending`, so those orders stay open (`servicescoffee_shop_service.dart:1215-1235`). Needs agreement with commerce and backend.
  15. `risk` - Analytics:
      - Truncation detection may never trip. The query asks for 1001 rows, and the code's own doc says PostgREST silently caps at 1000 (`analytics_repository.dart:84-92`, `analytics_dashboard.dart:1296-1301`).
      - Open unpaid orders count as revenue.
      - Marketplace orders are blended in.
      - The whole computation re-runs on every order event (`servicescoffee_shop_service.dart:548-550`), with up to 1000 ids in one `inFilter` URL (`analytics_repository.dart:111-118`).
  16. `risk` (perf) - Whole-table realtime streams are filtered in Dart: `stores`, `in_store_products`, `orders` and `tables` (`servicescoffee_shop_service.dart:57,107,577`; `servicestable_service.dart:47`). `tablePrioritiesProvider` runs a store-wide orders fetch + enrich for every table (`providerstable_providers.dart:304-309`), and the cart fetches one product per line (`:708-709`).
  17. `risk` - The printed QR host is hard-coded to `https://myagoraz.com` (`servicestable_service.dart:208`), while hosting is `myagoraz.web.app`. Once printed, it cannot be changed. Needs a CTO answer on the canonical domain.
  18. `risk` - Tables are created on, and the wall display falls back to, the owner's FIRST store (`servicestable_service.dart:83-88`, `servicescoffee_shop_service.dart:553-567`). A multi-store owner cannot choose.
  19. `bug` (cleanup) - Delete the seven dead files: `pos/pos_dashboard.dart`, `pos/kitchen_order_slip.dart`, `table_card.dart`, and the Firestore models `Models/{cart_item,menu_item,table,table_order}_model.dart`. Also delete the dead symbols listed in the map, including the unused duplicate `tablesProvider` (`providers.dart:149`) that forces a `hide` in the grid, and the unused `cloud_firestore` paths in `models.dart`.
  20. `bug` (agreeing to discovery's item 3) - The menu stops using `selectedCategoryProvider`: pos moves its category filter to a pos-local provider in `providers.dart`, so opening a cafe menu no longer resets the Ranked board (`menue_screens.dart:87,113,235`). It can ship in the same batch as discovery's change; neither needs the other.
- **Needs from the lead:**
  - CLAUDE.md corrections (a doc we may not edit):
    - POS defect 1 ("the wall display had never worked ... now falls back") is only half fixed; see Planned 1.
    - "a line's recorded subtotal is kept rather than recomputed" holds only for lines that do not merge (`servicescoffee_shop_service.dart:1145-1149`).
    - "`fl_chart` is now imported by no reachable screen": `lib/admin/widgets/bar_chart_widget.dart:2` and `line_chart_widget.dart:2` import it (platform's files; reachability not checked).
  - Commerce's map says pos depends on commerce's `ItemCustomization` (`table_order_model.dart:3`). That file is ours, dead, and imports our dead `cart_item_model.dart`; please correct commerce's map.
  - OWNERS (proposed, not applied):
    - `menu_repository.dart` and `table_repository.dart` are reachable only through platform's `features_provider.dart:253-305`, which nothing imports. Delete them together with it, or keep them as pos's with a dead-code note.
    - Once discovery and pos both stop using `selectedCategoryProvider` (`providers.dart:45`), only merchant's forms use it (`drop_down.dart`, `add_business_from.dart`, `product_type.dart`). It should then move to a merchant file.
  - No strings, tokens or routes are needed for this entry.
- **Needs from other teams:**
  - backend -> answers to backend's questions, from the code:
    - **Who the guest is.** The QR guest is always a signed-in Supabase user, never anonymous. `signInAnonymously` appears nowhere in `lib/`. Adding an item requires a uid (`optimize_widgets.dart:231-235,530-535`), and the cart shows a sign-in frame without one (`In_store_cart.dart:150-171`). The Firebase-uid fallback on those lines cannot write, because `cart_items.user_id` is a UUID FK (init:310). `TablePageV2` passes `userId: ''`, but that path only touches `tables`.
    - **What a guest session reads:** `tables` by id (`servicestable_service.dart:59-65`, `:853-859`), `stores`, `in_store_products`/`products`, its own `cart_items`, and its own `orders` (`getOrderById`, `getOrderStream`). Nothing live reads `table_orders` or `table_reservations`.
    - **What a guest session writes:**
      - `users`: its own row (`ensureUserExists`).
      - `cart_items`: its own rows, insert/update/delete (`servicescoffee_shop_service.dart:183,201,283,301,319-363`).
      - `orders`: upsert on `id`. Insert on round 1, update on later rounds. Columns: `id, user_id, store_id, order_number, status, total_price, items, delivery_address, notes, order_type, payment_method, metadata, created_at (insert only), updated_at` (`:421-457`).
      - `table_orders`: upsert on `id` = the order id. Columns: `table_id, store_id, status 'open', total_price, items, metadata {order_id, source}, created_at, updated_at` (`:835-850`).
      - Attempted but already denied or no-op: `tables` (0 rows), `order_items`, `user_orders`, `store_orders` (42501, swallowed).
    - **`table_reservations`:** no reachable reader or writer (`TableRepository` is reachable only via the unimported `features_provider.dart`). It can go owner-only now, and nothing in the app breaks.
    - **`table_orders`:** there is no `user_id` column (init:395-405), so a guest-scoped policy cannot be written as things stand. Options: (a) owner-only, with the guest's write moved into the proposed POS order RPC; (b) add `user_id` and allow `user_id = auth.uid()`.
      - **Ordering matters.** `_upsertTableOrder` is NOT inside the RLS swallow. If the policy tightens first, a guest's send fails AFTER the `orders` row is written, and the guest sees an error for an order that was placed. Pos must make that write tolerant first; we will do that in the same batch once you pick (a) or (b).
    - **Cart key (your item 9).** Pos needs one line per product + customisation signature, with the signature built as `_orderLineKey` builds it (sorted `k=v`, `servicescoffee_shop_service.dart:1154-1160`).
      - Given Planned 5, pos prefers a separate POS cart, keyed `(user_id, store_id, table_id, product_id, customization_key)`, over widening the shared index, because the shared table also leaks into marketplace checkout.
      - If the shared table stays, widen the index with a `customization_key TEXT NOT NULL DEFAULT ''`, and match `marketplace_add_to_cart`'s ON CONFLICT (commerce-visible).
      - `saveCart` upserts on `id` (`:333-355`) and can also collide with the current index.
      - `table_id` belongs in the key: `_loadCartRows` filters by table (`:705`), so a counter tablet ordering the same drink for two tables collides on `(user_id, product_id)` today.
    - **Swallowed writes (your item 10).** Confirmed: `order_items_access` is FOR SELECT only (reliability.sql:216-230), and `user_orders`/`store_orders` have SELECT-only policies (init:528-532). An RPC that writes `order_items` must also deal with UNIQUE `(order_id, product_id)` (reliability.sql:134-135), which rejects two customisations of one product on one order.
    - **Also for backend:**
      - A `CHECK` on `orders.status` (your item 12) must include `ready` and `completed`, or every barista status write fails.
      - `orders_user_access` has no WITH CHECK, so a guest can PATCH `total_price`/`status` on their own POS order.
      - QR tokens are readable by anyone through `tables_select_all`. Validation (Planned 3) needs a column-restricted read or a `validate table token` RPC.
  - discovery -> `systems/providers.dart:45`: agreed, the Ranked board should stop using it. Pos will move the menu to its own provider (Planned 20).
  - commerce ->
    - `order_repository.dart:399-409`: `updateOrderStatus` reports success when RLS matched no row. Pos wants a checked result (like `setOrderStatus`'s direct path) or agreement to call that.
    - `order_fulfilment.dart:79-98` and the store order screens: decide how `order_type 'in_store'` rows with `ready`/`completed` are shown and advanced.
    - `cart_repository.dart` + checkout: until the POS cart is split (Planned 5), exclude `metadata.source = 'pos_in_store'` rows from the marketplace cart.
  - platform ->
    - `providers/features_provider.dart`: nothing imports it; delete it, which lets pos delete `menu_repository.dart`/`table_repository.dart`.
    - `core/deep_links/application/providers/deep_link_service.dart:137-146` shares the `myagoraz.com` host with our QR links; confirm the canonical host with the CTO.
  - accounts -> confirm `/SignInPage` returns to a `from` location (router.dart has `signInLocation(from:)`), so the POS cart can send a guest back to their table (Planned 13).
  - merchant -> none until `selectedCategoryProvider` moves (see Needs from the lead).
- **Needs from the CTO:**
  - Approve or reject the POS order RPC (Planned 6; the same request as backend's item 10). It is the only change that closes client-computed totals, the swallowed writes and world-writable `table_orders` together.
  - Decide whether guest orders must present a valid QR token (Planned 3). Every table made by `createTable` carries a token, but tables created any other way may not.
  - Which host printed QR codes should use: `myagoraz.com` or `myagoraz.web.app` (Planned 17).
  - A cart decision: a separate POS cart or a widened shared cart key (backend item 9, Planned 4-5).
  - One read-only check: the project's PostgREST "Max rows" setting (Supabase dashboard -> Settings -> API). If it is 1000, the analytics "recent orders only" note never appears (Planned 15).
- **Files touched:** `docs/engineering/teams/pos.md`, `docs/engineering/reports/pos.md`
- **Verified:**
  - Ran `bash tool/check_team_ownership.sh pos` twice: 27 files, then 28 after OWNERS gained `lib/Models/cart_item_model.dart` mid-task.
  - Read in full: `servicescoffee_shop_service.dart`, `providers.dart`, `providerstable_providers.dart`, `servicestable_service.dart`, `table_page_v2.dart`, `menue_screens.dart`, `models.dart`, `table_models.dart`, `analytics_repository.dart`, `table_repository.dart`, `menu_repository.dart`.
  - Read the other lane files by their public API, state, provider reads and every service call: grid, editor, cart, order page, item sheet, menu grid, wall display, notification panel, analytics screen, the dead files and the four Models.
  - Traced the four flows hop by hop with line numbers, including the router entries, deep-link parser/router, and commerce's `OrderRepository` read and status methods.
  - Resolved every importer by path. Dead means no import/export/part anywhere in `lib/` or `test/`; `cart_item_model.dart` is imported only by a dead file.
  - Read the POS schema and policies in `20260314_init_schema.sql`, `20260318_marketplace_reliability.sql`, `20260912_order_status_ladder.sql` and `20260317_enable_full_realtime.sql`.
  - Checked the riverpod `ref.listen` rule in the pub cache source (flutter_riverpod 2.6.1).
  - Git: HEAD `b77120a8`, `7641b835` exists, and only `notification_panel.dart` is modified among our files.
- **Not verified:**
  - Nothing was run: no app, analyze, build, test or parse check (docs-only task).
  - RLS outcomes are reasoned from the migrations, not executed. The live policies may differ from the files.
  - Also unverified:
    - whether the project's max-rows cap is 1000
    - whether `myagoraz.com` serves the app
    - whether POS cart rows actually appear in the marketplace cart and checkout (commerce's cart code was not read)
    - whether a 1000-id `inFilter` exceeds a request-size limit
  - No visual rendering at any width or in Arabic.

## 2026-09-14 - Fix pass batch 2: guest table_orders writes, wall display and notification panel, menu category, round-merge price, order owner, table fields, sign-in return
- **Built:** none
- **Fixed:**
  1. **Guest `table_orders` writes survive backend's `20260914_scope_cafe_guest_tables.sql`.** `_upsertTableOrder` sends `user_id` = the order's own `orders.user_id` (never the till's uid); on a missing column (PGRST204/42703) it retries once without it; a refused write (42501) is logged and skipped because the `orders` row is already written.
  2. **Wall display empty on the owner's path.** New `posActiveStoreIdProvider` (current store, else the owner's primary store) feeds `allActiveOrdersProvider`, `WallDisplayMode` and the notification panel; the screen waits instead of flashing "no store".
  3. **The `/ManageTables` notification panel never fired.** `ref.listen` moved into `build`; the first load is a silent baseline.
  4. **The cafe menu reset the Ranked board.** The menu uses the new pos-local `posMenuCategoryProvider`.
  5. **Round 2 after a price change charged new units at the old price.** `_mergeOrderLines` keys on product, customisations and unit price (`_orderMergeKey`); merged subtotals add, so recorded subtotals are carried exactly. 22 standalone `dart run` assertions pass; the old key undercharged the repriced case by 15 EGP.
  6. **A till round took the order away from the guest.** `orders.user_id` keeps the existing row's value.
  7. **Closing one of several open orders** sets `active_order_id` to the oldest remaining open order; `table_orders.created_at` is no longer rewritten.
  8. **The Split button (a stub) is hidden.**
  9. **Signing in from the POS cart lost the table.** Both places use `signInLocation(from: ...)`.
  10. **Optional table fields could not be cleared.** Explicit clear flags write null; a plain null still means "leave it". (`out_of_order` was already settable; the known issue was stale.)
  11. **Always-null Firebase uid fallbacks** removed with their imports.
- **Planned:** `bug` notification chips print the table's UUID instead of its number. Unused strings `posFloorSplit*` stay until splitting exists.
- **Needs from the lead:** reword `posWallNoStoreBody` (done by the lead, 2026-09-14); map corrections for `teams/pos.md`.
- **Needs from other teams:** backend -> the client condition for `20260914_scope_cafe_guest_tables.sql` is met once this commit ships; `_syncProtectedOrderArtifacts` still links `user_orders` to the sender (RLS-denied today).
- **Needs from the CTO:** apply `20260914_scope_cafe_guest_tables.sql` last, after this commit is deployed.
- **Files touched:** `servicescoffee_shop_service.dart`, `providerstable_providers.dart`, `providers.dart`, `menue_screens.dart`, `pos/wall_display.dart`, `pos/notification_panel.dart`, `table_management_grid.dart`, `In_store_cart.dart`, `optimize_widgets.dart`, `servicestable_service.dart`, `edit_table_v2.dart`
- **Verified:** team parse check (11 files) and invisible-character scan clean; 22/22 merge assertions; `getOrderById` and `_enrichOrders` pass `user_id` through. **Not verified:** the missing-column and 42501 paths against a database; a signed-in till round; the panel and wall display running; visuals. Analyze runs at batch end.

## 2026-09-15 — Café orders go through `pos_submit_order`, guests must send the table's QR code, guests read `public_tables`, and owners can make, replace and switch off a table's code (CTO approved)
- **Built:**
  1. **Sending an order now calls backend's server function.** `CoffeeShopService.createOrder` (`lib/systems/servicescoffee_shop_service.dart`) runs `ensureUserExists` first, then `_db.rpc('pos_submit_order')` with these parameters, all by name:
     - `p_store_id`, `p_table_id`
     - `p_items = posSubmitItemsPayload(items)`: this round's cart lines only, not pre-merged. Each is `{product_id, quantity, customizations|null}`, with no price or name.
     - `p_order_id` (the attached order), `p_customer_name`, `p_notes` (null keeps the old notes, `''` clears them)
     - `p_idempotency_key`, `p_qr_token`

     On success it reads `data.id` (`posSubmitOrderIdFromResponse`), runs `_updateTable(occupied, activeOrderId: data.id)` and returns that id. It skips `_syncProtectedOrderArtifacts` and `_upsertTableOrder`, because the server writes `order_items`, `user_orders`, `store_orders` and `table_orders`.
  2. **A refusal is never retried the old way.** An envelope with `success: false` throws `PosOrderRejected(code, index, productId)`, and nothing falls back. Only a `PostgrestException` PGRST202, PGRST203 or 42883 (`_isMissingFunctionSignature`, a copy of commerce's) runs `_createOrderDirect`, which is the old method body moved unchanged. So the this-table-and-still-open guard, `_mergeOrderLines` with its recorded subtotals, the artifacts and the `table_orders` mirror all still run while the function is not deployed.
  3. **Idempotency, in `lib/systems/In_store_cart.dart`.** `_placeOrder` holds one key per send (`_sendKey`). It clears the key on success and on `PosOrderRejected`, and keeps it across any other exception, so tapping Send again after a lost response replays the stored order instead of adding the round twice.
  4. **The "Add to order #x" UI follows the server.** `currentOrderProvider` is set to the returned id. When that id differs from the attached order, the snackbar says a new order was started (`posCartOrderStartedNew`).
  5. **Every refusal code has its own message** in both languages (`_orderPlacementErrorMessage`, which checks codes before the old RLS text match). `invalid_item` and `product_unavailable` name the item when they can find it in the sent lines. `idempotency_key_conflict` and unknown codes use `posCartSendFailed`; the key is cleared, so sending again works.
  6. **Table QR code (CTO decision, 2026-09-15).**
     - **Where the token comes from:** the scanned link's `qr=` only, never the `tables` row. `MenuScreenV2.qrToken` is now used.
     - **Kept per table for the session:** `posTableQrTokensProvider`, with `posResolveQrToken`, `posRememberQrToken` and `posForgetQrToken` in `lib/systems/providers.dart`. The menu, cart and order page record the token, and every POS link they build carries `qr`:
       - menu -> cart (`_navigateToCart`)
       - cart -> menu (the cart's `_menuUri`)
       - order page "Order more" and "Back to menu" (the order page's `_menuUri`)

       So round 2 at the same table sends the same token, and another table's token is never sent.
     - **Sent as** `createOrder(qrToken:)` -> `p_qr_token`.
     - **The owner's till sends null.** `posIsStoreOwnerProvider` -> `CoffeeShopService.isCurrentUserStoreOwner`.
     - **A guest with no token is warned before ordering:** once the owner check has settled as "not the owner", the menu shows `_ScanTableCodeNotice` and `_placeOrder` shows the same message before the details dialog. A loading or failed owner check leaves the decision to the server.
     - **A rejected token:** `invalid_table_token` shows that message, with no fallback. `posForgetQrToken(ref, tableId, token)` marks that exact token as refused for the table, so `posResolveQrToken` stops returning it even while the URL still carries it, and reopening the same link does not revive it. The menu notice then appears, and the next tap gets the guidance before sending. A freshly scanned code with a different token is used as normal.
     - **End to end, and it survives a reload:**
       - `TablePageV2` takes an optional `qrToken` and forwards `qr` (URL and `extra`) in its redirect to the menu.
       - `CartScreenV2` and `InStoreOrderPage` take an optional `qrToken`.
       - Until the router passes these, the table page, cart (`_linkQrToken`) and order page read `qr` from their own URL.
       - The menu puts `qr` in the cart URL, and the cart puts it in the order URL (`_placeOrder`).
       - So a reload, or the sign-in round trip back to the full cart URL, keeps the token.
  7. **Guests read `public_tables`, not `tables`** (`lib/systems/servicestable_service.dart`). Backend's migration drops `tables_select_all`.
     - `TableService.getTableStream` is now one `getPublicTable` read, because a view cannot be streamed: `select('id, store_id, table_number, capacity, status, created_at, updated_at')` from `public_tables`.
     - On PGRST205 or 42P01 (`_isMissingRelation`) it reads the same columns from `tables`. Any other error propagates, so a failed read is not shown as "table not found".
     - Guests therefore see the same fields before and after the migration, and the token never reaches a guest client.
     - **Intentional reduction:** the landing card (`_TableWelcome`) no longer shows `location` or `notes`, which live in `metadata`. Both were already optional.
     - `CoffeeShopTable.fromMap` was checked and already tolerates a row with no `metadata` and no `qr_code` (null-safe `(map['metadata'] as Map?)?[...]`), so it did not change.
     - The owner's floor (`getTablesStream`) and every owner write stay on `tables`.
  8. **Owners can manage a table's code** (`lib/systems/edit_table_v2.dart`, `lib/systems/servicestable_service.dart`, `lib/systems/providerstable_providers.dart`).
     - **On open:** opening an existing table runs `TableService.ensureTableQr`. It mints a missing token (enabled, unless the row already says disabled) and rewrites `qr_code` when it is blank or its `qr=` is not the current token, in one update, then returns `TableQrState {link, disabled}`. `createTable` already minted a token for new tables.
     - **The QR panel gains:**
       - "New code" (confirmed): `regenerateTableQr` now writes the new token and `qr_code` in the same update, so the saved link can no longer keep a dead token.
       - "Turn code off" (confirmed): `disableTableQr`.
       - "Turn code on": the new `enableTableQr`, which flips `disabled` to a literal `false` and keeps the token, so printed codes work again.
       - A note while the code is off (`EditTableFormState.qrDisabled`).
     - **No code yet:** an existing table with no link gets "Make a code" outside the panel, because the panel only draws for a link.
     - **One link builder:** the link shape lives in `_tableLink` (hard-coded host, Known issue 21).
- **Fixed:** in-store orders lost their `order_items`, `user_orders` and `store_orders` rows because RLS refused those writes and `_syncProtectedOrderArtifacts` swallowed the error (Known issue 6). The client is switched; the fix takes effect when the CTO applies `20260915_pos_submit_order.sql`. Known issue 3 (the QR token was never checked) is closed on the client and waits on backend's amended function. Also fixed:
  - **Regenerating a code kept the old link.** `regenerateTableQr` never rewrote `qr_code`, so the printed link carried a dead token. It now writes both in one update.
  - **Saving could restore a dead token.** The table editor's edit save re-sent the `qr_code` the screen was opened with, which after a new code would have written the stale link back. It now sends the form's current link.
  - **Guest table pages leaked the token.** Their reads used `select *`; they now fetch only the public columns.
- **Changes to what a guest is charged or sees:**
  - **Price:** a server-path order charges `products.price` at the moment of sending. The direct path charged the `cart_items.price` stored when the item was added. The two differ only if the store changes a price in between, and the cart total and the details dialog still show the add-time figure. No refusal or confirmation was added for a changed price; that is backend Planned 1 and needs the CTO.
  - **Merge:** the merge key and additive subtotals match the server's line key (product | sorted customisations | unit price to 2 dp), so the direct path's `_mergeOrderLines` and the server store the same bill. They can differ only on a half-piastre price (backend's note).
  - **Photos:** new server lines store the raw `products.photo_url`. No POS screen draws order-line photos (the cart and menu resolve through `ProductModel` and `MenuItem`), so nothing needed changing.
  - **Notes:** Known issue 22 is unchanged (a non-blank round-2 note replaces the round-1 note).
- **Planned:**
  1. `check` The token lives in memory (`posTableQrTokensProvider`) and in every POS URL, and each screen reads `qr` from its own URL. It is lost only if a URL without `qr` is opened, which is correct: the guest is told to scan. Confirm on a device that `signInLocation(from:)` returns to the full cart URL, `qr` included.
  2. `risk` Idempotency edge cases:
     - The server stores the round, the response is lost, and the guest edits the cart before retrying: the replay clears the cart and the edited lines are not sent.
     - The guest leaves the cart after a transport failure: the key is dropped, so sending again can add the round twice.
     - Both need the send to be confirmed against the order, which is a later change.
  3. `bug` Stale strings: `posCartSendFailedSync` and the cart header's "replace" history only apply to the direct path; remove them once the migration is applied.
  4. `proposed` Show on the owner's floor (`table_management_grid.dart`) which tables have their code off or have none, so an owner does not have to open each table.
  5. `risk` `ensureTableQr` runs whenever an owner opens a table. It writes only when the token is missing or the link is stale, but it is the first owner-side write on open.
- **Needs from the lead:**
  - **`lib/helpers/router.dart`, three routes.** All new parameters are optional, so today's router compiles, and all three screens already read `qr` from their own URL. These edits are belt and braces, not a release blocker. They also make `extra`-only navigation carry the token. Nothing in `lib/` produces a `/table/<id>?qr=` URL today (`deep_link_parser.dart` builds `TableDeepLink` with no token, and `DeepLinkService.generateTableLink` has no caller), so the `/table/` change is defensive.
    1. `/table/:tableId` (`name: 'table'`). Old:
       ```dart
                 final storeId = state.uri.queryParameters['storeId'] ?? '';
                 return CustomTransitionPage(
                   key: state.pageKey,
                   child: TablePageV2(
                     tableId: tableId,
                     storeId: storeId,
                   ),
       ```
       New:
       ```dart
                 final storeId = state.uri.queryParameters['storeId'] ?? '';
                 final qrToken = state.uri.queryParameters['qr'];
                 return CustomTransitionPage(
                   key: state.pageKey,
                   child: TablePageV2(
                     tableId: tableId,
                     storeId: storeId,
                     qrToken: qrToken,
                   ),
       ```
    2. `/cloudehub/cart` (`name: 'cloudehub_cart'`). Old:
       ```dart
                 return CustomTransitionPage(
                   key: state.pageKey,
                   child: CartScreenV2(
                     tableId: tableId,
                     storeId: storeId,
                     orderId: orderId,
                   ),
       ```
       New:
       ```dart
                 final qrToken = state.uri.queryParameters['qr'] ??
                     (state.extra as Map<String, dynamic>?)?['qr'] as String?;
                 return CustomTransitionPage(
                   key: state.pageKey,
                   child: CartScreenV2(
                     tableId: tableId,
                     storeId: storeId,
                     orderId: orderId,
                     qrToken: qrToken,
                   ),
       ```
    3. `/cloudehub/order` (`name: 'cloudehub_order'`). Old:
       ```dart
                 return CustomTransitionPage(
                   key: state.pageKey,
                   child: InStoreOrderPage(
                     tableId: tableId,
                     storeId: storeId,
                     orderId: orderId,
                   ),
       ```
       New:
       ```dart
                 final qrToken = state.uri.queryParameters['qr'] ??
                     (state.extra as Map<String, dynamic>?)?['qr'] as String?;
                 return CustomTransitionPage(
                   key: state.pageKey,
                   child: InStoreOrderPage(
                     tableId: tableId,
                     storeId: storeId,
                     orderId: orderId,
                     qrToken: qrToken,
                   ),
       ```
  - **CLAUDE.md §Money and stock:** a café order goes through `pos_submit_order` (direct-write fallback only while it is not deployed), and a guest order requires the table's QR token from the link.
  - **Strings.** `posOrderScanTableCode` is used for both a missing and a rejected token:

| getter | kind | en | ar | used at |
|---|---|---|---|---|
| `posCartOrderStartedNew` | `(orderNumber)` | The earlier order could not take more items, so these were sent as new order #{orderNumber}. | تعذّر إضافة أصناف إلى الطلب السابق، لذا أُرسلت هذه الأصناف كطلب جديد #{orderNumber}. | In_store_cart.dart `_placeOrder` |
| `posOrderErrorUnauthorized` | get | You are signed out. Sign in again, then send the order. | انتهت جلستك. سجّل الدخول مرة أخرى ثم أرسل الطلب. | In_store_cart.dart `_orderPlacementErrorMessage` |
| `posOrderErrorEmpty` | get | There is nothing in this order. Add items, then send it. | لا يوجد شيء في هذا الطلب. أضف أصنافاً ثم أرسله. | same |
| `posOrderErrorInvalidRequest` | get | This order is missing its table or items. Reopen the table and send it again. | هذا الطلب ينقصه رقم الطاولة أو الأصناف. افتح الطاولة من جديد وأرسله مرة أخرى. | same |
| `posOrderErrorInvalidItem` | get | One of these items could not be sent. Remove it and add it again from the menu. | تعذّر إرسال أحد هذه الأصناف. احذفه وأضفه من القائمة مرة أخرى. | same |
| `posOrderErrorInvalidItemNamed` | `(itemName)` | {itemName} could not be sent. Remove it and add it again from the menu. | تعذّر إرسال {itemName}. احذفه وأضفه من القائمة مرة أخرى. | same |
| `posOrderErrorStoreNotFound` | get | This store no longer exists. Scan the table's QR code again. | هذا المتجر لم يعد موجوداً. امسح رمز QR الخاص بالطاولة مرة أخرى. | same |
| `posOrderErrorStoreClosed` | get | This store is not taking orders right now. Ask the staff for help. | هذا المتجر لا يستقبل طلبات الآن. اطلب المساعدة من فريق العمل. | same |
| `posOrderErrorTableNotFound` | get | This table is not part of this store. Scan the table's QR code again. | هذه الطاولة لا تتبع هذا المتجر. امسح رمز QR الخاص بالطاولة مرة أخرى. | same |
| `posOrderErrorProductUnavailable` | get | An item in this order is no longer on the menu. Remove it and send the order again. | أحد أصناف هذا الطلب لم يعد في القائمة. احذفه وأرسل الطلب مرة أخرى. | same |
| `posOrderErrorProductUnavailableNamed` | `(itemName)` | {itemName} is no longer on the menu. Remove it and send the order again. | {itemName} لم يعد في القائمة. احذفه وأرسل الطلب مرة أخرى. | same |
| `posOrderErrorInternal` | get | The order could not be saved, and nothing was changed. Try sending it again. | تعذّر حفظ الطلب ولم يتغيّر شيء. حاول إرساله مرة أخرى. | same |
| `posOrderScanTableCode` | get | To order, scan the QR code on your table. This link does not confirm your table. | للطلب، امسح رمز QR الموجود على طاولتك. هذا الرابط لا يؤكد طاولتك. | menue_screens.dart `_ScanTableCodeNotice`; In_store_cart.dart `_placeOrder` (before sending) and `_orderPlacementErrorMessage` (`invalid_table_token`) |
| `tableQrRegenerateAction` | get | New code | رمز جديد | edit_table_v2.dart `_buildQrPanel` |
| `tableQrRegenerateTitle` | get | Replace this table's code? | استبدال رمز هذه الطاولة؟ | edit_table_v2.dart `_regenerateQr` |
| `tableQrRegenerateBody` | get | The code already printed for this table stops working at once. Guests can order again once you print the new code and put it on the table. | يتوقف الرمز المطبوع لهذه الطاولة عن العمل فوراً. يمكن للضيوف الطلب مجدداً بعد طباعة الرمز الجديد ووضعه على الطاولة. | edit_table_v2.dart `_regenerateQr` |
| `tableQrRegenerateConfirm` | get | Replace code | استبدال الرمز | edit_table_v2.dart `_regenerateQr` |
| `tableQrRegenerateFailed` | get | Could not make a new code | تعذّر إنشاء رمز جديد | edit_table_v2.dart `_regenerateQr` |
| `tableQrReady` | get | Code ready. Print it and put it on the table. | الرمز جاهز. اطبعه وضعه على الطاولة. | edit_table_v2.dart `_makeQr`, `_regenerateQr` |
| `tableQrDisableAction` | get | Turn code off | إيقاف الرمز | edit_table_v2.dart `_buildQrPanel` |
| `tableQrDisableTitle` | get | Turn this table's code off? | إيقاف رمز هذه الطاولة؟ | edit_table_v2.dart `_setQrEnabled` |
| `tableQrDisableBody` | get | Guests who scan it cannot order at this table until you turn it back on. You can still order for this table from your own account. | لن يتمكن من يمسحه من الطلب على هذه الطاولة حتى تعيد تشغيله. ما زال بإمكانك الطلب لهذه الطاولة من حسابك. | edit_table_v2.dart `_setQrEnabled` |
| `tableQrDisableConfirm` | get | Turn off | إيقاف | edit_table_v2.dart `_setQrEnabled` |
| `tableQrEnableAction` | get | Turn code on | تشغيل الرمز | edit_table_v2.dart `_buildQrPanel` |
| `tableQrDisabledDone` | get | Code turned off | تم إيقاف الرمز | edit_table_v2.dart `_setQrEnabled` |
| `tableQrEnabledDone` | get | Code turned on | تم تشغيل الرمز | edit_table_v2.dart `_setQrEnabled` |
| `tableQrToggleFailed` | get | Could not change the code | تعذّر تغيير حالة الرمز | edit_table_v2.dart `_setQrEnabled` |
| `tableQrOffNote` | get | This code is off. Guests who scan it cannot order until you turn it back on. | هذا الرمز متوقف. لا يستطيع من يمسحه الطلب حتى تعيد تشغيله. | edit_table_v2.dart `_buildQrPanel` |
| `tableQrMissingNote` | get | This table has no code yet, so guests cannot order at it. | لا يوجد رمز لهذه الطاولة بعد، لذا لا يستطيع الضيوف الطلب عليها. | edit_table_v2.dart `build` |
| `tableQrMakeAction` | get | Make a code | إنشاء رمز | edit_table_v2.dart `build` |
| `tableQrPrepareFailed` | get | Could not prepare this table's code | تعذّر تجهيز رمز هذه الطاولة | edit_table_v2.dart `_prepareQr` |

- **Needs from other teams:** backend -> `supabase/migrations/20260915_pos_submit_order.sql`. The client calls the amended function with exactly eight named parameters: the seven documented plus `p_qr_token text DEFAULT NULL`, sent on every call (null from the owner). Six points to confirm:
  1. **Only the amended file is applied.** If the seven-parameter version were live, this call would get PGRST202 and silently take the direct path, which checks no token.
  2. **`invalid_table_token` arrives as an envelope** (status `stale`), not raised, so the client does not fall back.
  3. **The token compared is `tables.metadata.qr.token`**, the value `TableService.generateTableLink` puts in `qr=`.
  4. **The owner exemption uses `stores.owner_id`**, which is what `isCurrentUserStoreOwner` uses.
  5. **Deviation from backend's note.** Backend said "using `regenerateTableQr` / `disableTableQr`". Pos added `enableTableQr`, because re-enabling through `regenerateTableQr` would rotate the token and kill every printed code. It writes `metadata.qr.disabled = false` (a literal false) and leaves the token as it was.
  6. **`public_tables` columns.** Guests read `id, store_id, table_number, capacity, status, created_at, updated_at`. Confirm the view exposes exactly these, and that PostgREST answers PGRST205 while it is missing; 42P01 is handled too.

  platform -> `lib/core/deep_links/application/deep_link_parser.dart` and `link_router_provider.dart`: a `/table/<id>` app link parses no `qr` into `TableDeepLink`, and the link router sends it to the menu without one. Low reach (nothing produces such a link), but if one is ever issued it needs `qr` carried like the `/cloudehub/menu` case.
- **Needs from the CTO:**
  - **Apply the migrations:** backend's amended `20260915_pos_submit_order.sql`, after all seven `20260914_*` files, and **only after this pos release is deployed**. Before it, the live client reads `tables` as a guest and sends no `p_qr_token`.
  - **Decide on price drift:** a price changed between adding an item and sending the order (backend Planned 1).
  - **Check the tables before applying:** run backend's read-only count of tables with no token or a disabled one. Each such table refuses every guest order. The owner fixes it by opening the table in the editor, which mints a token, or with "Make a code" or "Turn code on", then reprinting if the link changed. A code printed before a regeneration is dead by design.
- **Files touched:** `lib/systems/servicescoffee_shop_service.dart`, `lib/systems/In_store_cart.dart`, `lib/systems/menue_screens.dart`, `lib/systems/providers.dart`, `lib/systems/in_store_order_page.dart`, `lib/systems/servicestable_service.dart`, `lib/systems/providerstable_providers.dart`, `lib/systems/table_page_v2.dart`, `lib/systems/edit_table_v2.dart`, `docs/engineering/teams/pos.md`, `docs/engineering/reports/pos.md`
- **Verified:**
  - `bash tool/team_verify.sh --team pos` on the nine Dart files above:
    - `ok every file is pos's`; `ok 9 Dart file(s) parse`; `ok invisible characters: 9/9 files add none`
    - 31 `FAIL missing string getter` lines, exactly the 31 getters in the table above (13 `pos*`, 18 `tableQr*`)
    - `ok strings: 232 uses checked against 1517 AppLocalizations members, 31 missing`; `ok l10n: app_localizations.dart unchanged from HEAD`; `ok 469 total`; overall `FAIL` (strings only).
  - `dart run` on a standalone copy of `posSubmitItemsPayload`, `posSubmitOrderIdFromResponse`, `PosOrderRejected` and the `posResolveQrToken` / `posRememberQrToken` / `posForgetQrToken` map logic: 32/32 pass, `ALL PASS`. The checks covered:
    - quantity serialises as a JSON integer, no price or name is sent, no line is dropped, and empty customisations become null
    - success returns `data.id`; `invalid_item.index` and `product_unavailable.product_id` survive; a string `"true"` counts as a refusal
    - malformed responses throw `StateError`
    - a link token beats a remembered one, round 2 reuses it, and another table never gets it
    - after `invalid_table_token` the same token in the URL no longer resolves, reopening that link does not revive it, a freshly scanned code is used, and forgetting without a token removes the entry
  - `dart run` on a standalone copy of `ensureTableQr`'s decisions and `_tableLink`: 13/13 pass, `ALL PASS`. The checks covered:
    - a healthy table is not written
    - a missing token is minted with version 0 and a literal `disabled: false`, with `metadata` and `qr_code` in one update
    - a blank token on a disabled table bumps the version and stays disabled, and other metadata is kept
    - a stale, blank or unparseable link has only `qr_code` rewritten
    - the returned link carries the store, table and token
- **Not verified:**
  - Nothing ran against a database: the RPC call, the PGRST202 fallback, the owner lookup, and `invalid_table_token` against backend's amended function.
  - `flutter analyze` (types and imports).
  - The notice and snackbars on screen, and a signed-in guest or till round.
  - The PGRST205 fallback and the `public_tables` read against a database.
  - `GoRouterState.of(context)` from `TablePageV2`'s redirect (after its await) and from the cart's `_linkQrToken`. Both are wrapped in try/catch, so a failure only loses the URL fallback.
  - The owner QR actions on screen, and the new panel row width at 320 px.
  - **Save spinner:** `EditTableFormNotifier.setQRCode` sets `isLoading: false`, so if `_prepareQr` (started from `initState`) finishes after the owner has pressed Save, it clears the Save button's spinner early. Only the spinner is affected; no write is.
  - **Possible analyze info:** `_prepareQr(widget.existingTable!.id);` in `initState` is an unawaited Future. If `unawaited_futures` is enabled, analyze shows one new info against the 62 baseline.

## 2026-09-15 — Notification chips show the table's number, not its uuid (STATUS §3)
- **Built:** none
- **Fixed:** the `/ManageTables` notification panel's chips read `'${l10n.tableLabel} ${n.tableNumber} ${n.customerName}'` where `n.tableNumber` was actually `order.tableId` — a `tables.id` uuid, sourced from `orders.metadata.table_id` via `_tableIdFromOrderRow` (`servicescoffee_shop_service.dart`) — so every chip printed the raw 36-character id (`pos/notification_panel.dart`, was `:135`). `_NotifItem`'s field is renamed `tableId` (still the raw id, for lookup) and the chip now resolves it against the floor's own `tablesProvider` (already loaded for this owner-only screen, the same one `table_management_grid.dart` and `wall_display.dart` use): `l10n.tableWithNumber(table_number)` when the id is found, else the neutral `l10n.tableLabel` ("Table") when it is not (table deleted, or the list has not loaded yet) — never the uuid. `tablesProvider` is watched before the two early returns (`isWall`, empty list), because it is `autoDispose` and a build that returns early does not register the watch; today that was masked by `tablePrioritiesProvider` (a sibling widget's subscription) keeping it alive, which the fix no longer depends on. `providers.dart`'s import gained `hide tablesProvider` (it carries its own dead, same-named family provider — the same clash `table_management_grid.dart` already works around) to reach the live one in `providerstable_providers.dart` unambiguously. Also trimmed the trailing space the label leaves when `customerName` is empty.
- **Found, not fixed (out of brief — STATUS §3 named only the chips):** the guest-facing "table number" on the menu, cart and order page has the same defect, one layer further back. `TableService.generateTableLink` puts `table.id` (a uuid) in the printed QR's `tableId=` query parameter (`servicestable_service.dart:269-290`), and the guest screens' shared `_posTableNumber` helper (three copies: `menue_screens.dart:955-967`, `In_store_cart.dart:1574`, `in_store_order_page.dart:1235`) only strips a `table_`-style prefix and turns hyphens into spaces — it does not look up `table_number` at all. Fed a real uuid, `l10n.tableWithNumber` would read something like "Table 3fa85f64 5717 4562 b3fc 2c963f66afa6". Not verified against a running app (reasoned from the code); filed as Known issue 23 in the map. Left alone because it needs a guest-side fix (guests read `public_tables`/`tableProvider`, not the owner-only `tables`/`tablesProvider` this brief's fix uses), it touches three files instead of one, and it is a new finding, not the assigned bug.
- **Planned:** `bug` — fix Known issue 23 (the guest-facing table number) in its own pass: resolve each of the three `_posTableNumber` call sites through `tableProvider`/`getPublicTable` (per-table, guest-readable) instead of string-mangling the id, or have `generateTableLink` carry `table_number` in the link so no lookup is needed at all.
- **Needs from the lead:** none. No strings needed — `tableLabel` and `tableWithNumber` both already exist in both language maps with getters.
- **Needs from other teams:** none.
- **Needs from the CTO:** none.
- **Files touched:** `lib/systems/pos/notification_panel.dart`, `docs/engineering/teams/pos.md`, `docs/engineering/reports/pos.md`
- **Verified:**
  - `bash tool/team_verify.sh --team pos lib/systems/pos/notification_panel.dart`, both before and after moving the `tablesProvider` watch above the early returns:
    - `ok every file is pos's`
    - `ok 1 Dart file(s) parse`
    - `ok invisible characters: 1/1 files add none`
    - `ok strings: 3 uses checked against 1605 AppLocalizations members, 0 missing`
    - `ok l10n: app_localizations.dart unchanged from HEAD`
    - `ok 465 total` (owners)
    - overall `PASS`
  - Traced `order.tableId`'s source by hand: `getActiveOrdersStream` -> `_orderFromRow` (`:1242`) -> `tableId: _tableIdFromOrderRow(row) ?? ''` (`:1245`) -> reads `orders.metadata.table_id`/`row['table_id']` (`:1400-1407`), confirming it is `tables.id`, not `table_number`.
  - Confirmed `tablesProvider` (`providerstable_providers.dart:14`, `getTablesStream()`) is already scoped to the current owner's stores and is the same provider `table_management_grid.dart` reads on this screen, so the chip adds no new query.
  - Confirmed the duplicate-`tablesProvider` clash by grep (`providers.dart:244`) and matched the fix to the `hide` clause `table_management_grid.dart:160` already uses.
- **Not verified:** no `flutter analyze` (this diff adds one import and a `hide` clause, which the gate's strings/parse checks do not cover — the lead's batch-end analyze should include this file), no app run, no visual check of the chip's rendered text or its RTL layout, and the Known-issue-23 finding was reasoned from the code, not reproduced on a device.

## 2026-09-15 — Guest-facing table number, Known issue 23 (lead-approved follow-up)
- **Built:** one shared helper, `lib/systems/pos/pos_table_number.dart`, replacing the three private `_posTableNumber` copies (menue_screens.dart, In_store_cart.dart, in_store_order_page.dart) that mangled the raw `tables.id` uuid instead of showing the real `table_number`:
  - `posTableNumbersProvider`: a session-wide `StateProvider<Map<String,String>>`, `tables.id` -> `table_number`, the same shape and pattern as `posTableQrTokensProvider`.
  - `posRememberTableNumber(ref, tableId, number)`: records a resolved number (no-op for a blank id/number or a value already recorded).
  - `posTableNumber(ref, tableId, {linkHint})`: the raw number, or `''` when the id is blank, the lookup has not resolved, or it found nothing. Resolution order: the session cache first (so a guest's second and third screen — cart, order page — pay no further read once the first screen resolved it), then `tableProvider` (`providerstable_providers.dart`, `getPublicTable`/`public_tables`), then, while that is loading or empty, the optional `linkHint`. `ref.listen` on `tableProvider(id)` fills the cache as soon as the lookup resolves, alongside the `ref.watch` that renders the current build — the same `ref.listen`-in-`build` pattern `notification_panel.dart` and the map's Rules section already establish as safe here (flutter_riverpod 2.6.1). Confirmed `public_tables` exposes `table_number` and is `SELECT` for anon and authenticated (`_publicTableColumns`, `servicestable_service.dart:28-29`; `20260915_pos_submit_order.sql`), so an anonymous guest on the menu resolves it exactly like a signed-in one on the cart or order page — no new database change needed.
  - `posTableLabel(ref, l10n, tableId, {linkHint})`: the ready-to-show text — `l10n.tableWithNumber(number)` once resolved, the neutral `l10n.tableLabel` ("Table") while the id is known but unresolved, `''` only when `tableId` itself is blank (so a caller that hides its whole table row on `''` keeps doing exactly that for an order with no table — unchanged from the old behaviour for that one case).
- **Fixed:** replaced every call site:
  - `menue_screens.dart` `_MenuTitle`: `l10n.tableWithNumber(_posTableNumber(tableId))` -> `posTableLabel(ref, l10n, tableId)`.
  - `In_store_cart.dart` `_CartTitle` and `_LocationCard`: same substitution, two sites.
  - `in_store_order_page.dart` `_OrderTitle` and `_HeroCard`: `final number = _posTableNumber(tableId); if (number.isNotEmpty) Text(l.tableWithNumber(number))` -> `final tableLabel = posTableLabel(ref, l, tableId); if (tableLabel.isNotEmpty) Text(tableLabel)`. This is a deliberate behaviour change from the old code: while the lookup is loading, the row now shows the neutral "Table" pill instead of being hidden (the old helper's string surgery on a uuid was in practice never empty, so the row was in effect always shown; hiding it now, even briefly, would have looked like a regression against the brief's "never a mangled uuid, show neutral" instruction).
  - `in_store_order_page.dart` `_OrderDetailsCard`'s numeric "table number" detail row: `_posTableNumber(tableId)` -> `posTableNumber(ref, tableId)`, keeping the existing hide-while-empty behaviour (not switched to the neutral label here, because this row is a numeric value next to a label that already reads "Table number" — showing the word "Table" as that value would read "Table number: Table"; the hero pill above it already carries the neutral fallback while this row is hidden).
  - Deleted the three `_posTableNumber` definitions, replaced with a one-line pointer comment to the shared file at each old location.
- **Deliberately not built:** the "fast path" `linkHint` — a `table_number` embedded in a freshly generated link — was left unplumbed. `generateTableLink`/`_tableLink` (pos-owned) could easily embed it, but carrying it onto the guest screens needs the three POS routes in `lib/helpers/router.dart` to accept and forward a new query parameter, the same way they do `qr` (see the 2026-09-15 QR-token entry above, "Needs from the lead"), and `router.dart` is a shared file this brief did not hand over. The lookup alone already satisfies every hard constraint (never a mangled uuid; neutral label while loading; one read per table, session-cached), so this is a pure latency nicety, not a correctness gap.
- **Planned:** `proposed` — add `tn=<table_number>` to `_tableLink` and thread it through `router.dart`'s three POS routes and `posTableLabel`'s `linkHint` parameter, so a freshly scanned code shows the number on the very first frame instead of "Table" while the lookup is in flight. Needs the lead for the router edit.
- **Needs from the lead:** none for this diff. The router edit above is optional and listed under Planned, not required.
- **Needs from other teams:** none.
- **Needs from the CTO:** none.
- **Files touched:** `lib/systems/pos/pos_table_number.dart` (new), `lib/systems/menue_screens.dart`, `lib/systems/In_store_cart.dart`, `lib/systems/in_store_order_page.dart`, `docs/engineering/teams/pos.md`, `docs/engineering/reports/pos.md`
- **Verified:**
  - `bash tool/team_verify.sh --team pos lib/systems/pos/pos_table_number.dart lib/systems/menue_screens.dart lib/systems/In_store_cart.dart lib/systems/in_store_order_page.dart` (the four files this entry touches):
    - `ok every file is pos's`
    - `ok 4 Dart file(s) parse`
    - `ok invisible characters: 4/4 files add none`
    - `ok strings: 123 uses checked against 1605 AppLocalizations members, 0 missing`
    - `ok l10n: app_localizations.dart unchanged from HEAD`
    - `ok 468 total` (owners; the new file lives under the `lib/systems/` glob pos already owns, so no `OWNERS` edit was needed)
    - overall `PASS`
  - `bash tool/team_verify.sh --team pos lib/systems/pos/notification_panel.dart lib/systems/pos/pos_table_number.dart lib/systems/menue_screens.dart lib/systems/In_store_cart.dart lib/systems/in_store_order_page.dart` (all five files this and the chip-fix entry above touch, run together): took over two minutes under load from the other teams editing in parallel this same batch (commerce, storefront, messaging, backend), long enough to twice exceed a 120 s tool timeout and run in the background — `ok every file is pos's`; `ok 5 Dart file(s) parse`; `ok invisible characters: 5/5 files add none`; `ok strings: 126 uses checked against 1605 AppLocalizations members, 0 missing`; `ok l10n: app_localizations.dart unchanged from HEAD`; `ok 468 total`; overall `PASS`.
  - Grepped for `_posTableNumber` across `lib/systems/` after the edit: zero remaining references (only this shared file's doc comment mentions the old name, in prose).
  - Confirmed `table_page_v2.dart`'s landing card (`_TableWelcome`) already used `table.tableNumber` from the resolved row directly, not string surgery — it was never part of this bug, so it was left untouched.
  - Confirmed by reading `servicestable_service.dart` that `_publicTableColumns` (used by both `public_tables` and the pre-migration `tables` fallback) includes `table_number`, and that `getPublicTable`'s only swallowed error is a missing relation (`_isMissingRelation`), so any other failure surfaces as `AsyncError` and `posTableNumber` correctly falls through to the neutral label rather than throwing.
  - Reasoned through the cache's build-safety by hand against this file's own rule ("`ref.listen` only in `build`") and `notification_panel.dart`'s existing use of the identical pattern (a dynamically-keyed family provider, listened every build, whose callback mutates a sibling `StateProvider`); no new provider-mutation-during-build risk was introduced.
- **Not verified:** no `flutter analyze` (three edited files plus one new file with new imports — the lead's batch-end analyze should cover all four), no app run on any of the three guest screens, no device check of the loading-to-resolved transition (neutral "Table" pill briefly, then the real number) or of the cache actually skipping a second read when navigating menu -> cart -> order page, no visual/RTL check, and the `public_tables` SELECT policy for anon/authenticated was confirmed by reading the migration and `servicestable_service.dart`'s comments, not by an anonymous request against a live database.

## 2026-09-17 — Till status writes go through `pos_set_order_status` (Wave B)
- **Built:** every café status change now calls backend's `pos_set_order_status` (`supabase/migrations/20260918_order_status_server_only.sql`, not applied).
  - `CoffeeShopService.updateOrderStatus` calls `rpc('pos_set_order_status', {p_order_id, p_status})`. It falls back to commerce's direct `OrderRepository.updateOrderStatus` only when the `rpc` call itself throws PGRST202/PGRST203/42883 (`_isMissingFunctionSignature`). The envelope is parsed outside that catch by the new pure `posSetOrderStatusFromResponse`, so a `success: false` throws `PosOrderStatusRejected(code, message)` and can never reach the fallback. A non-envelope is a `StateError`, and warnings (the same-status replay) are only logged.
  - On success the table logic runs as before, keyed on the stored `data.status` (the requested status on the fallback). A refusal throws before `_upsertTableOrder` and `_updateTable`.
  - `CoffeeShopService.clearTable` tries every open order on its own. It frees the table (`_updateTable available`) only when all of them closed; otherwise it throws `PosOrderStatusBatchFailed(succeeded, total, firstError)`.
  - `posOrderStatusErrorMessage(l10n, error, {fallback})` (public, `lib/systems/pos/wall_display.dart`, also used by the grid): `order_finalized` -> `posStatusErrorClosed`; `store_only` and `unauthorized` -> `posStatusErrorStoreOnly`; `invalid_status`, `order_missing`, `not_cafe_order`, the internal failure, transport errors and unknown codes -> the screen's existing failure string. The first three cannot come from these buttons, so they get no copy of their own.
  - Wall display: `_updateAllOrdersStatus` (mark all ready/preparing, and Clear via `_clearAllOrders`) tries each order and always invalidates `allActiveOrdersProvider` and `tablePrioritiesProvider` while mounted. It then shows `posWallMarked` when all moved, `posWallMarkedPartial` (red) when some did, or the mapped reason when none did. `_updateOrderStatus` (long-press sheet) shows the mapped reason and no "marked" snackbar.
  - Floor grid: `_updateOrderStatus` shows the mapped reason. A throw skips the invalidations, the "marked"/"completed" snackbar, the last-order table release and the dialog pop. `_clearTable` shows the mapped reason, or `posFloorClearPartial` when some orders closed (and then refreshes the three feeds). It does not jump to History.
  - The file headers of both screens that claimed "preserved verbatim" for these paths now say what changed.
- **Fixed:** once the migration is applied, a refused or guarded status change used to look like a success. The direct PATCH returns 204 while the trigger keeps the old status, so the till showed "marked", closed `table_orders` and freed the table while the order stayed open. The cause was a direct UPDATE with no row check and no server verdict (Known issue 16). The till now asks the server and acts only on its answer.
- **Planned:**
  - The café-cart `table_cart_items` design is with the CTO (**proposed — needs CTO approval**, not built).
  - Rule 11: the dead files this map lists (`pos/pos_dashboard.dart`, `pos/kitchen_order_slip.dart`, `table_card.dart`, and the four Firestore models under `lib/Models/`) were not deleted in this batch. The brief was scoped to the status write, and the deletion needs OWNERS edits. Proposed as a separate pos task.
- **Needs from the lead:**
  | getter | kind | en | ar | used at |
  |---|---|---|---|---|
  | `posStatusErrorClosed` | get | This order is already closed, so its status can't change. | هذا الطلب مغلق بالفعل، فلا يمكن تغيير حالته. | lib/systems/pos/wall_display.dart `posOrderStatusErrorMessage` |
  | `posStatusErrorStoreOnly` | get | Only the store's account can change this order's status. Sign in with it and try again. | لا يغيّر حالة هذا الطلب إلا حساب المتجر. سجّل الدخول به وحاول مرة أخرى. | lib/systems/pos/wall_display.dart `posOrderStatusErrorMessage` |
  | `posWallMarkedPartial` | (done, total, status, reason) | {done} of {total} orders marked {status}. {reason} | تم تعليم {done} من {total} طلبات {status}. {reason} | lib/systems/pos/wall_display.dart `_updateAllOrdersStatus` |
  | `posFloorClearPartial` | (done, total, reason) | {done} of {total} orders completed; the table is still open. {reason} | اكتمل {done} من {total} طلبات، والطاولة ما زالت مشغولة. {reason} | lib/systems/table_management_grid.dart `_clearTable` |
- **Needs from other teams:**
  - commerce -> `order_repository.dart`: nothing is required. Its direct `updateOrderStatus` stays as pos's fallback, and it still reports success on 0 rows. After the migration, `_setOrderStatusDirectly` (the fallback of `setOrderStatus`) would report success with the status unchanged (backend's header §4), so commerce may want to treat that as a failure.
  - backend -> none (the contract was implemented as written).
- **Needs from the CTO:** apply `supabase/migrations/20260918_order_status_server_only.sql` only after the release carrying this change is deployed. Then run its signed-in tests b–e at the till.
- **Files touched:**
  - `lib/systems/servicescoffee_shop_service.dart` (`updateOrderStatus`, `clearTable`, new `PosOrderStatusRejected`, `PosOrderStatusBatchFailed`, `posSetOrderStatusFromResponse`)
  - `lib/systems/pos/wall_display.dart` (new `posOrderStatusErrorMessage`, `_updateAllOrdersStatus`, `_updateOrderStatus`, header)
  - `lib/systems/table_management_grid.dart` (`_updateOrderStatus`, `_clearTable`, import, header)
  - `docs/engineering/teams/pos.md`
  - `docs/engineering/reports/pos.md`
  - `createOrder`, `_mergeOrderLines`, the this-table guard and the wall display's store fallback are untouched.
- **Verified:**
  - `bash tool/team_verify.sh --team pos lib/systems/servicescoffee_shop_service.dart lib/systems/pos/wall_display.dart lib/systems/table_management_grid.dart`:
    - `ok    every file is pos's`
    - `ok    3 Dart file(s) parse`
    - `ok    invisible characters: 3/3 files add none`
    - FAIL  missing string getter posFloorClearPartial, used at lib/systems/table_management_grid.dart:2006
    - FAIL  missing string getter posStatusErrorClosed, used at lib/systems/pos/wall_display.dart:155
    - FAIL  missing string getter posStatusErrorStoreOnly, used at lib/systems/pos/wall_display.dart:158
    - FAIL  missing string getter posWallMarkedPartial, used at lib/systems/pos/wall_display.dart:489
    - `ok    strings: 142 uses checked against 1608 AppLocalizations members, 4 missing`
    - `ok    l10n: app_localizations.dart unchanged from HEAD`
    - `ok    399  total`
    - The four FAILs are exactly the strings requested above. (`not_cafe_order` is unreachable from the board: `allActiveOrdersProvider` reads `getActiveOrdersStream`, which keeps only `_isInStoreRow` orders. The grid reads per table. The `else` branch of `_clearTable` for `success == false` was already unreachable and is left in place.)
  - `posSetOrderStatusFromResponse`, `PosOrderStatusRejected` and `PosOrderStatusBatchFailed` were copied to a temp directory and run with `dart run`. All 7 assertions passed: a success returns the lower-cased `data.status`; a replay with a warning succeeds; a success without data returns null; a refusal throws with its code; a refusal with no error object throws `unknown_error`; a non-envelope throws `StateError`; the batch exception carries its counts.
- **Not verified:**
  - No `flutter analyze` (new `show` imports and a new public top-level function; the lead's batch analyze covers it).
  - No run against a database, with or without the migration: the RPC path, the PGRST202 fallback, the refusal snackbars and the partial messages have not been seen.
  - No visual or RTL check of the longer partial snackbars on the dark board or the floor.
  - With the RPC, `table_orders` is written twice per change (server mirror plus the unchanged client `_upsertTableOrder`). This is the same values and harmless, but not observed.

## 2026-09-17 — Dead-file proof for the lead's clean-up (no deletions)
- **Built:** none
- **Fixed:** none. This was an audit: seven candidates were checked, all seven are dead, and nothing was deleted.
- **Planned:** none. The lead deletes them in one commit.
- **Findings:**
  - (a) How the check was done: a Node script read every `import`/`export`/`part` directive in the 352 Dart files under lib/, test/, tool/, tools/ and web/ (and a text grep of supabase/). It covered relative URIs, `package:myagoraz/` URIs and conditional `if (...)` URIs, with comments stripped. It resolved each URI to a path and compared paths case-insensitively. As a control, the live `lib/systems/models.dart` resolved to 13 importers and `table_models.dart` to 11. I also grepped class names, basenames and non-Dart files (web/, android/app/src, pubspec, firebase.json, tool/): the only hits outside the set are comments in the header of `table_management_grid.dart` (about lines 89-94, 798 and 1471). `router.dart` has no reference to any of them.

    | Candidate | Importers (resolved path) | Verdict | OWNERS owner |
    |---|---|---|---|
    | `lib/systems/pos/pos_dashboard.dart` | none | dead | pos (directory row `lib/systems/`) |
    | `lib/systems/pos/kitchen_order_slip.dart` | none | dead | pos (directory row `lib/systems/`) |
    | `lib/systems/table_card.dart` | none | dead | pos (directory row `lib/systems/`) |
    | `lib/Models/menu_item_model.dart` | none | dead | pos (own row) |
    | `lib/Models/table_model.dart` | none | dead | pos (own row) |
    | `lib/Models/table_order_model.dart` | none | dead | pos (own row) |
    | `lib/Models/cart_item_model.dart` | `lib/Models/table_order_model.dart` (`import 'cart_item_model.dart'`), which is itself dead | dead once deleted together with `table_order_model.dart` | pos (own row) |
  - (b) OWNERS rows to remove: exactly these four lines. The three `lib/systems/` files have no rows of their own, because the `lib/systems/` pos directory row covers them, so that row stays.
    - `lib/Models/cart_item_model.dart                            pos`
    - `lib/Models/menu_item_model.dart                            pos`
    - `lib/Models/table_model.dart                                pos`
    - `lib/Models/table_order_model.dart                          pos`
  - (c) No getter or other symbol is used only by these files.
    - `table_card.dart` uses 12 getters: `available`, `capacity`, `location`, `moreOptions`, `notes`, `occupied`, `orderStatus`, `outOfOrder`, `reserved`, `seatsLabel`, `tableNumberLabel` and `tableWithNumber`. Each one is still used outside the set. The one with the fewest other uses is `seatsLabel`, whose only remaining use is in `table_page_v2.dart`.
    - `pos_dashboard.dart` and `kitchen_order_slip.dart` use no `AppLocalizations`.
    - Other symbols they use (`TimerBadge`, `tableStatsProvider`, `tablePrioritiesProvider`, `PriorityLevel`/`TablePriority`, `Order`) all stay live (wall display and floor).
    - Their own classes have no users outside the set. Some names are shared with live code but not linked to it: `CustomizationOption` is also declared in the live `lib/systems/models.dart`, and `OrderItem`/`OrderStatus` are declared in `table_order_model.dart`.
  - (d) No package becomes unused. The four models are the only dead files that import `cloud_firestore`, and it is still imported by `lib/systems/models.dart`, `lib/helpers/router.dart`, `lib/core/providers/firebase_providers.dart`, `lib/helpers/error_mapper.dart`, `lib/helpers/firestore_utils.dart`, `lib/Models/review.dart`, `lib/services/video_prefetch_service.dart`, `lib/ui/store/products/product_view.dart` and `test/models/notification_model_test.dart`. The other imports are `flutter` and `flutter_riverpod`.
- **Needs from the lead:**
  - Delete the seven files and the four OWNERS rows above in one commit, then run `bash tool/check_team_ownership.sh`.
  - Optional: the lead could also trim the comment in the header of `table_management_grid.dart` that mentions `table_card.dart`. That file is pos's, so we can do it in our next pass instead.
- **Needs from other teams:** commerce -> `docs/engineering/teams/commerce.md`: once the files are gone, drop the contract row that says pos depends on `ItemCustomization` (`table_order_model.dart:3`), and the "Lost to pos: `cart_item_model.dart`" note.
- **Needs from the CTO:** none
- **Files touched:**
  - `docs/engineering/teams/pos.md` (Dead code section: the proof, the OWNERS note and the orphan check; line-3 stamp)
  - `docs/engineering/reports/pos.md`
- **Verified:**
  - The path-resolution script and grep described in (a); `tools/verify_orders_data.dart` included after a second pass.
  - `bash tool/team_verify.sh --team pos docs/engineering/teams/pos.md docs/engineering/reports/pos.md`: `ok    every file is pos's` / `ok    no Dart files` / `ok    invisible characters: 2/2 files add none` / `ok    strings: 0 uses checked against 1617 AppLocalizations members, 0 missing` / `ok    l10n: app_localizations.dart unchanged from HEAD` / `ok    400  total` / `PASS`
- **Not verified:** reflection or `dart:mirrors` lookups (none are used in a Flutter web app). Anything outside the repo that imports these files (there is no other package in the workspace).

## 2026-09-20 — Café suite Phase 1a: the floor plan and the table detail panel

Filed by the team lead: the pos agent stalled mid-task, after the code was written but
before it verified or reported anything. Everything below was checked by the lead.

- **Built:** seven files under `lib/systems/cafe/` (~4,900 lines) plus a new shell.
  - `cafe_reads.dart`, `cafe_floor_core.dart`, `cafe_floor_providers.dart`: the floor read
    model, the five table states, zone bands, and the error-code tests that decide whether
    rounds, zones or `late_minutes` are available at all.
  - `cafe_floor_parts.dart`: the shared parts — tile, status stripe, badges, state words,
    the metrics strip, the late banner.
  - `cafe_floor_tablet.dart` (#floor-tablet) and `cafe_floor_phone.dart` (#floor-phone).
  - `cafe_table_detail.dart` (#table-detail): the 460-wide panel, rounds with a timestamp
    each, the Earlier today strip, Total due, and the table's QR card.
  - `table_management_grid.dart` went from 2,869 lines to a 139-line shell that picks wall /
    tablet / phone and owns no composition of its own.
- **Strings:** 58 keys added by the lead in both languages, including the plural
  `cafeWaitingMinutes` with the Arabic dual and few/many forms. Late is always a count of
  minutes that passed, never an estimate (spec §8).
- **Unmigrated database:** no Phase 0 migration is applied, so each surface falls back — a
  tab shows as one round while `cafe_rounds` is missing, one unzoned band while
  `tables.zone` is missing, and **no late state at all** while `stores.late_minutes` cannot
  be read, because §4 forbids a hard-coded threshold.
- **Verified (lead):** `bash tool/team_verify.sh --team pos` on all nine files — 9 parse,
  142 string uses with 0 missing, l10n parity unchanged, owners 399, PASS. One full
  `flutter analyze lib/`: 52 unique infos, 0 errors, 0 warnings, nothing new against the
  previous clean run.
- **Not verified:** nothing was rendered or run — no device, no tablet, no signed-in till.
  The agent stalled before saying what it knew to be incomplete, so treat every surface as
  unproven until someone opens it. Watch in particular: the zone bands at a raised system
  text size, the Arabic mirroring of the 5 px stripe and the badge dot, and the actions
  with no server path yet (Move tab, Split, Slip are disabled with a reason, as briefed).
- **Next:** the till (1b) and the bar slip finish Phase 1.

## 2026-09-20 — Café suite Phase 1b: the till (#till-b) and the bar slip (#slip)

- **Built:** four new files under `lib/systems/cafe/`, plus two anchored edits to Phase 1a's
  own files. Phase 1 is now complete: floor · table detail · till · slip.
  - `cafe_till_core.dart` — pure Dart, no Flutter, so it can be `dart run` here: `CafePunch`,
    `cafePunchKey` (product + sorted `k=v` customisations — the same line key
    `_orderMergeKey` and `pos_submit_order` use, minus the unit price, because one product on
    one round carries one menu price), `cafeMergePunch`, `cafeSetPunchQuantity`,
    `cafeTillTabsByWait` (late first, then longest wait), `cafeServedRounds`, `cafeSlipRound`.
  - `cafe_till_providers.dart` — `cafeTillModeProvider`, `cafeTillTargetProvider`,
    `cafeTillCategoryProvider`, and `cafeTillRoundProvider`, the round being assembled, held
    **per table, in memory only**.
  - `cafe_till.dart` — **1b only, no toggle, 1a not built**. The rail's five fast jobs, a
    296 px open-tab column sorted by wait with the late tab on `c-alarm`, and the menu grid
    with the round assembling in a 13 px strip above it. Punching adds to the round; "Send to
    the bar" creates it through `CoffeeShopService.createOrder`.
  - `cafe_slip.dart` — the 302 px slip: shop name, then **"BAR SLIP — NOT A RECEIPT"**
    directly under it, the table number at 700 44/1, round · zone · time, the server, lines
    with their modifiers indented, the kitchen note **boxed in a 1.5 px rule**, and a footer
    with what is already served, the running tab and **"pay at the counter"**.
  - `cafe_table_detail.dart` — "Slip" was disabled with a reason; it now opens the slip for
    the tab, and each round block gained its own "Slip" for a reprint of that round.
  - `table_management_grid.dart` — the shell gained the till: an app-bar toggle (shown only
    at `AgoraTokens.isWeb`, so a phone cannot flip into a 1194 px surface) and a branch
    inside the existing `LayoutBuilder`. **No route was added**: the floor, the till and the
    wall are one counter screen in three modes, the precedent `wallDisplayModeProvider` set,
    and a route would have meant `router.dart`, which is the lead's.
- **Fixed:** "Slip" in the table detail was one of three controls drawn disabled because no
  surface existed behind it. Two remain (Move tab, Split); Slip is live.
- **Money, twice over.** The till is the second caller of the one method that writes money
  for a table, and it changes nothing inside it: same envelope, same error vocabulary, same
  idempotency key kept across a transport failure and dropped on a `PosOrderRejected`, same
  rule that a refusal never falls back. `p_qr_token` is null — the owner at the counter is
  exempt and the token must never be read out of the `tables` row. **The client sends no
  prices**: the strip's figure is the menu price, labelled provisional
  (`cafeTillProvisionalTotal`), and every recorded figure on the screen and on the slip comes
  from `orders.total_price` / the recorded round. The slip re-reads the tab instead of
  printing what was punched, which is what makes a reprint safe across a menu price change
  (spec §6.1, "price frozen at send").
- **Unmigrated database.** Phase 0's `20260920_*` migrations are not applied, so the till and
  the slip run on what exists today: `createOrder` returns only the order id, and the slip
  reads `data.round_id` / `round_number` / `round_source` / `round_sent_at` **indirectly** —
  it re-reads the tab through `cafeTableTabProvider`, which reads `cafe_rounds` when that
  table is there and answers `unavailable` (PGRST205 / 42P01) when it is not. With no round
  data the slip prints the tab as one round and **says so** (`cafeRoundsNotOnBody`) rather
  than inventing a round number; the footer then says the served rounds are unknown instead
  of "nothing served yet". No new RPC, no change to `createOrder`'s signature.
- **Finding, and a map correction (known issue 8).** "Every send rewrites `orders.user_id` to
  the sender" is **direct-path only**. `20260915_pos_submit_order.sql`, which is applied,
  sets `v_order_user := v_existing.user_id` when a round attaches and its `UPDATE
  public.orders` never touches `user_id` (`:737-778`); v2 does the same (`:729-786`). So a
  till adding a round to a guest's QR-opened tab does **not** take the tab away from the
  guest on a migrated database. The rewrite survives only in `_createOrderDirect`. The map's
  row now says this; it mattered because the till makes that case routine.
- **Interpretation flagged for design.** §5C says both tills share "the same rail and the
  same five fast jobs" but never lists the five. Built as **Floor · Till · Wall · Menu ·
  Trade**: it extends the four already shipped on `CafePhoneTabBar` (Floor · Till · Slips ·
  Trade) with the wall that exists, and every one is a surface in §1's inventory. Menu and
  Trade are disabled with their reason. Design confirms the membership.
- **Planned:**
  - Phase 2 — the wall display rebuilt to two columns, and the menu manager + item panel.
    The item panel is what finally gives the till size / milk / add-on options with a
    price-on-top; until then the till punches plain, because
    `CoffeeShopService._toMenuItem` never populates `MenuItem.customizations` and the only
    option lists in this app are two hard-coded ones on the guest sheet that carry no price.
  - Wire the phone tab bar's "Till" once there is a phone posture for it. It is still
    disabled with its reason: the till is drawn at 1194 × 834.
- **Needs from the lead:**
  - **19 strings.** The gate's missing list and this table are the same 19 getters.

    | getter | kind | en | ar | used at |
    |---|---|---|---|---|
    | `cafeTillSendToBar` | get | Send to the bar | أرسل إلى البار | cafe_till.dart `_RoundStrip` |
    | `cafeTillRoundEmpty` | get | Punch an item to start the round. | اضغط على صنف لبدء الجولة. | cafe_till.dart `_RoundStrip` (disabled reason) |
    | `cafeTillPickTab` | get | Choose a tab | اختر فاتورة | cafe_till.dart `_RoundStrip` |
    | `cafeTillPickTabBody` | get | Choose an open tab, or open one on a free table. | اختر فاتورة مفتوحة، أو افتح واحدة على طاولة خالية. | cafe_till.dart `_RoundStrip`, `_PunchTile` |
    | `cafeTillNoOpenTabs` | get | No tabs are open. | لا توجد فواتير مفتوحة. | cafe_till.dart `_TabColumn` |
    | `cafeTillPendingUnits` | `(count)` | Not sent: {count} | لم تُرسل: {count} | cafe_till.dart `_TabCard` |
    | `cafeTillProvisionalTotal` | get | Menu prices — the bar prices the round | أسعار القائمة — البار يسعّر الجولة | cafe_till.dart `_RoundStrip` |
    | `cafeTillClearRound` | get | Clear the round | امسح الجولة | cafe_till.dart `_RoundStrip` |
    | `cafeTillSent` | get | Sent to the bar. | أُرسلت إلى البار. | cafe_till.dart `_send` |
    | `cafeTillNavMenu` | get | Menu | القائمة | cafe_till.dart `_Rail` |
    | `cafeSlipNotAReceipt` | get | BAR SLIP — NOT A RECEIPT | قسيمة البار — ليست فاتورة | cafe_slip.dart `CafeSlip` |
    | `cafeSlipPayAtCounter` | get | pay at the counter | الدفع عند الكاشير | cafe_slip.dart `CafeSlip` |
    | `cafeSlipServer` | get | Server | عضو الخدمة | cafe_slip.dart `CafeSlip` |
    | `cafeSlipKitchenNote` | get | NOTE | ملاحظة | cafe_slip.dart `CafeSlip` (the boxed line) |
    | `cafeSlipRunningTab` | get | Running tab | إجمالي الفاتورة حتى الآن | cafe_slip.dart `CafeSlip` |
    | `cafeSlipAlreadyServed` | `(rounds)` | Already served: {rounds} | قُدّم بالفعل: {rounds} | cafe_slip.dart `CafeSlip` |
    | `cafeSlipNothingServedYet` | get | Nothing served yet. | لم يُقدَّم شيء بعد. | cafe_slip.dart `CafeSlip` |
    | `cafeSlipServedUnknown` | get | What has been served is not recorded yet. | ما تم تقديمه غير مسجَّل بعد. | cafe_slip.dart `CafeSlip` (no round data) |
    | `cafeSlipPrintUnavailable` | get | No printer is connected to this app. Show this slip at the bar. | لا توجد طابعة متصلة بالتطبيق. اعرض هذه القسيمة على البار. | cafe_slip.dart `CafeSlipSheet` (disabled reason) |

    Two notes on the wording. `cafeSlipNotAReceipt` is §8 verbatim in English, **em dash
    included**; the Arabic deliberately says قسيمة rather than إيصال, because the existing
    `cafeSlip` is already "إيصال البار" and a line denying it is a receipt should not use
    the word for one. `cafeTillPendingUnits` and `cafeSlipAlreadyServed` are phrased as
    `label: {value}` so neither needs an Arabic plural.
  - **A monospace face, or a ruling that the generic is enough.** §3.2 asks for the slip in
    `ui-monospace`; `pubspec.yaml` is platform's, so this build uses the platform generic
    (`cafeSlipMono`, fallbacks `Courier New` → `Roboto Mono` → `monospace`) for the numeric
    COLUMNS only, and leaves prose on `ref.localizedStyle` so Arabic keeps Alexandria. If it
    renders wrong, the fix is a bundled face from platform, in one named place.
- **Needs from other teams:**
  - **platform → `pubspec.yaml`:** bundle a monospace family for the slip, if the lead rules
    the generic is not enough (above).
  - **backend → Phase 0:** nothing new. The till and the slip already read `round_id`,
    `round_number`, `round_source` and `round_sent_at` through `cafe_rounds` when
    `20260920_cafe_rounds.sql` and `20260920_pos_submit_order_rounds.sql` are applied, and
    degrade without them.
- **Needs from the CTO:** apply Phase 0's `20260920_*` migrations when they are ready. Until
  then the till works but every tab is one round, so the slip cannot print a round number,
  "Mark served" stays disabled, and no table can turn red on a second round.
- **Files touched:**
  - `lib/systems/cafe/cafe_till_core.dart` (new)
  - `lib/systems/cafe/cafe_till_providers.dart` (new)
  - `lib/systems/cafe/cafe_till.dart` (new)
  - `lib/systems/cafe/cafe_slip.dart` (new)
  - `lib/systems/cafe/cafe_table_detail.dart` (the Slip action, and a per-round Slip)
  - `lib/systems/table_management_grid.dart` (the till mode: header note, import, app-bar
    toggle, width branch)
  - `docs/engineering/teams/pos.md`
  - `docs/engineering/reports/pos.md`
- **Verified:**
  - `bash tool/team_verify.sh --team pos <the six Dart files>`:
    `ok    every file is pos's` / `ok    6 Dart file(s) parse` /
    `ok    invisible characters: 6/6 files add none` /
    `ok    strings: 150 uses checked against 1680 AppLocalizations members, 19 missing` /
    `ok    l10n: app_localizations.dart unchanged from HEAD` / `ok    410  total` / `FAIL`.
    The 19 FAIL lines are exactly the 19 getters requested above, and nothing else fails.
  - `cafe_till_core.dart` copied to a temp directory with `cafe_floor_core.dart` and run
    under `dart run` with a driver: **17 of 17 PASS.** Same product and same options merge
    into one line; the same product with different options does not; the key is independent
    of option order and reads `p1|milk=Oat;size=Large`; a different product does not merge;
    the provisional total and unit count are right; a stepper at 0 removes the line; the tab
    order puts the late tab first, then the longest wait; with `lateMinutes` null nothing is
    late and the order is pure wait; a fully served tab waits from `openedAt`; the slip picks
    the newest round by default, a named round when asked, and null for a tab with none.
  - By construction, not by rendering: the client sends no prices (`posSubmitItemsPayload`
    carries product id, quantity and customisations only) and the slip's figures all come
    from the recorded tab.
  - **The till's category chips match their items.** Read rather than assumed:
    `getCategoriesStream` → `_resolveCategoryNames` builds every `MenuCategory.id` out of
    `item.categoryId.trim()` (and `_menuCategoryNameForProduct` never returns an empty
    string, so the `productType0..3` fallback branch is unreachable while any item exists).
    The till compares trimmed and case-folded, the same way
    `getMenuItemsByCategoryStream` does, so a chip cannot yield an empty grid — which is
    what would have happened silently had the two fields come from different columns.
- **Not verified:**
  - **The slip's "Running tab" can be one emission behind.** It is `tab.recordedTotal`, which
    comes from `getTableOrdersStream` → `OrderRepository.observeStoreOrders`, not from a
    fresh read of the order; the rounds beside it ARE re-queried per emission. If that stream
    replays a cached row after the send, the rounds would be current while the total is one
    round old — on paper, at the counter. Worth a real send at `/release-gate`.
  - Nothing was rendered. In particular — the 84 + 296 + grid row at exactly
  900 px (the strip is a `Wrap` and the tab column is clamped to 45 % of the pane precisely
  because a `Row` of non-flex children there is the overflow analyze cannot see, but that is
  reasoning, not a screenshot); the slip's monospace on web and on Android, and how Arabic
  prose sits beside it; the punch grid at a raised system text size; the Arabic mirroring of
  the rail and the tab column; and a real signed-in send from a real counter — no send was
  executed against any database.

## 2026-09-20 — Café suite Phase 2: the menu manager (spec §5F)

- **Built:** the café menu manager, `lib/systems/cafe/cafe_menu_manager.dart` (new,
  1194 × 834, anchor #menu-manager). One list feeding the till and the QR menu, built
  around marking something off:
  - **The off-strip**, minimum 50 px (§10), on `palette.fill`, naming every item that is
    off right now **verbatim**, with "Put them all back" (§8, word for word). When nothing
    is off it says so instead of drawing an empty band.
  - **One tap, no editor, no save button** (§5F). The row's On/Off control is drawn
    150 × 34 and sits inside a 44 px hit area (§9): the pill is centred in a 44 px row and
    two full-height transparent halves take the taps, so the visual box is unchanged. Each
    half is its own `Semantics` with `selected`, because the selection is drawn in colour
    and weight only.
  - **An off row** takes the fill colour, a `remove_shopping_cart` thumb and
    "Off since 11:04 · beans ran out". Where no reason has been given the row carries
    "Say why", which writes `off_reason` and nothing else — the reason is the owner's own
    words and there is nowhere else on this screen to put them.
  - **A filter row capped at four groups** (`CafeZoneChip`, reused from the phone floor),
    with "Rename one to free a slot" (§8, verbatim) shown as a statement when all four
    `productType` slots are named. No "new group" anywhere, and no rename here: the names
    live on merchant's store form.
  - **No fulfilment control** (§5F), no price, no stock stepper, no options: that is
    #menu-item, which this task deliberately did not build.
  - Its own data layer in the same file: `CafeMenuItem`, `CafeMenuList`, `CafeMenuReads`
    (`load`, `setAvailability`, `setOffReason`), `CafeMenuWriteRefused`,
    `cafeMenuReadsProvider`, `cafeMenuProvider`, `cafeMenuGroupFilterProvider`.
  - **Reachable from the till rail's "Menu" job** (`cafe/cafe_till.dart` `_Rail`), which was
    disabled. A pushed `MaterialPageRoute` re-wrapped in `CafeSurface`, not a fourth shell
    mode: the floor, the till and the wall replace each other, while the menu is somewhere
    the counter goes and comes back from — and a push gets "back" right in both languages
    for free. No route was needed, so no shared file was touched.
  - **Both sides of the migration.** `20260920_cafe_item_options.sql` is not applied, so the
    read asks for `off_since, off_reason, group_index` and, on 42703/PGRST204, re-reads the
    base columns: the off row then shows its name and nothing else (no invented "Off since"),
    groups fall back to `products.category` matched case-folded against the store's four
    `productType` slots — exactly what the migration's own backfill does — and the strip says
    reasons are not recorded yet. A write that would send `off_reason` drops it and retries
    once on the same codes.
  - **Every write is confirmed.** `UPDATE ... RETURNING` (`.select()` on the update): no rows
    back means refused (RLS, or a row that is only in a mirror), which raises instead of
    reporting success — the pos map's own "RLS fails silently two ways" trap. The returned
    `is_available` is also how the trigger's refusal to put a zero-stock item back is seen.
  - Writes go to `products`, never to `in_store_products`: the mirror is written by
    `sync_product_mirror_from_products` (20260321), which already carries `is_available`, and
    a write aimed at a row that exists only in the copy would match zero rows.
- **Fixed:** the tap now actually removes the item from the till grid and the QR menu
  (spec §12.4). `CoffeeShopService._visibleProducts` filtered on `is_active` alone, so
  `is_available` — the café's one flag, present since the initial schema and mirrored since
  20260321 — was read by nobody on the café path, and the switch would have been a lie until
  the migration landed. It now filters `isActive && isAvailable`, read as "not false"
  (`ProductModel.fromMap` defaults a null to true, so a store whose rows predate the column
  keeps its whole menu). `is_active` stays the catalogue's listing flag and is not what the
  switch writes; an inactive item is not listed in the manager at all. Nothing in
  `createOrder` was touched: the merge, the this-table-and-still-open guard and the wall
  display's owner-store fallback are exactly as they were.
- **Planned:** the item panel (#menu-item: price, stock stepper, group, guest description,
  three option kinds with one default each) — already in the spec and in the CTO's Phase 2,
  so not a new feature; it is what makes the disabled On segment on a sold-out row
  reachable. Then Trade (#trade), the last disabled rail job. Both wait for the Phase 0
  migrations.
- **Needs from the lead:** eighteen strings. `cafeTillNavMenu`, `posMenuCategoryAll`,
  `posMenuEmptyTitle`, `posMenuEmptyBody`, `posMenuLoadFailed`, `posWallNoStore`,
  `posWallNoStoreBody`, `back`, `save`, `cancel` and `retry` were reused as they are.

  | getter | kind | en | ar | used at |
  |---|---|---|---|---|
  | `cafeMenuOffNow` | `get` | Off right now | خارج القائمة الآن | cafe_menu_manager.dart `_OffStrip` |
  | `cafeMenuPutThemAllBack` | `get` | Put them all back | أعِدها كلها | `_OffStrip` (spec §8, verbatim) |
  | `cafeMenuNothingOff` | `get` | Everything is on. | كل الأصناف متاحة. | `_OffStrip` |
  | `cafeMenuReasonsNotRecorded` | `get` | Reasons are not recorded yet. | لم تُسجَّل الأسباب بعد. | `_OffStrip`, while the café columns are missing |
  | `cafeMenuOffSince` | `(time)` | Off since {time} | خارج القائمة منذ {time} | `_OffLine` |
  | `cafeMenuOffSinceReason` | `(time, reason)` | Off since {time} · {reason} | خارج القائمة منذ {time} · {reason} | `_OffLine` (spec §8, the row's wording) |
  | `cafeMenuSayWhy` | `get` | Say why | اذكر السبب | `_OffLine` |
  | `cafeMenuReasonTitle` | `get` | Why is it off? | لماذا هو موقوف؟ | the reason dialog |
  | `cafeMenuReasonHint` | `get` | beans ran out | خلصت حبوب البن | the reason dialog's hint (spec §5F's own example) |
  | `cafeMenuOn` | `get` | On | متاح | the On/Off control |
  | `cafeMenuOff` | `get` | Off | موقوف | the On/Off control |
  | `cafeMenuNeedsStock` | `get` | Sold out. Give it stock to put it back. | نفدت الكمية. أضف رصيدًا لإعادته. | the disabled On segment, and the strip's button when nothing can come back |
  | `cafeMenuTurnedOff` | `get` | Off the menu. | أصبح خارج القائمة. | after a tap |
  | `cafeMenuTurnedOn` | `get` | Back on the menu. | عاد إلى القائمة. | after a tap, and after a full "Put them all back" |
  | `cafeMenuBackPartial` | `(done, total)` | {done} of {total} are back on. | عاد {done} من {total}. | a partial "Put them all back" |
  | `cafeMenuChangeFailed` | `get` | That item could not be changed. | تعذّر تغيير هذا الصنف. | any refused write |
  | `cafeMenuNoGroup` | `get` | No group | بلا مجموعة | the filter row, only when some item is in none |
  | `cafeMenuGroupsFull` | `get` | Rename one to free a slot | غيّر اسم إحداها لتفريغ خانة | the filter row at four named groups (spec §8, verbatim) |
- **Needs from other teams:** none. `storefront`'s `ProductModel` already exposes
  `isAvailable` and `stockCount`, so nothing was needed there.
- **Needs from the CTO:** apply `20260920_cafe_item_options.sql` (Phase 0, file 2 of 4,
  after `20260920_cafe_rounds.sql`). Until then the screen runs on `is_available` alone: the
  switch works, but there is no "Off since", no reason, no `group_index`, and stock 0 is not
  yet the same state as Off. Its one-time repair will take every zero-stock in-store item off
  the menu the moment it is applied — that is the spec's intent (§12.4) and is reversible by
  giving the item stock, but it is a visible change to a live café menu, so it is worth
  expecting.
- **Files touched:**
  - `lib/systems/cafe/cafe_menu_manager.dart` (new)
  - `lib/systems/cafe/cafe_till.dart` (the rail's "Menu" job, its doc comment, one import,
    `_Rail` gains `storeId`)
  - `lib/systems/servicescoffee_shop_service.dart` (`_visibleProducts` honours
    `is_available`, with the reasoning in its doc comment)
  - `docs/engineering/teams/pos.md`, `docs/engineering/reports/pos.md`
- **Verified:**
  - `bash tool/team_verify.sh --team pos lib/systems/cafe/cafe_menu_manager.dart lib/systems/cafe/cafe_till.dart lib/systems/servicescoffee_shop_service.dart`
    - `ok    every file is pos's`
    - `ok    3 Dart file(s) parse`
    - `ok    invisible characters: 3/3 files add none`
    - `ok    strings: 80 uses checked against 1699 AppLocalizations members, 18 missing`
    - `ok    l10n: app_localizations.dart unchanged from HEAD`
    - `ok    411  total` (owners)
    - The 18 FAIL lines are exactly the 18 getters requested above, and nothing else.
  - **The grouping and off-state logic ran.** `CafeMenuItem`/`CafeMenuList` were copied to a
    temp directory and `dart run`: `group_index` wins over the category; a category matches a
    slot trimmed and case-folded; an out-of-range `group_index` falls back to the category; an
    unmatched category is ungrouped; `offItems` is every item with `is_available` false;
    `restorableItems` skips a zero-stock row ONCE the café columns are there and, before
    that, puts every off item back; `namedGroups`, `countIn(slot)`, `countIn(null)` and
    `CafeMenuList.empty` all answer correctly. 15 checks, all passed.
  - Four defects found in review and fixed before handing back: (1) the stock gate is now
    conditional on `cafeColumnsKnown`, because the trigger that makes `is_available = true`
    a no-op ships with the unapplied migration — without that, an owner on today's database
    could take a zero-stock item off and then be told "sold out" by a disabled control they
    could not undo; (2) the empty state now tests the FILTERED list, and a named group with
    no items gets no chip, so a filter can no longer produce a blank scroll view; (3) the
    load-failure state shows the title and Retry rather than a body string that describes a
    failed write; (4) "Say why" appears only while no reason has been given, so it never
    sits beside the words it would replace.
  - Read against the migration file, not assumed: `off_since` is stamped by
    `sync_cafe_item_availability` and is never sent by this client; `off_reason` is trimmed
    to null when blank; `is_available = true` alone on a zero-stock IN_STORE row is a no-op
    by design, which is why the On segment is disabled with its reason there.
- **Not verified:** nothing was rendered. In particular the row at 1194 px with a long
  Arabic item name beside the fixed 150 px control (the name column is `Expanded` and the
  price/group row uses `Flexible` precisely because RenderFlex overflow is the defect
  analyze cannot see, but that is reasoning, not a screenshot); the 44 px hit area over a
  34 px pill at a raised system text size; the off-strip growing past 50 px with six names
  in Arabic; and every write — no UPDATE was executed against any database, so the
  `UPDATE ... RETURNING` refusal path and the trigger's zero-stock refusal are read from the
  SQL, not observed.

## 2026-09-20 — The wall display, rebuilt to spec §5D: two columns of tickets, read at five metres
- **Built:** the bar/pass board the café spec draws (`#wall`, 1280 × 720), replacing the
  `GridView` of one card per table.
  - `lib/systems/pos/wall_tickets.dart` (new, pure Dart, no Flutter import at all):
    `PosWallTicket`, `PosWallBoard`, `posWallTicketsForTab`, `posWallBoard`,
    `posWallIsReadyStatus`. **A ticket is a ROUND, not a tab** — and where `cafe_rounds`
    is unreadable it falls back to one ticket per open tab, which is what the app shows
    today. A fallback ticket prints **no round number and no QR chip**: `CafeRound.wholeTab`
    stamps `number: 1` and `source: till` for its own bookkeeping, and neither is a
    recorded fact, so both are gated on `!synthetic` rather than on null. Served and
    cancelled rounds are off the board.
  - `lib/systems/pos/wall_display.dart` rewritten: left column "On the bar", oldest first
    so the newest is last; right column "Ready — run it out" on the green set
    (`CafePalette.wall.available` #1E2A14 / `accent` #7FA05E / `availableInk` #C5E0A4).
    The late ticket takes the darkest alarm ground (#3A140E) inside a 2 px #C0392B border
    **and** says `cafeWaitingMinutes` in words, so no state is carried by colour alone (§9).
    QR-sourced tickets carry the amber chip. Empty board: `check_circle_outline` +
    `posWallCaughtUp` ("All caught up", §8 verbatim). Sent time on every ticket
    (`cafeRoundSentAt`), the kitchen note ruled off in amber, no price anywhere (§2: cash
    at the counter), no queue position and no ETA.
  - **The type floor is code, not a comment.** §9 pins "nothing below 15 px" and
    `AgoraTokens.arabic` takes 2 px off every localised style, so `_wallProse` applies the
    locale treatment first and then clamps up to `CafeMetrics.wallMinTextSize`. Latin 19 →
    Arabic 17 for an item line (§5D's minimum), 17 → 15 for metadata; table numbers 50 px
    through `cafeNumerals`, above §5D's 46. An unnumbered table draws `posFloorUnnumbered`
    at prose size, not blown up to 50.
  - Nothing is a fixed height (§10 names "wall ticket rows"): each ticket is a
    `ConstrainedBox(minHeight: 92)` in a `ListView`, the meta row is a `Wrap`, and the
    column branch is on the `LayoutBuilder`'s constraints, never `MediaQuery`. Below 900
    the two columns stack.
  - `posWallTicketsProvider`: `allActiveOrdersProvider` (unchanged — the store resolution
    and its **owner-store fallback** via `posActiveStoreIdProvider` are untouched) joined
    with one `CafeReads.roundsForOrders` read per emission. The screen keeps the previous
    board up while the next is fetched, so a wall never blinks to a spinner on somebody
    else's order. The header clock is its own widget with its own 1 s timer, so a second's
    tick repaints six characters instead of every ticket; the late state recomputes on
    `cafeNowProvider`, the suite's shared 10 s tick, from ONE `now`.
- **Fixed:**
  - **The wall could clear its own tickets.** The board carried READY / PREPARING / CLEAR
    per card and a long-press status sheet that wrote `orders.status`. §12.7 is explicit —
    "the wall clears a ticket only on a human tap on the floor plan or the till" — and §5D's
    build note assumes "no keyboard, no pointer, and a display that is never touched". All
    of it is removed; the wall now writes nothing. **This is a deliberate behaviour
    removal, not a regression:** `CoffeeShopService.updateOrderStatus` →
    `pos_set_order_status` (with its PGRST202/PGRST203/42883 fallback) is untouched and
    still live on the table detail and the till, and `posOrderStatusErrorMessage` is
    byte-identical in this file because `cafe/cafe_table_detail.dart` imports it by path.
    If the lead wants the buttons back, they were the only callers of the orphaned getters
    listed below.
  - **A hard-coded late rule on a café surface.** `_ageTone` coloured a card at 10 / 15 /
    20 minutes. Late is `stores.late_minutes`, 3–25, set per café, and with that column
    unreadable the rule is UNKNOWN and no late state may be drawn at all
    (`cafe_reads.dart` header). The board now reads `cafeShopSettingsProvider` and
    `cafeIsLate` like every other café surface.
  - **A store-wide fetch-and-enrich per table on a mounted screen.** The board watched
    `tablePrioritiesProvider` (known issue 19) only to resolve table numbers. It now reads
    `tablesProvider`, which the floor already loads. Known issue 1 is closed by re-reading:
    the gate and the feed are both `posActiveStoreIdProvider`, and the board waits on it
    rather than flashing "no store open".
  - **Dead file deleted** (README rule 11): `lib/systems/pos/timer_badge.dart`. The wall was
    its last referrer — proven by grepping `TimerBadge` and `timer_badge` across `lib/`,
    `test/`, `tool/`, `tools/` and `web/`, zero hits outside the file itself — and its
    hard-coded minute ladder is exactly what the café late rule replaces. It has no OWNERS
    row of its own (the `lib/systems/` directory row covers it), so OWNERS is unchanged and
    still passes. Restore, if the lead disagrees, is
    `git checkout -- lib/systems/pos/timer_badge.dart`.
- **Planned:** nothing queued. Two things worth a later pass, both **proposed — needs CTO
  approval**: (1) the same synthetic-round bug this task avoided exists on the floor —
  `_TileFoot` in `cafe/cafe_floor_parts.dart` prints `cafeRoundNumber(1)` for a synthetic
  round, i.e. an invented round number, and `cafe/cafe_table_detail.dart` should be checked
  for the same; (2) the wall has no per-column empty line, only a board-wide "All caught
  up" — if the bar wants one, it is one string.
- **Needs from the lead:**
  - **Strings** (the two the gate FAILs on; this list and the gate's match exactly):
    | getter | kind | en | ar | used at |
    |---|---|---|---|---|
    | `posWallOnTheBar` | `get` | On the bar | على البار | `lib/systems/pos/wall_display.dart` `_WallBody`, the left column heading |
    | `posWallReadyRunItOut` | `get` | Ready — run it out | جاهز — قدِّمه إلى الطاولة | `lib/systems/pos/wall_display.dart` `_WallBody`, the right column heading |

    The Arabic for "the bar" is taken from the till's own `cafeTillSendToBar`
    ("أرسل إلى البار") so the two surfaces name one place the same way.
  - **Orphaned getters**, for the lead to keep or remove in `app_localizations.dart` (a
    team may not edit it): `posWallMarked`, `posWallMarkedPartial`, `posWallClearTitle`,
    `posWallClearBody`, `posWallUpdateFailed`, `posWallOrderStatus`, `posWallTableSummary`,
    `posWallOpenCount`, `posFloorStatusUpdated`, `posFloorStatusFailed` — each now has zero
    `.<getter>` hits in `lib/`. Keeping them costs nothing and would make restoring the
    buttons a one-file change; removing them is a parity-neutral edit in both maps.
  - No token, route or other shared-file change.
- **Needs from other teams:** none.
- **Needs from the CTO:** three of §5D's features cannot render until two migrations are
  applied, and every one of them is deliberately silent rather than faked:
  - `20260920_cafe_rounds.sql` — until it is applied, `cafe_rounds` answers PGRST205/42P01,
    every ticket is the whole tab, and **no round number and no QR chip appear anywhere on
    the wall**. There is no second source for either: nothing else in the schema records
    that a guest scanned the code.
  - `20260920_cafe_shop_and_table_settings.sql` — until it is applied,
    `stores.late_minutes` is unreadable, so **the alarm ground, the 2 px border and
    "Waiting N minutes" never appear**. The code path exists and is exercised by the driver
    below; the rule is not.
  - Neither is a request to apply them — that is the CTO's call — but the wall looks like a
    plain list until they are, and that is the reason.
- **Files touched:**
  - `lib/systems/pos/wall_display.dart` (rewritten)
  - `lib/systems/pos/wall_tickets.dart` (new)
  - `lib/systems/pos/timer_badge.dart` (deleted)
  - `lib/systems/table_management_grid.dart` (one header comment line: the wall is no
    longer "unchanged")
  - `docs/engineering/teams/pos.md`, `docs/engineering/reports/pos.md`
- **Verified:**
  - `bash tool/team_verify.sh --team pos lib/systems/pos/wall_display.dart lib/systems/pos/wall_tickets.dart lib/systems/table_management_grid.dart`

    ```
    == 3 file(s) for pos
    == lane
      ok    every file is pos's
    == parse
      ok    3 Dart file(s) parse
    == strings and invisible characters
      ok    invisible characters: 3/3 files add none
      FAIL  missing string getter `posWallOnTheBar`, used at lib/systems/pos/wall_display.dart:487
      FAIL  missing string getter `posWallReadyRunItOut`, used at lib/systems/pos/wall_display.dart:496
      ok    strings: 32 uses checked against 1717 AppLocalizations members, 2 missing
      ok    l10n: app_localizations.dart unchanged from HEAD
    == owners
      ok    412  total
    FAIL
    ```

    The two FAILs are the two strings requested above and nothing else.
  - **The ticket rules were RUN, not reasoned about.** `wall_tickets.dart` and
    `cafe/cafe_floor_core.dart` were copied to a temp directory with a 21-check driver and
    `dart run`: **ALL PASS**. Covered: a synthetic ticket prints no round number, carries no
    QR chip, is stamped with the tab's opening time and trims its note; with rounds, a
    served round and a cancelled round are both off the board and the survivor keeps its
    number, source and id; `orders.status == 'ready'` promotes a tab to the right column
    (case-insensitively) and still falls back to the whole tab when no rows come back; the
    board splits 3/1 and orders oldest-first, newest-last; a ticket does not leave by age;
    and the late rule shows nothing when `lateMinutes` is null, trips at 20 minutes under a
    10-minute rule, and counts whole minutes.
  - Type floor checked by arithmetic against `AgoraTokens.arabic` (−2 px) and
    `CafeMetrics.wallMinTextSize` (15): item 19 → 17 AR, metadata 17 → 15 AR, headings 26 →
    24 AR, QR chip 16 (numerals, no drop), table number 50 (numerals, no drop). No style on
    this screen comes from the `AgoraTokens` label scale, which would render 10.5 in Arabic.
  - Colours checked against §3.1's "Wall set" row and §5D: ground #1A1108, ink #F5E7D0,
    ready #1E2A14 / #7FA05E / #C5E0A4, late #3A140E with a 2 px #C0392B border, amber
    #E28B3A used only on the dark ground (§9). All read from `CafePalette.wall`; no colour
    is written as a literal in the screen.
  - `posOrderStatusErrorMessage` compared with HEAD: unchanged, and
    `cafe/cafe_table_detail.dart:46` still resolves it.
  - `timer_badge.dart` proven dead before deletion (grep of `TimerBadge` and `timer_badge`
    across `lib/`, `test/`, `tool/`, `tools/`, `web/`: no hit outside the file).
  - **Two judgement calls, named rather than left to be discovered.** (1) A real round
    carries only its OWN `cafe_rounds.note`; it does not fall back to `orders.notes`, or the
    tab's note would print on every round of that tab — the same sentence three times on a
    five-metre board. The fallback ticket, which IS the tab, still carries it. This is a
    post-migration-only difference and no runnable check can reach it today. (2) Two clocks
    in two formats: the header is hard-coded `HH:mm:ss` (a wall clock, Western digits, forced
    to `en`), while a ticket's "Sent {time}" goes through `cafeClockTime`, which follows
    `MediaQuery.alwaysUse24HourFormatOf` like the floor and the slip. Consistency with the
    rest of the suite was preferred over consistency within the screen; if the CTO wants one
    format, the ticket line is the one to change.
  - **Not verified:** anything visual. Nothing was rendered, `flutter analyze` was not run
    (a team may not), and no build exists. Specifically unchecked: RenderFlex overflow at
    1280 × 720 with a long item name, a raised system text size or Arabic's taller line box
    — the likeliest defect on this screen, and the reason nothing here has a fixed height;
    the 5-metre legibility claim, which is arithmetic on font sizes, not a measurement; RTL
    mirroring of the big table number and the ruled note; and the three features above that
    need a migration before they can draw at all. No SQL was run and no database was read.

## 2026-09-20 — Café suite Phase 2: the item panel (#menu-item)
- **Built:** `lib/systems/cafe/cafe_item_panel.dart` — spec §5F's item panel, a 460-wide
  side panel on the trailing edge (the table detail's shape, so it mirrors in Arabic and
  clamps to the screen below 460), opened by tapping a row in the menu manager.
  - **Price · stock stepper · group · guest description.** Price and stock are staged and
    written by one Save; the stepper is drawn 32 × 32 inside a 44 px `CafeHitArea` (§9),
    and the figure beside it is also typeable, because a stepper alone turns "we have 40
    left" into forty taps. Group is one of the store's four `productType` slots as chips —
    only a NAMED slot gets one, there is no free text and no fifth, and at four slots the
    row says "Rename one to free a slot" (§8) exactly as the manager does. The guest
    description is `products.description`, the line the QR menu prints.
  - **Options in exactly three kinds** (`CafeOptionKind` size | milk | addon, the same
    three the `product_options_kind_known` CHECK allows). Each option is a name, a "+n"
    price on top and a default marker. The one-default-per-kind rule is the server's and
    the screen matches it rather than duplicating it: `is_default` is only ever sent as
    `true`, `sort_order` is never sent, the list is sorted by `(sort_order, lower(name),
    id)` — the promote-on-delete trigger's own ORDER BY — so "deleting the default
    promotes the next" is visibly the row a reader expected; the current default is drawn
    selected and does not answer a tap (the only default cannot be un-set); and every
    option write is followed by a re-read instead of a guess.
  - **Stock 0 is the sold-out state, and there is no second switch.** The panel has no
    On/Off control — that control is the manager row's. It owns the other half of the same
    state: saving a stock of 0 on an item that is on sends `is_available: false` in the
    SAME write, and saving a stock above 0 on an item that is off and currently at 0 sends
    `is_available: true` in the same write, because `products_sync_cafe_availability`
    forces a zero-stock IN_STORE row straight back off and availability alone would be a
    no-op. A stock change that does not cross zero never touches availability, so an item
    taken off because the beans ran out stays off while its price is edited. Both stock
    columns (`stock_count` and `quantity`) are written from the one field, because the
    stock rule is `GREATEST` of the two.
  - **No fulfilment control** (§5F, §12.5). Nothing here writes `product_type`.
  - **Both sides of the unapplied migration.** `product_options` missing (PGRST205 /
    42P01) → the options editor is replaced by one short line saying options are not
    switched on yet, and no option, default or reason is invented. `products.group_index`
    missing (PGRST204 / 42703) → the group is read from `products.category` case-folded
    against the four slots (`CafeMenuList.groupOf`, the migration's own backfill rule) and
    a group change writes `category` alone; with the column present the write carries
    both, which is what backend's note to merchant asks for. Whether the column exists is
    answered by the row itself: the product is read with a bare `select()`.
  - **Every write is confirmed by reading the row back.** `UPDATE ... RETURNING` /
    `.select()` on the update, the insert and the delete: no row back is a refusal and
    raises, never a silent success on zero rows. The read-back compares only the fields
    that were sent (price to 2 dp, because the column is `double precision`), so a
    legitimately unchanged `is_available` on a patch that never mentioned it is not read
    as a refusal. `products` is written, never a mirror.
  - **No computed money.** The item price and each "+n" are definitions and are editable;
    there is deliberately no "item + defaults = X" figure, because no café surface shows a
    price the server will charge.
  - In `cafe/cafe_menu_manager.dart`: `CafeMenuItem.fromRow` became public (one parser for
    `products`, shared with the panel; its parsing helpers moved beside it as top-level
    `_row*` functions), and `_ItemRow` gained `onOpen` — the thumb and the text column are
    now one `InkWell` that opens the panel, with the On/Off control keeping the whole of
    its own hit area. The two files import each other, which Dart allows and which is the
    price of one parser and one refusal vocabulary.
- **Fixed:** nothing was broken. The gap this closes is the menu manager's own note that
  price, stock, group, description and options "are the item panel, which is not built" —
  and the reason its On segment is disabled on a zero-stock row: the stepper that fixes it
  now exists.
- **Planned:** (a) once `20260920_cafe_item_options.sql` is applied, feed the guest sheet
  from `product_options` — `ItemDetailsBottomSheet` (`optimize_widgets.dart`) still offers
  a hard-coded, free size/milk list and `_toMenuItem` never sets `MenuItem.customizations`,
  so an option defined here is not yet offered to a guest; **proposed — needs CTO
  approval**, because it changes what a guest is charged once file 3 prices options. (b)
  the same list on the till's punch grid. (c) §5F is now complete, so the next café surface
  is #trade, which is blocked on backend's proposed read function.
- **Needs from the lead:** 23 new strings, all `get`. They are used as if they exist; the
  gate's missing list and this table are the same set.

  | getter | kind | en | ar | used at |
  |---|---|---|---|---|
  | `cafeItemPanelEyebrow` | get | Item | الصنف | `cafe_item_panel.dart` `_Header` |
  | `cafeItemGroup` | get | Group | المجموعة | `_GroupRow` |
  | `cafeItemGroupsOnStoreForm` | get | The four group names are set on the store form. | أسماء المجموعات الأربع تُضبط في نموذج المتجر. | `_GroupRow` |
  | `cafeItemGuestDescription` | get | What the guest sees | ما يراه الضيف | `_DescriptionField` |
  | `cafeItemStockIsTheSwitch` | get | Stock 0 is sold out: it leaves the till and the QR menu, exactly as Off does. | رصيد صفر يعني نفاد الصنف: يختفي من الكاشير ومن قائمة الكود تمامًا مثل «موقوف». | `_StockRow` |
  | `cafeItemBackOnWithStock` | get | Saving a stock above 0 puts it back on the menu. | حفظ رصيد أكبر من صفر يعيده إلى القائمة. | `_StockRow` |
  | `cafeItemStockUp` | get | One more | واحد أكثر | `_StockRow`, the stepper's semantics |
  | `cafeItemStockDown` | get | One less | واحد أقل | `_StockRow`, the stepper's semantics |
  | `cafeItemOptionsTitle` | get | Options | الخيارات | `_OptionsSection` |
  | `cafeItemOptionsNotOn` | get | Options are not switched on yet. | الخيارات غير مفعّلة بعد. | `_OptionsSection`, when `product_options` is missing |
  | `cafeItemKindSize` | get | Size | الحجم | `cafeOptionKindWord` |
  | `cafeItemKindMilk` | get | Milk | الحليب | `cafeOptionKindWord` |
  | `cafeItemKindAddon` | get | Extras | الإضافات | `cafeOptionKindWord` |
  | `cafeItemDefault` | get | Default | الافتراضي | `_OptionRow` |
  | `cafeItemMakeDefault` | get | Make it the default | اجعله الافتراضي | `_OptionRow` |
  | `cafeItemOnlyDefault` | get | The one default cannot be un-set. Choose another to move it. | لا يمكن إلغاء الافتراضي الوحيد. اختر خيارًا آخر لنقله إليه. | `_OptionRow`, the default marker's tooltip |
  | `cafeItemAddOption` | get | Add an option | أضف خيارًا | `_KindBlock` |
  | `cafeItemOptionNeedsName` | get | Give the option a name first. | اكتب اسم الخيار أولاً. | `_KindBlock`, why Add is disabled |
  | `cafeItemOptionNameHint` | get | e.g. Large | مثال: كبير | `_KindBlock` |
  | `cafeItemPriceOnTop` | get | Price on top | سعر إضافي | `_KindBlock` |
  | `cafeItemOptionExists` | get | This item already has an option with that name. | يوجد بالفعل خيار بهذا الاسم لهذا الصنف. | `_writeFailure`, on 23505 |
  | `cafeItemNoChanges` | get | Nothing has changed yet. | لا يوجد تغيير بعد. | `_saveProblem`, why Save is disabled |
  | `cafeItemSaved` | get | Saved. | تم الحفظ. | after a field save and after an option is added |

  Reused rather than asked for: `price`, `save`, `cancel`, `delete`, `close`, `retry`,
  `edit`, `enterDescription`, `productStockLabel`, `productStockSoldOut`,
  `productPriceRequired`, `productStockRequired`, `posMenuLoadFailed`, `cafeMenuOn`,
  `cafeMenuOff`, `cafeMenuOffSince`, `cafeMenuOffSinceReason`, `cafeMenuNeedsStock`,
  `cafeMenuChangeFailed`, `cafeMenuGroupsFull`.
- **Needs from other teams:**
  - **merchant → the store form:** `stores."productType0..3"` are the only source of a
    group name, and the panel says so where a slot is unnamed. If the form ever lets a name
    be cleared while items sit in that slot, those items fall back to "no group" on the
    manager's filter row and lose their QR-menu section.
  - **storefront → the QR menu:** when options are switched on, an item's options are rows
    in `product_options` (SELECT is open), one default per kind. Nothing there needs to
    change today.
- **Needs from the CTO:** `supabase/migrations/20260920_cafe_item_options.sql` (backend's
  file 2, and it must precede file 3). Until it is applied the options editor cannot draw
  at all — it is replaced by one line — `group_index` is not written, and stock 0 and Off
  are kept in step by this client rather than by the trigger.
- **Files touched:**
  `D:\Fanterlin's Projects\MyAgora\lib\systems\cafe\cafe_item_panel.dart` (new),
  `D:\Fanterlin's Projects\MyAgora\lib\systems\cafe\cafe_menu_manager.dart`,
  `D:\Fanterlin's Projects\MyAgora\docs\engineering\teams\pos.md`,
  `D:\Fanterlin's Projects\MyAgora\docs\engineering\reports\pos.md`
- **Verified:**
  - Gate: `bash tool/team_verify.sh --team pos lib/systems/cafe/cafe_item_panel.dart lib/systems/cafe/cafe_menu_manager.dart` →
    `== 2 file(s) for pos` / `ok every file is pos's` / `ok 2 Dart file(s) parse` /
    `ok invisible characters: 2/2 files add none` /
    `ok strings: 86 uses checked against 1719 AppLocalizations members, 23 missing` /
    `ok l10n: app_localizations.dart unchanged from HEAD` / `ok 413 total` / `FAIL`.
    The 23 FAIL lines are exactly the 23 getters in the table above, and nothing else.
  - The option rules were read off the migration, not assumed:
    `enforce_product_option_default` (the first of a kind becomes the default, the only
    default cannot be un-set, a new default clears its siblings) and
    `promote_product_option_default` (ORDER BY `sort_order, lower(btrim(name)), id` LIMIT
    1), plus `product_options_kind_known`, `product_options_name_shape` (non-blank, ≤ 60),
    `product_options_price_range` (0..100000) and `idx_product_options_name` (23505 on a
    duplicate name per item and kind). The client checks the three CHECK ranges before it
    writes, so they should never fire.
  - `product_options.store_id` is NOT NULL and its RLS WITH CHECK also requires the product
    to belong to that store, so every insert carries `CafeMenuList.storeId`.
  - The category effect was traced, not assumed: `_menuCategoryNameForProduct`
    (`servicescoffee_shop_service.dart`) returns `products.category` for an in-store item,
    so the QR menu's chip is the group name this panel writes. Stated as a deliberate
    cross-surface effect in the map.
- **Not verified:** nothing was run against a database and no café migration is applied, so
  every claim about `product_options`, `group_index`, `off_since`/`off_reason` and the
  availability trigger rests on `supabase/migrations/20260920_cafe_item_options.sql` and
  backend's 2026-09-20 report, not on the live schema. Not checked: that an owner's RLS
  really admits the `products` UPDATE and the three `product_options` writes (needs a
  signed-in owner test); that the read-back comparison never trips on a `double precision`
  price the database stores differently; and anything visual — the 460 panel at a raised
  system text size, Arabic's taller line box against the three text fields, the keyboard
  inset on a phone, and RTL mirroring of the stepper row and the "+n" prefix. `flutter
  analyze` was not run, as a team does not run it.

## 2026-09-21 — Café suite phase 3: the three guest surfaces of the QR (§5G)
- **Built:** the guest side of the QR, on one shared kit.
  - `lib/systems/cafe/cafe_guest.dart` (new): `cafeGuestPalette` + `CafeGuestSurface` — the **one** place the guest theme is decided; `CafeGuestPanel`; `CafeGuestTableBanner` (the table number, first and largest, resolved through `posTableLabel`, never from the uuid's shape); `CafeGuestCashLine` ("cash at the counter", §2); `cafeGuestGroupNamesProvider` (the four `stores."productType0..3"` slots); `CafeGuestOption` / `cafeGuestOptionKinds` / `cafeGuestOptionsProvider` / `cafeGuestUnitPrice` / `cafeGuestOptionKindLabel`; and `showCafeGuestConfirm` → `_CafeGuestConfirmSheet`, the **#guest-confirm** surface.
  - **#guest-menu** (`lib/systems/menue_screens.dart`): wrapped in `CafeGuestSurface`; the table banner and the cash line are the first sliver, above the category rail; `_CategoryRail` now draws the **four fixed groups** (§6) from the store's own slot names and falls back to today's free-text categories when a store has named none. Selecting a slot filters through the existing `menuItemsByCategoryProvider`, which folds case on both sides, so the guest's grouping equals `CafeMenuList.groupOf`'s.
  - **#guest-confirm**: built once and wired **into the send path**, which is the only place "before the order goes in" is true — the printed QR goes straight to `/cloudehub/menu`, so a confirm that lived only at `/table/` would never be met. `showCafeGuestConfirm` replaced `_OrderCustomizationDialog` in `In_store_cart.dart` `_placeOrder`: same `{customerName, notes}` map, null on cancel *and* on a barrier dismiss, and `if (result == null) return;` still sits above `setState(_isPlacingOrder)` and `_sendKey ??=`. It repeats the table number and carries §8 verbatim: "Wrong table? Scan the card in front of you again." The same surface is the body of `table_page_v2.dart`.
  - **#guest-status** (`lib/systems/in_store_order_page.dart`): restyled on the café palette, table banner first, cash line under the recorded total. **The five-stage ladder is unchanged** (`_timelineStages` / `_stageIndex`), per the CTO's narrow M-16 exception. `_HeroCard` stopped repeating the table and the shop.
  - Priced options (§6.1) in the item sheet (`optimize_widgets.dart`): the three kinds come from `product_options`, a kind with no tap falls back to its `is_default` row, `+price` shows on the chip, and the Add bar and the `CartItem` carry `products.price + SUM(price_on_top)` — the same arithmetic `pos_submit_order` v2 does server-side. `product_options` is not applied, so the provider answers an empty list and every figure is the item price, unchanged.
  - The cart got the same café surface, `CafeGuestTableBanner` in place of `_LocationCard`, and the cash line under the total note.
  - Reviewed after the first pass and corrected: the "scan the code on your table" notice had been swept onto `fill` at 45 %, which over `card` is a beige rectangle — it is the precondition for the one write on that screen, so it is back on an alarm ground (`alarm` at 10 % inside an `alarm` 45 % border, glyph on `accentDeep`); `#guest-status` was showing the table THREE times (app bar, banner, details row) and the details row is gone; the confirm sheet's `Center` gained `heightFactor: 1`, without which an `Align` under a bounded height sizes to `constraints.biggest` and the sheet would be 92 % of the screen whatever it holds; and `CafeGuestTableBanner` gained `numberHint`, so the confirm landing — which has the `tables` row in hand — prints the real number at once instead of the neutral "Table" while `public_tables` resolves.
- **Fixed:**
  - **Known issue 12 — the table page redirected unconditionally.** `initState` armed a 500 ms `pushReplacement` to the menu whether or not `tableProvider` ever produced a table, so "Table not found" flashed and the guest was pushed into a menu for a table that does not exist. The redirect is now a tap ("See the menu"), building the same URL with the same `extra`; the reservation, the `qr` read and the swallow-everything `catch` are untouched. The error states stay on screen.
  - A guest could send a round without ever being shown, at full size, which table it was going onto. The banner and the confirm close that; it is the one mistake §5G says this flow can make.
  - Dead code deleted: `MenuItemCardV2` (`optimize_widgets.dart`, proven dead by a repo-wide grep — it was the last user of `cached_network_image` and `Widgets/card.dart` in that file, both imports removed), `_OrderCustomizationDialog` and `_LocationCard` (`In_store_cart.dart`, both replaced).
  - Availability: verified that `_visibleProducts` already gates the QR menu on `is_available` (phase 2), so the brief's "real availability gate" needed no change. It is read as "not false", so a store whose rows predate the column keeps its menu.
- **Planned:** phase 4 (owner phone floor, Trade) and phase 5 (the Arabic RTL pass) per `CAFE_BUILD_PLAN.md`; both are already approved as phases. Nothing new proposed.
- **Needs from the lead:**
  - Eight strings. §8's line must ship word for word, question mark and terminal period included.

    | getter | kind | en | ar | used at |
    |---|---|---|---|---|
    | `cafeGuestWrongTable` | get | Wrong table? Scan the card in front of you again. | الطاولة غير صحيحة؟ امسح البطاقة التي أمامك مرة أخرى. | cafe/cafe_guest.dart `_CafeGuestConfirmSheet`; table_page_v2.dart `_TableWelcome` |
    | `cafeGuestOrderingFor` | get | Ordering for | الطلب لـ | cafe/cafe_guest.dart `CafeGuestTableBanner` (an eyebrow) |
    | `cafeGuestCashAtCounter` | get | Payment is cash at the counter. | الدفع نقدًا عند الكاشير. | cafe/cafe_guest.dart `CafeGuestCashLine` (menu, cart, confirm, status) |
    | `cafeGuestSeeMenu` | get | See the menu | عرض القائمة | table_page_v2.dart `_TableWelcome` |
    | `cafeOptionSize` | get | Size | الحجم | cafe/cafe_guest.dart `cafeGuestOptionKindLabel` |
    | `cafeOptionMilk` | get | Milk | الحليب | cafe/cafe_guest.dart `cafeGuestOptionKindLabel` |
    | `cafeOptionExtras` | get | Extras | إضافات | cafe/cafe_guest.dart `cafeGuestOptionKindLabel` |
    | `cafeOptionExtra` | (price) | +{price} | +{price} | optimize_widgets.dart `_ModifierChip` |

  - **`router.dart` (the lead's file), restating Known issue 3:** the router still passes `qr` only to `/cloudehub/menu`. `/cloudehub/cart` and `/cloudehub/order` read it out of their own URL as a workaround, and `/table/:tableId` now does the same in `_linkQrToken`. A full page reload on any of those three is one router change away from being safe. **Nothing here changed the token path**: it still comes from the scanned link's `qr=`, never from the `tables` row, and every POS URI this pass builds still carries it.
  - Five l10n getters this pass orphaned (reported, not removed): `welcomeToTableLabel`, `scanThisTablesQrCodeToOrder`, `redirectingToMenu`, `pleaseWaitAMoment`, `posCartDineInAt`.
  - No `OWNERS` change: `lib/systems/` → `pos` already covers `cafe/cafe_guest.dart`.
- **Needs from other teams:**
  - **storefront → `ProductModel` / `product_repository.dart`:** parse `products.group_index` (SMALLINT, 0–3, added by `20260920_cafe_item_options.sql`). The guest menu can only fold items into the four groups by matching the free-text `category` against the slot names; the menu manager prefers `group_index`. Once that migration is applied, an item whose `group_index` was set by hand to something its `category` text does not match will group correctly for the counter and fall to "All" for the guest.
- **Needs from the CTO:**
  - **Guest surface theming (build plan, "Still open" 1) is answered for v1 as a stand-in, and it is flagged as one.** The spec says these three inherit the merchant's storefront theme (Warm / Espresso / Matcha / Slate); no such mechanism exists — `stores` has no theme column. All three are drawn on `CafePalette.warm`, decided in exactly one file (`cafe/cafe_guest.dart`: `cafeGuestPalette` + `CafeGuestSurface`), so a merchant theme is a one-place change later. No guest screen calls `cafeTheme` itself.
  - `20260920_cafe_item_options.sql` to apply (and, for round numbers, `20260920_cafe_rounds.sql` + `20260920_pos_submit_order_rounds.sql`), in the migrations' own order. Until then the guest sees no option and no round number, by design.
- **Files touched:**
  - `lib/systems/cafe/cafe_guest.dart` (new)
  - `lib/systems/menue_screens.dart`
  - `lib/systems/In_store_cart.dart`
  - `lib/systems/in_store_order_page.dart`
  - `lib/systems/optimize_widgets.dart`
  - `lib/systems/table_page_v2.dart`
  - `docs/engineering/teams/pos.md`
  - `docs/engineering/reports/pos.md`
- **Verified:**
  - `bash tool/team_verify.sh --team pos <the six Dart files>`:
    - `ok    every file is pos's`
    - `ok    6 Dart file(s) parse`
    - `ok    invisible characters: 6/6 files add none`
    - `FAIL  missing string getter` × 8 — `cafeGuestCashAtCounter`, `cafeGuestOrderingFor`, `cafeGuestSeeMenu`, `cafeGuestWrongTable`, `cafeOptionExtra`, `cafeOptionExtras`, `cafeOptionMilk`, `cafeOptionSize`: the eight requested above, and nothing else
    - `ok    strings: 156 uses checked against 1742 AppLocalizations members, 8 missing`
    - `ok    l10n: app_localizations.dart unchanged from HEAD`
    - `ok    413  total` (owners)
  - The option arithmetic, copied to a temp directory and `dart run`: no options → unit = the item price (45.0); defaults applied with no tap → 45.0; Large (+10) + Oat (+7.5) → 62.5; the `customizations` map that reaches `pos_submit_order` → `{size: Large, milk: Regular}` (the untapped kind resolves to its default, not to nothing); × qty 3 → 165.0.
  - Timing prose: grepped every `pos*` / `cafe*` key in the EN map for `minute|usually|soon|estimat`. The only hits are `cafeWaitingMinutes*`, `cafeMinutesShort`, `posFloorWaiting` and `posFloorUrgentTitle` — all staff surfaces, all elapsed counts of events that happened. No guest surface carries any of them. `_placedStamp`, `_clock` and `posOrderPlacedAt` are stamps of things that happened, which §2 and §11 allow.
  - `_placeOrder` re-read top to bottom after the edit: empty → sign-in → `qrToken`/`isOwner` + `posOrderScanTableCode` → confirm → `if (result == null) return;` → `setState` → `_sendKey ??=` → `createOrder`. Unchanged apart from which widget the modal builds.
  - The existing-lines merge (`_mergeOrderLines`), the this-table-and-still-open guard and the wall's owner-store fallback were not touched: no file in this pass edits `servicescoffee_shop_service.dart` or `pos/wall_display.dart`.
- **Not verified:** nothing was rendered. No `flutter analyze`, no build, no device (team rules). Specifically unchecked: RenderFlex behaviour of the new banner and confirm sheet at 320 px and at a raised text scale; the café palette's contrast on the guest surfaces in the Arabic build; whether `CafeGuestSurface`'s four `ColorScheme` patches cover every Material default these screens reach (the screens themselves now read no `colorScheme` at all, so the patches serve only Material's own widgets — text fields, dialogs, progress indicators, snackbars, app bar — and that list came from grep, not from rendering); the confirm sheet's keyboard behaviour on a short phone, and whether `heightFactor: 1` plus the 92 % ceiling behaves when the content DOES exceed the ceiling (the `Flexible` scroll view should take the slack, unrendered); and every option path, because `product_options` is not applied — the arithmetic above is `dart run`-proven, the read is not.


## 2026-09-21 — Café suite Phase 4: Trade, the owner's day figures (#trade, §5H)
- **Built:** `#trade` (spec §5H, 1194 × 834), reached from the till rail's "Trade" job, which was disabled with its reason until now.
  - `lib/systems/cafe/cafe_trade.dart` — the surface and its own data layer: `CafeTradeRead`, `CafeTradeRefused`, `CafeTradeReads` (`load`, `_serverRead`, `zoneRevenue`, `_composeFromEnvelope`, `_composeFromOrders`, `_medianFrom`), `cafeTradeReadsProvider`, `cafeTradeProvider`, `cafeTradeZonesProvider`, `showCafeTrade` → `CafeTrade`, and the sections `_DayFigures`, `_DayShape` / `_ShapeLegend` / `_Bars` / `_Bar`, `_OrderToTable`, `_ZoneRevenue` / `_ZoneRow`.
  - `lib/systems/cafe/cafe_trade_core.dart` — **a second file, and a deviation from the brief's "build `cafe_trade.dart`", named here on purpose.** Everything §5H claims is arithmetic (which local day a tab is in, which hour bucket, which day is "the same weekday last week", what the middle of a set of waits is), and `flutter test` cannot load a test in this checkout. Flutter-free, so it is the one part of this task that could actually be RUN before shipping — the precedent of `cafe_floor_core.dart`, `cafe_till_core.dart` and `pos/wall_tickets.dart`. Holds `CafeTradeTab`, `cafeTradeIsClosedStatus`, `CafeTradeBucket`, `CafeTradeDay` (+ `fromTabs`, `emptyOn`), `cafeTradeLocalMidnight`, `cafeTradeComparisonDay`, `cafeTradeTabsOn`, `cafeTradeDayOf`, `CafeTradeBar`/`cafeTradeBars`/`cafeTradeTallestBar`, `cafeTradeMedianMinimumRounds`, `CafeTradeMedian`/`cafeTradeOrderToTable`, `CafeTradeZoneRow`/`CafeTradeZones`/`cafeTradeZones`. It is also the shape BOTH read paths speak, so the server envelope and the client fold produce the same object and every rule then applies to both identically.
  - **Two read paths, and the one that runs today is the fallback.** Backend published `20260921_cafe_trade_read.sql`'s contract while this was being built (their report, same day), so the screen calls it: `cafe_trade_day_figures(p_store_id, p_day: null, p_window_days: 28)` for the figures and `cafe_zone_revenue(p_store_id)` for the zones, both through `SupabaseDBService.rpc`, both decoded from the envelope the way `pos_submit_order` is. `p_day` is left null so the café's own server picks the day — this client does not tell a Cairo café what day it is. **PGRST202 / PGRST203 / 42883 falls back** to one bounded `orders` select; a `success: false` envelope never does — `store_only` is a refusal with a reason, and the fallback would answer it with exactly the "small, truthful-looking number that is not the café's trade" the server check exists to prevent. A refusal draws its own message with **no Retry**, because retrying asks the same question.
  - **The two paths disagree about one thing, and the screen says so.** The server counts a tab on the café-local day it CLOSED (`orders.updated_at`, the only close time the schema has). The fallback cannot use that column — it moves on any later write to a completed row — so it counts the day the tab was OPENED (`created_at`, stamped once). `CafeTradeBucket` carries which, and the chart's heading changes with it rather than printing one sentence over two different figures.
  - **Closed tabs only.** On the fallback path a row is a café order by the service's own three tells, and a tab is closed at **`completed` and nothing else** — deliberately NOT what the rest of pos does, since `_normalizeStatus` folds `delivered` into `completed`. Trade follows the server's rule instead (`delivered` is "a courier state a café tab never reaches", counted as neither open nor closed), so the two paths cannot quote different takings for the same day. `pending`/`confirmed`/`preparing`/`ready` are open and appear nowhere, and `cafeIsVoid` keeps cancelled and refunded out. The day is the LOCAL day (`cafeIsSameLocalDay`), the same rule the floor's "Earlier today" and café analytics use.
  - **An owner check on the client too**, not only on the server. `cafe_trade_day_figures` refuses a non-owner with `store_only`, but it is not applied, so today every caller takes the fallback — which reads whatever `orders` RLS hands them and would draw a signed-in shopper's own tabs as the café's trade, which is the exact number the server check exists to prevent. `CafeTrade` watches `posIsStoreOwnerProvider(storeId)`: a resolved `false` shows `cafeTradeStoreOnly` and reads nothing; loading or an error leaves the decision to the read, the same rule the QR menu applies to the table's code. §5H calls #trade an owner surface and §13.2 assumes a SHARED counter tablet, so the check is the spec's, not belt-and-braces.
  - **Today solid, the rest of the day last week's shape.** `cafeTradeBars` gives today's own figure to every hour that has begun — including a zero, which is a fact — and the comparison day's figure only to the hours that have not. The boundary is the server's `as_of_hour` where there is one and the client's clock hour otherwise; null means the day is over and the whole of it is drawn solid. The comparison day is the same weekday one week back (the server does the same arithmetic and returns `compare_day`), rebuilt from date parts so a DST change cannot shift it, and the caption names the date it used and calls it a comparison, not a forecast. When nothing closed on that day the outline is not drawn at all and the caption says why.
  - **NO DELTA, anywhere.** Two totals sit in the legend and the reader compares them. `cafe_trade_core.dart` has no change-since function at all, so a "+12 % on last Tuesday" chip cannot be added by accident — §2 bans a movement arrow from every café surface, and a percentage with a direction is one. No countdown, no estimate, no target, no "on track".
  - **The order-to-table median**, with its sample attached and its period named: the middle wait from `cafe_rounds.sent_at` to `served_at` — the server's `percentile_cont(0.5)` over its window, or, on the fallback, the middle of the waits on today's closed tabs, cancelled rounds excluded and negative waits dropped rather than clamped. The round count is printed whether or not the figure is, and a period line says which rounds were in the sample. Below `cafeTradeMedianMinimumRounds` (**10**, a chosen floor) the screen prints the count and refuses the number. Three different no-figure sentences for the three different reasons (rounds not recorded / none served yet / too few), never one vague "not available".
  - **Zone revenue behind `stores.show_zone_revenue`**, and when the flag is off the section is not drawn at all — not empty, not disabled, not a placeholder. The gate is the café's on both paths: `cafe_zone_revenue` reads the column itself and answers `{"shown": false}` with no money in the payload, and where the function is missing `cafeTradeZonesProvider` reads the same column through `cafeShopSettingsProvider` and only then touches the floor feed — so a tablet whose café has the switch off never subscribes to the floor from this screen. Two figures per zone, "Closed today" and "Open now", never one sum: the floor plan's zone heading already shows open tabs only (`CafeZoneBand.openMoney`), so a single combined number under the same words would disagree with the floor with no way to tell which was wrong. The fallback bands with the floor's own `cafeZoneBands`, and closed money on a table that is no longer on the floor gets its own line instead of being folded into the unzoned band.
  - **The fallback read.** One `orders` select bounded to the eight days the screen draws from, `limit 1000` asked for explicitly; coming back at the limit sets `truncated` and the screen calls the figures partial rather than under-reporting them (known issue 17). A future, not a stream, and deliberately not on `cafeNowProvider`: every figure is a past figure, so nothing ticks, and a realtime stream over that window would recompute on every order event the way café analytics already does (known issue 18). Refresh is the one thing that re-reads.
- **Fixed:** the till rail's fifth job. `_Rail` in `cafe_till.dart` drew "Trade" disabled with `cafeNotBuiltYet`; it now pushes `showCafeTrade(context, storeId: storeId)`, the same shape "Menu" uses. All five rail jobs now lead somewhere.
- **Planned:**
  1. The rest of Phase 4, the **owner phone floor** (§5A, 424 × 764). Its 62 px tab bar exists (`CafePhoneTabBar`) but `_Tab` has **no tap affordance at all** — every entry but Floor is disabled with `cafeNotBuiltYet` and there is no `onTap` on the widget. Wiring Trade there means giving `_Tab` a tap and deciding what #trade looks like at 424 px, which the spec does not draw. Left alone deliberately: the brief was Trade, and half-wiring a phone tab bar is how a 1194 px screen ships onto a phone.
  2. Use the server's richer payload once the migration is applied: `days[]` (28 zero-filled days) is **not parsed at all** today, and `covers` is ignored because nothing in this app writes `orders.metadata.covers`. A week or month view is **proposed — needs CTO approval**; §5H specifies a day.
  3. Known issue 18 (café analytics blends marketplace orders and counts open orders as revenue) is now visibly at odds with this screen: `/AnalyticsDashboard` and Trade will quote different revenue for the same day, because Trade counts closed café tabs and analytics counts everything. **Proposed — needs CTO approval:** either point the dashboard's café figures at Trade's rule, or say on the dashboard which orders it counts.
- **Needs from the lead:** 25 strings. No token, route, shared-file edit or OWNERS entry: `lib/systems/` maps to pos by prefix (OWNERS:210), so both new files are already owned.

  | getter | kind | en | ar | used at |
  |---|---|---|---|---|
  | `cafeTradeTakings` | get | Takings | المتحصلات | `cafe_trade.dart` `_DayFigures` |
  | `cafeTradeTabsClosed` | get | Tabs closed | حسابات مُغلقة | `cafe_trade.dart` `_DayFigures` |
  | `cafeTradeAverageTab` | get | Average tab | متوسط الحساب | `cafe_trade.dart` `_DayFigures` |
  | `cafeTradeClosedOnly` | get | Closed tabs only. An open tab is not trade yet. | الحسابات المُغلقة فقط. الحساب المفتوح لا يُحتسب بعد. | `cafe_trade.dart` `_DayFigures` |
  | `cafeTradeNothingToday` | get | No tab has been closed today yet. | لم يُغلق أي حساب اليوم حتى الآن. | `cafe_trade.dart` `_DayFigures`, `_DayShape` |
  | `cafeTradeByHour` | get | The day, by the hour a tab closed | اليوم، بحسب ساعة إغلاق الحساب | `cafe_trade.dart` `_DayShape` (the server path) |
  | `cafeTradeByHourOpened` | get | The day, by the hour a tab opened | اليوم، بحسب ساعة فتح الحساب | `cafe_trade.dart` `_DayShape` (the fallback path) |
  | `cafeTradeToday` | get | Today | اليوم | `cafe_trade.dart` `_ShapeLegend` |
  | `cafeTradeShapeCaption` | `(day)` | The outline is {day}, the same weekday one week back — a comparison, not a forecast. | الخط الخارجي هو {day}، اليوم نفسه من الأسبوع الماضي — مقارنة وليست توقعًا. | `cafe_trade.dart` `_DayShape` |
  | `cafeTradeNoComparison` | `(day)` | No tab was closed on {day}, so there is no shape to compare with. | لم يُغلق أي حساب في {day}، فلا يوجد شكل للمقارنة به. | `cafe_trade.dart` `_DayShape` |
  | `cafeTradeOrderToTable` | get | Order to table | من الطلب إلى الطاولة | `cafe_trade.dart` `_OrderToTable` |
  | `cafeTradeMinutesAndSeconds` | get | min:sec | د:ث | `cafe_trade.dart` `_OrderToTable` |
  | `cafeTradeMedianFrom` | `(count)` | The middle wait of {count} rounds that were sent and served. | القيمة الوسيطة لانتظار {count} جولة أُرسلت وقُدِّمت. | `cafe_trade.dart` `_OrderToTable` |
  | `cafeTradeMedianThin` | `(count)` | Too few rounds for a middle worth quoting: {count} recorded. | عدد الجولات أقل من أن يُذكر له وسيط: {count} مُسجَّلة. | `cafe_trade.dart` `_OrderToTable` |
  | `cafeTradeMedianNone` | get | No round has been sent and served in this period. | لم تُرسل وتُقدَّم أي جولة في هذه المدة. | `cafe_trade.dart` `_OrderToTable` |
  | `cafeTradeMedianNoRounds` | get | Rounds are not recorded for this café yet, so there is no order-to-table time to show. | الجولات غير مُسجَّلة لهذا المقهى بعد، فلا يوجد زمن من الطلب إلى الطاولة لعرضه. | `cafe_trade.dart` `_OrderToTable` |
  | `cafeTradeMedianPeriod` | `(period)` | Rounds sent and served in {period}. | جولات أُرسلت وقُدِّمت في {period}. | `cafe_trade.dart` `_OrderToTable` |
  | `cafeTradeZoneTitle` | get | By zone | حسب المنطقة | `cafe_trade.dart` `_ZoneRevenue` |
  | `cafeTradeZoneClosed` | get | Closed today | مُغلق اليوم | `cafe_trade.dart` `_ZoneRow` |
  | `cafeTradeZoneOpen` | get | Open now | مفتوح الآن | `cafe_trade.dart` `_ZoneRow` |
  | `cafeTradeZoneUnplaced` | get | Some closed tabs are on tables that are no longer on the floor, so they are not in these rows. | بعض الحسابات المُغلقة على طاولات لم تعد ضمن القاعة، لذا هي ليست في هذه الصفوف. | `cafe_trade.dart` `_ZoneRevenue` |
  | `cafeTradeZoneNothingYet` | get | No zone has taken anything yet today. | لم تُحصّل أي منطقة شيئًا اليوم حتى الآن. | `cafe_trade.dart` `_ZoneRevenue` |
  | `cafeTradePartial` | get | More tabs closed in this window than could be read at once, so these figures are partial. | عدد الحسابات المُغلقة في هذه المدة أكبر مما يمكن قراءته دفعة واحدة، لذا هذه الأرقام جزئية. | `cafe_trade.dart` `_TradeBody` |
  | `cafeTradeLoadFailed` | get | Could not load today's figures | تعذّر تحميل أرقام اليوم | `cafe_trade.dart` `CafeTrade` |
  | `cafeTradeStoreOnly` | get | These figures are the café's own. Sign in with the store's account to see them. | هذه الأرقام خاصة بالمقهى نفسه. سجّل الدخول بحساب المتجر لعرضها. | `cafe_trade.dart` `CafeTrade` |

- **Needs from other teams:**
  - **backend → `supabase/migrations/20260921_cafe_trade_read.sql`:** the contract was read from `reports/backend.md` and coded against; nothing further is needed to ship. Three things noted back. (1) The client's own fallback buckets on `created_at`, not `updated_at`, so **across the migration the same day's hourly shape will move** for any tab opened in one hour and settled in another; the screen names which rule it is drawing, but the two are not the same figure. **This is the one divergence that remains** — the `delivered` one was closed by aligning the client to the server. (2) Their "do not PATCH a completed order row" request is **already true of this screen** — Trade writes nothing at all — but it is not true of `clearTable` / `updateOrderStatus`, which re-write a tab through `pos_set_order_status` and can stamp `updated_at` after closing; that belongs on the till's side and is listed under Planned for a later pass. (3) `cafeTradeClosedStatuses` is now `{'completed'}` to match the function; if that rule ever changes in SQL, this set changes with it.
  - **backend → the same file:** the envelope cannot distinguish "`cafe_rounds` is empty" from "`cafe_rounds` does not exist", so the client treats a server answer as proof the rounds tables exist (their own apply order makes that true). If that order ever changes, `order_to_table` needs a flag, not just `rounds: 0`.
- **Needs from the CTO:**
  1. **A ruling on the median's sample floor.** `cafeTradeMedianMinimumRounds` is **10**, chosen by this team and briefed by the lead ("a median of three rounds is not worth printing, so say so rather than printing a confident number"). **Backend deliberately encoded no floor in SQL** and gave the opposite argument: a threshold hidden in a function would blank an owner's own figure in the quiet week they most want to look at it. Both can be true — the server returns the figure, the client decides whether to print it — but the two reports now disagree in writing, and §11.2 lets the whole app build a timing sentence on this number, so the floor belongs to the ledger rather than to a constant in a POS file.
  2. `20260921_cafe_trade_read.sql`, after backend's café files 1 and 4. Until it is applied Trade runs on its client fallback: no median at all (no `cafe_rounds`), no zone section (no `show_zone_revenue`), and the hourly shape bucketed by the hour a tab opened.
  3. `20260920_cafe_rounds.sql` (file 1) and `20260920_cafe_shop_and_table_settings.sql` (file 4) are what that file needs first, and are what the median and the zone section need at all.
- **Files touched:** `D:\Fanterlin's Projects\MyAgora\lib\systems\cafe\cafe_trade.dart` (new), `D:\Fanterlin's Projects\MyAgora\lib\systems\cafe\cafe_trade_core.dart` (new), `D:\Fanterlin's Projects\MyAgora\lib\systems\cafe\cafe_till.dart` (the rail's Trade job and the `_Rail` doc comment), `D:\Fanterlin's Projects\MyAgora\docs\engineering\teams\pos.md`, `D:\Fanterlin's Projects\MyAgora\docs\engineering\reports\pos.md` (this entry)
- **Verified:**
  - Gate, over all five changed files: `bash tool/team_verify.sh --team pos lib/systems/cafe/cafe_trade.dart lib/systems/cafe/cafe_trade_core.dart lib/systems/cafe/cafe_till.dart docs/engineering/teams/pos.md docs/engineering/reports/pos.md` → `== 5 file(s) for pos` / `ok every file is pos's` / `ok 3 Dart file(s) parse` / `ok invisible characters: 5/5 files add none` / 25 × `FAIL missing string getter cafeTrade*` / `ok strings: 79 uses checked against 1750 AppLocalizations members, 25 missing` / `ok l10n: app_localizations.dart unchanged from HEAD` / `ok 416 total` / `FAIL`. **The 25 FAILs are exactly the 25 rows of the string table above and nothing else** — checked by sorting both lists and diffing them (identical) — and are the one FAIL a team may leave.
  - `cafe_trade_core.dart` copied to a temp directory with `cafe_floor_core.dart` and driven by a hand-written harness under `dart run`: **64 checks, ALL CHECKS PASS.** Closed-status rule (`completed` in, case and space folded; `delivered`, `ready`, `pending`, `cancelled`, `refunded` and blank all out — the `delivered` assertion was inverted when the set was aligned to the server's rule, so the harness now tests the contract rather than the code against itself). The comparison day: same weekday, seven days back, at local midnight, across a month boundary (2026-10-02 → 2026-09-25) and a year boundary (2027-01-03 → 2026-12-27). Day figures: three of five fixture tabs land on the day, takings 200, average 66.67, newest first, an hour with nothing is ABSENT rather than zero, an empty day has takings 0 and **no** average, and a day built from a server envelope behaves identically to one folded from tabs. The bars: window 9–17 from the union of both days, the current hour belongs to today, hour 0 belongs to today, an hour that closed nothing is a solid zero, hour 12 onward is the outline, an outline hour with nothing is 0 rather than absent, nothing is drawn past the last traded hour, both days empty draws no chart, a comparison day with no tabs draws no outline at all, a figure stamped in an hour the clock says is still to come is still drawn solid, and `asOfHour: null` (a finished day) is all solid. The median: an odd count takes the middle (6:40), an even count means the two middles (5:30), 3 rounds is thin and prints nothing, 9 is thin and 10 is not, 11 prints 6:00, a negative wait is dropped and not clamped, and a server answer of 0 rounds prints no figure and is not called thin. Zones: three bands in the floor's own order, closed and open kept apart, the unzoned band last, `CafeTradeZones.hidden` draws nothing, 50 EGP on a deleted table and a table-less tab reported as unplaced instead of folded into "Tables", and 0.1 + 0.2 does not invent an unplaced tab.
  - The money path was not touched: no file in this pass edits `servicescoffee_shop_service.dart`, so `_mergeOrderLines`, the this-table-and-still-open guard and `createOrder` are byte-identical. `pos/wall_display.dart` is untouched, so the wall's owner-store fallback is too. Trade contains **no write of any kind**: `grep -nE "\.(insert|update|upsert|delete)\(|rpc\(|functionName"` over the two new files returns four lines, all of them the two read RPCs (`cafe_trade.dart:284,285,428,429`) and nothing else.
  - The RPC contract was transcribed from `reports/backend.md` field by field: argument names `p_store_id` / `p_day` / `p_window_days`; envelope `success` / `data` / `error.code` / `warnings`; `data.day`, `day_is_today`, `as_of_hour`, `compare_day`, `hours[].{day,hour,takings}`, `day_total.{takings,tabs}`, `compare_total`, `order_to_table.{median_seconds,rounds,from,to}`; and for the zones `data.shown` plus `zones[].{zone,closed_takings,open_takings}`. Dates in the payload are café-local `YYYY-MM-DD` and are parsed as local midnight with **no** `toLocal()`, which would shift a Cairo day onto the day before on a device west of it.
  - No timing prose and no forward-looking figure: `grep -nEi "usually|soon|estimat|forecast|project|on track|expect"` over the two new files returns nine lines, **every one of them a comment that forbids the thing** (`cafe_trade.dart:13,21,22,1028,1302`, `cafe_trade_core.dart:21,38,64,227`) and not one of them a string or a computed value. The only durations on the screen are the median (a past middle) and hour buckets of tabs that have closed.
  - Numerals: every figure goes through `MoneyText`, `cafeNumerals`, `latinInt`, `latinPrice` or `latinDigits`, so Western digits hold in Arabic; the hour axis is `MaterialLocalizations.formatHour` through `latinDigits`, the same treatment `cafeClockTime` gets.
  - `double.clamp` returns `double` (checked with `dart run`), so the bar geometry types check without a cast; the two RPC responses are held as `dynamic` rather than `Object?` so `runtimeType` in the shape-error message compiles, which is how `CafeReads.markRoundServed` does it.
- **Not verified:** nothing was rendered, and nothing was run against a database — neither RPC exists yet, so **the entire server path is unexercised**; only the fallback's arithmetic is proven. No `flutter analyze`, no build, no device (team rules). Specifically unchecked: RenderFlex behaviour of the chart at 900 px and at a raised text scale (the bars are sized from a `LayoutBuilder` and the hour labels sit in their own equal-flex row for exactly that reason, but it was not drawn); that `orders` RLS lets a store owner read eight days of their own rows in one select; whether the 1000-row limit is honoured as asked (known issue 17 — `truncated` exists because it may not be); that `SupabaseDBService.rpc` surfaces a missing function as PGRST202 rather than swallowing it (it re-raises everything but 42P10, read from the source, not probed); the Arabic line lengths of the 25 new strings inside the legend row and the zone rows; and every median and zone path, because `cafe_rounds`, `stores.show_zone_revenue` and `tables.zone` are all unapplied. Three known gaps, left deliberately: a **truncated** fallback read under-reports the zone rows' "Closed today" column with no note inside that card (the note is at the foot of the body, and the zone section does not draw at all today); `_hourLabel` uses `MaterialLocalizations.formatHour`, which is "10 AM" in a 12-hour locale and is clipped rather than ellipsised in a narrow slot — fine at 1194, tight at 900 with many trading hours; and `posIsStoreOwnerProvider` was not exercised, so the new refusal branch is reasoned, not seen.

## 2026-09-21 — Café suite phase 5: the Arabic pass (§I), no new surface

- **Built:** none. Phase 5 is mirroring and type across the committed café surfaces, and one shared rule for each, so there is no second Arabic screen to keep in step:
  - **`cafeProse(ref, base)`** and **`cafeFigured(ref, base)`** in `lib/systems/cafe/cafe_floor_parts.dart`, beside `cafeClockTime` — the suite's own answer to §I's type paragraph. `AgoraTokens` is the lead's file, so it is untouched.
  - `cafeProse` renders prose at the **Latin step** rather than 2 px under it, clears the tracking and clamps the leading into §I's **1.4–1.7**. `cafeFigured` is for a figure that sits inside a localised *phrase*; it keeps `cafeNumerals`' Roboto in English and, in Arabic, keeps **Alexandria** with the tracking cleared and the same leading clamp.
  - The reasoning that makes `cafeFigured` safe is worth keeping: **Western digits are a property of the string, not of the font.** Every figure on a café surface is already built by `latinInt` / `latinPrice` / `latinDigits`, and Alexandria carries Western digits, so dropping the Roboto pin loses nothing §I asks for and gains the Arabic face on the word beside the number.

- **Fixed:**
  1. **`cafeNumerals` was pinned over localised phrases in six places**, which set `fontFamily: 'Roboto'` over Arabic words (`main.dart:233` gives the Arabic tree Alexandria) and kept Latin metrics — including a `letterSpacing: -1` that closes Arabic's cursive joins, the same fault CLAUDE.md records for positive tracking. Now `cafeFigured`:
     - `cafe_floor_parts.dart` `CafeStateBadge` — `cafeMinutesShort` ("5 min" / "5 دقيقة").
     - `cafe_floor_parts.dart` `CafeTableTile` — the table number at 24/30 px, `height: 1`, `letterSpacing: -1`; its other branch is the sentence `posFloorUnnumbered` ("طاولة بلا رقم").
     - `cafe_table_detail.dart` — the same pair in the panel header at **52 px / height 1 / −1 track**, the suite's worst case.
     - `cafe_slip.dart` — the same pair at **44 px / height 1**, which is literally §9's named check ("Alexandria's taller line box does not clip").
     - `cafe_guest.dart` `CafeGuestTableBanner` — `posTableLabel` ("Table 12" / "طاولة 12") at `title28`; it was `cafeNumerals(ref.localizedStyle(title28))`, i.e. Roboto **and** 2 px down. Now 28 px, Alexandria, leading 1.4.
     - `cafe_trade.dart` `_Bars` — the hour axis. `MaterialLocalizations.formatHour` in `ar` answers **"2 م"**, so the axis label is a phrase, not digits; the digits themselves were already folded by `latinDigits` inside `_hourLabel`, so nothing about the "Western digits" rule changed.
  2. **The 2 px drop where it actually hurts.** `AgoraTokens.label115` is 11.5 px and `ref.localizedStyle` renders it at **9.5 px** in Arabic — a counter-tablet label a barista has to lean in for, and the exact opposite of §I's "slightly larger". Moved to `cafeProse` at the four places the brief named, and only there:
     - **the tile foot** (`_TileFoot`): the out-of-order reason (`label115`), the late count (`label125`), and the round / QR / served word beside the money (`label115`);
     - **the slip**: all fifteen prose styles, `title15` down to `label115`, so the 80 mm paper reads at 11.5–13.5 in Arabic instead of 9.5–11.5. It sits in a `SingleChildScrollView`, so the taller line boxes grow rather than clip;
     - **the till's round strip** (`_RoundStrip`): the tab name (`title17`), "this round" (`label115`) and "provisional" (`label115`). It is a `Wrap` with a 240 px box and `maxLines: 1` + ellipsis, so §10's "each becomes a minimum" already holds;
     - **Trade's legend** (`_LegendEntry`): the day label, which is the thing that says which bar is which (§9 — never the drawing alone). Already `Flexible` + ellipsis.
     - The **wall** needed nothing: `_wallProse` already applies the drop and then clamps back up to `CafeMetrics.wallMinTextSize` (15 px, §9), which is the precedent these two helpers follow.
  3. **`cafe_slip.dart`'s running-tab line put the CURRENCY WORD into the generic monospace**, against the file header's own rule that "a generic monospace has no Arabic at all", and rendered money in the **opposite bidi order from `MoneyText`** two screens away. It is now a `Text.rich`: the figure span stays `cafeSlipMono` so the column still lines up with the prices in `_SlipLine` above it, `l10n.egp` is `cafeProse`, and the pair is pinned `TextDirection.ltr` in `MoneyText`'s span order. One suite, one way round.
  4. **`in_store_order_page.dart` printed Arabic-Indic digits on the guest status page.** `_placedStamp` (`formatMediumDate` + `formatTimeOfDay`) and `_clock` went straight to `MaterialLocalizations` with no fold; intl's `ar` **date** symbols are Arabic-Indic even though `NumberFormat` for `ar` is Western (CLAUDE.md, Digits). Both now go through `latinDigits`, which is what the staff side's `cafeClockTime` / `cafeFullDate` always did. This was the only §I numeral leak found in the suite.
  5. Two stale doc details corrected in the same files: `cafe_slip.dart`'s type paragraph (it named `ref.localizedStyle`, which the file no longer calls) and its now-unused `localization_helper` import, removed so it does not become an analyzer info.

- **Checked and found already correct** — the evidence the suite is RTL-safe. **What the counts cover**, exactly: the 16 files of `lib/systems/cafe/`, plus `pos/wall_display.dart`, `pos/wall_tickets.dart`, `menue_screens.dart`, `In_store_cart.dart`, `in_store_order_page.dart`, `table_page_v2.dart`, `table_management_grid.dart`, `optimize_widgets.dart` and `components/menu_grid.dart` — the brief's list plus the two files those screens compose from. **Four pos files were NOT audited** and are where the next phase should look: `edit_table_v2.dart` (the table form and the printable QR plate — the largest un-audited surface, and it predates the café suite), `analytics_dashboard.dart` (also carries the Arabic-Indic date leak noted under Planned), `pos/notification_panel.dart` and `pos/pos_table_number.dart`. "Zero defects" below means zero in the audited set, not in `lib/systems/` as a whole:
  - **Logical properties: zero defects.** `EdgeInsets.only(left:/right:)` → **0** (including a multiline regex pass). `EdgeInsets.fromLTRB` → **0**. `Alignment.centerLeft`/`centerRight`/`topLeft`/`topRight`/`bottomLeft`/`bottomRight` → **0**. `Positioned(` → **0**. `BorderRadius.only`/`BorderRadius.horizontal` → **0** (both hits are `BorderRadiusDirectional.only`, `cafe_floor_tablet.dart:605`, `cafe_table_detail.dart:816`). `TextAlign.left`/`TextAlign.right` → **0**. Every `Border(…)` hit is either `BorderDirectional(start:/end:)` (8 of them) or a `Border(bottom:)` / `Border.all` / `RoundedRectangleBorder` / `OutlineInputBorder`, none of which is directional. The remaining `Alignment.center` uses (6) and `BorderRadius.circular` / `.vertical(top:)` are direction-neutral by definition.
  - **The 5 px stripe, the rail, the badge dot and the money column mirror by construction, not by a branch.** The stripe is a fixed-width `ColoredBox` as the first child of the tile's `Row` under `Directionality` (`CafeTableTile`), so it lands on the trailing edge in Arabic; the phone floor's variant is `BorderDirectional` (`cafe_floor_phone.dart:328`). The till's `_Rail` is the first child of the screen's `Row` and the tab column's divider is `BorderDirectional(end:)`. `CafeStateCount`'s dot is the first child of its `Row`. Money is always a non-flex child at one end of its `Row` — `_TileFoot` puts `Expanded(MoneyText)` first and the round word last, `cafe_till.dart:630` and `:1187` put it after an `Expanded` and a `Spacer` — so it sits on an outside edge in both directions. There is no second Arabic composition anywhere in the suite.
  - **Arrows: nothing hand-swapped.** The whole suite contains exactly two arrow icons, `Icons.arrow_back` in `cafe_menu_manager.dart:797` and `cafe_trade.dart:799`, each already commented as self-mirroring, and **no** `Transform`, `scaleX`, `rotationY` or hand-written `matchTextDirection`. No `chevron_*` at all.
  - **The only `Directionality.of(context)` reads are the ones that must be.** `showCafeTableDetail` and `showCafeItemPanel` compute a `SlideTransition` begin `Offset(rtl ? -1 : 1, 0)` — `Offset` has no directional form, so a conditional is correct here — and both panels are anchored with `AlignmentDirectional.centerEnd`. `cafe_floor_tablet.dart:608` and `cafe_table_detail.dart:819` are `BorderRadiusDirectional.resolve`. `cafe_item_panel.dart:1275` pins a numeric `TextField` to `ltr`, which is right for a price or a stock count.
  - **Numerals: no other leak.** `toStringAsFixed` → **0** (the one hit is a comment recording an old dollar-sign bug). `NumberFormat` → **0**. Every user-visible figure resolves to `MoneyText`, `cafeNumerals`/`cafeFigured`, `latinInt`, `latinPrice`, `localeCount` or `latinDigits` — 110 call sites counted across the suite. **The Trade chart axis was already correct**: `_hourLabel` folds `formatHour` through `latinDigits`, and `_minutesAndSeconds` / `cafeTradeMedianFrom` use `latinInt`. `cafeClockTime` and `cafeFullDate` fold too, so the slip's round-time line, the table detail, the till's "Opened", the wall's "Sent" and Trade's date labels were all already Western.
  - **The wall's type floor holds in Arabic.** `_wallProse` localises first and then clamps up to 15 px, so an item line is 19 → 17 and metadata 17 → 15, and `_wallNumerals` is only ever handed bare figures (the clock, a ticket count, `'${latinInt(q)}×'`, a raw `table_number`, the literal `'QR'`) — never a localised phrase. Nothing on the wall needed changing.
  - **No new invisible or bidi characters**, confirmed by the gate against HEAD on all seven changed Dart files (`ok invisible characters: 7/7 files add none`). CLAUDE.md's deliberate U+200E marks are in the ranking copy and two order-reference lines; none is on a café surface, and this pass added none.
  - **No café string needs a bidi isolate**, and the reason is structural rather than lucky: every interpolation in the ~171 `cafe*` keys is a **number** (`{count}`, `{number}`, `{time}`, `{day}`, `{period}`), and a Western-digit run is its own EN-class run that the bidi algorithm keeps intact wherever it sits in Arabic prose. The mixed-direction *pairs* are handled outside the strings — `MoneyText` and now the slip's total pin the figure-plus-currency pair to `ltr`, and the currency word is a separate span. The ` · ` joins were walked by hand against UBA N1/N2 (`cafe_slip.dart`'s round · zone · time, `cafe_table_detail.dart:639`, `cafe_trade.dart`'s bar tooltip): in each one the separator resolves to the paragraph level and the parts still read in their logical order right-to-left. The one place a mark *would* help is the slip's server line, and the fix for it is a string, requested below.

- **Planned:** finish the 2 px question across the remaining ~53 `ref.localizedStyle(AgoraTokens.label115/label11/eyebrow*)` sites in the suite (11 in `cafe_table_detail.dart`, 8 in `in_store_order_page.dart`, 5 in `In_store_cart.dart`, 4 each in `cafe_floor_parts.dart` and `menue_screens.dart`, 3 each in `cafe_floor_phone.dart`, `cafe_item_panel.dart`, `cafe_menu_manager.dart`, `cafe_till.dart`, `cafe_trade.dart`, 2 each in `cafe_floor_tablet.dart`, `cafe_guest.dart`, `table_page_v2.dart`). Left out of this pass on purpose: a type change is a layout change, RenderFlex overflow is the one defect no check a team may run can see, and the brief said not to re-lay-out a screen. Worth doing as **one** pass behind a rendered Arabic build rather than in pieces. Also still open from earlier phases: `analytics_dashboard.dart`'s `MaterialLocalizations` dates print Arabic-Indic digits (outside this brief's file list), and known issues 2, 4, 5, 7, 9, 10, 11, 13, 15, 17–22.

- **Needs from the lead:**
  1. **A ruling on which way money reads in Arabic, recorded once.** §I says "Currency reads جنيه after the figure". `MoneyText` (commerce's, read-only to this team) pins `TextDirection.ltr` and documents the opposite reading of that sentence — it puts the digits on the **left** and the currency word on the **right**, arguing Egyptian shelf tickets are written that way. Under natural RTL the same string renders with the digits on the right and the word to their left, which is "after the figure" in *reading* order. Both are defensible; they are not the same picture. This pass made the slip **match `MoneyText`** rather than litigate it, because one suite may not render money two ways — but the decision belongs somewhere other than a comment in a checkout widget. If it goes the other way, the change is `MoneyText` plus the slip's one `textDirection` line, not thirteen café screens.
  2. **`AgoraTokens.arabic` contradicts café spec §I, and that is now papered over locally in four places.** It subtracts 2 px and pins 1.45; §I asks for "a slightly larger optical size and looser line height (1.4–1.7 vs 1.2–1.5)". The café now has `cafeProse`, the wall has `_wallProse`, and two other teams have their own workarounds (`orders_sections.dart`'s `eyebrowStyle` clears the tracking `arabic()` leaves behind; `near_me_page.dart:1318` refuses a mono family so as not to lose Alexandria). Four private fixes for one token is the shape of a thing that should be decided in `design_tokens.dart` — either §I is a café-only exception, or `arabic()` is wrong for the whole app. Not changed here: it is the lead's file.
  - **Strings** (one row, requested not written):

    | getter | kind | en | ar | used at |
    |---|---|---|---|---|
    | `cafeSlipServerNamed` | `(name)` | Server: {name} | الخادم: {name} | `cafe_slip.dart` `CafeSlip`, replacing the code-built `'${l10n.cafeSlipServer}: ${name}'` |

    Why: that is the suite's only place where a **free-text Latin** value (a server's name) is concatenated to Arabic prose with punctuation built in Dart. The colon is a neutral between an Arabic run and a Latin one, so it resolves to the paragraph level and renders hugging the Latin name — the reading order is right, the punctuation looks misplaced. Moving the colon inside the string lets a translator place it, which is the fix, and no code-side bidi mark is then needed. `cafeSlipServer` stays (it is the bare label); this is an addition, not a rename. **Left unfixed in code deliberately** — a `\u200E` in a Dart literal is exactly the edit CLAUDE.md warns lands as a raw invisible character.

- **Needs from other teams:**
  - **commerce → `lib/ui/checkout/widgets/money_text.dart`:** no change requested, only a note. The `textDirection: TextDirection.ltr` pin and its comment are the app's de facto ruling on item 1 above; if the lead rules the other way, that line and the slip's matching one move together. Also noted: `MoneyText`'s `currencyStyle` goes through `ref.localizedStyle`, so a café caller passing `AgoraTokens.label115` gets the currency word at **9.5 px** in Arabic beside a 19 px figure. Not worked around here — the café passes the token unchanged so money looks identical on every screen — but it is the same 2 px question, on commerce's side of the line.
  - **platform / lead → `pubspec.yaml`:** confirmation that no monospace family is or will be bundled, since `cafeSlipMono` falls back to `'Courier New'` → `'Roboto Mono'` → `'monospace'` and §3.2's `ui-monospace` is otherwise unmet. Nothing to change today.

- **Needs from the CTO:** an **Arabic device or browser pass over the café suite**, which is the one thing this phase cannot do for itself. §9's two Arabic acceptance checks are geometric — "verify the 5 px stripe, the badge dot and the currency suffix all mirror, and that Alexandria's taller line box does not clip the 112 px tile" — and they can only be *reasoned* from the code, which is what was done. The places to look first are the ones whose leading this pass opened: the table detail header (52 px), the slip's table number (44 px), the phone floor's 112 px tile, and the till's round strip at a 900 px window. Everything else from phase 4 is unchanged and still waits on `20260921_cafe_trade_read.sql`, `20260920_cafe_rounds.sql` and `20260920_cafe_shop_and_table_settings.sql`.

- **Files touched:**
  - `D:\Fanterlin's Projects\MyAgora\lib\systems\cafe\cafe_floor_parts.dart` (`cafeProse`, `cafeFigured`, `_cafeArabicLeading`; `CafeStateBadge`; `CafeTableTile`'s number; `_TileFoot` ×3)
  - `D:\Fanterlin's Projects\MyAgora\lib\systems\cafe\cafe_table_detail.dart` (the panel header's table number)
  - `D:\Fanterlin's Projects\MyAgora\lib\systems\cafe\cafe_guest.dart` (`CafeGuestTableBanner`; a one-symbol `show cafeFigured` import)
  - `D:\Fanterlin's Projects\MyAgora\lib\systems\cafe\cafe_slip.dart` (the table number; the running-tab `Text.rich`; all 15 prose styles → `cafeProse`; the `localization_helper` import removed; the header's type paragraph)
  - `D:\Fanterlin's Projects\MyAgora\lib\systems\cafe\cafe_till.dart` (`_RoundStrip` ×3)
  - `D:\Fanterlin's Projects\MyAgora\lib\systems\cafe\cafe_trade.dart` (`_LegendEntry`'s label; `_Bars`' hour axis)
  - `D:\Fanterlin's Projects\MyAgora\lib\systems\in_store_order_page.dart` (`_placedStamp`, `_clock`, one `latinDigits` import)
  - `D:\Fanterlin's Projects\MyAgora\docs\engineering\teams\pos.md`
  - `D:\Fanterlin's Projects\MyAgora\docs\engineering\reports\pos.md` (this entry)
  - No new file, no deleted file, no OWNERS change.

- **Verified:**
  - Gate, over all nine changed files — `bash tool/team_verify.sh --team pos lib/systems/cafe/cafe_floor_parts.dart lib/systems/cafe/cafe_table_detail.dart lib/systems/cafe/cafe_guest.dart lib/systems/cafe/cafe_slip.dart lib/systems/cafe/cafe_till.dart lib/systems/cafe/cafe_trade.dart lib/systems/in_store_order_page.dart docs/engineering/teams/pos.md docs/engineering/reports/pos.md` — result lines pasted below. **No missing string is requested against the gate**: `cafeSlipServerNamed` is a proposal with no call site, so the gate passes clean.
  - Gate result lines, verbatim:

    ```
    == 9 file(s) for pos
    == lane
      ok    every file is pos's
    == parse
      ok    7 Dart file(s) parse
    == strings and invisible characters
      ok    invisible characters: 9/9 files add none
      ok    strings: 261 uses checked against 1775 AppLocalizations members, 0 missing
      ok    l10n: app_localizations.dart unchanged from HEAD
    == owners
      ok    416  total
    PASS
    ```

  - **The money path was not touched.** No file in this pass edits `servicescoffee_shop_service.dart`, so `createOrder`, `_mergeOrderLines`, `_orderMergeKey` and the this-table-and-still-open guard are byte-identical to HEAD. `pos/wall_display.dart` is untouched, so the wall's `posActiveStoreIdProvider` owner-store fallback is too. `cafe_till.dart`'s `_send` and the slip's figures were read but not changed: every figure on the slip still comes from the recorded round, so a reprint still survives a menu price change. Trade still buckets by the local day and still excludes cancelled orders (`cafeIsVoid`, `cafeTradeClosedStatuses`) — nothing in this pass is arithmetic.
  - **Every edit is presentation only.** The diff contains no conditional on data, no provider, no read and no write; it is `TextStyle` construction, one `Text` → `Text.rich`, two `latinDigits` calls, one import added, one removed, and comments.
  - Arithmetic on the type rule, by hand against `design_tokens.dart`: `label115` 11.5 → Arabic **9.5/1.45** under `ref.localizedStyle`, **11.5/1.4** under `cafeProse`; `label125` 12.5 → 10.5/1.45 vs 12.5/1.4; `title17` 17/1.25 → 15/1.45 vs 17/1.4; `body135` 13.5/1.55 → 11.5/1.45 vs 13.5/1.55. `cafeFigured` leaves **English byte-identical**, because `cafeNumerals` sets `fontFamily: 'Roboto'` and Roboto is already the Latin theme face (`main.dart:233`) — so every Latin composition in this diff renders exactly as it did.
  - `_cafeArabicLeading` is pure Dart, so it was copied to a temp directory and driven under `dart run` — the one executable check this pass had available: **13 checks, ALL CHECKS PASS.** null → 1.4; 1 (every big café numeral) → 1.4; 1.2 (badge, hour axis) → 1.4; 1.25 (`title17`) → 1.4; 1.3 (`title15`) → 1.4; 1.4 and 1.7 held at the band's edges; 1.45 (`AgoraTokens.arabic`'s pin) unchanged; 1.55 (`body135`) and 1.6 (`body13`) unchanged; 1.8 and 3 clamped down to 1.7; 0 → 1.4.
  - The grep counts in "Checked and found already correct" were each run over the full file set, not a sample.

- **Not verified:** **nothing was rendered, in either language.** Both §9 Arabic checks are geometric and were reasoned from the code: the 112 px phone tile and the 52 / 44 px table numbers now ask for a taller line box, and their containers are `minHeight` / `Wrap` / `Flexible` + ellipsis, which §10 says is the point — but no one has looked at it. **The one place in this diff where the growth is not absorbed by `maxLines: 1` + ellipsis, a `Wrap` or a `Flexible`** is the slip's SHOP NAME: `title15` has no `maxLines`, so in Arabic it goes from 13/1.45 to 15/1.4 on a fixed 302 px paper and a long café name may take a second line it did not take before. It cannot overflow — it is a `Column` inside a `SingleChildScrollView` — but it changes the header's proportions, which §3.2's pinned metrics did not anticipate. Kept rather than reverted, because "slightly larger" is precisely what §I asks for and the shop name is the line a bar reads first; **reverting it is one line** (`cafeProse(ref, AgoraTokens.title15)` → the old `ref.localizedStyle`, plus restoring the `localization_helper` import) if the rendered Arabic slip says otherwise. Also unchecked, though it is unchanged by this pass: the slip is a `showDialog` route, so its `Localizations` comes from the Navigator's context while `cafeProse` reads `currentLanguageProvider` — the same two sources the file already mixed (`AppLocalizations.of(context)` beside `ref.localizedStyle`), so no new risk, but the pair has never been seen agreeing on a real dialog. Specifically unchecked: whether Alexandria at 44/1.4 fits the slip's 302 px paper without wrapping; whether the till's round strip still holds four controls on one run at a 900 px window with Arabic at the Latin step; whether Alexandria's Western digits are metrically close enough to Roboto's that the slip's mono price column still reads as a column beside the prose (the figures themselves are still mono — only the currency word moved); and the actual visual bidi order of the slip's total, the ` · ` joins and the `'${latinInt(q)}×'` quantity in a right-to-left paragraph. On that last one: `'3×'` at the end of an RTL run renders as `×3` on screen and still reads correctly right-to-left; pinning it `ltr` would fix the picture but would also re-resolve its `textAlign` inside a fixed-width box, which is composition, so it is **reported rather than changed** (`cafe_table_detail.dart`'s round lines, `pos/wall_display.dart`'s `_TicketLines`). No `flutter analyze`, no build, no test, no SQL, no git write (team rules); the two new helpers are `TextStyle` arithmetic, so only their clamp (`_cafeArabicLeading`) could be executed — the size and family arithmetic around it was checked by reading `design_tokens.dart`, `localization_helper.dart` and `main.dart:233`.

## 2026-09-21 — Café pass 1 ("one ecosystem", fix batch 1): the till at every width, staff off the guest cart, a status step, tabs with no table, the guest page after close
- **Built:**
  - **The till on a phone** (`lib/systems/cafe/cafe_till.dart`). `CafeTill` now branches on its own pane: ≥ 900 is the unchanged 1b composition (`_wideTill`), below it `_PhoneTill` is one column — `_PhoneTabPicker` (the chosen table, where its tab has got to, its status step, and "Open tabs · n", which opens `_showPhoneTabSheet`: the wide screen's own `_TabColumn`, re-read live, closing on a pick), then `_MenuPane(isWide: false)`, then `_RoundStrip` pinned under the grid (capped at 42 % of the screen, then it scrolls). Same providers, same `_send`, same `createOrder` call with `qrToken: null`. The phone gets `CafePhoneTabBar(current: till)` as its bottom bar.
  - **The shell honours till mode at every width** (`lib/systems/table_management_grid.dart`). The app-bar till toggle stays wide-only as briefed; the title says "Till" when the till is on screen.
  - **Phone tab bar: Floor · Till · Menu · Trade, all live** (`lib/systems/cafe/cafe_floor_phone.dart`, `CafePhoneTabBar(current:, storeId:)`, `CafePhoneTab`). Till flips the mode; Menu pushes `showCafeMenuManager`, Trade pushes `showCafeTrade` (both resolve the owner's store themselves when `storeId` is empty). **Slips was replaced by Menu** — a deviation from §5A's tab list, because there is no slips LIST surface: a slip is always one tab's and prints from the table detail (whole tab or per round) and after every send. Nothing in the bar says "Not built yet." any more.
  - **One next-step status button** (`CafeTabStatusStep`, `cafeSetTabStatus`, `cafeTabStatusErrorMessage` in `lib/systems/cafe/cafe_table_detail.dart`; the rule `cafeTabNextStatus` in `lib/systems/cafe/cafe_till_core.dart`). pending/confirmed → "Start preparing" writes `preparing`; preparing → "Mark ready" writes `ready`; ready → no button. On the table detail's actions (full width, above Another round / Close · cash), on every till `_TabCard`, on the phone till's tab line and on each "No table" card. Guarded against a double tap (`_busy`). Writes through `CoffeeShopService.updateOrderStatus` → `pos_set_order_status` (live, owner only); a `success: false` envelope is shown as the mapped refusal (`order_finalized`, `store_only`/`unauthorized`) or, for any other code, the generic "Could not update the order" plus the server's own `message`. Nothing falls back.
  - **Where the status is read** (one tap moves all three): the floor tile foot now prints Preparing / Ready ahead of the round caption (`cafeTabStatusWord`, `lib/systems/cafe/cafe_floor_parts.dart`), and the table detail's header facts add it; the wall's Ready column already promotes on `orders.status == 'ready'` (`posWallIsReadyStatus`, **no change** — the wall stays read-only, and `preparing` stays in "On the bar"); the guest ladder's `_stageIndex` already maps preparing → 2 and ready → 3 (**no change**).
  - **A new round puts a ready tab back on the bar** (`cafeRoundReopensTab` + `_CafeTillState._send`). `pos_submit_order` leaves an existing order's status untouched, so a round sent onto a `ready` tab would have gone straight to the wall's Ready column. After `createOrder` succeeds on a preparing/ready tab, the till writes `pending` through the same status RPC. A separate write after the money write, outside `createOrder`; its failure is logged, not shown as a failed send.
  - **Tabs with no table** (`CafeFloor.tabsWithoutTable` in `lib/systems/cafe/cafe_floor_providers.dart`; `_StrayTabCard` in `cafe_till.dart`; `cafeEndTabWithoutTable` in `cafe_table_detail.dart`; `CafeTabsWithoutTableNote` in `lib/systems/cafe/cafe_floor_tablet.dart`). `_composeFloor` used to drop an open order with a blank `metadata.table_id`, while the wall kept showing it. They are now kept, newest first, and the till lists them under **"No table"** (wide column and the phone's sheet) with the day and time opened (the day printed when it is not today — the two live ones are from 2026-09-12 and 2026-09-15), the recorded total, the status step, **Close · cash** (→ `completed`) and **Cancel tab** (→ `cancelled`), both confirmed. Cancel is offered here only: a stale tab nobody paid should not be booked into today's takings. Both floors show "Open tabs with no table: n. End them at the till." with a Till button.
  - **Guest page after close** (`lib/systems/in_store_order_page.dart`). Once the tab is `completed` or `cancelled` (`_isClosed`), "Open the menu" is replaced by `_TabClosedNote` ("This tab is closed" / scan the table's code to start a new tab). A cancelled tab keeps its existing banner above as well.
- **Fixed:**
  - **Phones could not reach the till, the menu manager or Trade.** Cause: the shell drew the till only at ≥ 900, and the phone tab bar drew Till / Slips / Trade disabled as "Not built yet." Fixed as above; no café surface is unreachable at any width (Wall is the app-bar toggle at every width, Slip is on the table detail and after a send).
  - **Staff went through the guest cart.** Cause: `cafeSeatGuests`, `showCafeNewTabPicker`, the table detail's "Seat guests" and "Another round" all pushed `cafeMenuUri` → `/cloudehub/menu`, which writes the owner's own `cart_items` (known issue 4's unique index waiting for the second table) and ends on the guest status page. Fixed: all five call sites (tablet tile, phone tile, New tab sheet, detail Seat guests, detail Another round) call `cafeTillOpener(ref)` (new, `lib/systems/cafe/cafe_till_providers.dart`), which chooses the table and turns till mode on at any width; the two inside a sheet/panel resolve it before popping. After Send the till stays in till mode and opens the slip sheet — it never navigates. `cafeMenuUri` had no caller left and is deleted. (The table editor's own "Go to menu", `edit_table_v2.dart`, still opens the guest menu on purpose — it is the owner previewing the QR, not order entry — and was not in the brief.)
  - **Nothing wrote `preparing` or `ready`** since the wall became a display (2026-09-20), so the wall's Ready column and the guest ladder never moved. Fixed by the status step.
  - **Orphan tabs haunted the wall.** Fixed by the "No table" group.
  - **"Open the menu" after the tab was closed** sent the guest's next round into a NEW tab (`createOrder`'s guard) while the page still showed the settled one. Fixed.
  - **Stale comments**: `table_management_grid.dart` (the dropped-dialog note said the wall still writes preparing/ready; the "till only at ≥ 900" rationale), `cafe_floor_phone.dart`'s "three tabs that are not built" header, and `cafe_table_detail.dart`'s shape comment: rewritten.
- **Planned:**
  - **Served (not built — why).** The brief allows Served "as metadata only if a safe existing write exists". It does not: `pos_set_order_status` has no `served`; `pos_set_round_state` does not exist on the live database; the only order-metadata write is `assignWaiter`'s direct `orders` UPDATE, the kind of direct row PATCH backend asked pos to stop making; and "served" is already a ROUND fact (`cafe_rounds.served_at`, "Mark served", disabled with its reason until the rounds migration is applied). A second, order-level "served" would give one state two homes. So the step **stops at Ready**, and the next thing that happens to a tab is the existing, confirmed **Close · cash**. The step never offers `completed` (that would settle a tab without the cash confirmation) and never `confirmed` (the marketplace's step). Consequence: a ready tab stays in the wall's Ready column until it is closed or gets a new round.
  - Render the phone till, the phone tab bar and the "No table" group in both languages before calling this done (see Not verified).
  - The menu manager and Trade are now reachable at phone width but were drawn at 1194 × 834; if they misrender on a phone, a phone pass over both (spec screens, so a fix rather than a feature).
- **Needs from the lead:**
  - **Strings** — 11 keys, also at `C:\Users\User\AppData\Local\Temp\cafe_pass1_strings.json` (same text):

    | getter | kind | en | ar | used at |
    |---|---|---|---|---|
    | `cafeStepPreparing` | get | Start preparing | ابدأ التحضير | `cafe/cafe_table_detail.dart` `CafeTabStatusStep` |
    | `cafeStepReady` | get | Mark ready | علّمه جاهزًا | `cafe/cafe_table_detail.dart` `CafeTabStatusStep` |
    | `cafeCancelTab` | get | Cancel tab | إلغاء الحساب | `cafe/cafe_table_detail.dart` `cafeEndTabWithoutTable`; `cafe/cafe_till.dart` `_StrayTabCard` |
    | `cafeCancelTabBody` | get | Cancel this tab without taking payment. It leaves the kitchen board and does not count in the day’s takings. | ألغِ هذا الحساب دون تحصيل. يختفي من شاشة المطبخ ولا يُحسب في متحصلات اليوم. | `cafe/cafe_table_detail.dart` `cafeEndTabWithoutTable` |
    | `cafeTabClosed` | get | Tab closed. | تم إغلاق الحساب. | `cafe/cafe_table_detail.dart` `cafeEndTabWithoutTable` |
    | `cafeTabCancelled` | get | Tab cancelled. | تم إلغاء الحساب. | `cafe/cafe_table_detail.dart` `cafeEndTabWithoutTable` |
    | `cafeTabsWithoutTableNote` | `(count)` | Open tabs with no table: {count}. End them at the till. | حسابات مفتوحة بلا طاولة: {count}. أنهِها من الكاشير. | `cafe/cafe_floor_tablet.dart` `CafeTabsWithoutTableNote` (both floors) |
    | `cafeNoTableGroup` | get | No table | بلا طاولة | `cafe/cafe_till.dart` `_TabColumn`, `_StrayTabCard` |
    | `cafeNoTableGroupBody` | get | These tabs name no table, so no round can be added. Move them along, close them or cancel them here. | هذه الحسابات بلا طاولة، فلا يمكن إضافة جولة إليها. حدّث حالتها أو أغلقها أو ألغِها من هنا. | `cafe/cafe_till.dart` `_TabColumn` |
    | `posOrderTabClosedTitle` | get | This tab is closed | هذا الحساب مغلق | `in_store_order_page.dart` `_TabClosedNote` |
    | `posOrderTabClosedBody` | get | To order again, scan the code on your table. That starts a new tab. | للطلب مرة أخرى، امسح الرمز الموجود على طاولتك. سيبدأ ذلك حسابًا جديدًا. | `in_store_order_page.dart` `_TabClosedNote` |

    Wording follows the glossary already in the file: الحساب for a tab, الكاشير for the till (`cafeTabTill`), شاشة المطبخ for the wall (`posWallTitle`), المتحصلات for takings (`cafeTradeTakings`), جاهز for ready (`posStatusReady`).
  - **Two existing getters are live again**: `posFloorStatusUpdated` and `posFloorStatusFailed` (the map listed them as orphaned on 2026-09-20). Do not delete them.
  - **One getter is orphaned by this pass**: `cafeTabSlips` (its only call site was the phone bar's disabled Slips tab, which Menu replaced). Remove it (en, ar, getter) or keep it for a future slips list; listed in the map's Dead code section. `cafeNotBuiltYet` stays live (Move tab, Split).
  - **Router: no change needed.** Till, floor and wall stay modes of `/ManageTables`; the menu manager and Trade stay pushed routes.
  - No token, OWNERS or other shared-file change.
- **Needs from other teams:**
  - **backend** → `pos_submit_order` (v1 live; v2 `20260920_pos_submit_order_rounds.sql`): when a round attaches to an order whose status is `preparing` or `ready`, set it back to `pending`. The till now does this itself after its own sends, but a GUEST's second round cannot (the status RPC is owner only), so a guest round sent onto a ready tab still lands in the wall's Ready column until someone steps it.
  - **backend** → a round-level served write (`pos_set_round_state`, already planned with the rounds migration) is what lets a ticket leave the wall before its tab closes.
- **Needs from the CTO:** none. Every change works on the live database as it is: the status step uses only `pending` / `preparing` / `ready` / `completed` / `cancelled` through the live `pos_set_order_status`, and nothing calls `pos_set_round_state`.
- **Files touched:**
  - `D:\Fanterlin's Projects\MyAgora\lib\systems\table_management_grid.dart`
  - `D:\Fanterlin's Projects\MyAgora\lib\systems\in_store_order_page.dart`
  - `D:\Fanterlin's Projects\MyAgora\lib\systems\cafe\cafe_till.dart`
  - `D:\Fanterlin's Projects\MyAgora\lib\systems\cafe\cafe_till_core.dart`
  - `D:\Fanterlin's Projects\MyAgora\lib\systems\cafe\cafe_till_providers.dart`
  - `D:\Fanterlin's Projects\MyAgora\lib\systems\cafe\cafe_floor_phone.dart`
  - `D:\Fanterlin's Projects\MyAgora\lib\systems\cafe\cafe_floor_tablet.dart`
  - `D:\Fanterlin's Projects\MyAgora\lib\systems\cafe\cafe_floor_parts.dart` (`cafeMenuUri` deleted)
  - `D:\Fanterlin's Projects\MyAgora\lib\systems\cafe\cafe_floor_providers.dart`
  - `D:\Fanterlin's Projects\MyAgora\lib\systems\cafe\cafe_table_detail.dart`
  - `D:\Fanterlin's Projects\MyAgora\docs\engineering\teams\pos.md`
  - `D:\Fanterlin's Projects\MyAgora\docs\engineering\reports\pos.md` (this entry)
  - No new file, no deleted file, no OWNERS change. Not touched: `servicescoffee_shop_service.dart` (so `createOrder`, `_mergeOrderLines` and the this-table-and-still-open guard are byte-identical to HEAD), `pos/wall_display.dart` and `pos/wall_tickets.dart` (the wall and its owner-store fallback), analytics.
- **Verified:**
  - Gate — `bash tool/team_verify.sh --team pos` over the ten Dart files above. Result lines, verbatim:

    ```
    == 10 file(s) for pos
    == lane
      ok    every file is pos's
    == parse
      ok    10 Dart file(s) parse
    == strings and invisible characters
      ok    invisible characters: 10/10 files add none
      FAIL  missing string getter `cafeCancelTab`, used at lib/systems/cafe/cafe_till.dart:896, lib/systems/cafe/cafe_table_detail.dart:1326
      FAIL  missing string getter `cafeCancelTabBody`, used at lib/systems/cafe/cafe_table_detail.dart:1338
      FAIL  missing string getter `cafeNoTableGroup`, used at lib/systems/cafe/cafe_till.dart:609, lib/systems/cafe/cafe_till.dart:837
      FAIL  missing string getter `cafeNoTableGroupBody`, used at lib/systems/cafe/cafe_till.dart:616
      FAIL  missing string getter `cafeStepPreparing`, used at lib/systems/cafe/cafe_table_detail.dart:1280
      FAIL  missing string getter `cafeStepReady`, used at lib/systems/cafe/cafe_table_detail.dart:1280
      FAIL  missing string getter `cafeTabCancelled`, used at lib/systems/cafe/cafe_table_detail.dart:1365
      FAIL  missing string getter `cafeTabClosed`, used at lib/systems/cafe/cafe_table_detail.dart:1365
      FAIL  missing string getter `cafeTabsWithoutTableNote`, used at lib/systems/cafe/cafe_floor_tablet.dart:260
      FAIL  missing string getter `posOrderTabClosedBody`, used at lib/systems/in_store_order_page.dart:510
      FAIL  missing string getter `posOrderTabClosedTitle`, used at lib/systems/in_store_order_page.dart:503
      ok    strings: 257 uses checked against 1799 AppLocalizations members, 11 missing
      ok    l10n: app_localizations.dart unchanged from HEAD
    == owners
      ok    420  total
    FAIL
    ```

    The eleven FAILs are exactly the eleven keys in the table and the JSON; nothing else fails.
  - `cafeTabNextStatus` and `cafeRoundReopensTab`, copied with `cafe_floor_core.dart` to a temp directory and driven under `dart run`: **15 checks, ALL PASS** (pending/confirmed → preparing, padded "Preparing" → ready, ready/completed/cancelled/delivered/blank → null; reopen true for preparing/ready/READY, false for pending/confirmed/completed/cancelled).
  - Checked in the SDK that the icons used exist (`coffee_maker_outlined`, `room_service_outlined`, `list_alt_outlined`) and that `MaterialLocalizations.formatShortMonthDay` exists.
  - A tab with no table reaches the floor feed: `_isInStoreRow` (`servicescoffee_shop_service.dart`) admits a row on `order_type == 'in_store'` OR `metadata.source == 'pos_in_store'` OR a table id, so a blank table id alone does not drop it; the floor and the wall read the same `getActiveOrdersStream`, which is why the wall shows the two live ones.
  - `cafeTabSlips` has no call site left in `lib/` (grep); `cafeNotBuiltYet` has two (`cafe_table_detail.dart`).
- **Not verified:** **nothing was rendered, and `flutter analyze` was not run** (team rules), so type errors and RenderFlex overflow are unchecked — the phone till (`_PhoneTabPicker`'s Row of a title column beside "Open tabs · n" at 320–424 px, the pinned round strip, the 80 % tab sheet), the phone tab bar with four labels in Arabic, the till's 296 px column now carrying a status button and "No table" cards with three buttons in a `Wrap`, and the guest `_TabClosedNote`. The menu manager and Trade have never been opened below 900 px. Not tested against the live database: the status step's round trip through `pos_set_order_status`, the wall moving a ticket to Ready, the guest ladder moving, the reopen-to-pending write after a till send, and closing/cancelling the two live orphan tabs. `cafeTillOpener` flipping the shell from a closed side panel was reasoned, not run.

## 2026-09-21 — Café pass 2A ("one ecosystem", batch 2A): take payment, cancel with a reason, options at the till, option prices only when charged
- **Built:**
  - **Take payment** (`lib/systems/cafe/cafe_till_pay.dart`, new; `lib/systems/cafe/cafe_till_core.dart`; `lib/systems/servicescoffee_shop_service.dart`). One pay sheet, `showCafePaySheet`, opened from the table detail ("Take payment", where "Close · cash" was), from every till tab card (new) and from every "No table" card. End to end: the sheet shows **Total due** (`CafeTab.totalDue`, or `Order.total` for a tab with no table), an optional **Discount** (amount), **To pay** (net), **How it was paid** (cash / card / wallet; one line for the whole net by default; "Split across two methods" adds a second line whose amount is the remainder, so Σ = net by construction), **Cash handed over** with quick chips (Exact, then the next 10 / 50 / 100 / 200) and the **Change** worked out as it is typed, then **Confirm payment** → `CoffeeShopService.closeTab` → `rpc('pos_close_tab', {p_order_id, p_payments, p_discount, p_tendered, p_idempotency_key})`, exactly per backend's contract. One UUID per attempt, kept only across a transport failure (a retry replays: "the tab will not be charged twice"), dropped on any envelope. On `payments_mismatch` / `payments_required` / `invalid_discount` the sheet reads the envelope's top-level `data.due` (`PosTabRejected`), re-prices, resets to one line, says "The amount due has changed. Check it and confirm again." and waits. It never falls back. On success with `settled: true` the sheet turns into the **summary**: discount, paid, each method and amount, cash handed over, change, and "Another tab is still open on this table" on `other_tab_open`. It is on screen only; nothing prints. The floor, the table, the tab and "Earlier today" are invalidated (`cafeRefreshAfterTabEnded`, through the container captured before the await). The arithmetic is `CafePayPlan`, in piastres (the server compares Σ = net exactly). `cafeParseCents` folds Arabic-Indic digits and `٫`.
  - **Cancel tab with a reason** (`showCafeCancelTab`, same file). It is offered on **every** open tab in the table detail (batch 1 had it on no-table tabs only) and on the "No table" cards. Three presets (Walked out / Entered by mistake / Guest changed their mind) fill a free-text field (`maxLength` 200, the server's limit). The button stays disabled until the reason is 1–200 characters. → `CoffeeShopService.cancelTab` → `rpc('pos_cancel_tab', {p_order_id, p_reason})`.
  - **Options at the till** (`lib/systems/cafe/cafe_till.dart` `_punchItem` / `_OptionPicker`; `lib/systems/cafe/cafe_till_providers.dart` `cafeTillOptionsProvider`, `cafeTillOptionFor`). Tapping a tile for an item with `product_options` rows opens a compact picker: one row per kind (size / milk / add-on), each kind's default preselected (the guest sheet's chosen → default → first rule), and "Add to the round". An item without options punches straight away. On the live database that is every item, because `product_options` is not applied. Options go on the punch as `{kind: name}` → `CartItem.customizations` → `posSubmitItemsPayload`, the guest path's shape. Different options are different lines (`cafePunchKey` already keyed on them), and `_PunchChip` prints them under the name. The store's options come from ONE read per store, watched by the grid, so a punch stays instant (a read per tap would put ~300 ms in front of every drink).
  - **Option prices only when the server charges them** (`lib/systems/cafe/cafe_reads.dart`). `final cafeOptionPricesChargedProvider = FutureProvider<bool>(...)` calls `rpc('pos_set_round_state', {p_round_id: null, p_state: null})`. Read in `20260920_pos_submit_order_rounds.sql`: with no user it answers `unauthorized`, with a user `invalid_request`, and both return before the `SELECT … FOR UPDATE`, so the probe never writes. Both parameter NAMES are sent, because with no arguments PostgREST answers PGRST202 even on a migrated database. PGRST202 / 42883 (and PGRST203) → false; any envelope or other PostgREST error → true; a transport failure leaves the provider in error, which every reader treats as false. It is not `autoDispose`, so the answer is cached for the session. At the till, while it is false: options are still chosen and sent, no "+10" is drawn, nothing is added to the provisional figure, and "Extras are recorded on the order but not charged yet." shows when any option has a price. Agent 2B may use it in the guest sheet.
  - A second probe of the same shape, `cafeCloseTabLiveProvider`, calls `pos_close_tab` with five null arguments (→ `unauthorized` / `order_missing` before the idempotency lookup). It decides what the pay sheet offers (see the fallback below).
- **Fixed:**
  - **"Close · cash" closed every tab on the table and recorded nothing about the money.** Cause: it was `clearTable` behind a bare confirm dialog. Now each sheet settles one tab; a second tab on the same table stays open and the detail shows it next. `_closeCash` and `cafeEndTabWithoutTable` are deleted. `clearTable` has no caller left (kept; listed as dead in the map).
  - **Stale strings (item 5).**
    - "Close · cash" is no longer drawn anywhere; `cafeTakePayment` replaces it on all three surfaces.
    - `posFloorCleared` ("… in the history") is no longer used: there is no history surface, and the summary replaced that snackbar.
    - `cafeRoundsNotOnBody` ("not switched on for this café") reads like a café setting the owner could turn on, when it is really a server update. It is drawn in files outside this brief (`cafe_floor_parts.dart`, `cafe_floor_phone.dart`, `cafe_floor_tablet.dart`), so I request a re-word of the existing key below rather than a new getter.
    - Stale comments rewritten in `cafe_table_detail.dart`, `cafe_till_core.dart` and `cafe_till.dart`'s header, which still said the till offers no options and no payment control.
  - **The fallback choice (item 1).** It applies on PGRST202 / PGRST203 / 42883 only. `closeTab` runs `updateOrderStatus(orderId, 'completed')` through `pos_set_order_status`; its side effects free the table when this was its last open tab, which is what `clearTable` did, per order. `cancelTab` runs `updateOrderStatus(orderId, 'cancelled')`. **I chose to write nothing extra**, even though `assignWaiter`'s direct `orders.metadata` write exists, for three reasons:
    1. Backend asked pos not to PATCH order rows around a close. `updated_at` is the close day `cafe_trade_day_figures` reads, so a metadata write would move the tab to a different day.
    2. `orders.metadata` is client-writable, so a "client-recorded" settlement could not be told from an audited one without teaching Trade a second rule.
    3. Backend's contract says "in fallback, record and show no payment, discount, change or close time".

    So while `cafeCloseTabLiveProvider` is false (the live database), the sheet shows only **Total due, one note** ("Discounts, card and wallet arrive with a server update. For now the tab closes as paid in cash, and the payment itself is not recorded.") **and Confirm**. There is no discount, method, split, cash handed over or change. After the close, a snackbar says "Tab closed." and no summary is shown. A fallback cancel says "Tab cancelled. Its reason is not recorded yet." An envelope with `success: false` never falls back, on either function. If the fallback's own status write is refused (`PosOrderStatusRejected`), the refusal is shown through `cafeTabStatusErrorMessage`.
- **Planned:**
  - Render the pay sheet, the cancel sheet and the option picker in both languages at 320–424 px and in the 296 px till column (see Not verified). If the till card's Wrap of status step + Take payment is too tall, also put Take payment on the phone picker line.
  - Once `20260922_pos_close_tab.sql` is applied, run backend's signed-in checks a–h from the till: pay one of two tabs, a card + cash split with change, a full discount → `[]`, the re-price on a pre-v2 tab, and a cancel with a reason.
  - Once rounds exist, the wall will still show rounds of a cancelled tab (backend asked pos to hide rounds whose tab is completed or cancelled). `pos/wall_display.dart` was not in this brief, so this goes to the next wall task.
  - The till caches the options read while the grid is on screen, so an option added in the item panel appears at the till the next time the till is opened. If the counter needs it sooner, a refresh hook from the item panel is a small follow-up.
- **Needs from the lead:**
  - **Strings.** 32 new keys, also at `C:\Users\User\AppData\Local\Temp\cafe_pass2a_strings.json` with the same text. All are `get`, with no parameters.

    | getter | kind | en | ar | used at |
    |---|---|---|---|---|
    | `cafeTakePayment` | get | Take payment | تحصيل الحساب | `cafe/cafe_table_detail.dart` `_Actions`; `cafe/cafe_till.dart` `_TabCard`, `_StrayTabCard`; `cafe/cafe_till_pay.dart` |
    | `cafePayDiscount` | get | Discount | الخصم | `cafe/cafe_till_pay.dart` |
    | `cafePayDiscountTooBig` | get | The discount can’t be more than the amount due. | لا يمكن أن يزيد الخصم على المبلغ المستحق. | `cafe/cafe_till_pay.dart` |
    | `cafePayNet` | get | To pay | المطلوب دفعه | `cafe/cafe_till_pay.dart` |
    | `cafePayHow` | get | How it was paid | طريقة الدفع | `cafe/cafe_till_pay.dart` |
    | `cafePaySplit` | get | Split across two methods | قسّم على طريقتين | `cafe/cafe_till_pay.dart` |
    | `cafePayOneMethod` | get | One method only | طريقة واحدة فقط | `cafe/cafe_till_pay.dart` |
    | `cafePayRest` | get | Rest of the bill | بقية الحساب | `cafe/cafe_till_pay.dart` |
    | `cafePaySplitInvalid` | get | Each method needs an amount above zero, less than the whole bill. | يجب أن يكون لكل طريقة مبلغ أكبر من صفر وأقل من الحساب كله. | `cafe/cafe_till_pay.dart` |
    | `cafePaySameMethod` | get | Choose two different methods. | اختر طريقتين مختلفتين. | `cafe/cafe_till_pay.dart` |
    | `cafePayCashGiven` | get | Cash handed over | النقدية المستلمة | `cafe/cafe_till_pay.dart` |
    | `cafePayCashShort` | get | That is less than the cash part of the bill. | هذا أقل من الجزء النقدي من الحساب. | `cafe/cafe_till_pay.dart` |
    | `cafePayExact` | get | Exact | المبلغ بالضبط | `cafe/cafe_till_pay.dart` |
    | `cafePayChange` | get | Change | الباقي للعميل | `cafe/cafe_till_pay.dart` |
    | `cafePayConfirm` | get | Confirm payment | تأكيد الدفع | `cafe/cafe_till_pay.dart` |
    | `cafePayAmountChanged` | get | The amount due has changed. Check it and confirm again. | تغيّر المبلغ المستحق. راجعه وأكّد مرة أخرى. | `cafe/cafe_till_pay.dart` |
    | `cafePayNotRecordedNote` | get | Discounts, card and wallet arrive with a server update. For now the tab closes as paid in cash, and the payment itself is not recorded. | الخصم والدفع بالبطاقة أو المحفظة يصلان مع تحديث للخادم. حتى ذلك الحين يُغلق الحساب على أنه مدفوع نقدًا، ولا تُسجَّل الدفعة نفسها. | `cafe/cafe_till_pay.dart` |
    | `cafePayPaidTitle` | get | Paid | تم الدفع | `cafe/cafe_till_pay.dart` |
    | `cafePayAlreadyClosed` | get | This tab was already closed. Nothing was changed. | هذا الحساب مغلق بالفعل، ولم يتغيّر شيء. | `cafe/cafe_till_pay.dart` |
    | `cafePayTableStillOpen` | get | Another tab is still open on this table, so it stays occupied. | ما زال على هذه الطاولة حساب آخر مفتوح، لذا تبقى مشغولة. | `cafe/cafe_till_pay.dart` |
    | `cafePayTabWasCancelled` | get | This tab was cancelled, so it can’t be paid. | تم إلغاء هذا الحساب، فلا يمكن تحصيله. | `cafe/cafe_till_pay.dart` |
    | `cafePayFailed` | get | Could not take the payment. Nothing was changed. | تعذّر تحصيل الحساب. لم يتغيّر شيء. | `cafe/cafe_till_pay.dart` |
    | `cafePayRetrySafe` | get | No answer from the server. Try again — the tab will not be charged twice. | لم يصل رد من الخادم. حاول مرة أخرى، ولن يُحصَّل الحساب مرتين. | `cafe/cafe_till_pay.dart` |
    | `cafeCancelReasonLabel` | get | Say why it is being cancelled | اذكر سبب الإلغاء | `cafe/cafe_till_pay.dart` |
    | `cafeCancelReasonWalkedOut` | get | Walked out | غادر دون الدفع | `cafe/cafe_till_pay.dart` |
    | `cafeCancelReasonMistake` | get | Entered by mistake | أُدخل بالخطأ | `cafe/cafe_till_pay.dart` |
    | `cafeCancelReasonChangedMind` | get | Guest changed their mind | العميل غيّر رأيه | `cafe/cafe_till_pay.dart` |
    | `cafeCancelReasonHint` | get | Or write a short reason | أو اكتب سببًا قصيرًا | `cafe/cafe_till_pay.dart` |
    | `cafeCancelReasonNotRecorded` | get | Tab cancelled. Its reason is not recorded yet. | تم إلغاء الحساب. لم يُسجَّل سببه بعد. | `cafe/cafe_till_pay.dart` |
    | `cafeCancelFailed` | get | Could not cancel the tab. Nothing was changed. | تعذّر إلغاء الحساب. لم يتغيّر شيء. | `cafe/cafe_till_pay.dart` |
    | `cafeTillOptionAdd` | get | Add to the round | أضف إلى الجولة | `cafe/cafe_till.dart` `_OptionPicker` |
    | `cafeTillExtrasNotCharged` | get | Extras are recorded on the order but not charged yet. | تُسجَّل الإضافات على الطلب لكنها لا تُحتسب بعد. | `cafe/cafe_till.dart` `_OptionPicker` |

    The Arabic follows the glossary already in the file: الحساب for a tab, الجولة for a round, المستحق for due. Reused rather than new: `cash` / `card` / `wallet` (كاش / بطاقة / محفظة), `cafeTotalDue`, `cafeCancelTab`, `cafeCancelTabBody`, `cafeTabClosed`, `cafeTabCancelled`, `done`, `close`, `egp`, `posStatusErrorStoreOnly`, `posStatusErrorClosed`, and `cafeOptionSize/Milk/Extras` (through `cafeGuestOptionKindLabel`).
  - **One re-word of an EXISTING key.** The gate cannot catch this one: `cafeRoundsNotOnBody` → en "Rounds arrive with a server update. Until then a tab is shown as one round." / ar "تصل الجولات مع تحديث للخادم. حتى ذلك الحين يظهر الحساب كجولة واحدة."
  - **Orphaned by this pass** (no call site left in `lib/`): `cafeCloseCash`, `cafeCloseCashBody`, `posFloorCleared`, `posFloorClearFailed`, `posFloorClearPartial`. Remove them (en, ar, getter), or keep them for a whole-table close.
  - **Run analyze after BOTH pos batches (2A and 2B) are in the tree.** This batch imports three symbols from 2B's `cafe/cafe_guest.dart` (see Needs from other teams). That is the one cross-batch coupling, and neither team's gate can see it.
  - No token, route or OWNERS change. The new `lib/systems/cafe/cafe_till_pay.dart` is covered by the `lib/systems/` row (owners check: 421 total, ok).
- **Needs from other teams:**
  - **pos (2B)** → `cafe/cafe_till_providers.dart` and `cafe/cafe_till.dart` import `CafeGuestOption` (its `kind`, `name`, `priceOnTop`, `isDefault` and const constructor), `cafeGuestOptionKinds` and `cafeGuestOptionKindLabel` from `cafe/cafe_guest.dart`, read-only. Keep those three symbols' names and shapes, or tell the lead.
  - **pos (2B)** → `cafeOptionPricesChargedProvider` is in `cafe/cafe_reads.dart` as briefed (`FutureProvider<bool>`). `.value == true` means charged; loading and error mean not charged.
  - **backend** → nothing blocking. For information: when the pay sheet cannot tell whether `pos_close_tab` is live, it sends one cash line for the whole amount. It relies on `payments_mismatch` + `data.due` to re-price a pre-v2 tab, as the contract says.
- **Needs from the CTO:**
  - Apply `supabase/migrations/20260922_pos_close_tab.sql`. That switches on discount, card/wallet, split, cash handed over, change, the summary and the cancel reason. Until then every close goes through today's status path and records no settlement.
  - Apply the v2 function file (`20260920_pos_submit_order_rounds.sql`, with `20260920_cafe_item_options.sql`) before option prices can show at the till. Options themselves appear at the till only once `product_options` exists.
  - Ruling M-63 is not in the repo. The sheet reads "two lines" as any two DIFFERENT methods of the three, which is also what backend's file encodes. Say if it means cash plus one other method only.
- **Files touched:**
  - `D:\Fanterlin's Projects\MyAgora\lib\systems\cafe\cafe_till_pay.dart` (new)
  - `D:\Fanterlin's Projects\MyAgora\lib\systems\cafe\cafe_till_core.dart`
  - `D:\Fanterlin's Projects\MyAgora\lib\systems\cafe\cafe_till.dart`
  - `D:\Fanterlin's Projects\MyAgora\lib\systems\cafe\cafe_till_providers.dart`
  - `D:\Fanterlin's Projects\MyAgora\lib\systems\cafe\cafe_table_detail.dart`
  - `D:\Fanterlin's Projects\MyAgora\lib\systems\cafe\cafe_reads.dart`
  - `D:\Fanterlin's Projects\MyAgora\lib\systems\servicescoffee_shop_service.dart`: **additions only**. `git diff` shows two hunks, 307 insertions, 0 deletions: `closeTab` / `cancelTab` after `clearTable`, and `PosTabRejected` / `PosTabPayment` / `PosTabClosed` / `PosTabCancelled` / `posEnvelopeWarningCodes` / `posCloseTabFromResponse` / `posCancelTabFromResponse` before `posSubmitItemsPayload`. `createOrder`, `_mergeOrderLines` and the this-table-and-still-open guard are byte-identical to HEAD. The wall (with its owner-store fallback) and analytics were not touched.
  - `D:\Fanterlin's Projects\MyAgora\docs\engineering\teams\pos.md`
  - `D:\Fanterlin's Projects\MyAgora\docs\engineering\reports\pos.md` (this entry)
  - `C:\Users\User\AppData\Local\Temp\cafe_pass2a_strings.json` (the strings, outside the repo)
  - Not touched, because they are 2B's: `edit_table_v2.dart`, `servicestable_service.dart`, `optimize_widgets.dart`, `cafe_guest.dart` (not edited, but now IMPORTED by two of this batch's files for `CafeGuestOption`, `cafeGuestOptionKinds`, `cafeGuestOptionKindLabel`: a compile-time dependency on a file 2B is editing), `In_store_cart.dart`, `in_store_order_page.dart`, `pos/notification_panel.dart`. `cafe_slip.dart` and `cafe_trade*.dart` needed no change.
- **Verified:**
  - Gate: `bash tool/team_verify.sh --team pos` over the seven Dart files above. The result lines are below verbatim, except that the 32 FAIL lines (one per missing getter) are folded into one. They are exactly the 32 keys in the table and the JSON; nothing else fails.

    ```
    == 7 file(s) for pos
    == lane
      ok    every file is pos's
    == parse
      ok    7 Dart file(s) parse
    == strings and invisible characters
      ok    invisible characters: 7/7 files add none
      FAIL  missing string getter `cafeCancelFailed` … `cafeTillOptionAdd` (32 lines, the 32 keys above)
      ok    strings: 193 uses checked against 1810 AppLocalizations members, 32 missing
      ok    l10n: app_localizations.dart unchanged from HEAD
    == owners
      ok    421  total
    FAIL
    ```
  - `cafe_till_core.dart` (with `cafe_floor_core.dart`) copied to a temp directory and run under `dart run`: **37 checks, ALL PASS**. They cover:
    - parsing: 12.5, 12.34, 12.345 refused, Arabic-Indic digits with `٫`, blank, negative, `1,5`, `7.`
    - piastres: `0.1 + 0.2` → 30
    - one line = net after discount; change and tendered; cash short
    - a card + cash split with change; the same method twice; a split line covering the whole bill
    - discount above due; full discount → no lines; no cash → tendered null
    - quick chips: 87 → 87/90/100/200, 100 → 100/200
    - the options text order, the reason rule (blank, 201 characters), method from wire
  - The close/cancel envelope parsers, extracted from the service to a temp file and run under `dart run`: **20 checks, ALL PASS**. They cover a recorded split with change and `other_tab_open`, `tab_closed_without_settlement` → not recorded + already closed, `payments_mismatch` carrying top-level `data` (due / net / paid read), a non-envelope → `StateError`, a cancel with `tab_already_cancelled`, and a cancel refusal with `data: null`.
  - Read in the SQL: `pos_close_tab` and `pos_set_round_state` answer NULL arguments before any lock, read or write, so the probes are safe. A refusal's `data` sits beside `error`, and `pos_close_tab` stores the idempotent response only on success.
- **Not verified:**
  - **Nothing was rendered and `flutter analyze` was not run** (team rules), so type errors and RenderFlex overflow are unchecked. At risk:
    - the pay sheet at phone width with the keyboard up
    - the two-line split in Arabic, the quick-cash chips, the receipt rows
    - the cancel sheet's three presets in Arabic
    - the option picker
    - the till `_TabCard`, which now carries a Wrap of the status step and Take payment inside ≤ 296 px
    - `_PunchChip` with an options line
  - `ProviderScope.containerOf(...).invalidate` and the `switch` expression in `_MethodChoice` were checked by reading against riverpod 2.6.1 / Dart 3, not compiled.
  - Nothing was tested against the live database: the two probes' real answers (both expected false today), the fallback close and cancel through `pos_set_order_status`, and every `pos_close_tab` / `pos_cancel_tab` path (unapplied).
  - A schema-cache race, where the probe says `pos_close_tab` is live but the call still answers PGRST202, falls back and records nothing typed. The sheet then says so (`cafePayNotRecordedNote`) instead of just "Tab closed.". This path is reasoned, not run.
  - The bidi order of the "+10" label inside an Arabic chip is unrendered. It is only reachable once v2 is live.

## 2026-09-21 — Café pass 2B ("one ecosystem", batch 2B): table setup (reason, zone, code off), guest option prices gated, guest sign-in prompt, café notification chips, menu manager at phone width
- **Built:**
  - **Table setup** (`lib/systems/edit_table_v2.dart`, `lib/systems/servicestable_service.dart`, `lib/systems/providerstable_providers.dart`). End to end:
    - The status chips are Available · Reserved · Out of order. **The Occupied chip is gone**: occupancy is an open tab, read from the orders. A row whose column still says `occupied` opens as Available (`initializeFromTable`), so one chip is always lit.
    - **Out of order** shows a required reason field (max 120, the migration's limit) with a helper saying the save switches the code off. Save refuses while the reason is blank (error under the field). The save sends `status: out_of_order`, `outOfOrderReason` and `qrDisabled: true` in **one** `TableService.updateTable`, which sets `metadata.qr.disabled = true` in the same row write (token, version and printed link kept, so the same code can come back).
    - **Back into service**: when the last saved status was out of order and the code is off, Save first asks "Switch the code back on?" (Leave it off / Switch it on). "Switch it on" puts `qrDisabled: false` into the same update; a dismiss leaves it off. The reason is cleared (`''`) on any save that is not out of order, which mirrors what the migration's `guard_table_out_of_order` trigger will do.
    - **Reserved** shows an optional note (who / what time, max 120). It is stored in `metadata.reserved_note` and cleared on any save that is not Reserved. There is no booking flow.
    - **Zone**: a free-text field (max 40) at the top of Placement. The zones already in use show under it as one-tap chips (tap again to clear). They come from the owner's tables (both homes) and from `stores.table_zones` through `cafeShopSettingsProvider` once that column exists.
    - **Where zone and reason are written.** `updateTable` first writes them to the columns `tables.zone` / `tables.out_of_order_reason`, and in that case removes the metadata copies. On PGRST204/42703 (`_isMissingColumn`; the live case, since file 4 is unapplied) it retries the same update without the columns and keeps them in `metadata.zone` / `metadata.out_of_order_reason`.
    - The "missing" answer is remembered for the session (`_cafeColumnsMissing`), so later saves make one PATCH, not a failing one plus the retry. It resets when a fallback write fails. That covers the case where the migration lands mid-session and its CHECK refuses an out-of-order row whose reason is only in metadata: that one save shows "could not update", and the next save uses the columns.
    - **Reads**: `TableService.tableFromOwnerRow` takes the column when it holds text, else the metadata copy. `getTablesStream` now maps rows through it, so the floor bands by zone (`cafeZoneBands`, unchanged) and the tile prints the reason (unchanged) from either source. The table detail's header reads the same `tablesProvider` rows.
    - **Create** writes zone, reason, note and code-off in the follow-up `updateTable` it always made, then **goes back to the floor**. The new tile appears once `tablesProvider` re-reads. A 6-second success line carries a **"Show its code"** action, which re-reads the row (`TableService.getOwnerTable`) and pushes the editor on it, with the code plate first.
    - **Delete** (`_confirmDelete`) first calls `CoffeeShopService.getActiveOrdersForTable(storeId, tableId)`. If any tab is open it refuses with "This table has an open tab. Close or cancel it at the till, then delete the table." If the check itself fails, it refuses with its own line and the reason.
    - Opening a table also runs `_loadOwnerDetails` (`getOwnerTable`), which fills the reservation note, and any zone or reason the handed-in table lacked.
  - **The QR "Print" rename is not mine to do.** The table editor's own buttons already say what they do ("Download", "Share"), and no real print path exists. The "Print" button is `cafeQrPrint` on `cafe/cafe_table_detail.dart`'s `_QrCard` (2A's file). All it does is open this editor. The same getter is also the slip's Print in `cafe_slip.dart`, where "Print" is correct, so the text cannot simply be changed. See Needs from the lead.
  - **Guest option prices** (`lib/systems/cafe/cafe_guest.dart`, `lib/systems/optimize_widgets.dart`, `lib/systems/In_store_cart.dart`). End to end:
    - `cafeGuestOptionPricesCharged(ref)` watches 2A's `cafeOptionPricesChargedProvider` (it is now in `cafe_reads.dart`). Loading and error both read as **false**.
    - `cafeGuestUnitPrice(base, chosen, {charged})` returns the item price when not charged.
    - **In the item sheet**, options stay choosable and are still written into `CartItem.customizations`, which `pos_submit_order` receives unchanged. The chips print no "+price", and `basePrice`/`total`, the Add bar and the headline price are the item price. When an option on offer has a price, one line says "Extras are free for now. You pay the item's price." (`CafeGuestFreeExtrasNote`).
    - **The cart** needs no arithmetic change. Its lines are `cart_items.price`, which the sheet now writes without the options, so the cart and the confirm sheet already agree with the bill. Gating again there would double-count once the provider says true. The summary shows the same note when a line carries options and prices are not charged.
    - Once the provider says true, the old behaviour returns exactly.
  - **Guest sign-in from the item sheet** (`optimize_widgets.dart`, `menue_screens.dart`).
    - A guest with no session who presses Add no longer gets a snackbar and a dead stop. The add bar becomes a prompt: "Sign in to add items to this table." (existing `posItemSignInRequired`) plus a new body and a **Sign in** button.
    - The button pops the sheet and `go`es to `signInLocation(from: signInReturnTo)`. `signInReturnTo` is built by the menu (`MenuScreenV2._menuReturnUri`): `/cloudehub/menu?storeId&tableId[&orderId][&qr]`, with `qr` from `posResolveQrToken`. It is built there because the menu may have been opened through `extra`, which leaves nothing in the page URL. After sign-in the router's `from` path returns to the same table's menu with its code. The item is not kept, so the guest re-taps it.
  - **Notification chips** (`lib/systems/pos/notification_panel.dart`). `_openTab` replaces the push to commerce's marketplace `OrderDetail`.
    - Every chip is an in-store order (`getActiveOrdersStream` keeps only `_isInStoreRow`), so the branch is on the table.
    - A table in `tablesProvider` → `showCafeTableDetail` with a `CafeFloorTable` built from the row. The panel reads its own tab.
    - A blank or unknown table (deleted) → `cafeTillTargetProvider = null`, `cafeTillModeProvider = true`. The till lists these tabs under "No table".
    - The unused `go_router` import was removed.
  - **Menu manager at phone width** (`lib/systems/cafe/cafe_menu_manager.dart`). Below 480 px (`_isNarrow`):
    - The On/Off pill is 112 wide instead of 150, with a 10 px gap. Its two halves keep the 44 px hit area.
    - The off-strip's "Put them all back" sits under the names, end-aligned, instead of beside them.
    - At every width, the row's price-and-group line is a `Wrap`: the `MoneyText` was unbounded inside a ~98 px column at 360.
    - Arithmetic at 360: row 324; control 112 + 10; thumb 48 + 14; about 140 left for the name and price.
    - The item panel (`cafe_item_panel.dart`) was read at 360. It opens at `min(width, 460)`, the stock row is 196 fixed, and the option row is `Expanded` + 84, so nothing needed changing.
- **Fixed:**
  - **Deleting a table with an open tab was NOT refused.** Nothing in the database refuses it either:
    - `orders` names its table only in `metadata.table_id`, with no FK.
    - `table_orders.table_id` is `ON DELETE CASCADE`.
    - So a delete silently made a "No table" orphan, the kind batch 1 built the till group for. Now refused client-side, as above.
  - Known issue 20 (the editor could not set out of order properly: no reason, code left on): fixed as above.
  - Staff opening a chip landed on a marketplace order screen with no rounds, table or status step: fixed.
  - A guest's option chips could show a price the live bill never carries: gated.
- **Planned:**
  - **Reserved note on the floor tile** (not done). The tile draws `SizedBox.shrink()` for reserved, with the comment "tables records neither". Drawing the note needs a `reservedNote` on `CoffeeShopTable` (`table_models.dart`, in neither agent's brief this batch) and on `CafeFloorTable` (`cafe_floor_core.dart`). A small follow-up once those are handed over.
  - Render the editor (the three chips, reason/note fields, the zone chips) and the sheet's sign-in prompt at 360 in both languages.
- **Needs from the lead:**
  - **Strings**, 18 getters, all `get`, exactly the gate's 18 FAILs. The same text is at `C:\Users\User\AppData\Local\Temp\cafe_pass2b_strings.json`:

    | getter | kind | en | ar | used at |
    |---|---|---|---|---|
    | `tableOutOfOrderReasonLabel` | get | Why is it out of order? | لماذا هي خارج الخدمة؟ | `edit_table_v2.dart` `_buildStatusChips` |
    | `tableOutOfOrderReasonHint` | get | Wobbly leg, fixed on Thursday | رِجل مهتزة، تُصلَح يوم الخميس | same |
    | `tableOutOfOrderReasonRequired` | get | Say why, so the floor staff know. | اكتب السبب ليعرفه طاقم الصالة. | same |
    | `tableOutOfOrderQrNote` | get | Saving switches this table's code off, so guests cannot order from it. | الحفظ يوقف رمز هذه الطاولة، فلا يستطيع الضيوف الطلب منها. | same |
    | `tableBackInServiceTitle` | get | Switch the code back on? | إعادة تشغيل الرمز؟ | `edit_table_v2.dart` `_askSwitchCodeBackOn` |
    | `tableBackInServiceBody` | get | This table's code is off. Switch it on so guests can order from this table again. The printed code stays the same. | رمز هذه الطاولة متوقف. شغّله ليتمكن الضيوف من الطلب منها مرة أخرى. الرمز المطبوع يبقى كما هو. | same |
    | `tableBackInServiceKeepOff` | get | Leave it off | اتركه متوقفًا | same |
    | `tableBackInServiceSwitchOn` | get | Switch it on | شغّله | same |
    | `tableReservedNoteLabel` | get | Reservation note | ملاحظة الحجز | `_buildStatusChips` |
    | `tableReservedNoteHint` | get | Who and what time, e.g. Mona, 8 pm | لمن وفي أي وقت، مثل: منى، 8 مساءً | same |
    | `tableZoneLabel` | get | Zone | المنطقة | `_buildZoneField` |
    | `tableZoneHint` | get | Window, Terrace, Upstairs | النافذة، التراس، الطابق العلوي | same |
    | `tableZoneHelper` | get | Optional. Tables in one zone are grouped together on the floor. | اختياري. تُجمع طاولات المنطقة الواحدة معًا في الصالة. | same |
    | `tableDeleteHasOpenTab` | get | This table has an open tab. Close or cancel it at the till, then delete the table. | على هذه الطاولة حساب مفتوح. أغلقه أو ألغِه من الكاشير، ثم احذف الطاولة. | `_confirmDelete` |
    | `tableDeleteCheckFailed` | get | Could not check this table for an open tab, so it was not deleted. | تعذّر التحقق من وجود حساب مفتوح على هذه الطاولة، لذلك لم تُحذف. | `_confirmDelete` |
    | `tableCreatedShowCode` | get | Show its code | اعرض رمزها | `_landOnFloorAfterCreate` |
    | `cafeGuestExtrasFreeForNow` | get | Extras are free for now. You pay the item's price. | الإضافات مجانية حاليًا. تدفع سعر الصنف فقط. | `cafe/cafe_guest.dart` `CafeGuestFreeExtrasNote` |
    | `posItemSignInBody` | get | Your order is kept on your account. After signing in you come back to this table's menu. | يُحفظ طلبك في حسابك. بعد تسجيل الدخول تعود إلى قائمة هذه الطاولة. | `optimize_widgets.dart` `_signInPrompt` |

  - **Text edit, existing key:** `tableEditorPlacementNote` says "Guests never see **either** of these", but the section now has three fields. Proposed: en "For your floor staff. Guests never see any of these." / ar "لطاقم الصالة. لا يرى الضيوف أيًا منها."
  - **For 2A / the lead, the Print rename:** add `cafeQrSaveOrShare` (en "Download or share" / ar "تنزيل أو مشاركة") and use it for the table detail's `_QrCard` button in place of `cafeQrPrint`. Keep `cafeQrPrint` for the slip. Not in the JSON, because no file of mine uses it.
  - Orphaned by this pass: nothing (`occupied` stays live elsewhere; `posItemSignInRequired` is reused).
  - No token, route or OWNERS change.
- **Needs from other teams:**
  - **2A (pos, `cafe/cafe_trade.dart`)**, phone width, read at 360 (content 324 − card padding 32 = 292):
    1. `_OrderToTable`: the baseline `Row` of the 34 px figure and `cafeTradeMinutesAndSeconds` has no `Flexible`. The Arabic label can overflow; wrap the label in `Flexible`.
    2. `_ZoneRow`: two unbounded `_ZoneFigure` columns beside `Expanded(zone)`. With four-figure takings the name gets about 50 px. Below ~480, stack the two figures under the name, or wrap them in `Flexible` + `FittedBox`.
    3. `_Bars`: 24 hourly labels in about 290 px are 12 px each, so "12 PM" clips to nothing. Below ~480, label every third hour.
    - `_DayFigures` (a `Wrap`) and the header are fine.
  - **backend:** nothing new. The pre-step below is SQL for the CTO, not a change to file 4.
- **Needs from the CTO — where the fallbacks store reasons and zones, and the pre-step for file 4:**
  - Before `20260920_cafe_shop_and_table_settings.sql` is applied, the app stores:
    - the out-of-order reason at **`tables.metadata->>'out_of_order_reason'`** (a plain top-level string)
    - the zone at **`tables.metadata->>'zone'`**
    - the reservation note at `metadata->>'reserved_note'` (it stays there)
  - File 4 aborts if any table is out of order with no reason in its COLUMN, so run this **just before** it. The file's own `ADD COLUMN IF NOT EXISTS` then no-ops on that column:
    ```sql
    ALTER TABLE public.tables ADD COLUMN IF NOT EXISTS out_of_order_reason TEXT;
    UPDATE public.tables
       SET out_of_order_reason = left(btrim(metadata->>'out_of_order_reason'), 120)
     WHERE status = 'out_of_order'
       AND btrim(COALESCE(out_of_order_reason, '')) = ''
       AND btrim(COALESCE(metadata->>'out_of_order_reason', '')) <> '';
    ```
  - A table set out of order **before** this pass has no reason anywhere and will still abort the file. Check with `SELECT id, table_number FROM public.tables WHERE status = 'out_of_order' AND btrim(COALESCE(metadata->>'out_of_order_reason','')) = '';` and give each one a reason in the editor first.
  - The zone copy goes **after** the file, because the file adds `zone` as `NOT NULL DEFAULT ''`:
    ```sql
    UPDATE public.tables SET zone = left(btrim(metadata->>'zone'), 40)
     WHERE btrim(COALESCE(zone, '')) = '' AND btrim(COALESCE(metadata->>'zone', '')) <> '';
    ```
  - Until then the app reads both homes, so skipping the zone copy loses nothing. The copies are also written as comments above `TableService` in `servicestable_service.dart`.
- **Files touched:**
  - `D:\Fanterlin's Projects\MyAgora\lib\systems\edit_table_v2.dart`
  - `D:\Fanterlin's Projects\MyAgora\lib\systems\servicestable_service.dart`
  - `D:\Fanterlin's Projects\MyAgora\lib\systems\providerstable_providers.dart`
  - `D:\Fanterlin's Projects\MyAgora\lib\systems\optimize_widgets.dart`
  - `D:\Fanterlin's Projects\MyAgora\lib\systems\cafe\cafe_guest.dart`
  - `D:\Fanterlin's Projects\MyAgora\lib\systems\In_store_cart.dart`
  - `D:\Fanterlin's Projects\MyAgora\lib\systems\menue_screens.dart`
  - `D:\Fanterlin's Projects\MyAgora\lib\systems\pos\notification_panel.dart`
  - `D:\Fanterlin's Projects\MyAgora\lib\systems\cafe\cafe_menu_manager.dart`
  - `D:\Fanterlin's Projects\MyAgora\docs\engineering\teams\pos.md` (the pass 2B line at the top, the stamp, the notification-panel bullet in Flow 3, Data `tables`, two Rules bullets, known issues 15 and 20)
  - `D:\Fanterlin's Projects\MyAgora\docs\engineering\reports\pos.md` (this entry)
  - Not touched: `servicescoffee_shop_service.dart` (so `createOrder`, `_mergeOrderLines` and the this-table-and-still-open guard are unchanged; only its `getActiveOrdersForTable` is called, read-only), `table_models.dart`, the wall, and every 2A file (`cafe_reads.dart` is imported, not edited). No new or deleted file.
- **Verified:**
  - Gate: `bash tool/team_verify.sh --team pos` over the nine Dart files above:

    ```
    == 9 file(s) for pos
    == lane
      ok    every file is pos's
    == parse
      ok    9 Dart file(s) parse
    == strings and invisible characters
      ok    invisible characters: 9/9 files add none
      FAIL  missing string getter `cafeGuestExtrasFreeForNow`, used at lib/systems/cafe/cafe_guest.dart:427
      FAIL  missing string getter `posItemSignInBody`, used at lib/systems/optimize_widgets.dart:503
      FAIL  missing string getter `tableBackInServiceBody`, used at lib/systems/edit_table_v2.dart:458
      FAIL  missing string getter `tableBackInServiceKeepOff`, used at lib/systems/edit_table_v2.dart:473
      FAIL  missing string getter `tableBackInServiceSwitchOn`, used at lib/systems/edit_table_v2.dart:489
      FAIL  missing string getter `tableBackInServiceTitle`, used at lib/systems/edit_table_v2.dart:452
      FAIL  missing string getter `tableCreatedShowCode`, used at lib/systems/edit_table_v2.dart:515
      FAIL  missing string getter `tableDeleteCheckFailed`, used at lib/systems/edit_table_v2.dart:1451
      FAIL  missing string getter `tableDeleteHasOpenTab`, used at lib/systems/edit_table_v2.dart:1447
      FAIL  missing string getter `tableOutOfOrderQrNote`, used at lib/systems/edit_table_v2.dart:1110
      FAIL  missing string getter `tableOutOfOrderReasonHint`, used at lib/systems/edit_table_v2.dart:1109
      FAIL  missing string getter `tableOutOfOrderReasonLabel`, used at lib/systems/edit_table_v2.dart:1108
      FAIL  missing string getter `tableOutOfOrderReasonRequired`, used at lib/systems/edit_table_v2.dart:1116
      FAIL  missing string getter `tableReservedNoteHint`, used at lib/systems/edit_table_v2.dart:1128
      FAIL  missing string getter `tableReservedNoteLabel`, used at lib/systems/edit_table_v2.dart:1127
      FAIL  missing string getter `tableZoneHelper`, used at lib/systems/edit_table_v2.dart:1178
      FAIL  missing string getter `tableZoneHint`, used at lib/systems/edit_table_v2.dart:1177
      FAIL  missing string getter `tableZoneLabel`, used at lib/systems/edit_table_v2.dart:1176
      ok    strings: 234 uses checked against 1842 AppLocalizations members, 18 missing
      ok    l10n: keys en 1834 -> 1866, ar 1878 -> 1910; Arabic characters 36825 -> 37576 (+751); parity en-only 11 -> 11, ar-only 55 -> 55
    == owners
      ok    421  total
    FAIL
    ```

    (Final run, after the `_cafeColumnsMissing` change. The l10n line reflects strings another batch added to `app_localizations.dart` in the meantime; this batch did not touch that file.) The 18 FAILs are exactly the 18 keys in the table and the JSON (checked with `node`).
  - `cafeOptionPricesChargedProvider` exists in 2A's `cafe_reads.dart` (grep, `FutureProvider<bool>`), so the import resolves.
  - Read in `20260920_cafe_shop_and_table_settings.sql`:
    - the pre-step's column type and limits (TEXT, zone ≤ 40, reason ≤ 120, matched client-side)
    - the abort condition, which reads the column only
    - `guard_table_out_of_order`, which also sets `qr.disabled`, so the client and trigger agree after the migration
- **Not verified:**
  - **Nothing was rendered, and `flutter analyze` was not run**, so type errors and overflow are unchecked. Specifically:
    - `MerchantTextField.inputFormatters`' exact type was read, not compiled.
    - The zone chips and the reason/note fields at 320–424 in Arabic.
    - The sheet's sign-in prompt height inside the 90 % sheet.
    - The narrowed On/Off pill with the Arabic "تشغيل/إيقاف".
  - Not run against the database:
    - the PGRST204 retry path, and the column path after migration
    - "Show its code" after the editor has been disposed
    - the delete refusal with a live open tab
    - the sign-in round trip back to `/cloudehub/menu` with `qr`
  - `getActiveOrdersForTable` reads through commerce's `getStoreOrders`, which sets no explicit limit. On a store with more orders than PostgREST's max rows, an old open tab could be missed. The open tabs are the newest rows, so this is unlikely.
  - **The delete check can refuse a table with no real open tab.** `_activeStatus` runs `_normalizeStatus`, which maps an unknown status (`refunded`, `out_for_delivery`, `canceled`) to `pending`, which it treats as open forever. A table carrying such an order cannot be deleted, and the message sends the owner to the till for a tab that is not there. It errs safe, so the check is unchanged; the fix belongs in the normaliser (known issue under Rules, "Status normaliser").
  - **A chip opens the TABLE, not the order.** If a table has more than one open tab (possible until file 4's one-open-tab index), the detail shows the newest, which need not be the order the chip was about.
  - **After the pre-step, `metadata.out_of_order_reason` stays on the row**, deliberately. The SQL copies it and does not clear it, and the trigger clears only the column. It is harmless: the reader prefers the column when it has text, and the next editor save removes the copy.
  - On a phone, the till opened from a no-table chip shows the "No table" group inside the "Open tabs" sheet, not on the first screen.

## 2026-09-21 — Trade fits 360 px
- **Built:** none.
- **Fixed:** three unbounded `Row`s in `lib/systems/cafe/cafe_trade.dart` (#trade, spec §5H) that overflow at a 360 px phone width, now reachable from the phone tab bar's Trade job. No redesign, no new strings, no behaviour change; the money LTR pin (`MoneyText`) and Western digits (`latinInt`/`latinDigits`) are untouched.
  - `_OrderToTable`: the "minutes and seconds" label beside the 34 px figure is now `Flexible` with `maxLines: 1` and `TextOverflow.ellipsis`, instead of a bare `Text` in the `Row`.
  - `_ZoneRow`: wrapped in a `LayoutBuilder`; below 480 px it stacks the two money figures (closed today / open now) under the zone name in a `Column` instead of squeezing them onto one line beside an `Expanded` name (which left the name ~50 px). The two figures moved from a `Row` to a `Wrap(spacing: s18)`, because that same widget also sits, unchanged, as a non-flex child of the wide branch's `Row` — a `Row` there receives unbounded width, so a `Flexible`/`Expanded` child would assert; `Wrap` lays out identically to the old `Row` when there is room and drops the second figure to its own line only when there is not.
  - `_Bars`: the hour axis had 24 `Expanded` labels at ~11 px which clip against each other once their slot narrows. Each slot still keeps its `Expanded` cell (so bars and the labels that do print stay aligned), but the label text itself is blanked for two hours out of three once the slot is under 34 px (`final narrow = slot < 34`, not a width breakpoint): a café that only traded a handful of hours gets wide slots even in a narrow card, so every label still fits and none is dropped; hours are consecutive integers (`cafeTradeBars`), so any narrow run of 3+ bars always contains one multiple of 3 to keep — `bar.hour % 3 == 0`. Per-bar `Semantics(label: '$hourLabel · $moneyLabel')` on `_Bar` is unchanged, so the blanked labels stay in the accessibility tree.
  - Swept the rest of the file for other `Row`s with unbounded children at 360 px: `_Header`'s title row and `_LegendEntry` already used `Expanded`/`Flexible` and needed no change; `_Bars`' bar row and the wide `_ZoneRow` row are `Expanded`/no-flex-child respectively and are unaffected. `CafeMetric` (`cafe_floor_parts.dart`, not ours) is a `Column`, not a `Row`, so the `Wrap`s that hold it in `_DayFigures`/`_ShapeLegend` were never at risk.
- **Planned:** none — a narrow layout pass, not a new capability.
- **Needs from the lead:** none.
- **Needs from other teams:** none.
- **Needs from the CTO:** none.
- **Files touched:**
  - `lib/systems/cafe/cafe_trade.dart`
  - `docs/engineering/teams/pos.md` (Trade's Entry-points row, and the verification stamp)
- **Verified:**
  ```
  == 1 file(s) for pos
  == lane
    ok    every file is pos's
  == parse
    ok    1 Dart file(s) parse
  == strings and invisible characters
    ok    invisible characters: 1/1 files add none
    ok    strings: 36 uses checked against 1861 AppLocalizations members, 0 missing
    ok    l10n: app_localizations.dart unchanged from HEAD
  == owners
    ok    421  total
  PASS
  ```
  **Not verified:** the fix was never rendered — `flutter run`/`flutter test` do not work in this checkout (CLAUDE.md), so no screenshot or device check confirms the 360 px layout visually, only that it parses and that the three `Row`s named in the brief are no longer unbounded by construction. §5H draws one composition for every width; whether the rest of the screen (the day-figures `Wrap`, `MoneyText` internals in `checkout/widgets/money_text.dart`, which pos does not own) also holds at 360 px was not re-checked beyond the sweep above.

## 2026-09-21 — Café redesign pass: the table editor, the notification strip, and a sweep of the café flow
- **Built:** the table editor `lib/systems/edit_table_v2.dart` (`/CreateTables`, create and edit) rebuilt in the café design. It wraps itself in `CafeSurface`, so it is warm whichever route or caller opens it. What each part looks like now:
  - **Header:** a dark (`c-dark`) band with a 44 px back target (`arrow_back_rounded`, mirrors in Arabic), the title ("New table" / "Edit table") and the subtitle line.
  - **Composition:** on phones (< 900) one column clamped to 424: a compact preview tile, then the four sections. At ≥ 900 two columns capped at 1100: the form on the start side, and a 360 end column holding the preview tile above the code card. A 2 px progress line under the header runs while the owner-row read or the first `ensureTableQr` is in flight.
  - **Table:** a café card with number (Required) and seats (Optional, Western-digit figure), side by side, stacking below 336 px. "Enter a table number" appears under the field, in alarm ink with an icon, after Save.
  - **Where it sits:** the zone field with the café's zones as `CafeZoneChip` suggestions, then location and floor notes.
  - **Status:** three `_StatusChoice` chips (Available, Reserved, Out of order), each in its floor state colour when selected (green, teal, dim ink; spec §4). Out of order opens the required reason field with the "switches the code off" helper and its error under the field. Reserved opens the optional note.
  - **The table's code:** a card headed "The table's code" with Live / Switched off / no code on the trailing side. Under it: the off note (`c-fill`), the white QR plate (kept white and black on purpose, because a tinted ground or tinted modules risk scanning; the border and caption are café ink), the link pinned LTR in `accentDeep`, then `CafeButton`s for Download, Share, New code, Turn code off/on and Open the menu (accent). A table with no code gets "Make a code". A new table shows "This table has no code yet." A spinner shows while the code is being prepared.
  - **Preview:** the floor's own `CafeTableTile`, fed the unsaved number, seats, zone, status and reason. It is inert (no taps, hidden from screen readers) and resolved from the status alone (`hasOpenTab: false`, `isLate: false`), so it never invents occupancy or a late clock.
  - **Sticky save bar:** a card with a top hairline. It shows the save error with the server's reason verbatim under the localised headline, then Delete (on edit only, a quiet alarm-ink outlined action) and Save (dark primary with its own spinner while busy; full width on phones, 280 at the end on wide).
  - **Dialogs** ("Switch the code back on?", New code, Turn code off, Delete) are café `AlertDialog`s with `CafeButton` actions, each opened inside its own `CafeSurface`. **Messages** are café snackbars (`_say`: `c-dark`/`c-alarm`, the headline plus the verbatim reason, and "Show its code" as an amber action for 6 s after a create).
  - **Behaviour kept from batch 2B, unchanged:** number and seats; the zone with suggestions; Available / Reserved (note) / Out of order (required reason, code off in the same `updateTable`); "switch the code back on?" when a table comes back into service; the column-then-metadata fallback writes (service, untouched); the delete refusal with an open tab; landing on the floor with "Show its code" after a create; code off / replace / download / share. The logic methods changed only where they call `_say` / `_cafeConfirm` / `_showSaveError`.
  - **Notification strip** (`lib/systems/pos/notification_panel.dart`): a `c-card` strip with a bottom hairline under the `/ManageTables` app bar, replacing the grey `surfaceVariant` box. It holds a bell icon in `accentDeep`, café chips (`_NotifChip`: 44 px min height, `c-page` ground, hairline; the event icon in accent / teal / green by kind, whose shape also tells the kind; the table label; the guest's name; the arrival time through `cafeClockTime`) and a 44 px Clear target. Batch 2B's tap behaviour is unchanged: the table detail, or the till's No table group.
- **Fixed:**
  - `MenuItemCard` (`components/menu_grid.dart`, the guest QR menu's tile) drew its price in the shopper app's `AgoraTokens.accentOn` blue and its border in `hairlineOn` on a warm card. It now uses `CafePalette.of(context)`: the card, a 0.13 hairline, `priceInk` (`accentDeep`), `c-fill` behind the photo, and the card radius.
  - The `/ManageTables` app bar gets a café hairline in place of the elevation, `actionsIconTheme` in ink-2, and `scrolledUnderElevation: 0` (`table_management_grid.dart`).
  - The cart's two dialogs (Clear cart, Sign in) take the café card ground and the 15 radius instead of `r20` (`In_store_cart.dart`).
  - Seats typed in Arabic-Indic digits were silently dropped (`int.tryParse` refuses them). `_updateFormState` now folds them through `latinDigits` first.
  - Deleted `EditTableFormNotifier.toggleQRCodeVisibility` (`providerstable_providers.dart`). Its only caller was the editor's "hide the QR code" button, which the redesign drops: the code is always shown when there is one.
- **Sweep findings** (every surface reachable from `/ManageTables` or a table QR link):
  - Clean, nothing to fix: `table_page_v2.dart`, `menue_screens.dart`, `in_store_order_page.dart`, `optimize_widgets.dart`, `pos/pos_table_number.dart` and every `cafe/*.dart`. Their remaining `Colors.transparent` / `Color(0x66000000)` barriers are suite convention, and their snackbars sit under `CafeGuestSurface`.
  - `cafe_till.dart`'s comment on `_PunchTile` (about line 1432) says it avoids `MenuItemCard` because that tile is shopper blue. That is no longer true, but the till keeps its own tile (left alone in this pass).
  - `MenuGrid` (`components/menu_grid.dart`) has no caller, and now asserts outside a café theme. It is a candidate for deletion.
  - `cafe_table_detail.dart`'s own `_confirmDelete` (header menu → Delete) does NOT carry batch 2B's open-tab refusal. Only the editor does. Proposed next fix, small.
  - `/AnalyticsDashboard` is **not reachable from any café screen**: its only entries are the merchant dashboard's `dashboard_actions.dart` and `dashboard_desktop_nav.dart`. Not restyled, per the brief.
- **Planned:**
  - Add the open-tab refusal to the table detail's delete.
  - Delete `MenuGrid` once the lead agrees.
  - Consider letting the till reuse `MenuItemCard` now that it is warm.
- **Needs from the lead:**
  - Strings: none. `C:\Users\User\AppData\Local\Temp\cafe_redesign_strings.json` is `[]`. Every label reuses an existing key (`tableEditorIdentitySection`, `tableEditorPlacementSection`, `tableStatusLabel`, `cafeTableCode`, `cafeQrLive/Off/None`, `preview`, `storeSetupRequired/Optional`, and others).
  - Getters orphaned by this pass (reported, not removed): `tableQrSection`, `tableQrHideAction`.
- **Needs from other teams:** none.
- **Needs from the CTO:** none.
- **Files touched:**
  - `lib/systems/edit_table_v2.dart`
  - `lib/systems/pos/notification_panel.dart`
  - `lib/systems/components/menu_grid.dart`
  - `lib/systems/table_management_grid.dart`
  - `lib/systems/In_store_cart.dart`
  - `lib/systems/providerstable_providers.dart`
  - `docs/engineering/teams/pos.md` (header note, three Screens entries, the stamp)
  - `docs/engineering/reports/pos.md`
- **Verified:**
  ```
  == 6 file(s) for pos
  == lane
    ok    every file is pos's
  == parse
    ok    6 Dart file(s) parse
  == strings and invisible characters
    ok    invisible characters: 6/6 files add none
    ok    strings: 162 uses checked against 1861 AppLocalizations members, 0 missing
    ok    l10n: app_localizations.dart unchanged from HEAD
  == owners
    ok    421  total
  PASS
  ```
  - `toggleQRCodeVisibility`, `tableQrSection` and `tableQrHideAction` were grepped for callers across `lib/`: 0 each.
  - Every inset in the new code is directional. The code has no raw `Colors.*` except the QR plate's white.
  - `MenuItemCard`'s one caller (`menue_screens.dart` ≈:376) is inside the `build` (≈:170) that returns `CafeGuestSurface` (≈:214), so its new `CafePalette.of` has a palette in scope.
  - The seats field is NOT pinned LTR: the pin would reach the decoration and left-align the Arabic hint beside the right-aligned number field. The field shows the digits as typed; the value that is saved and previewed goes through `latinDigits` (`_updateFormState`, `_previewTable`), so an Arabic-Indic entry is stored and drawn as Western digits.
- **Not verified:**
  - **Nothing was rendered, and `flutter analyze` was not run**, so type errors and overflow are unchecked. In particular:
    - the editor at 320–424 in Arabic (the status chips, the number/seats pair, the save bar with Delete + Save at 320)
    - the 360 end column at exactly 900
  - Not run against the database: the create round trip and "Show its code", the delete refusal, and the QR download/share after the layout change (the `RepaintBoundary` now sits in a non-lazy `SingleChildScrollView`, so it is always built).

## 2026-11-30 — Café suite brought into the redesign's layout language (warm palette kept)
- **Built:**
  - **`CafeType`** (`lib/systems/cafe/cafe_floor_parts.dart`) puts the café's text roles on the redesign's readability floor. It has five `const` roles: `body` 16, `small` 14, `label` 14/600, `eyebrow` 14/700 and `button` 16/600.
    - 206 sites across 19 files moved off `AgoraTokens.label11–13`, `body125–135` and `eyebrow10–11`. They now use `cafeProse(ref, CafeType.<role>)`, which keeps the Latin size in Arabic. `ref.localizedStyle` takes 2 px off, so 11.5 px labels had been rendering at 9.5 in Arabic.
    - `currencyStyle` is now `CafeType.label`. That includes the three currency words that were 10 px.
    - The late-count badge went from 11/12 px to 14.
  - **`CafeButton` follows the one-primary rule.**
    - `primary` and `accent` both draw the café accent. Card on accent measures 4.6:1.
    - New tone `dark`: the spec's `c-dark` fill. It is used for Take payment beside the accent Another round, and for the per-tab status step, so the step never reads as the till's accent action.
    - New tone `selected`: the chosen chip in a set (till categories, options, quick cash, cancel reason, pay method). It looks the same as before; it is kept apart so a chosen chip is not counted as an action.
    - Labels are 16/600 full size and 14/600 compact.
  - **The table editor now has one primary action.** Save (`_SaveButton`) moved from dark to accent. "Make code" and "Go to menu" became quiet. On the item panel, "Add option" became quiet, because Save is that panel's action.
  - **Flat surfaces.**
    - The six café dialogs that had no tint override now set `surfaceTintColor` equal to their ground and `elevation: 0`: item panel, menu manager, slip, and three in the table detail. Under M3 they were picking up an accent surface tint.
    - The guest item sheet (`menue_screens.dart`) sets `elevation: 0`.
    - The three dialog scrims (`Color(0x66000000)`) are now `CafePalette.warm.dark` at .4.
    - Trade's two literal `Radius.circular(3)` are now `AgoraTokens.r3`.
  - **`analytics_dashboard.dart` stays on the app theme.** It is not a café surface: any store type opens it from the owner dashboard (`dashboard_actions.dart`, `dashboard_desktop_nav.dart`). So it stays on the app's redesign theme, not `CafePalette`.
    - The rank chip used the fixed `AgoraTokens.accent`/`onAccent`. It now uses `colorScheme.primary`/`onPrimary`.
    - Its 13 small-type sites moved to a private `_AnalyticsType` through `_analyticsText`, which keeps the Arabic size.
    - The chart's two end-date labels fit at 14.
- **Fixed:**
  - The brief's named "worst offenders" (till, floor parts, table detail, item panel, menu manager, wall, trade, the stragglers) already had no hard-coded colours. The only off-palette colour in `lib/systems/` was analytics, the three scrims above, and the M3 dialog tint.
  - **Stale font notes**, in `cafeFigured`'s doc and in the map, still named Roboto/Alexandria. Since 2cfbc645 the faces are Readex Pro for numerals and headings and IBM Plex Sans Arabic for body.
- **Planned:**
  - Run a render pass in English and Arabic at 320–424 and at 900 on:
    - the till (the 296 column)
    - the table detail (460)
    - the floor tiles
    - the pay sheet
  - Then decide whether the per-tab status step goes quiet.
  - Dead code: the three dead files in the map's list are already gone. `MenuGrid` stays inside `components/menu_grid.dart` (restyled here), because its file also holds the live `MenuItemCard`; it is still pending the lead's agreement.
- **Needs from the lead:**
  - **Radii.** `lib/Widgets/cafe_palette.dart` is `shared`, so I did not touch it. Every café surface reads `CafeMetrics`, so changing these values puts the whole suite on the redesign radii with no call-site changes:
    - `radiusControl` 11→12
    - `radiusCta` 13→12
    - `radiusCard` 15→16
    - `radiusChip` 9→12
    - `radiusShellPhone` 26→24
    - Keep `radiusBadge` 6 and `radiusShellTablet` 20.
  - **Flat themes in `cafeTheme`** (same file, optional): `dialogTheme` and `bottomSheetTheme` with `elevation: 0` and `surfaceTintColor: Colors.transparent`, and `snackBarTheme` with `elevation: 0`. The café SnackBars (floor parts, table detail, editor, cart, order page, item sheet) still take M3's default lift, and fixing that one by one would be 12 call sites.
  - Strings: none. No palette role is missing.
- **Needs from other teams:** none.
- **Needs from the CTO:** one product call. The table detail footer keeps two filled buttons, as the spec draws it: "Another round" in accent and "Take payment" in `c-dark`. If "one primary per view" is meant strictly there, say which one goes quiet.
- **Files touched:**
  - `lib/systems/cafe/cafe_floor_parts.dart`: `CafeType` added. `CafeButtonTone` gained `dark`/`selected`, and `primary` is now accent. Button and badge type moved to the roles. 14 type sites. Font doc corrected.
  - `lib/systems/cafe/cafe_floor_tablet.dart`: 8 type sites.
  - `lib/systems/cafe/cafe_floor_phone.dart`: 3 type sites.
  - `lib/systems/cafe/cafe_guest.dart`: 6 type sites. The import shows `CafeType`/`cafeProse`.
  - `lib/systems/cafe/cafe_item_panel.dart`: 13 type sites. Add option is quiet. Scrim on the palette. The off dialog is flat.
  - `lib/systems/cafe/cafe_menu_manager.dart`: 14 type sites. The reason dialog is flat.
  - `lib/systems/cafe/cafe_slip.dart`: 15 prose sites (not the mono columns). Scrim on the palette. The dialog is flat.
  - `lib/systems/cafe/cafe_table_detail.dart`: 22 type sites. Take payment and the status step are `dark`. Scrim on the palette. Three dialogs are flat.
  - `lib/systems/cafe/cafe_till.dart`: 25 type sites. Category and option chips are `selected`.
  - `lib/systems/cafe/cafe_till_pay.dart`: 11 type sites. Quick-cash, reason and method chips are `selected`. Money-row labels are `CafeType.small`.
  - `lib/systems/cafe/cafe_trade.dart`: 8 type sites. Bar radii are `AgoraTokens.r3`.
  - `lib/systems/components/menu_grid.dart`: 2 type sites, plus the import.
  - `lib/systems/edit_table_v2.dart`: 19 type sites. Save is accent. Make code and Go to menu are quiet.
  - `lib/systems/In_store_cart.dart`: 7 type sites, plus the import.
  - `lib/systems/in_store_order_page.dart`: 18 type sites, plus the import.
  - `lib/systems/menue_screens.dart`: 9 type sites, plus the import. The item sheet is flat.
  - `lib/systems/optimize_widgets.dart`: 4 type sites, plus the import.
  - `lib/systems/pos/notification_panel.dart`: 3 type sites. The import shows `CafeType`.
  - `lib/systems/table_page_v2.dart`: 5 type sites, plus the import.
  - `lib/systems/analytics_dashboard.dart`: `_AnalyticsType`/`_analyticsText` added. 13 type sites. The rank chip is on scheme roles. Header note updated.
  - `docs/engineering/teams/pos.md`: `cafe_floor_parts` entry and the Arabic-type rule (sweep done, `CafeType`, tones, faces).
  - `docs/engineering/reports/pos.md`
- **Verified:**
  ```
  == 20 file(s) for pos
  == lane
    ok    every file is pos's
  == parse
    ok    20 Dart file(s) parse
  == strings and invisible characters
    ok    invisible characters: 20/20 files add none
    ok    strings: 708 uses checked against 2132 AppLocalizations members, 0 missing
    ok    l10n: app_localizations.dart unchanged from HEAD
  == owners
    ok    443  total
  PASS
  ```
  - `dart format --output=none` on the 20 files: all parse.
  - No `AgoraTokens.label11–13`/`body125–135`/`eyebrow10–11` is left in `lib/systems/` outside comments.
  - Imports:
    - Every `cafe_floor_parts.dart` import with a `show` clause now names what its file uses (`cafe_guest.dart`, `notification_panel.dart`, the six new imports). The rest import it unrestricted.
    - `cafe_guest.dart` neither exports nor redefines `cafeProse`.
  - `localization_helper.dart`:
    - Still used, through a `ref` receiver, in every swept file that imports it.
    - `cafe_till_pay.dart` and `notification_panel.dart` already had no use of it at HEAD. That is untouched.
  - Contrast arithmetic: card on accent 4.60, card on dark 14.57.
  - The floor tile foot and meta lines keep `maxLines` with ellipsis, or sit inside `Expanded`/`Flexible`.
  - Left alone on purpose:
    - the QR plate's two `Colors.white` (scanning)
    - `cafe_guest.dart`'s `colorScheme.copyWith` (the documented guest patch; the guest screens stay on `cafeGuestPalette` per CAFE_BUILD_PLAN, still-open item 1)
    - the wall (its own 15 px floor and signage theme)
    - the slip's mono columns
    - the bottom-only `EdgeInsets.only` in `optimize_widgets.dart` and `table_page_v2.dart` (direction-neutral)
    - the 44 px floors (already `CafeHitArea` / `CafeMetrics.minTapTarget`)
    - state fills (the On/Off segment, Trade's bars)
  - No order, money, round, table, QR-token or RPC code changed.
- **Not verified:**
  - Nothing was rendered, and `flutter analyze` was not run (per the brief).
  - Overflow from the type rise (11.5→14 and 13.5→16) is the likeliest defect, especially in Arabic at 320–424:
    - the till's 296 column
    - the detail's 460 panel
    - the floor tiles
    - the pay sheet's quick-cash `Wrap`
    - the guest menu's price row
  - Type errors are not checked by the gate.

### 2026-11-30 (lead) — Take payment is the quiet action

- CTO ruling on the table detail: "Another round" stays the filled accent action; "Take payment" moved from `CafeButtonTone.dark` to `quiet` (`cafe_table_detail.dart`).

## 2026-11-30 — Analytics hands "what is selling" to Insights; the menu manager is the café item editor; stock writes only when edited
- **Built:**
  - `lib/systems/analytics_dashboard.dart`: the "Most ordered items" panel is gone (CTO, merchant audit item 9). Its pieces are deleted: `_TopItemsPanel`, `_ItemRow`, `_topItemCount`, and the split layout (`_minChartColumn`, `_itemsColumn`, `_splitFloor`). `_Figures` (~:458) now draws the KPI row, the chart at full width, and `_InsightsLink` (~:494-566).
    - The link reads "What is selling · Insights" with an arrow, which mirrors in Arabic, and has a 44 px target. It reuses `dashboardSellingTitle` and `ownerNavInsights`.
    - `_open` (~:553): if the screen was opened from `/Dashboard` it pops back there. Otherwise it calls `pushReplacement('/Dashboard')`, and on a cold link it uses `go`. This is merchant's `_returnToManager` pattern. The rail also draws on `/OwnerPosts`, so a plain pop could land there instead of on Insights.
    - `AnalyticsData.mostOrderedItems` and `OrderedItemStats` are kept, because `analytics_repository.dart` and `servicescoffee_shop_service.dart` construct them. They are now computed and drawn nowhere.
  - `lib/systems/cafe/cafe_menu_manager.dart` `_ItemRow` (~:1229-1246): each row now shows its stock (`productStockUnits`, the GREATEST rule), or "Sold out" (`productStockSoldOut`, in the accent-deep ink) at 0. The list now shows On/Off, price, group and stock, and edits On/Off. A tap opens the item panel, which edits price, stock, group, description and options.
  - **Entry point for merchant** (decision D, café items in one editor): `showCafeMenuManager(context, storeId: <store id>)` from `lib/systems/cafe/cafe_menu_manager.dart`.
    - It is an imperative `Navigator.push` of a `MaterialPageRoute` that wraps itself in `CafeSurface`. There is no GoRouter path, and no router change is needed.
    - Pass the store id explicitly. `''` falls back to `posActiveStoreIdProvider`.
    - It lists only that store's rows with `product_type = IN_STORE` and `is_active` (`CafeMenuReads.load` / `_isInStore`). For a Coffee Shops store, merchant should send only IN_STORE products there, and keep DELIVERY and inactive items in the generic editor. Otherwise the owner loses the editor for those items.
- **Fixed:**
  - **Stock overwrite on save** (lead's add-on, before `20261130_orders_reduce_stock.sql` is applied):
    - The cause: `CafeItemReads.saveFields` always wrote absolute `stock_count` and `quantity`. Once that migration is live, a price edit would overwrite whatever the till sold after the panel opened.
    - The fix: `saveFields(stock:)` is now `int?` (~:298, ~:312, ~:345). `_saveFields` (~:820-832) sends both stock columns together, and availability, only when the stock field differs from the row the panel read. If the stock IS edited, the owner's count is written as an absolute value. That is intended.
  - **Restock turns an item back On**: this already worked and is unchanged. `_availabilityFor` sends `is_available: true` in the same write when stock goes from 0 to above 0 on an Off item, on both sides of the 0920 migration. An item switched Off for its own reason while it still has stock stays Off when restocked (by design, §6).
  - **Sold out with no reason shown**: an item that sells down to 0, and that the 0920 trigger turns Off, now says "Sold out" on its row. This needed no new string.
  - **C2 cleanup in `analytics_dashboard.dart`:**
    - `hairlineOn` was replaced by `colorScheme.outlineVariant` (~:430, ~:699, ~:969), and `accentOn` by `colorScheme.primary` (~:760, ~:1110). These are the roles the 2h/3c siblings use.
    - The page stays on the app theme, not `CafePalette`, because every store type opens it.
    - The stale `DashboardDesktopNav` note and its pointer are deleted.
    - `_analyticsText` (the Arabic keep-the-size workaround) is deleted, and every call is now `ref.localizedStyle`. `AgoraTokens.arabic` no longer shrinks text.
    - All five `formatMediumDate` sites now go through `latinDigits` (~:895, :1025, :1045, :1055, :1223).
    - The header comments (OWN-WORLD, HONESTY, WIDTHS) are updated to match.
- **Planned:** none.
- **Needs from the lead:**
  - Four strings now have no reader in `lib/`: `mostOrderedItems`, `analyticsNoItemBreakdown`, `analyticsSoldCount` and `analyticsUnnamedItem`. Delete them from both maps, or keep them, as you prefer.
  - No new strings.
- **Needs from other teams:**
  - merchant → the generic product editor and the What you offer card: for Coffee Shops stores, open `showCafeMenuManager(context, storeId: store.id)` for IN_STORE items (see above).
  - pos (this team) owns `analytics_repository.dart`. It still computes `mostOrderedItems`, and that could be dropped in a later pass. It was left unchanged here, because the brief said no change to figures.
- **Needs from the CTO:** none. The 0920 and 20261130 migrations are already in hand.
- **Files touched:** `lib/systems/analytics_dashboard.dart`, `lib/systems/cafe/cafe_menu_manager.dart`, `lib/systems/cafe/cafe_item_panel.dart`, `docs/engineering/teams/pos.md` (Flow 4, the menu manager and item panel entries, and the Screens entry for analytics), `docs/engineering/reports/pos.md`.
- **Verified:**
  - `bash tool/team_verify.sh --team pos <3 files>`:
    - lane ok
    - parse ok (3 files)
    - invisible characters: 3/3 add none
    - strings: 124 uses, 0 missing
    - l10n: unchanged by this team. The +12 keys and +219 Arabic characters come from other teams' concurrent edits.
    - owners ok
    - **PASS**
  - `dart.bat analyze` on the 3 files: **No issues found!**
  - No money figure changed: the KPI, chart and period code is untouched apart from colour, type helper and date digits.
- **Not verified:** nothing was rendered, at any width or in Arabic. That covers the link's wrap at 320, and the extra stock line on the narrow (<480) manager row, which is a `Wrap`, so it drops to its own line. The pop/pushReplacement branch was read from go_router 14's API (as in `product.dart`), not run.

## 2026-12-02 — lead — cafés can have up to 20 groups (CTO)
- The menu manager, item panel, QR menu rail and category list read the store's groups through `StoreModel.groupSlotsOf` instead of four slots. `group_index` is now 0..19 and always equals the group's position. Overrides spec §6. Details in the merchant report of the same date.
