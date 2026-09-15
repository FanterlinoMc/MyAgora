# Team `backend` — reports

Append-only. Newest entry at the bottom.

## 2026-09-13 — Team formed: state of the lane
- **Built:** none — baseline
- **Fixed:** none — baseline
- **Planned:** in priority order. Nothing below is written yet; every SQL item is a new migration for the CTO to apply, shipped with a Dart fallback so the app keeps working unmigrated.
  1. `risk` Enable RLS on `marketplace_idempotency_keys` with no client policy (only SECURITY DEFINER RPCs touch it) and scope lookups by `user_id`. Created without RLS at `20260318_marketplace_reliability.sql:3-12`; no later file enables it.
  2. `risk` Close the world-writable POS tables: `table_orders_access ... OR true` and `table_reservations_access USING (true)` (holds `contact_phone`), `20260314_init_schema.sql:599-602`. Needs pos to confirm what a guest at a QR table must read and write first.
  3. `risk` Posts: drop `Allow authenticated users to insert/update/delete posts` (`20260317_add_posts_policies.sql:18-33`) and replace them with author- or store-owner-scoped policies.
  4. `risk` Storage: replace the bucket-agnostic `Authenticated Update/Delete` (`init:670-676`) with per-bucket, path-prefix ownership. Needs platform's upload paths (`media_uploader.dart`) mapped first.
  5. `risk` Drop `top_ranks_write_auth` (`20260317_fix_top_ranks_and_rls.sql:33-36`) now that `refresh_top_ranks` writes server-side. Ranking's dev-only writer would then fail, and ranking must agree.
  6. `risk` Guard derived columns against direct PATCH: `orders.status/total_price/delivery_fee` (the `orders_user_access` policy has no WITH CHECK, `init:523-526`) and `reviews.is_verified/likes_count` (the trigger fires only on `UPDATE OF store_id, user_id`, `20260907_improve_reviews.sql:137`). Likely a BEFORE UPDATE trigger that pins these columns for non-definer callers. This touches the money path, so it needs CTO sign-off.
  7. `bug` `marketplace_create_notification`: cast `auth.uid()::text` / `p_user_id::text` at `20260321_add_notification_rpc.sql:118` and `:157`. Today new-order and order-status notifications to the other party fail with 42883, and `checkout.dart:425-436` and `order_fulfilment.dart:282-296` swallow the error.
  8. `bug` Repeat the partial-index predicate in `ON CONFLICT` for `marketplace_send_message` (`marketplace_reliability.sql:667`) and `marketplace_get_or_create_chat` (`20260319...:118`) so the server paths stop raising 42P10. The Dart fallbacks stay.
  9. `bug` POS cart uniqueness: `UNIQUE (user_id, product_id)` (`marketplace_reliability.sql:127`) rejects a second customisation of the same drink written by `servicescoffee_shop_service.dart:202`. Decide with pos between widening the key (for example with a customisation hash) and one row with lines in metadata.
  10. `proposed feature — needs CTO approval` A SECURITY DEFINER RPC for in-store (POS) orders that writes `orders`, `order_items`, `user_orders` and `store_orders` together. Today those POS writes are RLS-denied and swallowed (`servicescoffee_shop_service.dart:772-800`).
  11. `risk` Commit the `capture_monthly_ranking_snapshot` daily cron as a migration. Today it exists only as SQL handed to the user, with no file in the repo.
  12. `risk` Add `CHECK (status IN (...))` on `orders.status` (`init:177`) and restrict self-service `users.role` changes (`init:479`) before any admin surface relies on role.
  13. `bug` `db_service.dart`: make the PGRST205 docstrings true (or the code), fix `select` with an offset and no limit (`:185-186`), and use a HEAD count in `count` (`:341-351`).
  14. `risk` Realtime bridge: replace the schema-wide catch-all (`supabase_realtime_service.dart:107-115`) with the tables the five event-bus consumers actually use. With `refresh_top_ranks` rewriting every row every 15 minutes, the catch-all fans each tick out to every open client.
  15. `risk` Fix the replay hazards in the migration history: `20260314_init_schema.sql` says "SAFE TO RE-RUN" but a re-run drops `user_roles` (`:36`) and reopens `users_select_all` (`:474-475`). Mark it clearly as do-not-rerun and add a current-state baseline for a fresh database.
- **Needs from the lead:**
  - OWNERS: `supabase/verify_20260907.sql` has no owner. The checker scans only `lib/` and `supabase/migrations/`; propose `supabase/ backend`.
  - Review routing: `lib/compat/firestore_adapter.dart` (platform) runs `client.from(table).select()/insert()` on arbitrary tables (`:102`, `:130`). Platform can keep the file, but a schema or policy change should list it among the callers to check.
  - STATUS.md: items 1-7 are security or integrity risks worth putting in front of the CTO.
- **Needs from other teams:**
  - ranking -> `lib/ui/reviews/review_repository.dart:183` -> read author names from `public_profiles`, not `UserRepository.getUserById`. Since `20260912_protect_user_contact.sql` (whose header at `:60-70` asked for exactly this), older reviews render without a byline.
  - ranking -> `supabase_top_ranks_writer.dart` and `ranking_repository.dart:164` -> confirm that nothing needs client writes to `top_ranks` (item 5) or `rankings` (no INSERT policy exists, so those inserts are already denied).
  - pos -> `lib/systems/servicescoffee_shop_service.dart` -> say what a guest session must write on `table_orders` and `table_reservations` (item 2) and which cart model it wants (item 9).
  - platform -> `lib/helpers/media_uploader.dart` -> list the path layout per bucket, so storage policies can scope by path prefix (item 4).
  - commerce, messaging -> no change needed. Note that store new-order and shopper status notifications do not land today (item 7).
- **Needs from the CTO:**
  - Three read-only checks in the SQL editor, which this team cannot run:
    - `select relrowsecurity from pg_class where relname = 'marketplace_idempotency_keys';`
    - `select jobname, schedule from cron.job;` (are both jobs there?)
    - `select table_name, column_name, data_type from information_schema.columns where (table_name, column_name) in (('orders','user_id'), ('products','store_id'));`
  - A decision on the security batch (items 1-6). Items 2, 3, 5 and 6 change behaviour on paths other teams own.
  - Approval or rejection of item 10 (POS order RPC).
- **Files touched:** `docs/engineering/teams/backend.md`, `docs/engineering/reports/backend.md`
- **Verified:**
  - Read all 26 owned migrations and the three ranking-owned ones in full, plus `supabase/verify_20260907.sql`.
  - Read all 8 owned Dart files in full.
  - Cross-cut every migration for `CREATE POLICY`, `ENABLE ROW LEVEL SECURITY`, `GRANT`/`REVOKE`, functions and triggers, publication membership and buckets.
  - Resolved importers of each owned Dart file by path.
  - Built the table/RPC-to-caller index from `.from('...')`, `table: '...'` and table-name constants across `lib/`.
  - Read the Dart fallbacks for 42P10 (`message_repository.dart:82,244`), for PGRST202/203/42883 (`order_repository.dart:651`, `notification_repository.dart:489-493`) and the POS RLS swallows.
  - Confirmed with `git status` that the owned files are clean at `b77120a8`.
- **Not verified:**
  - Live database state: RLS on the idempotency table, the actual column types, realtime publication membership (added with swallowed errors), both cron jobs, and whether default grants expose unprotected tables to `anon`.
  - Planned items 7, 8 and 9 (the text/uuid comparison, the 42P10 conflicts and the POS cart key) are reasoned from Postgres semantics. The 42P10 case is corroborated by the Dart fallbacks, and the TEXT type of `orders.user_id` by the applied `20260907_improve_reviews.sql` backfill. None of the three was reproduced against the database.
  - No SQL was executed, and no app, analyze or build was run.

## 2026-09-14 - Fix pass batch 1: seven access-rule and notification migrations (CTO approved "write all of them")
- **Built:** seven new migrations in `supabase/migrations/`, none applied:
  1. `20260914_restrict_ranking_writes.sql` - drops `top_ranks_write_auth`; aborts first if a SECURITY INVOKER function writes `top_ranks`.
  2. `20260914_protect_idempotency_keys.sql` - enables RLS with no client policy and revokes anon/authenticated rights; aborts if a function using the table runs with invoker rights.
  3. `20260914_fix_notification_rpc_types.sql` - restates `marketplace_create_notification` with the same six parameters: text-safe comparisons at the old lines 118 and 157, plus a refusal (42501) when a notification id already belongs to another recipient.
  4. `20260914_scope_post_writes.sql` - insert only as yourself for a store you own; update and delete by author or store owner; reads stay public.
  5. `20260914_scope_storage_objects.sql` - update/delete per bucket by uploader or path prefix (`profile-images` uid folder, `store-images` `stores/<owned store>/`, `post-media` `<owned store>/`, `product-images` and `review-images` uploader only).
  6. `20260914_store_owner_reads_favorites.sql` - a store owner may read favourites rows for their own store.
  7. `20260914_scope_cafe_guest_tables.sql` - `table_orders.user_id TEXT` (backfilled from `orders`), owner full access, signed-in guest reads/writes only own rows for that store, no anonymous access; `table_reservations` owner-only. **Apply last, only after the pos client writes `user_id` and tolerates 42501.**
- **Fixed:** nothing until applied. They close: ranking writable by any signed-in user; any post editable/deletable by any signed-in user; any stored file overwritable/deletable; no RLS on stored checkout and chat responses; open café guest tables including `contact_phone`; order notifications always failing with 42883; empty "Saved by N".
- **Planned:** `risk` "Authenticated Upload" still lets a signed-in user create (not overwrite) files under another store's folder - tighten once product images upload under a folder. `risk` a post author can set `likes_count`. Baseline items 6 and 8-15 remain.
- **Needs from the lead:** map corrections (posts and top_ranks policy sources, storage object paths, post-media policies were already owner-scoped) - to apply in `teams/backend.md`.
- **Needs from other teams:** pos -> `_upsertTableOrder` writes `user_id` and catches 42501 (brief sent). messaging -> shopper status notification target and localised status before or with file 3 (brief sent). ranking -> retire `SupabaseTopRanksWriter` (brief sent). merchant/platform -> product image uploads with an `objectPath` of `<storeId>/<productId>.<ext>`. commerce -> the store owner of an order CAN read that shopper's `users.phone` (`20260912_protect_user_contact.sql:117-123,150-153`); the blank phone is a client gap.
- **Needs from the CTO:** apply in this order in the SQL editor, stopping and reporting if an opening check aborts: 1 restrict_ranking_writes, 2 protect_idempotency_keys, 3 fix_notification_rpc_types, 4 scope_post_writes, 5 scope_storage_objects, 6 store_owner_reads_favorites, 7 scope_cafe_guest_tables (last, after the pos release).
- **Files touched:** the seven migration files above. No Dart.
- **Verified:** all seven parse with `@libpg-query/parser` 17.6.10 including PL/pgSQL bodies (a broken body was rejected as a control); the notification function diff shows only the three intended changes; every function using the idempotency table and `refresh_top_ranks` is SECURITY DEFINER; client paths for each table read first; invisible-character scan clean. Lead reviewed the storage policy SQL. **Not verified:** no SQL executed; `storage.objects.owner` comparability rests on precedent; the opening checks use a source-text regex.

## 2026-09-15 — POS order RPC `pos_submit_order` (CTO approved; baseline item 10)
- **Built:** `supabase/migrations/20260915_pos_submit_order.sql` (not applied). It does four things:
  1. An opening guard aborts, changing nothing, if any of 49 required columns is missing, `table_orders.user_id` included.
  2. It adds `order_items.line_key TEXT NOT NULL DEFAULT ''` and creates UNIQUE `(order_id, product_id, line_key)` before dropping `idx_order_items_order_product`.
  3. It drops every existing `pos_submit_order` overload.
  4. It creates `public.pos_submit_order`: SECURITY DEFINER, `search_path = public, pg_temp`, owner postgres, EXECUTE revoked from PUBLIC and anon and granted to authenticated.
  5. **QR amendment (CTO decision, same day):**
     - The function gains `p_qr_token text DEFAULT NULL`. The store owner (the till) skips the check. Anyone else's token must equal `tables.metadata.qr.token`, which must be a non-empty string, with `metadata.qr.disabled` absent, null or false. This is `TableService.validateQr`'s rule, so a regenerated or disabled code fails. The check runs before any write and compares SHA-256 digests. The token is never echoed or stored. Failure returns `invalid_table_token` (status `stale`).
     - A second opening guard aborts unless `tables` has RLS enabled, `tables_write_owner` (owner FOR ALL) exists, no other SELECT or ALL policy reads `tables`, and any existing `public_tables` is a view.
     - The token leaves public reads. `tables_select_all` is dropped, so only the owner reads `tables` (through `tables_write_owner`). New view `public.public_tables` exposes id, store_id, table_number, capacity, status, created_at and updated_at, with no `metadata` and no `qr_code`. It runs with owner (postgres) rights, and anon and authenticated get SELECT only, with every other right revoked because a one-table view is auto-updatable.
     - The two guest `table_orders` policies from `20260914_scope_cafe_guest_tables.sql` are recreated to check `public_tables`. Their subquery runs with the guest's rights and would otherwise refuse every guest insert.
     - The 7-argument and 8-argument signatures are both dropped explicitly before CREATE, on top of the loop that drops every overload.

  In one transaction the function:
  - Checks that the caller is signed in, the store exists and is active, the table belongs to the store, and every product belongs to the store (compared as text) and is not inactive.
  - Attaches to `p_order_id` only if that order is this store's, carries this table in `metadata.table_id`, is not completed, cancelled or delivered, and the caller is its user or the store owner. Otherwise it starts a new order and adds a warning.
  - Prices new lines from `products.price` × quantity.
  - Merges them into `orders.items` by product + customisations + unit price to 2 dp, keeping each existing line's recorded subtotal.
  - Writes `orders`, `order_items` (one row per merged line), `user_orders` (the order's user, if that user has a `users` row), `store_orders` and `table_orders` (with `user_id`).
  - Stores the response under idempotency operation `pos_submit_order`, behind an advisory lock. A replay is served only to the user who stored the key.
  - Leaves an existing order's status alone. A new order is `pending`, numbered `IN-` + the first 8 characters of its id.
  - Rolls back all of its writes on any failure through the block's EXCEPTION clause, so a failed second round never touches the first.
- **Fixed:** nothing yet. This takes effect once the file is applied and pos switches. Step 1 evidence, from the code and every migration including the unapplied `20260914_*`:
  - **Called from:** `_placeOrder` in `lib/systems/In_store_cart.dart` (`/cloudehub/cart`) calls `CoffeeShopService.createOrder`, for both the QR guest (always a signed-in Supabase user) and the till.
  - **`orders` upsert: allowed for both.** `orders_user_access` is FOR ALL USING (user OR store owner) with no WITH CHECK (init:523-526).
  - **`order_items`, `_replaceOrderItems`: refused for guest and store owner.** The DELETE matches 0 rows silently, and `insertBatch` raises 42501, because `order_items_access` is FOR SELECT only (reliability.sql:216-230).
  - **`user_orders` INSERT: 42501 for both.** Its only policy is SELECT (init:528-529). The client also links the sender, not the order's user.
  - **`store_orders` INSERT: 42501 for both, the store owner included.** Its only policy is SELECT (init:530-532).
  - **The errors are swallowed.** `SupabaseDBService` rethrows the original `PostgrestException`, and `_syncProtectedOrderArtifacts` catches 42501 (`_isRlsWriteError`), logs it with `debugPrint` and continues. The caller is told nothing.
  - **Result:** every in-store order has an `orders` row and no item or join rows. `AnalyticsRepository` falls back to `orders.items`.
  - **Hidden behind the 42501:** UNIQUE `(order_id, product_id)` would also reject a second customisation of one product with 23505. The `line_key` index fixes that.
  - **Dead branch:** `createOrder`'s `_isOrderItemsRlsError` retry-without-`items` branch cannot fire, because the `orders` upsert never raises an `order_items` error.
  - **Other writes today:** `table_orders` is open to anyone today (`OR true`) and guest-scoped after `20260914_scope_cafe_guest_tables.sql`. A guest's `tables` UPDATE matches 0 rows.
  - **Money parity:** `CartItem.basePrice` = `MenuItem.price` = the product's price, and `total` = price × quantity. Customisations are `Map<String, String>` and carry no money: `CustomizationOption.price` is never added (`optimize_widgets.dart` header), and `_toMenuItem` never fills `MenuItem.customizations`. There is **no price delta the server cannot see**. One difference: the client charged the `cart_items.price` stored when the item was added, and the RPC charges the product price when the order is sent. They differ only if the store changes a price in between. Stock and `is_available` are not checked, as today.
- **Planned:**
  1. `decision` Price drift between add and send. Option: accept an optional `unit_price` per line and return `price_changed` (stale) on a mismatch, as `marketplace_checkout` does. That adds a refusal, so it needs the CTO's approval.
  2. `proposed feature — needs CTO approval` Charge `CustomizationOption.price` (paid modifiers). This is money path, on both the client and the RPC.
  3. `proposed` Write `tables.status` / `metadata.active_order_id` inside the RPC. Today a guest's `_updateTable` matches 0 rows, so a guest-only order never marks the table occupied.
  4. `risk` (reduced by the QR amendment) The QR token is a bearer secret. Anyone who has seen a printed code can order at that table until the owner regenerates or disables it, and nothing in the app calls `regenerateTableQr` or `disableTableQr` yet. A table with no `metadata.qr.token`, for example one not made by `createTable`, refuses every guest order until a token exists.
  5. `risk` The guest can still PATCH their own `orders.total_price` and `status` directly (baseline item 6). The RPC is the sanctioned path, not a gate.
  6. `bug` Baseline item 9 is still open: `cart_items` UNIQUE `(user_id, product_id)` stops a cart from holding two customisations of one product. Until the cart key widens, the RPC's per-line support is only reachable through merged rounds.
- **Needs from the lead:** none. `supabase/` is already backend's in OWNERS. No strings, tokens or routes.
- **Needs from other teams:** pos → `lib/systems/servicescoffee_shop_service.dart` `createOrder` → call the RPC first and fall back to today's path only when it is not deployed. The contract:
  - **Call:** `client.rpc('pos_submit_order', params: {...})`, with parameters passed by NAME:
    - `p_store_id` uuid, required
    - `p_table_id` uuid, required
    - `p_items` jsonb, required: an array of 1-200 `{"product_id": "<uuid>", "quantity": <int 1-1000>, "customizations": {"size": "Large", "milk": "Oat"}}`. `customizations` is optional (object or null). Any other key, prices and names included, is ignored.
    - `p_order_id` uuid, default null: the `currentOrderProvider` value
    - `p_customer_name` text, default null (blank keeps the existing name)
    - `p_notes` text, default null (null keeps the existing notes; `''` clears them)
    - `p_idempotency_key` text, default null: one UUID v4 per send, reused when that send is retried
    - `p_qr_token` text, default null: the `qr` value from the table link (`/cloudehub/menu?storeId=..&tableId=..&qr=<token>`). Required for every caller except the store's owner; the till may omit it.
  - **What to send:** only this round's cart lines. Do not pre-merge with prior lines; the server merges.
  - **Returns:** the marketplace envelope `{success, status, data, warnings[], error{code,message,action}}`. `data` is `{id, order_number, status, store_id, table_id, total_price (goods only), item_count (lines on the bill), unit_count, attached (bool)}`. Set `currentOrderProvider` to `data.id`. It differs from `p_order_id` when a new order was started.
  - **Error codes:**
    - `unauthorized`
    - `invalid_request`
    - `empty_order`
    - `invalid_item` (with `error.index`)
    - `idempotency_key_conflict`
    - `store_not_found`
    - `store_closed` (status `stale`)
    - `table_not_found`
    - `invalid_table_token` (status `stale`): the token is missing, wrong, from a regenerated code, or from a disabled code, or the table has no token. Nothing was written and the token is not echoed.
    - `product_unavailable` (status `stale`, with `error.product_id`)
    - `pos_order_internal_failure` (with `error.sqlstate`; nothing was written)
  - **Warning prefixes:** `order_not_attached:`, `order_items_line_skipped:`, `user_link_skipped:`.
  - **Not deployed yet:** a `PostgrestException` with code `PGRST202`, `PGRST203` or `42883` means the function is missing. Detect it like `_isMissingFunctionSignature` (`order_repository.dart`) and run today's path.
  - **Do not fall back on an envelope with `success: false`.** The function ran; show the error.
  - **Before the call:** keep `ensureUserExists`, which the `user_orders` link needs.
  - **After success:** keep `_updateTable` and the cart clear. Skip `_syncProtectedOrderArtifacts` and `_upsertTableOrder`.
  - **Photo URL:** new lines store raw `products.photo_url`, so keep resolving it when you render.
  - **Thread the QR token to the send.** `router.dart` passes `qr` to `MenuScreenV2.qrToken`, but nothing uses it: `_navigateToCart` (`menue_screens.dart`) builds `/cloudehub/cart` without it, and the cart route reads no `qr`. `_placeOrder` (`In_store_cart.dart`) must receive the token, from a query parameter or a session provider that survives a reload, and pass it as `p_qr_token`. The `/table/:tableId` → menu redirect in `table_page_v2.dart` carries no `qr` either. Treat `invalid_table_token` as "scan the table's code again", and never log the token.
  - **Readers of `tables` that return nothing for non-owners once this migration is applied** (the owner's reads keep working through `tables_write_owner`):
    - `TableService.getTableStream` (`servicestable_service.dart`) → `tableProvider` (`providerstable_providers.dart`) → `TablePageV2` (`table_page_v2.dart`): a guest sees "Table not found" before the unconditional redirect. Read the row from `public_tables` instead (`select('id, store_id, table_number, capacity, status').eq('id', tableId)`), and on PGRST205 (view missing, unmigrated database) fall back to `tables`. Realtime cannot stream a view, so this becomes a one-off read.
    - `CoffeeShopService._updateTable`: `selectOne` returns null for a guest and it returns early. Its UPDATE already matched 0 rows, so nothing changes.
    - `CoffeeShopTable.fromMap` must tolerate missing `metadata` and `qr_code` when built from the view.
  - **Owner-side QR gaps, found while reading:**
    - `regenerateTableQr` does not rewrite `tables.qr_code`, so after a regeneration the saved link still prints the old token, which now fails.
    - Nothing in `lib/` calls `regenerateTableQr` or `disableTableQr`. The owner has no way to rotate or kill a code, or to issue one for a table that has no token.
    - `validateQr` is not called anywhere either; the server check replaces it.
- **Needs from the CTO:**
  - **Apply order.** In the SQL editor, stopping and reporting if an opening guard aborts:
    1. `20260914_restrict_ranking_writes.sql`
    2. `20260914_protect_idempotency_keys.sql`
    3. `20260914_fix_notification_rpc_types.sql`
    4. `20260914_scope_post_writes.sql`
    5. `20260914_scope_storage_objects.sql`
    6. `20260914_store_owner_reads_favorites.sql`
    7. `20260914_scope_cafe_guest_tables.sql`. Its client precondition shipped in the 2026-09-14 fix pass, which is live.
    8. `20260915_pos_submit_order.sql`, **only after the pos release** that sends `p_qr_token` and reads `public_tables` with a `tables` fallback. Applied before 7, it stops with `missing column(s): table_orders.user_id`. If another policy can read `tables` or RLS is off there, the second guard stops it. Either way nothing is changed.
  - **What 8 unblocks:** pos can switch `createOrder` to the RPC. In-store orders then get `order_items`, `user_orders` and `store_orders` rows and a server-written `table_orders` link, and one order can hold two customisations of one product. A guest can order only with the table's current, enabled QR code. The token stops being readable by anon and by other signed-in users.
  - **Until 8 is applied:** nothing new degrades. Today's path continues: order rows with no item or join rows, and analytics falling back to `orders.items`. The QR token stays world-readable, and no code is checked. Pos's call gets PGRST202 and falls back.
  - **If 8 is applied before the pos release:** a guest's `TablePageV2` shows "Table not found" for a moment, because `tables` is owner-only, and old clients never send a token (they still use the direct path). The index swap on `order_items` does not affect `marketplace_checkout`, which writes `line_key = ''`.
  - **Before applying,** see how many tables would refuse every guest because they have no token: `select count(*) from public.tables where coalesce(metadata->'qr'->>'token', '') = '' or metadata->'qr'->'disabled' = 'true'::jsonb;`
  - **Read-only checks after applying:**
    - `select prosecdef, proconfig from pg_proc where proname = 'pos_submit_order';` (expect exactly one row: true, `search_path=public, pg_temp`)
    - `select has_function_privilege('anon', 'public.pos_submit_order(uuid,uuid,jsonb,uuid,text,text,text,text)', 'execute');` (expect false)
    - `select indexname from pg_indexes where tablename = 'order_items';` (expect `idx_order_items_order_product_line` and no `idx_order_items_order_product`)
    - `select policyname, cmd from pg_policies where schemaname = 'public' and tablename = 'tables';` (expect only `tables_write_owner`, ALL)
    - `select column_name from information_schema.columns where table_schema = 'public' and table_name = 'public_tables';` (expect id, store_id, table_number, capacity, status, created_at, updated_at, with no metadata and no qr_code)
    - `select privilege_type from information_schema.role_table_grants where table_name = 'public_tables' and grantee in ('anon', 'authenticated');` (expect SELECT only)
    - `select policyname, with_check from pg_policies where tablename = 'table_orders' and policyname like 'table_orders_guest_%';` (the insert and update checks reference `public_tables`)
- **Files touched:** `supabase/migrations/20260915_pos_submit_order.sql` (new), `docs/engineering/teams/backend.md`, `docs/engineering/reports/backend.md`. No Dart.
- **Verified:**
  - `node %TEMP%\plpgparser\check.mjs` (`@libpg-query/parser`, bodies included; the broken-body control was rejected): `PASS 20260915_pos_submit_order.sql — SQL, 26 statements`; plpgsql function bodies parsed; DO blocks 1-5 parsed as plpgsql; `ALL PARSED (SQL + PL/pgSQL)`. Re-run after the QR amendment.
  - The QR rule was read from `createTable`, `generateTableLink`, `regenerateTableQr`, `validateQr` and `disableTableQr` (`servicestable_service.dart`). The non-owner readers of `tables` came from greps for `from('tables')`, `_tablesTable`, `tableProvider(`, `qr_code`, `qrCodeUrl` and `['qr']` across `lib/`.
  - `bash tool/team_verify.sh --team backend supabase/migrations/20260915_pos_submit_order.sql`: `ok every file is backend's`; `ok no Dart files`; `ok invisible characters: 1/1 files add none`; `ok strings: 0 uses checked against 1517 AppLocalizations members, 0 missing`; `ok l10n: app_localizations.dart unchanged from HEAD`; `ok 469 total`; `PASS`.
  - `bash tool/check_team_ownership.sh`: exit 0, and the new file is listed under backend.
  - Pricing from `products` covers every POS menu item: `in_store_products` is filled only by `tr_sync_product_mirror_from_products` with the same id. The one Dart writer of that name (`lib/features/product/data/product_repository.dart`) writes Cloud Firestore.
- **Not verified:**
  - No SQL was executed. Run-time behaviour is reasoned, not observed: the subtransaction rollback, the RLS bypass by an owner postgres that owns the tables, `hashtextextended` (PG11+), and array subscripts.
  - The server merge key rounds `float8 → numeric`, and Dart's `toStringAsFixed(2)` rounds binary doubles. They can disagree only on a price with a half-piastre third decimal, such as 10.005. The effect is cosmetic: the bill may show two lines where the client showed one, and **the total is unaffected**, because subtotals are carried and summed either way. Customisation keys are sorted `COLLATE "C"` to match Dart's code-unit sort, which is identical for ASCII keys (`size`, `milk`). A database-default collation would sort differently.
  - The merge carries `orders.items` exactly as earlier clients wrote them. A first round after migration on an old open order inherits whatever subtotals that row already holds. This is intended: lines are never repriced.
  - The index swap locks `order_items` (SHARE, then ACCESS EXCLUSIVE) for the moment of the change. At current row counts that should be negligible.
  - No signed-in call by a guest or the till was made.
  - QR amendment, reasoned and not run:
    - `sha256()` is core in PG11+. Comparing the digests with `=` leaks timing only about the hashes, not the token.
    - The view reads past RLS because postgres owns it and `security_invoker` is not set. Supabase's security advisor will flag it as a security-definer view. That is intended, and it exposes no secret column.
    - A policy subquery against the view is not affected by the caller's RLS on `tables`.
    - Whether any table lives on without `metadata.qr.token` was not checked; the pre-apply count query above answers it.
