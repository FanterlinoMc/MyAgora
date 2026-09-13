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
