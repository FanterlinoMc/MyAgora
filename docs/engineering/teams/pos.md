# Team `pos` - In-store POS
> Agent `eng-pos` - report `docs/engineering/reports/pos.md` - files: `bash tool/check_team_ownership.sh pos` (28 files)
> Last verified against the code: 2026-09-14 at commit b77120a8. Re-verified 2026-09-15 on top of 42c3ce9b for the money path, the table QR code, guest table reads, Data, Contracts and Known issues 3 and 6. The uncommitted work covers the `pos_submit_order` switch, QR token threading, `public_tables` and the owner QR actions in `servicescoffee_shop_service.dart`, `In_store_cart.dart`, `menue_screens.dart`, `providers.dart`, `in_store_order_page.dart`, `servicestable_service.dart`, `providerstable_providers.dart`, `table_page_v2.dart` and `edit_table_v2.dart`. Line numbers in those files have shifted, so grep the symbols. Re-verified 2026-09-17 on top of ff9c3857 for the status write (Flow 3, Data, Contracts, Rules, Known issue 16), after the Wave B `pos_set_order_status` switch in `servicescoffee_shop_service.dart`, `pos/wall_display.dart` and `table_management_grid.dart` (uncommitted). Re-verified 2026-09-17 on top of 8fed738a for the Dead code section (files re-proven dead by path).

> **Ownership changes 2026-09-14** (lead's OWNERS review; this map was written while that review changed OWNERS, and the 28-file count above is the final one):
> - **Gained:** `lib/Models/cart_item_model.dart`, from commerce. It is dead, and imported only by our dead `table_order_model.dart`.
> - **Proposed, not applied:** delete `menu_repository.dart` and `table_repository.dart` together with platform's unimported `features_provider.dart`. Once discovery and pos stop using `selectedCategoryProvider`, move it to a merchant file.

> **Fix pass 2026-09-14** (details in `reports/pos.md`; the body below predates it, and line numbers may have shifted):
> - Changed: `_upsertTableOrder` sends `user_id` and tolerates a missing column or a 42501 refusal; `posActiveStoreIdProvider` is the one store resolution for the wall display, notification panel and `allActiveOrdersProvider`; the menu uses `posMenuCategoryProvider`; `_mergeOrderLines` keys on unit price too (`_orderMergeKey`) with additive subtotals; `orders.user_id` is kept on later rounds; table fields can be cleared; Split is hidden; the POS cart returns a guest to their table after sign-in.
> - Fixed known issues 1, 2, 7, 8, 10, 11, 13, 14, 15; issue 20 was stale.

## Mission
The cafe suite, for cafes only: the owner's table floor and table editor with printable QR codes, the menu a guest orders from at the table, the in-store cart and order status page, the barista's order dialog, wall display and notification panel, and cafe analytics. The service writes money (`CoffeeShopService.createOrder`), so README rule 5 applies: presentation may change, behaviour may not unless briefed. No spec screen covers any of this (every file header says so); screens extend `AgoraTokens`.

## Entry points
| Route | File | Who |
|---|---|---|
| `/ManageTables` (router.dart:1170) | `table_management_grid.dart:194` `ManageTablesV2`; returns `WallDisplayMode` when `wallDisplayModeProvider` is on (`:201-205`) | owner/barista. From merchant's dashboard tile `dashboard_actions.dart:88-92` and `dashboard_desktop_nav.dart:98-102`, only if `dashboardHasInStoreService` |
| `/CreateTables` extra=`CoffeeShopTable?` (router.dart:1156-1167) | `edit_table_v2.dart:123` `EditTableV2` | owner. Push from `table_management_grid.dart:237,998`; edit via `context.go` `:1227` |
| `/table/:tableId?storeId=` (router.dart:1181) | `table_page_v2.dart:68` `TablePageV2` | guest, in theory. Only a `/table/` URL reaches it (`deep_link_parser.dart:59`), and nothing in `lib/` produces one: `DeepLinkService.generateTableLink` (`deep_link_service.dart:137-146`) has no caller, and the printed QR goes to the menu instead (see Flows). Reachable only by a hand-typed link |
| `/cloudehub/menu?storeId&tableId&orderId&qr` (router.dart:1197) | `menue_screens.dart:65` `MenuScreenV2` | guest; also the owner's "Go to menu" (`edit_table_v2.dart:768`) |
| `/cloudehub/cart?storeId&tableId&orderId` (router.dart:1260) | `In_store_cart.dart:86` `CartScreenV2` | guest (signed in) |
| `/cloudehub/order?storeId&tableId&orderId` (router.dart:1283) | `in_store_order_page.dart:75` `InStoreOrderPage` | guest |
| `/AnalyticsDashboard` extra=storeId String (router.dart:1223) | `analytics_dashboard.dart:175` `AnalyticsDashboard` | owner. From `dashboard_actions.dart:80`, `dashboard_desktop_nav.dart:96` |
| wall mode (no route) | `pos/wall_display.dart:169` `WallDisplayMode` | wall/TV, toggled on `/ManageTables` (`table_management_grid.dart:225-230`) |

The four guest paths are public and auth-bypassed (router.dart:236-239, 246-249). App links: `deep_link_parser.dart:59` (`/table/`) and `:68` (`/cloudehub/menu`) -> `link_router_provider.dart:45-83`, which primes `currentTableProvider`/`currentStoreProvider` and goes straight to `/cloudehub/menu`.

## Flows
**1. Owner: create/edit a table, show its QR**
1. `/ManageTables` add -> `/CreateTables` -> `_EditTableV2State` save (`edit_table_v2.dart:218-295`).
2. Create: `TableService.createTable` servicestable_service.dart:69 -> owner's FIRST store (`.eq owner_id .limit(1)` `:83-88`) -> insert `tables` with `status 'available'`, `capacity ?? 4`, `metadata.{location,notes,qr:{token,version,regenerated_at,disabled}}` (`:95-119`).
3. `generateTableLink` `:188-209` -> `https://myagoraz.com/cloudehub/menu?storeId=&tableId=&qr=<token>` (hard-coded host `:208`) -> second `updateTable` writes the chosen status and `qr_code` = that link (`edit_table_v2.dart:270-279`) -> `setQRCode` (`:283`) -> `ref.refresh(tablesProvider)` (`:289`).
4. Edit: `updateTable` re-sends the existing `qrCodeUrl` unchanged (`:229-246`), so a printed code keeps working. Merge rules: `servicestable_service.dart:142-153` (null means "leave").
5. Show: `QrImageView` inside a `RepaintBoundary` (`_buildQrPlate`); download PNG; share text/image; delete -> `deleteTable`.
6. **Table code (2026-09-15; café orders require it, and the server refuses a guest at a table with a missing or disabled token).**
   - Opening an existing table runs `_prepareQr` -> `TableService.ensureTableQr`. That reads `tables`, mints a missing token, and rewrites `qr_code` when it is blank or its `qr=` is not the current token, all in one update. It returns `TableQrState {link, disabled}`, which feeds `setQRCode` and `setQrDisabled`.
   - The panel adds:
     - "New code" (`_regenerateQr`, confirmed) -> `regenerateTableQr`, which now writes the token and `qr_code` in one update
     - "Turn code off" (`_setQrEnabled`, confirmed) -> `disableTableQr`
     - "Turn code on" -> `enableTableQr` (flips `disabled` only; no new token)
     - a note while the code is off
   - An existing table with no link gets "Make a code" (`_makeQr`) outside the panel.
   - The edit save re-sends the form's current link, not the stale one it was opened with.
   - The link shape lives only in `_tableLink`.

**2. Guest: scan -> menu -> cart -> order (round 1 and round 2)**
1. Scan. The QR encodes `/cloudehub/menu` directly. Web: router `cloudehub_menu`. App: `deep_link_parser.dart` -> `link_router_provider.dart` (both keep `qr`). The menu remembers the `qr` token for the table and sends it with every order (`p_qr_token`); the server checks it once `pos_submit_order` is applied (Known issue 3).
   - Only a `/table/<id>` URL opens `TablePageV2`: `initState` sets `currentTableProvider` (`table_page_v2.dart:96`), calls `reserveOrderForTable(userId: '')` (`:104`) -> servicescoffee_shop_service.dart:685-693 (tries `tables.status='reserved'`, returns a random UUID that is never inserted), waits 500 ms, then `pushReplacement` to the menu with that id in `extra` (`:115-131`), whatever `tableProvider` returned.
2. Menu. `MenuScreenV2.initState` resets `selectedCategoryProvider` (`menue_screens.dart:87`, again in `dispose` `:113`), then post-frame sets `currentStoreProvider` (`:96`), `currentTableProvider` (`:101`), `currentOrderProvider` from the URL (`:104`). Items: `menuItemsProvider` providers.dart:31 -> `getMenuItemsStream` servicescoffee_shop_service.dart:105 (streams all of `in_store_products`, filters by store in Dart `:107-119`, falls back to storefront's `ProductRepository.getStoreProducts(IN_STORE)` then `products` `:911-940`). Categories `:82` are product `category` values (`id == name`); a chip writes `selectedCategoryProvider` (`menue_screens.dart:235-237`).
3. Add. Tile -> `ItemDetailsBottomSheet._add` optimize_widgets.dart:524: uid = Supabase uid, else Firebase uid (`:231-233`); none -> "sign in" snackbar and stop (`:530-535`). Builds `CartItem` with `customizations {size, milk}` that carry no price (`:538-551`). `addItemToCart` servicescoffee_shop_service.dart:153 -> `ensureUserExists` (`users` upsert, `:161`) -> reads this user+store's cart rows for the table (`_loadCartRows` `:695-706`) -> same product AND same customisations: UPDATE quantity (`:182-198`); else INSERT `cart_items {user_id, store_id, product_id, quantity, price, metadata:{table_id, customizations, source:'pos_in_store'}}` (`:201-219`). Local echo `cartProvider.addItem` (providers.dart:57, merges by product only `:58-59`), then push the cart (`menue_screens.dart:304-316`).
4. Cart. `CartScreenV2`: no uid -> sign-in frame, button `context.go('/SignInPage')` with no return (`In_store_cart.dart:150-171`). `currentOrderProvider` <- URL `orderId`, else cleared (`:116-128`). `cartStreamProvider` `:1441` -> `getCartStream` servicescoffee_shop_service.dart:240 (own `cart_items`, filtered to store+table in Dart, one `getProductById` per line `:708-709`); hydrates `cartProvider` (`In_store_cart.dart:239-245`).
5. Send. `_placeOrder` `:523`: dialog returns `customerName`/`notes` or null (`:1105-1114`) -> `createOrder(existingOrderId: currentOrderProvider)` (`:549-558`) -> `saveCart(items: [])` deletes this table's cart rows (`:561-566`; service `:319-326`) -> `currentOrderProvider = orderId` (`:568`) -> `context.go('/cloudehub/order?...orderId')` (`:579-588`). Writes: see The money path.
6. Status page. `orderStreamProvider` providers.dart:137 -> `getOrderStream` servicescoffee_shop_service.dart:575 (streams all readable `orders`, refetches the one order per event). Stage ladder `in_store_order_page.dart:1130-1159`. "Order more" returns to the menu with the order id (`:214`).
7. Round 2 = steps 2-5 with `orderId` set: `createOrder` merges the new cart into `orders.items`.

**3. Barista: floor, orders dialog, wall display, notification panel**
- Floor: `tablePrioritiesProvider` providerstable_providers.dart:295 (per table, `getActiveOrdersForTable` -> commerce's `getStoreOrders` + `_enrichOrders`, `:304-309`; effective status from live orders `:369-385`), `tableStatsProvider` `:27`, `NotificationPanel` (table_management_grid.dart:263).
- Tile -> `_TableOrdersDialog` (`:1247-1260`, `:1582`) -> `tableOrdersProvider`/`orderHistoryProvider` (`:1619-1624`) -> `_OrderCard` buttons `preparing`/`ready`/`completed` (`:2127-2139`), Split (`:2141`, does nothing), waiter chip -> `assignWaiter` (`:2217-2270`; writes `orders.metadata.waiter_name`, service `:641-654`).
- Status write (since 2026-09-17): `_updateOrderStatus` (grid) -> `CoffeeShopService.updateOrderStatus` -> `rpc('pos_set_order_status', {p_order_id, p_status})` (backend's `20260918_order_status_server_only.sql`). `posSetOrderStatusFromResponse` returns `data.status` or throws `PosOrderStatusRejected(code)` on `success: false` (never a fallback: once that migration is applied its trigger keeps the old status on any direct client UPDATE). Only PGRST202/PGRST203/42883 from the `rpc` call itself falls back to commerce's `OrderRepository.updateOrderStatus` (plain UPDATE, no row check). Then, on success only: re-read -> `_upsertTableOrder` status `open`/`cancelled`/`closed` from the stored status -> if closed, `tables.status` `available` or `occupied`. On `completed` the dialog also sets the table `available` via `TableService.updateTable` when none remain, then pops; a throw skips all of it. Clear table: `clearTable` tries every active order, and frees the table only when all closed; otherwise it throws `PosOrderStatusBatchFailed(succeeded, total, firstError)`. Messages: `posOrderStatusErrorMessage(l10n, error, fallback:)` in `pos/wall_display.dart` (`order_finalized`, `store_only`/`unauthorized`, else the screen's own failure string), used by both screens.
- Wall: `WallDisplayMode.build` watches `currentStoreProvider`, `allActiveOrdersProvider`, `tablePrioritiesProvider` (`pos/wall_display.dart:235-237`). `allActiveOrdersProvider` (providerstable_providers.dart:246-269) falls back to the owner's store (`:251-253`), but the screen shows `_NoStoreOpen` whenever `currentStoreProvider` is null (`wall_display.dart:254-258`). Writes: long-press sheet `pending/preparing/ready/completed` (`_showItemActions` -> `_updateOrderStatus`), card "mark all ready/preparing" (`_updateAllOrdersStatus`: each order tried on its own, feeds always invalidated, then all-moved `posWallMarked`, some-moved `posWallMarkedPartial`, or none-moved the mapped reason), clear all -> `completed` (`_clearAllOrders`).
- Notification panel: `didChangeDependencies` reads `currentStoreProvider` and returns if null (`pos/notification_panel.dart:34-35`), else `ref.listen(activeOrdersProvider)` (`:37`); chips push commerce's `OrderDetail` (`:162`). Hidden in wall mode (`:93`). **Fix pass 2026-09-15:** a chip's table reference was the raw `order.tableId` (a `tables.id` uuid, from `_tableIdFromOrderRow`/`orders.metadata.table_id`) printed as text. It now looks the id up in `tablesProvider` (watched before the early returns, so the subscription survives a build that bails out on `isWall`/empty) and shows `l10n.tableWithNumber(table_number)`, or the neutral `l10n.tableLabel` ("Table") when the id is not in the list.

**4. Analytics**
`analyticsProvider` providers.dart:125 -> `getAnalyticsStream` servicescoffee_shop_service.dart:531-551 (re-runs the whole computation on every `observeStoreOrders` event) -> `AnalyticsRepository.getStoreAnalytics` analytics_repository.dart:78:
- `orders` where `store_id`, newest first, `limit 1001` (`:84-89`); `truncated` if >1000 (`:91-92`); `order_items` `inFilter('order_id', <=1000 ids)` (`:111-118`), else `orders.items_detail`/`items` (`:166-168`).
- Void statuses excluded and counted (`:67-75`, `:157-160`); everything else, including open `pending`/`preparing`, is revenue. In-store tells (`:300-309`) only count, they do not filter: marketplace orders are blended (header `:3-6`).
- Revenue `total_price`, else sum of `subtotal` (`:176-182`). Day and hour bucket after `.toLocal()` (device zone) (`:154-155`, `:194-203`). Items keyed `product_id` -> `menu_item_id` -> `id` -> name (`:210-216`). Peak hour: ties to the earlier hour (`:240-249`).
- Screen: dates via `MaterialLocalizations` (`analytics_dashboard.dart:831,906`), period line `:1268-1287`, `maxOrderRows = 1000` `:1301`. No charts package.

## The money path
`CoffeeShopService.createOrder` in `servicescoffee_shop_service.dart`, one method for every caller (only `_placeOrder` in `In_store_cart.dart` today). Since 2026-09-15 it has two paths:

**A. Server (`pos_submit_order`, backend's `20260915_pos_submit_order.sql`).**
1. `ensureUserExists(userId)` (the RPC links `user_orders` only to a `users` row).
2. `_db.rpc('pos_submit_order')` with `p_store_id`, `p_table_id`, `p_items` = `posSubmitItemsPayload(items)` (this round only, one entry per cart line, `{product_id, quantity, customizations|null}`, no prices or names), `p_order_id` = `existingOrderId`, `p_customer_name`, `p_notes` (null keeps, `''` clears), `p_idempotency_key` (from the cart's `_sendKey`), `p_qr_token` (the table's code from the link; null from the owner's till, whom the server exempts).
   - **Table code (CTO decision 2026-09-15).** The token comes only from the scanned link's `qr=`, never from the `tables` row. `MenuScreenV2`, `CartScreenV2` and `InStoreOrderPage` call `posRememberQrToken` into `posTableQrTokensProvider` (per table, session-wide) and resolve it with `posResolveQrToken(tokens, tableId, widget.qrToken)`. Every POS URI they build (`_navigateToCart`, the cart's and the order page's `_menuUri`) carries `qr`. The router passes `qr` to the menu only. Without a token, and once `posIsStoreOwnerProvider` has resolved `false`, the menu shows `_ScanTableCodeNotice` and `_placeOrder` stops with the same string before the details dialog. A loading or failed owner check leaves the decision to the server. `invalid_table_token` gets that string and `posForgetQrToken`, with no fallback.
3. The server does the guard (this store, this table, not completed/cancelled/delivered, and the caller is the order's user or the store owner; otherwise a new order plus an `order_not_attached` warning), prices new lines from `products.price`, merges into `orders.items` by product + customisations + unit price to 2 dp with additive subtotals (the same key as `_orderMergeKey`), and writes `orders`, `order_items`, `user_orders` (the order's user), `store_orders` and `table_orders` in one transaction.
4. `posSubmitOrderIdFromResponse`: `success: true` -> `data.id`; `success: false` -> `PosOrderRejected(code, index, productId)`, never a fallback; any other shape -> `StateError`.
5. `_updateTable(tableId, 'occupied', activeOrderId: data.id)`. `_syncProtectedOrderArtifacts` and `_upsertTableOrder` are not called.
6. The cart (`_placeOrder`) clears `_sendKey` on success and on `PosOrderRejected`, keeps it across any other exception so a retry replays, sets `currentOrderProvider` to the returned id, and says "started new order" when it differs from the attached one. `_orderPlacementErrorMessage` maps each code to a string.

**B. Direct (`_createOrderDirect`), only when the RPC answers PGRST202/PGRST203/42883** (`_isMissingFunctionSignature`, a copy of commerce's). Unchanged from before the switch:
1. `ensureUserExists` already ran in `createOrder`.
2. **Guard**: id = `existingOrderId` or new UUID; `getOrderById` (commerce, runs `_enrichOrders`); if the row's `metadata.table_id` is another table, or its status is `completed`/`cancelled`, use a fresh UUID. An id the caller cannot read (RLS) also looks new; the upsert then fails with 42501 and the cart shows the error.
3. **Merge** (`:410-412`): prior lines rebuilt from `orders.items` (`_cartItemsFromOrderRow` `:1084-1128`, inverse of `_orderItemPayload` `:1162-1172`), merged with the cart by product + sorted customisations (`_mergeOrderLines` `:1136-1152`, key `:1154-1160`). A merged line is recomputed as the PRIOR unit price x total quantity (`:1145-1149`); an unmerged prior line keeps its recorded subtotal (`:1116`).
4. **Row** (`:414-449`): `orders` upsert on `id` (`:452-457`): `user_id` = the sender (`:423`), `order_number` kept or `IN-<8>` (`:425-428`), `status` kept if open else `pending` (`:417-419`), `total_price` = sum of line totals (`:416`), `items`, `delivery_address ''`, `notes` = new or old (`:433-434`), `order_type 'in_store'`, `payment_method` kept or `cash`, `metadata {table_id, item_count, customer_name, source:'pos_in_store'}`. If the error mentions `order_items`, retry without `items` (`:458-474`).
5. `_syncProtectedOrderArtifacts` (`:771-800`): `_replaceOrderItems` (select, delete each, `insertBatch` `order_items` `:728-769`) and `_ensureOrderLinks` (`user_orders`, `store_orders` `:802-825`). RLS errors are logged and swallowed; anything else rethrows.
6. `_upsertTableOrder` (`:827-851`): `table_orders {id = orderId, table_id, store_id, status 'open', total_price, items, metadata}`; `created_at` is rewritten on every call (`:845`).
7. `_updateTable` (`:853-877`): `tables.status 'occupied'`, `metadata.active_order_id`.

What RLS does to each DIRECT-path write (policies in `supabase/migrations`; the RPC is SECURITY DEFINER and bypasses them):
| Write | Policy | Guest (signed-in non-owner) | Owner |
|---|---|---|---|
| `orders` upsert | `orders_user_access FOR ALL USING (uid::text = user_id OR store owner)`, no WITH CHECK (20260314_init_schema.sql:522-526) | allowed with own uid | allowed |
| `order_items` insert/delete | `order_items_access FOR SELECT` only (20260318_marketplace_reliability.sql:216-230); also UNIQUE `(order_id, product_id)` `:134-135` | insert 42501, swallowed; delete matches 0 rows | same |
| `user_orders`, `store_orders` insert | SELECT-only policies (init:528-532) | 42501, swallowed | same |
| `table_orders` upsert | `table_orders_access FOR ALL USING (owner OR true)` (init:598-600) | allowed (only because of `OR true`) | allowed |
| `tables` update | `tables_write_owner FOR ALL` (init:595-597) | UPDATE matches 0 rows, no error | allowed |
| `cart_items` | `cart_items_own` (init:569-570); UNIQUE `(user_id, product_id)` (reliability.sql:127-128) | own rows | own rows |

Consequence: **no POS order written by the direct path has `order_items`, `user_orders` or `store_orders` rows** (every order until `20260915_pos_submit_order.sql` is applied). `orders.items` stays the bill on both paths: the RPC merges from it, round 2 of the direct path reads it back, and analytics falls back to it.

## Map of the code
**Screens (live)**
- `table_management_grid.dart` (2823) - `ManageTablesV2` floor: stats, urgent banner, tiles/rows, details sheet, delete dialog, `_TableOrdersDialog` (active/history, status, split, waiter), order details sheet.
- `edit_table_v2.dart` (951) - `EditTableV2` form, status options (`:659-661`), QR panel, download/share, delete.
- `table_page_v2.dart` (709) - `TablePageV2` landing card and redirect.
- `menue_screens.dart` (899) - `MenuScreenV2`, category rail, "this round" rail (>=900), invalid-link scaffold.
- `components/menu_grid.dart` (272) - `PosMenuMetrics`, `MenuItemCard`.
- `optimize_widgets.dart` (685) - `ItemDetailsBottomSheet` (size/milk, quantity, `_add`); `MenuItemCardV2` is unused.
- `In_store_cart.dart` (1446) - `CartScreenV2`, lines, summary, attached-order notice, name/notes dialog, `cartStreamProvider`.
- `in_store_order_page.dart` (1222) - `InStoreOrderPage`: hero, stage timeline, items, store map link.
- `analytics_dashboard.dart` (1398) - `AnalyticsDashboard` mobile/desktop, KPI row, revenue plot, top items; also declares `AnalyticsData`, `OrderedItemStats`.
- `pos/wall_display.dart` (1460) - `WallDisplayMode` dark signage board. `pos/notification_panel.dart` (184). `pos/timer_badge.dart` (79) - `TimerBadge` (wall, grid).
- `pos/pos_table_number.dart` (2026-09-15) - `posTableNumber`/`posTableLabel`, the one shared table-number lookup (`tableProvider`/`public_tables`, session-cached in `posTableNumbersProvider`) for the three guest screens above, which each used to carry a private `_posTableNumber` that mangled the raw `tables.id` uuid instead (Known issue 23).

**State and services (live)**
- `providers.dart` (210) - service provider, store/menu/cart/order/table-session providers, `CartNotifier`.
- `providerstable_providers.dart` (399) - table service provider, tables, stats, edit form notifier, wall mode, `allActiveOrdersProvider`, `tablePrioritiesProvider`.
- `pos/pos_table_number.dart` - `posTableNumbersProvider` (session cache), `posRememberTableNumber`, `posTableNumber`, `posTableLabel`.
- `servicescoffee_shop_service.dart` (1258) - `CoffeeShopService`: menu, cart, `createOrder`, order streams, status, analytics stream, table side effects.
- `servicestable_service.dart` (324) - `TableService`: tables CRUD, QR link and token.
- `models.dart` (499) - `CoffeeShop`, `MenuCategory`, `MenuItem`, `CustomizationOption`, `CartItem`, `Order` (the `fromMap`/`toMap` are Firestore-shaped and unused by the service). `table_models.dart` (102) - `CoffeeShopTable`.
- `analytics_repository.dart` (350) - `AnalyticsRepository.getStoreAnalytics`.

**No reachable caller** - `menu_repository.dart` (284, `menu_items`, legacy `tables.is_available`) and `table_repository.dart` (329, `table_reservations`, `is_available`): imported only by `repository_providers.dart:8,18` -> `menuRepositoryProvider`/`tableRepositoryProvider` (`:60-66`) -> `features_provider.dart:253-305`, which nothing imports.

**Dead** - see Dead code.

## Providers
| Name | Type | Source | Watched / read by |
|---|---|---|---|
| `coffeeShopServiceProvider` | `Provider<CoffeeShopService>` | providers.dart:11 | every live screen; providerstable_providers.dart:248,298 |
| `currentStoreProvider` | `StateProvider<CoffeeShop?>` | providers.dart:16 | written menue_screens.dart:96, link_router_provider.dart:57; read wall_display.dart:235, notification_panel.dart:34, providerstable_providers.dart:249, menue_screens.dart:358 |
| `storeStreamProvider` | `StreamProvider.autoDispose.family<CoffeeShop?, String>` | providers.dart:18 | menue_screens.dart:93; In_store_cart.dart:180; in_store_order_page.dart:112; link_router_provider.dart:54. Same name at ranking's store_review_provider.dart:123; no file imports both |
| `menuCategoriesProvider`, `menuItemsProvider`, `menuItemsByCategoryProvider` | `StreamProvider.autoDispose.family` | providers.dart:25,31,37 | menue_screens.dart:134-141,288-289 |
| `selectedCategoryProvider` | `StateProvider<String?>` | providers.dart:45 | ours: menue_screens.dart:87,113,135,235. discovery: category_pills.dart:43,78; discover_providers.dart:30; ranked_desktop_page.dart:430,454. merchant: drop_down.dart:62,137,169,188; add_business_from.dart:274,309,516,789,973; product_type.dart:283 |
| `cartProvider` | `NotifierProvider<CartNotifier, List<CartItem>>` | providers.dart:48 | menue_screens.dart:133,333; In_store_cart.dart:181,241-243,437,480,567 |
| `activeOrdersProvider` | `StreamProvider.autoDispose.family<List<Order>, String>` | providers.dart:105 | notification_panel.dart:38 |
| `tableOrdersProvider`, `orderHistoryProvider` | `StreamProvider.autoDispose.family` (record key) | providers.dart:111,118 | table_management_grid.dart:1619-1624,1862-1863,1956-1958 |
| `analyticsProvider` | `StreamProvider.autoDispose.family<AnalyticsData, String>` | providers.dart:125 | analytics_dashboard.dart:208,219,256,298,402 |
| `orderDetailsProvider` / `orderStreamProvider` | `FutureProvider` / `StreamProvider` `.autoDispose.family` | providers.dart:131,137 | table_management_grid.dart:1865,2651 / in_store_order_page.dart:111 |
| `posTableQrTokensProvider` (+ `posResolveQrToken`, `posRememberQrToken`, `posForgetQrToken`) | `StateProvider<Map<String,String>>` table id -> link token, session-wide | providers.dart | menue_screens.dart (`initState`, `build`, `_navigateToCart`); In_store_cart.dart (`initState`, `build`, `_placeOrder`); in_store_order_page.dart (`build`) |
| `posIsStoreOwnerProvider` | `FutureProvider.autoDispose.family<bool, String>` -> `CoffeeShopService.isCurrentUserStoreOwner` | providers.dart | menue_screens.dart `build`; In_store_cart.dart `build` (watched), `_placeOrder` (read) |
| `currentTableProvider`, `currentOrderProvider` | `StateProvider<String?>`, session-wide | providers.dart:144,147 | table_page_v2.dart:96; menue_screens.dart:101,104,305; In_store_cart.dart:114-127,188,550,568,631; link_router_provider.dart:51 |
| `tablesProvider` (live) | `StreamProvider.autoDispose<List<CoffeeShopTable>>` | providerstable_providers.dart:14 | providerstable_providers.dart:297; edit_table_v2.dart:251,289,930; table_management_grid.dart:1886,1955; In_store_cart.dart:569 (prefixed); pos/notification_panel.dart (id -> table number for the chip label) |
| `tableProvider` | `StreamProvider.autoDispose.family<CoffeeShopTable?, String>`, one emission since 2026-09-15 (`getPublicTable`, not realtime) | providerstable_providers.dart | table_page_v2.dart `build` (watch); edit_table_v2.dart `_saveTable` (refresh only); pos/pos_table_number.dart `posTableNumber` (watch + `ref.listen`, to fill the session cache below) |
| `posTableNumbersProvider` (+ `posRememberTableNumber`) | `StateProvider<Map<String,String>>` table id -> `table_number`, session-wide | pos/pos_table_number.dart | `posTableNumber`/`posTableLabel`, watched by menue_screens.dart `_MenuTitle`, In_store_cart.dart `_CartTitle`/`_LocationCard`, in_store_order_page.dart `_OrderTitle`/`_HeroCard`/`_OrderDetailsCard` |
| `tableStatsProvider` | `StreamProvider.autoDispose<Map<String,int>>` | providerstable_providers.dart:27 | table_management_grid.dart:209,245 |
| `editTableFormProvider` | `NotifierProvider<EditTableFormNotifier, EditTableFormState>` | providerstable_providers.dart:116 | edit_table_v2.dart:160-532 |
| `wallDisplayModeProvider` | `StateProvider<bool>` | providerstable_providers.dart:231 | table_management_grid.dart:201,225-230; wall_display.dart:249,258,323; notification_panel.dart:93 |
| `allActiveOrdersProvider` | `StreamProvider.autoDispose<List<Order>>` | providerstable_providers.dart:246 | wall_display.dart:236,314,425,556 |
| `tablePrioritiesProvider` | `StreamProvider.autoDispose<List<TablePriority>>` | providerstable_providers.dart:295 | table_management_grid.dart:208,244,325; wall_display.dart:237,315,426,557 |
| `cartStreamProvider` | `StreamProvider.autoDispose.family` (record key) | In_store_cart.dart:1441 | In_store_cart.dart:182,267 |

## Data
| Object | Access (migration) | Touched by | Guest vs owner need |
|---|---|---|---|
| `tables` (init:383-393; realtime enable_full_realtime.sql:63) | select all, owner write (init:593-597). After backend's `20260915_pos_submit_order.sql`: `tables_select_all` dropped, owner only | `TableService` `createTable`, `updateTable`, `deleteTable`, `generateTableLink`, `ensureTableQr`, `regenerateTableQr`, `disableTableQr`/`enableTableQr`, `getTablesStream` (owner floor); `_updateTable` in the coffee service | owner only after the migration. A guest's `_updateTable` read returns null and stops (its UPDATE already matched 0 rows) |
| `public_tables` view (backend, same migration): id, store_id, table_number, capacity, status, created_at, updated_at; no metadata, no qr_code | SELECT for anon and authenticated | `TableService.getPublicTable` (via `getTableStream` -> `tableProvider` -> `TablePageV2`), one read. On PGRST205/42P01 the same columns are read from `tables` | guest read. Guests no longer see `location`/`notes` on the landing card (they live in `metadata`) |
| `table_orders` (init:395-405, no `user_id`; realtime `:64`) | FOR ALL owner OR true (init:598-600) | `_upsertTableOrder` `:827` (from `createOrder` `:482`, `updateOrderStatus` `:595`). No reachable reader | guest writes one row per send |
| `table_reservations` (init:407-420, has `contact_phone`) | FOR ALL USING (true) (init:601-602) | `TableRepository` `:134-291`, no reachable caller | none |
| `menu_items` (init:422-434) | select all, owner write (init:603-607) | `MenuRepository`, no reachable caller | none |
| `in_store_products` (init:143-164; realtime `:45`) | select all, owner write (init:515-519) | `getMenuItemsStream` `:107`, `_fetchRawStoreProducts` `:927`, storefront `getStoreProducts` | guest read |
| `products`, `stores` | select all | `:935`, `:709`; stores `:51`, `:57` (whole-table stream), `:559`, `:966`; servicestable_service.dart:22,83 | guest read |
| `cart_items` (init:308-318; realtime `:57`) | own (init:569-570); UNIQUE (user_id, product_id) (reliability.sql:127-128) | `addItemToCart` `:153`, `getCartStream` `:248`, `_loadCartRows` `:700`, update `:283`, delete `:301`, `saveCart` `:304-364` | guest RW own |
| `orders` (init:172-184 + reliability.sql:28-33; realtime `:46`) | FOR ALL user or owner (init:522-526) | upsert `:452`, `assignWaiter` `:645`, `processPayment` `:629` (no caller), status via order_repository.dart:399; reads order_repository.dart:319,370,388, `:577`, analytics_repository.dart:84 | guest insert/update own; owner all store orders |
| `order_items` (reliability.sql:14-26) | SELECT only (reliability.sql:216-230) | `_replaceOrderItems` `:728`; analytics read analytics_repository.dart:114 | writes never succeed |
| `user_orders`, `store_orders` (init:191-203) | SELECT only (init:528-532) | `_ensureOrderLinks` `:802` | writes never succeed |
| `users` | own insert/update | `ensureUserExists` (called `:161`, `:375`) | guest own row |

Two RPCs, each falling back to direct writes only while undeployed (PGRST202/PGRST203/42883): `pos_submit_order` (order send, see The money path) and `pos_set_order_status` (every till status write, Flow 3). Unchecked: `tables_select_all` exposes every store's tables (and QR tokens in `metadata`) to anyone.

## Contracts
### We depend on
- **commerce**: `OrderRepository.getOrderById/getStoreOrders/observeStoreOrders/updateOrderStatus` (servicescoffee_shop_service.dart:10,21); `MoneyText` (money_text.dart) and `latinInt`/`latinPrice`/`localeCount` (checkout_data.dart) in 7 files; `orderPriceNumerals` (analytics_dashboard.dart:129); the `OrderDetail` route (notification_panel.dart:162).
- **storefront**: `ProductRepository` (`getStoreProducts`, `getProductById`), `ProductModel` (servicescoffee_shop_service.dart:7,11).
- **accounts**: `UserRepository.ensureUserExists` (`:12,24`); `/SignInPage`.
- **backend**: `SupabaseDBService` (db_service.dart); every policy in the table above; `public.pos_submit_order(p_store_id, p_table_id, p_items, p_order_id, p_customer_name, p_notes, p_idempotency_key)` and its envelope and error codes (`20260915_pos_submit_order.sql`, backend report 2026-09-15); `public.pos_set_order_status(p_order_id, p_status)` -> `{success, status, data{id, order_number, store_id, table_id, status, previous_status, updated_at}, warnings[], error{code, message, action}}`, codes `unauthorized`, `invalid_status`, `order_missing`, `store_only`, `not_cafe_order`, `order_finalized`, `pos_order_status_internal_failure` (`20260918_order_status_server_only.sql`, not applied as of 2026-09-17).
- **merchant**: `merchant_form_parts.dart` (edit_table_v2.dart:114); the dashboard tiles that open `/ManageTables` and `/AnalyticsDashboard`.
- **platform**: `commerce_ui.dart` widgets (In_store_cart.dart:79, optimize_widgets.dart:58, menu_grid.dart:42), `ranked_desktop_kit.dart` (analytics_dashboard.dart:130), `adaptive_appbar`, `localization_helper`, `snackbar_helper`, `media_url_resolver`, `Widgets/card.dart`, `language_provider`, the deep-link parser and `link_router_provider.dart`.
- **lead (shared)**: router.dart:21-28 and the seven routes, l10n keys, `AgoraTokens`.

### Others depend on us   (changing these needs a note in the report)
- **discovery + merchant**: `selectedCategoryProvider` (providers.dart:45), importers listed under Providers. Discovery plans to move the Ranked board off it (discovery report item 3). `add_business_from.dart:76` and `product_type.dart:43` `hide` platform's same-named provider to reach ours.
- **platform**: `link_router_provider.dart:6,51-57` writes `currentTableProvider`/`currentStoreProvider` and reads `storeStreamProvider`.
- **lead/router**: `TablePageV2`, `MenuScreenV2`, `CartScreenV2`, `InStoreOrderPage`, `EditTableV2`, `ManageTablesV2`, `AnalyticsDashboard`, `CoffeeShopTable`, and the route parameter names (`storeId`, `tableId`, `orderId`, `qr`; analytics takes `extra` String).
- **Printed QR codes** in the wild encode `https://myagoraz.com/cloudehub/menu?storeId&tableId&qr` (servicestable_service.dart:208). The path and query names are a contract with paper.
- **commerce/merchant**: POS rows in `orders` (`order_type 'in_store'`, `metadata.source 'pos_in_store'`, `metadata.table_id`, statuses `ready`/`completed`) appear in their store order lists and dashboards.
- **platform** `features_provider.dart:253-305` uses `MenuRepository`/`TableRepository` (itself unimported).
- Correction to commerce's map: it lists `ItemCustomization` (table_order_model.dart:3) as a pos dependency on commerce. `table_order_model.dart` imports our own `cart_item_model.dart`, and nothing imports either.

## Rules and traps
- **Two `tablesProvider`s.** providers.dart:244 (family, unused) and providerstable_providers.dart:14 (live). The grid imports `providers.dart hide tablesProvider` (table_management_grid.dart:160); the cart prefixes (In_store_cart.dart:84); pos/notification_panel.dart now hides it too, to resolve a chip's table number. Importing both unprefixed is an ambiguous-import error.
- **The table code comes from the link, never the table row.** Backend may restrict who reads `tables.metadata.qr`, so read `qr` from the URL and `posTableQrTokensProvider` only. Any new POS URI must carry `qr`.
- **The table's number is a lookup, never derived from the id's shape.** `tableId` (URL, `Order.tableId`, `CartItem.tableId`) is always a `tables.id` uuid, on every guest screen and the owner's notification panel alike. Use `pos/pos_table_number.dart`'s `posTableNumber`/`posTableLabel` (guest screens, via `tableProvider`/`public_tables`, session-cached in `posTableNumbersProvider`) or `tablesProvider` (owner screens, already loaded for the floor) — never string surgery on the id (Known issue 23, fixed 2026-09-15; the chip bug it was found alongside).
- **Two `selectedCategoryProvider`s.** Ours `String?` (providers.dart:45) vs platform's `String` 'All' (streams_providers.dart:1100). The menu writes ours to null on open and close (menue_screens.dart:87,113), which resets the Ranked board.
- **`currentOrderProvider` is session-wide** (providers.dart:147). The this-table guard lives in `createOrder` (`:391-400`) because every money write goes through it; keep it there. The cart clears the provider when opened without `orderId` (In_store_cart.dart:118-128).
- **`orders.items` is the bill.** `order_items` is written only by `pos_submit_order`. Keep `_orderItemPayload` and `_cartItemsFromOrderRow` exact inverses, and keep `_orderMergeKey` equal to the RPC's line key (product | sorted `k=v` customisations | unit price to 2 dp): orders move between the two paths across the migration.
- **Two merge rules.** Server lines: product + customisations (`:171-180`, `:1154-1160`). `CartNotifier.addItem`: product only (providers.dart:58-59). The "this round" rail may disagree with the cart page by design (menue_screens.dart:40-48).
- **RLS fails silently two ways.** UPDATE/DELETE with no admitting policy succeed on 0 rows (`tables` `:867`, `order_items` delete `:740`). INSERT raises 42501, swallowed only in `_syncProtectedOrderArtifacts` (`:777-800`). "No error" is not "written".
- **Status normaliser.** `_normalizeStatus` (`:1215-1230`): `delivered` -> `completed`; anything unknown (`out_for_delivery`, `refunded`, `canceled`) -> `pending`, which `_activeStatus` (`:1232-1235`) treats as open forever. `allActiveOrdersProvider` also drops `delivering` (providerstable_providers.dart:266), which nothing writes.
- **Status vocabulary.** POS writes `pending`, `preparing`, `ready`, `completed` to `orders.status` (wall_display.dart:523-528; table_management_grid.dart:2127-2139; servicescoffee_shop_service.dart:419,679); `table_orders.status` `open/closed/cancelled` (`:601-605`); `tables.status` `available/occupied/reserved` (edit_table_v2.dart:659-661; `:483,610,691`). The marketplace ladder ranks only `pending 0, confirmed 1, preparing 2, out_for_delivery 3, delivered 4` (20260912_order_status_ladder.sql:59-72). `ready`/`completed` have no rank: the RPC refuses cancel for them (`:207-221`) and does not treat `completed` as terminal (`:193`). Commerce's `storeOrderNextStatus` offers `confirmed` after POS `pending` and nothing after `ready`/`completed` (order_fulfilment.dart:79-98). POS never writes `cancelled` itself. The café ladder is `pos_set_order_status`'s: open (`pending`, `confirmed`, `preparing`, `ready`) moves freely either way or closes; closed (`completed`, `cancelled`, `delivered`) refuses with `order_finalized`.
- **Watch in `build`, never inside `LayoutBuilder`** (menue_screens.dart:125-141; In_store_cart.dart:172-188). **`ref.listen` only in `build`** (flutter_riverpod 2.6.1 `consumer.dart:599-601`; listeners are closed at each build `:534-537`).
- **Uid fallback.** POS screens accept a Firebase uid when there is no Supabase session (In_store_cart.dart:106-107; optimize_widgets.dart:231-233). `cart_items.user_id` is a UUID FK to `users` (init:310), so that path cannot write.
- **First store wins.** `createTable` (servicestable_service.dart:83-88) and `getCurrentUsersPrimaryStoreId` (`:553-567`) use the owner's first store. A multi-store owner cannot choose.
- **Customisations are free.** `_toMenuItem` never sets `MenuItem.customizations` (`:888-909`), so size and milk come from the sheet's own options and add no price.
- **Supabase, not Firestore**, but `models.dart:2` still imports `cloud_firestore` for `fromMap`/`toMap` nothing in the service calls.
- **Dates.** `DateFormat` with an explicit locale is safe (wall_display.dart:242); prefer `MaterialLocalizations` (analytics_dashboard.dart:831).

## Dead code
Files (re-proven 2026-09-17 by resolving every `import`/`export`/`part`, including relative, `package:myagoraz/` and conditional URIs, case-insensitively, across the 352 Dart files in lib/, test/, tool/, tools/ and web/ (plus a text grep of supabase/); no class name, router string or non-Dart reference outside the set). Handed to the lead for deletion in one commit:
- `lib/systems/pos/pos_dashboard.dart` - `POSAnalyticsDashboard`, hard-coded English.
- `lib/systems/pos/kitchen_order_slip.dart` - `KitchenOrderSlip`.
- `lib/systems/table_card.dart` - `TableCard`, `TableStatsCard`, `TableInfoCard`.
- `lib/Models/menu_item_model.dart`, `lib/Models/table_model.dart`, `lib/Models/table_order_model.dart` - Firestore models.
- `lib/Models/cart_item_model.dart` - imported only by the dead `table_order_model.dart`.

The three `lib/systems/` files are covered by the `lib/systems/` directory row in OWNERS; only the four `lib/Models/` files have their own rows. Deleting the set orphans no l10n getter, provider or package (`TimerBadge`, `tableStatsProvider`, `tablePrioritiesProvider`, `PriorityLevel` and every getter `table_card.dart` uses keep live users; `cloud_firestore` is still imported by `models.dart` and seven other files). Stale comment afterwards: the `table_card.dart` note in `table_management_grid.dart`'s header.

Dead symbols in live files:
- providers.dart: `tablesProvider` `:149`, `tableStatusFilterProvider` `:159`, `tableViewModeProvider` `:166`, `filteredTablePrioritiesProvider` `:171`.
- providerstable_providers.dart: `selectedTableProvider` `:65`, `editTableProvider`/`EditTableNotifier` `:193-228`.
- `CoffeeShopService`: `getStore` `:49`, `getCategories` `:68`, `getMenuItems` `:97` (only its dead siblings call it), `getMenuItemsByCategory` `:128`, `getCartItems` `:223`, `getOrders` `:499`, `processPayment` `:627`, `splitOrder` `:656` (stub returning null, yet wired to a button), `getTablesStream` `:658`.
- `TableService`: `getTableStats`, `validateQr` (the server check replaces it). `regenerateTableQr` and `disableTableQr` are live since 2026-09-15 (table editor).
- `MenuItemCardV2` (optimize_widgets.dart:73). Firestore `fromMap`/`toMap` in models.dart. `MenuRepository`/`TableRepository` have no reachable caller (see Map).

## Known issues
| # | Issue | Where | Status |
|---|---|---|---|
| 1 | Wall display is still empty on the owner's path. `7641b835` gave `allActiveOrdersProvider` the owner fallback, but the screen still shows "no store open" when `currentStoreProvider` is null, and only a QR menu or deep link writes it. CLAUDE.md calls this fixed | wall_display.dart:235,254-258; providerstable_providers.dart:251-253 | open bug |
| 2 | Notification panel never fires: returns early on a null `currentStoreProvider`, and calls `ref.listen` from `didChangeDependencies` (debug assert; the listener is closed by the next build) | notification_panel.dart:34-37 | open bug |
| 3 | QR token never validated. `validateQr`/`regenerateTableQr`/`disableTableQr` have no caller. Anyone with a store id and table id can order into that table; "regenerating" a code cannot revoke a photo of it | servicestable_service.dart `validateQr`, `regenerateTableQr`, `disableTableQr` | client side done 2026-09-15: the token is carried from the link to `createOrder` (`p_qr_token`), and a guest without one is told to scan. Server check lands with backend's amended `20260915_pos_submit_order.sql`. Until it is applied, the direct path cannot check it. Still open: the cart and order routes do not pass `qr` (lead), so a full page reload on those two routes loses it until the menu is reopened from the code |
| 4 | A second customisation of the same drink cannot be added: the insert hits UNIQUE `(user_id, product_id)` -> 23505 -> "could not add". The same applies to the same product for a second table: `_loadCartRows` filters by table (`:705`), so the dedupe never sees the other table's row | servicescoffee_shop_service.dart:201-219; reliability.sql:127-128; optimize_widgets.dart:584-592 | open bug, needs backend |
| 5 | POS cart rows share `cart_items` with the marketplace cart (same product ids via mirrors, same unique index). Commerce's cart does not filter `metadata.source` (no reference to `pos_in_store` outside `lib/systems` and analytics), so a table line can show in `/CartPage` and be charged by `marketplace_checkout`. Traced from code and commerce's map, not reproduced | servicescoffee_shop_service.dart:201-219; 20260321_sync_product_mirrors.sql:147 | open risk, needs commerce |
| 6 | `order_items`, `user_orders`, `store_orders` never written (SELECT-only RLS), swallowed. Also `order_items` UNIQUE `(order_id, product_id)` would reject two customisations even if allowed | `_syncProtectedOrderArtifacts`; reliability.sql:134-135,216-230 | client switched 2026-09-15 (`createOrder` -> `pos_submit_order`); fixed once the CTO applies `20260915_pos_submit_order.sql`, which also widens the index. Until then the direct path runs |
| 7 | Round 2 after a price change: the new units merge into the old line at the OLD unit price. CLAUDE.md says the recorded subtotal is kept; true only for lines that do not merge | servicescoffee_shop_service.dart:1145-1149 | open bug |
| 8 | Every send rewrites `orders.user_id` to the sender, so a till adding a round to a guest's order takes the order away from the guest (RLS visibility) | servicescoffee_shop_service.dart:423 | open risk |
| 9 | Guest table writes silently no-op (`tables` owner-only): table stays `available` and `active_order_id` is unset. The floor compensates from live orders; `reserveOrderForTable` returns an id that is never inserted | servicescoffee_shop_service.dart:483,685-693; init:595-597; providerstable_providers.dart:369-385 | open bug |
| 10 | Closing one of several orders sets `active_order_id` to the order just closed | servicescoffee_shop_service.dart:607-613 | open bug |
| 11 | `table_orders.created_at` rewritten on every send and status change | servicescoffee_shop_service.dart:845 | open bug |
| 12 | Table page redirects unconditionally, even for a missing table (CLAUDE.md, confirmed). Low reach: no code produces a `/table/` link | table_page_v2.dart:86-133 | open bug, low priority |
| 13 | No table field can be cleared (CLAUDE.md, confirmed) | providerstable_providers.dart:140-154; servicestable_service.dart:142-153 | open bug |
| 14 | "Split" button does nothing (`splitOrder` returns null) | table_management_grid.dart:1837-1843,2141; servicescoffee_shop_service.dart:656 | open bug |
| 15 | Sign-in from the POS cart drops the table: `go('/SignInPage')` with no return | In_store_cart.dart:166 | open bug |
| 16 | Status vocabulary clash with the marketplace ladder and commerce's store screens; POS status writes bypass `marketplace_set_order_status` and report success on 0 rows | see Rules; order_repository.dart:399-409 | client side done 2026-09-17: the till writes through `pos_set_order_status` (own café ladder) and shows refusals. The direct 0-row success remains only on the fallback, until the CTO applies `20260918_order_status_server_only.sql` |
| 17 | Analytics truncation may never trip: asks for 1001 rows, but the class doc says PostgREST caps at 1000 silently, which would return 1000 and `truncated=false` | analytics_repository.dart:84-92; analytics_dashboard.dart:1296-1301 | open risk (cap not verified) |
| 18 | Analytics counts unpaid open orders as revenue, blends marketplace orders, recomputes everything on every order event, and sends up to 1000 ids in one `inFilter` URL | analytics_repository.dart:67-75,111-118,157-184; servicescoffee_shop_service.dart:548-550 | open risk |
| 19 | Whole-table realtime streams filtered in Dart (`stores`, `in_store_products`, `orders`, `tables`); `tablePrioritiesProvider` runs a store-wide orders fetch + enrich per table; cart fetches a product per line | servicescoffee_shop_service.dart:57,107,577,708; servicestable_service.dart:47; providerstable_providers.dart:304-309 | perf risk |
| 20 | `out_of_order` is counted and drawn but the editor cannot set it | providerstable_providers.dart:35; table_page_v2.dart:643; edit_table_v2.dart:659-661 | open bug |
| 21 | QR host hard-coded to `myagoraz.com` while hosting is `myagoraz.web.app`; whether that domain serves the app is unverified | servicestable_service.dart:208 | open risk |
| 22 | Round-2 notes replace round-1 notes (a blank note keeps the old one) | servicescoffee_shop_service.dart:433-434; In_store_cart.dart:1110-1112 | minor bug |
| 23 | Guest-facing "table number" was also a mangled uuid, not the real `table_number`: `generateTableLink` puts `table.id` (a uuid) in the printed QR's `tableId=`, and the three private `_posTableNumber` copies (menue_screens.dart, In_store_cart.dart, in_store_order_page.dart) only stripped a `table_`-style prefix and turned hyphens into spaces, so `l10n.tableWithNumber` rendered something like "Table 3fa85f64 5717 4562 b3fc 2c963f66afa6" on the menu, cart and order page | menue_screens.dart, In_store_cart.dart, in_store_order_page.dart | **fixed 2026-09-15**: one shared `pos/pos_table_number.dart` (`posTableNumber`/`posTableLabel`) looks the id up via `tableProvider`/`getPublicTable` (`public_tables`, guest-readable, confirmed it returns `table_number`), session-cached in `posTableNumbersProvider` so only the first screen a guest opens pays for the read. Shows the neutral `l10n.tableLabel` ("Table") while unresolved or not found, never the uuid. The numeric-only detail row (`in_store_order_page.dart` `_OrderDetailsCard`) is hidden instead, rather than showing "Table" as a numeric value; the hero pill above it already carries the neutral fallback. No link-embedded fast-path number was added (would need `router.dart`, a shared file, to carry a new query parameter) |

## Where to start for common changes
- **Anything that writes money**: `createOrder` servicescoffee_shop_service.dart:366. Keep the guard, the merge and `orders.items` intact; any new column or RPC is backend's, with a fallback.
- **Menu contents or categories**: `getMenuItemsStream` `:105`, `_visibleProducts` `:1013`, `_menuCategoryNameForProduct` `:994`.
- **Add-to-cart / customisation options**: `ItemDetailsBottomSheet` optimize_widgets.dart:200 and `addItemToCart` `:153`.
- **Order status buttons**: grid `_OrderCard` table_management_grid.dart:2127; wall sheet wall_display.dart:523; the RPC call and side effects are `CoffeeShopService.updateOrderStatus` (refusal words: `posOrderStatusErrorMessage`, wall_display.dart); words `_statusText` in_store_order_page.dart:1180 and `_statusWord` wall_display.dart:602.
- **Table fields / QR**: `EditTableFormNotifier` providerstable_providers.dart:120, `TableService.updateTable` servicestable_service.dart:124, `generateTableLink` `:188`.
- **Floor priorities**: `tablePrioritiesProvider` providerstable_providers.dart:295, `_calculatePriority` `:387`.
- **Wall display data**: `allActiveOrdersProvider` providerstable_providers.dart:246 and the gate at wall_display.dart:254.
- **Analytics figures**: `AnalyticsRepository.getStoreAnalytics` analytics_repository.dart:78; screen text analytics_dashboard.dart.
