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

## 2026-09-16 — Server-priced delivery fee, two-part address, structured opening hours, store notified on shopper cancel (features 4, 6, 7, 11; SQL only)
- **Built:**
  - `supabase/migrations/20260916_checkout_server_fee_and_address.sql` (features 6 + 7). Both `marketplace_checkout` and `marketplace_checkout_single_product` now take the shopper's coordinates and the address in two parts. The server computes distance and fee with the client's exact formula and writes its own figures, ignoring any client-sent fee. New columns `orders.delivery_street` and `orders.delivery_area`, while `delivery_address` keeps getting the combined text. New helpers `marketplace_delivery_distance_km` and `marketplace_delivery_fee_egp` (IMMUTABLE, EXECUTE closed to clients). A pg_proc loop drops every overload of both names before they are recreated.
  - `supabase/migrations/20260916_store_opening_hours.sql` (feature 11). New column `stores.opening_hours jsonb` (version 1 schema), with CHECK `stores_opening_hours_valid` backed by the IMMUTABLE `store_opening_hours_is_valid(jsonb)`. `working_hours` is untouched.
  - `supabase/migrations/20260916_notify_store_on_shopper_cancel.sql` (feature 4). `marketplace_create_notification` is restated from 0914 with the same six parameters, plus an `ordercancelled` arm before ELSE. The arm is commerce's proposal, checked against the real body.
  - **Formula source.** `lib/providers/delivery_fee.dart`:
    - `calculateDistanceKm` (:311-319): haversine with R = 6371 and `deg * (pi/180)`; the store is point 1.
    - `calculateDeliveryFee` (:323-327): `0.0 + km * 5.0`, with no minimum, no maximum and no rounding. `toStringAsFixed(2)` at :272 is display only.
  - **When a fee is not priced.** `checkout_data.dart` prices only when the order needs delivery and both ends have a non-zero lat and lng (`storeLatLng` :196-201, `checkoutMoneyProvider` :321-333). Otherwise the client omits the fee and the order is recorded with fee 0 and distance NULL. The server does the same.
  - **Store coordinates.** `COALESCE(stores.x, products.x)` per field, matching `cart_repository.dart:259-264`.
  - **Client contract A: checkout** (paste-ready)
    - Functions (named params; all new ones `DEFAULT NULL`):
      - `marketplace_checkout(p_user_id uuid, p_order_type text, p_delivery_address text, p_payment_method text = 'cash', p_notes text, p_idempotency_key text, p_delivery_fee float8, p_delivery_distance_km float8, p_delivery_lat float8, p_delivery_lng float8, p_delivery_street text, p_delivery_area text) -> jsonb`
      - `marketplace_checkout_single_product(p_user_id uuid, p_product_id uuid, p_order_type text, p_quantity int = 1, p_delivery_address text, p_payment_method text = 'cash', p_notes text, p_idempotency_key text, p_delivery_fee float8, p_delivery_distance_km float8, p_delivery_lat float8, p_delivery_lng float8, p_delivery_street text, p_delivery_area text) -> jsonb`
    - `p_delivery_fee` and `p_delivery_distance_km` are accepted and ignored. Send `p_delivery_lat` and `p_delivery_lng` as a pair. A NULL or 0 on either half, or a store with no coordinates, leaves the order unpriced: `delivery_fee` 0, `delivery_distance_km` null.
    - **Address.** Street and area are trimmed, and a blank becomes NULL. If either is present, `delivery_address = street + ', ' + area` (the parts present). Otherwise `delivery_address = p_delivery_address`. The "address required" check for delivery orders tests the combined text. Limits: street 200 characters, area 100.
    - **Returns** the same envelope as before. `data` has id, order_number, status, store_id, total_price (goods only), **delivery_fee**, **delivery_distance_km**, **amount_due** (these three are the server's figures, so show them on the confirmation because they can differ from the screen), delivery_address, delivery_street, delivery_area, item_count.
    - **New error codes:**
      - `invalid_delivery_location` (status error): lat outside -90..90, lng outside -180..180, NaN or Infinity
      - `delivery_address_too_long` (status error)
    - Existing codes are unchanged: unauthorized, delivery_address_required, product_removed_from_cart, store_closed, store_unavailable, mixed_store_cart, out_of_stock, price_changed, empty_cart, product_missing, checkout_internal_failure.
    - **Unmigrated database:** a call carrying any of the four new names gets **PGRST202** before anything runs. Treat it like today's `_isMissingFunctionSignature` (PGRST202 / PGRST203 / 42883) and retry with the 0912 set: client-priced `p_delivery_fee` and `p_delivery_distance_km`, and the combined `p_delivery_address`. The retry queue payload should carry the four new values, so a replay sends what the first attempt sent.
    - New columns: `orders.delivery_street text` (1-200 characters, not blank) and `orders.delivery_area text` (1-100 characters, not blank), both nullable. A direct PostgREST write to them before the migration returns PGRST204.
  - **Client contract B: opening hours** (paste-ready)
    - Column `stores.opening_hours jsonb`, nullable. Owners write it through the existing direct update (`StoreRepository.updateStore`; policy `stores_update_owner`, init:497-498, no column list; `_serverOwnedColumns` does not strip it). Inserts go through `stores_insert_owner`. No RPC is involved.
    - Value, version 1: `{"v":1,"tz":"Africa/Cairo","days":{"sat":[["09:00","23:00"]],"sun":[["09:00","13:00"],["17:00","02:00"]],"mon":[["00:00","24:00"]],"tue":[],"wed":[],"thu":[],"fri":[]}}`
    - Rules:
      - exactly the keys v, tz and days
      - `v` = 1
      - `tz` = "Africa/Cairo" (version 1 is Cairo-only)
      - all seven day keys: sat sun mon tue wed thu fri
      - 0-6 ranges per day
      - each range is `[open, close]` as "HH:MM", and close may be "24:00"
      - open must differ from close
      - close earlier than open means the range runs past midnight into the next day
      - all day is `["00:00","24:00"]`
      - ranges are sorted by open time and do not overlap, and only the last range of a day may run past midnight
    - Meaning:
      - NULL: no structured hours; never claim open or closed, and show `working_hours`
      - `[]`: closed that day
      - **Open at Cairo weekday D, minute M:** any of the following holds
        - a range of D has open <= M < close ("24:00" = 1440)
        - an overnight range of D has M >= open
        - the previous day's last range is overnight and M < its close
    - Errors:
      - malformed value: SQLSTATE **23514** (constraint `stores_opening_hours_valid`), so validate on the client first
      - column not yet added: **PGRST204**; retry the update without `opening_hours`
  - **Client contract C: shopper-cancel notification** (paste-ready)
    - Call `marketplace_create_notification` as today: `p_notification_id uuid, p_user_id uuid, p_title, p_body, p_type, p_data jsonb`.
    - `p_type` = `'orderCancelled'`; it is matched lowercased.
    - `p_user_id` = the store owner's id.
    - `p_data` must contain `order_id` (or `orderId`). Commerce's `order_number`, `store_id` and `status: 'cancelled'` are stored but not checked.
    - Send it **after** the cancel is written: the order must already be status cancelled, and the caller must be its shopper.
    - Commerce's id `'<orderId>_cancelled_by_shopper'` is safe. `_normalizeNotificationId` (notification_repository.dart:508-517) turns it into a v5 UUID, so a replay updates the same row.
    - **Refused** (not the shopper, not cancelled, wrong recipient, store owner id not a UUID): **42501** `order_cancel_notification_forbidden`.
    - **Not yet applied:** **42501** `cross_user_notification_forbidden`, from the ELSE arm, not PGRST202. `_isMissingNotificationRpc` does not match it, so nothing is inserted. Treat either 42501 as "store not notified", and never block the cancel on it.
    - If the shopper owns the store, the call is a self-notification and needs no arm.
- **Fixed:** none (feature work). Rule 11: this lane has no dead files (map §Dead code), so nothing was deleted.
- **Planned:**
  - **Proposed, needs CTO approval:** refuse a delivery checkout that carries no shopper coordinates when the store has coordinates. Today, and after this migration, leaving the coordinates out records a free delivery, and the coordinates still come from the device.
  - **Proposed, needs CTO approval:** round the server fee (for example to 0.5 or 1 EGP), on both sides together. It is unrounded today to match the client exactly.
  - **Proposed, needs CTO approval:** store the shopper coordinates on the order, for auditing the fee and for the courier hook (M-16).
- **Needs from the lead:**
  - `bash tool/check_team_ownership.sh` currently exits 1 on `UNOWNED: lib/Models/comment_model.dart`, `lib/Models/like_model.dart` and `lib/Models/top_rank.dart`. The list grew during this task. Git shows the first two as deleted, and `docs/engineering/OWNERS` as modified, by another team's in-flight change, not this one. That global owners FAIL is the gate's only FAIL on my files.
  - `20260916_live_ranking_trigger.sql` is also in the backend lane, untracked, and was not written in this task. It only reads `public.stores` (:309, :444), so it does not collide with these three.
  - No strings, tokens or routes. OWNERS needs no entry for these files: `supabase/` maps to backend.
- **Needs from other teams:**
  - **commerce:**
    - `order_repository.dart` `checkoutCart` / `checkoutSingleProduct`: send the four new params, fall back on PGRST202/203/42883 as described in contract A, and show `data.delivery_fee` / `amount_due` after placing.
    - `checkout.dart`: split the address field into street and area.
    - Buy now prices the screen from the **product** row's coordinates only (`direct_checkout_provider.dart:25-26`), while the server uses the store row first, so the displayed fee can differ.
    - Likely bug: `OrderRepository.createOrder` (:74-87) inserts `latitude` / `longitude` into `orders`, which has no such columns (init:172-185), so every call probably returns PGRST204. Callers: `providers/order_cart_provider.dart:36` (commerce) and `helpers/change_notifiiers.dart:147` (platform). `updateOrderDelivery` (:507) writes the same columns and has no callers.
    - Call `sendOrderCancelledByShopperNotification` after the cancel succeeds.
  - **storefront:** `lib/Models/store.dart` `toMap` / `fromMap` must carry `opening_hours` (a map, or null) so the merchant form and the readers see it.
  - **merchant:** a weekly hours editor that writes schema v1 and validates it before saving, with a PGRST204 retry without the key.
  - **discovery + storefront:** "Open now" and "Open · closes …" / "Closed · opens …" in Cairo time, per contract B; NULL keeps `working_hours` verbatim.
  - **messaging:** add `NotificationType.orderCancelled`, the sender, and the copy (commerce's list, reports/commerce.md 2026-09-15).
- **Needs from the CTO:** apply in this order, after migrations 1-8 in STATUS §1.2. Stop and tell the lead if an opening guard aborts; nothing is changed when one does.
  9. **`20260916_notify_store_on_shopper_cancel.sql`**
     - **Prerequisite:** migration 3 (`20260914_fix_notification_rpc_types.sql`), and nothing else. The guard stops with "20260914_fix_notification_rpc_types.sql is not applied" if 3 is missing, and applying 3 afterwards would remove the new arm. Safe before the client release: nothing sends the type yet.
     - **Unblocks:** a shopper's cancel creates an in-app notification row for the store.
     - **Until applied:** the call is refused with 42501, and the store sees the status change only through its order list.
  10. **`20260916_store_opening_hours.sql`**
     - **Prerequisite:** none of 1-8; it can go in at any time.
     - **Unblocks:** the merchant hours editor, and "Open now" on Near me and the store pages.
     - **Until applied:** writes of `opening_hours` get PGRST204, and every store shows `working_hours` as today.
  11. **`20260916_checkout_server_fee_and_address.sql`**
     - **Prerequisite:** none of 1-8, but apply it only **after the commerce release that sends `p_delivery_lat` / `p_delivery_lng` is live**.
     - **If applied before that release:** the deployed app still resolves (its parameter names all exist) but sends no coordinates, so every delivery order is recorded unpriced (fee 0, distance null) until the release ships.
     - **Unblocks:** server-priced fees, and the street/area columns.
     - **Until applied:** the new client gets PGRST202 and falls back to today's client-priced fee and single address.
  - **Read-only checks** are at the bottom of each file. The key ones:
    - A: `select proname, pronargs from pg_proc where proname in ('marketplace_checkout','marketplace_checkout_single_product');` → exactly 2 rows (12 and 14 args), which proves there is no overload. Also `select public.marketplace_delivery_distance_km(30.0444, 31.2357, 30.0626, 31.2197);` → about 2.54301817533977 (fee 12.7150908766988 EGP), matching the client formula run in Node.
    - B: the validator on the good and bad literals in the file (→ true / false / false).
    - C: `select count(*) from pg_proc where proname = 'marketplace_create_notification';` → 1, and `position('ordercancelled' in prosrc) > 0`.
- **Files touched:**
  - `supabase/migrations/20260916_checkout_server_fee_and_address.sql` (new)
  - `supabase/migrations/20260916_store_opening_hours.sql` (new)
  - `supabase/migrations/20260916_notify_store_on_shopper_cancel.sql` (new)
  - `docs/engineering/teams/backend.md`
  - `docs/engineering/reports/backend.md`
  - No Dart. Deleted: none.
- **Verified:**
  - `node %TEMP%\plpgparser\check.mjs` (`@libpg-query/parser`, function bodies included; the broken-body control was rejected):
    - `PASS 20260916_checkout_server_fee_and_address.sql — SQL, 23 statements`; plpgsql bodies parsed; DO blocks 1-3 parsed
    - `PASS 20260916_store_opening_hours.sql — SQL, 10 statements`; bodies parsed; DO blocks 1-2 parsed
    - `PASS 20260916_notify_store_on_shopper_cancel.sql — SQL, 7 statements`; bodies parsed; DO blocks 1-2 parsed
    - `ALL PARSED (SQL + PL/pgSQL)`
  - `bash tool/team_verify.sh --team backend` on the three migrations plus `docs/engineering/teams/backend.md`:
    - `ok every file is backend's`; `ok no Dart files`; `ok invisible characters: 4/4 files add none`; `ok strings: 0 uses checked against 1552 AppLocalizations members, 0 missing`
    - `ok l10n: keys en 1564 -> 1568, ar 1608 -> 1612 …`: another team's in-flight change, not this task
    - `FAIL UNOWNED: lib/Models/comment_model.dart`, `FAIL UNOWNED: lib/Models/like_model.dart`, and on the last re-run `FAIL UNOWNED: lib/Models/top_rank.dart`: another team's deletions, see Needs from the lead
    - After two header notes (CHECK added while every row is NULL; a version 2 must drop the constraint before changing the validator's signature), `20260916_store_opening_hours.sql` was re-parsed (`PASS — SQL, 10 statements`, bodies and both DO blocks parsed) and re-gated (`ok invisible characters: 1/1 files add none`)
  - With only the first two migrations, before the lead added migration C and before those parallel changes, the gate was a clean `PASS` (`ok 471 total`).
  - `check_team_ownership.sh backend` lists all three new files.
  - Diffing the notification function body against `20260914_fix_notification_rpc_types.sql` shows only the added `ordercancelled` block (lines 178-220). No other migration defines that function (grep: only the 0321 and 0914 files).
  - The fee reference values come from the client's formula run in Node.
- **Not verified:**
  - No SQL was executed.
  - Postgres `sin`/`cos`/`atan2` and Dart's can differ in the last binary digit of a result, so the server fee can differ from the displayed one only below a millionth of a piastre.
  - The opening-hours validator's accept and reject cases were reasoned, not run.
  - That a CHECK needs EXECUTE for the writing role (why PUBLIC keeps it) rests on Postgres semantics, not a probe.
  - No signed-in checkout or cancel was made.

## 2026-09-17 — Derived counters guarded against client writes; storage uploads scoped to the caller's own folders (SQL only)
- **Built:** none (security fix pass)
- **Fixed:** two holes from STATUS §3. Both migrations are written and parsed, **not applied**.
  1. **A post author could set `likes_count`, and more like it.** Write policies with no column list let a client PATCH counters that triggers derive. `supabase/migrations/20260917_guard_derived_counts.sql` adds a BEFORE INSERT OR UPDATE row trigger on three tables. It never raises: when the caller's role is `anon` or `authenticated`, the guarded columns are forced to empty on insert and kept at their old values on update.
     - **How a trusted write is told apart:** by `current_user`. PostgREST and the Storage API run every client request as `anon`/`authenticated`. Every legitimate writer runs inside a SECURITY DEFINER function owned by postgres, and `current_user` there is the owner, for the triggers its statements fire too. The guards are SECURITY INVOKER so they see that role. `service_role`, cron and the SQL editor pass.
     - **Rejected:** `pg_trigger_depth() > 1`, because it trusts every nested trigger and adds nothing (a sync function without SECURITY DEFINER is already refused by RLS). Also rejected: a transaction-local flag, which would mean restating every writer.
     - The opening check aborts unless `sync_post_likes_count`, `sync_review_helpful_count` and `update_store_stats` are SECURITY DEFINER and not owned by a client role. Their earlier `ALTER OWNER` ran in a handler that only raised a NOTICE, so this is checked rather than assumed.
     - **Live ranking unaffected:** `reviews_live_ranking_update` reads transition tables after the BEFORE triggers ran. A client PATCH of `likes_count` leaves old = new, so nothing is rescored. `sync_review_helpful_count` passes the guard, so a Helpful vote still rescores.
     - **Trigger order:** `reviews_guard_derived_columns` sorts before `reviews_reject_self` and `reviews_set_verified`, so `reviews_set_verified` still recomputes `is_verified` when a PATCH names `store_id`/`user_id`. A block after the triggers reports any BEFORE ROW trigger that sorts ahead of the guard.
     - **Repair (section 3):** runs as postgres and touches only rows that differ. It sets `posts.likes_count` = likes, `reviews.likes_count` = Helpful reactions, and `stores.rating/review_count` with `update_store_stats`'s own expressions. It clears `is_verified = true` only where no delivered order exists; it never grants a badge.
  2. **A signed-in user could create files in another store's folder.** `supabase/migrations/20260917_scope_store_folders.sql` drops `Authenticated Upload` (init:666) and `Allow authenticated users to upload posts` (20260317_create_posts_bucket.sql:11) by name, and adds four INSERT policies `TO authenticated`: `profile_images_insert_own`, `store_images_insert_store_owner`, `post_media_insert_store_owner` and `product_images_insert_store_owner`. `review-images` and any other bucket get no client INSERT. A closing assertion aborts the whole file if any other INSERT/ALL policy would keep uploads open. The 0914 UPDATE/DELETE policies are untouched.

  **Every derived counter, and how it is written:**
  | column | derived by | client could write it via | 0917 |
  |---|---|---|---|
  | `posts.likes_count` | `sync_post_likes_count` (likes trigger, definer) | `posts_update_author_or_store_owner`; on INSERT, `ShoppingFeedModel.toMap` sends it | **guarded** |
  | `reviews.likes_count` | `sync_review_helpful_count` (review_reactions trigger, definer) | `reviews_update_own` (init:546); worth up to +0.30 of the score | **guarded** |
  | `reviews.is_verified` | `reviews_set_verified` (BEFORE INSERT OR UPDATE OF store_id, user_id) | a PATCH of `is_verified` alone skips that trigger | **guarded** |
  | `stores.rating`, `review_count` | `update_store_stats` (reviews trigger, definer) | `stores_update_owner` (no column list). `updateStoreRating` has no caller; `updateStore` strips them | **guarded** |
  | `stores.ranking_score` | nothing (legacy; boards read `top_ranks`) | `stores_update_owner` | **guarded** |
  | `orders.status` | `marketplace_set_order_status`, checkout RPCs, `pos_submit_order` | `orders_user_access` FOR ALL, no WITH CHECK. **Live direct writer:** the café till (`wall_display.dart`, `table_management_grid.dart` → `CoffeeShopService.updateOrderStatus` → `OrderRepository.updateOrderStatus`) | not guarded (would break the till) |
  | `orders.total_price`, `items`, `delivery_fee`, `delivery_distance_km` | checkout RPCs, `pos_submit_order` | same policy. The only client writer is `CoffeeShopService.createOrder`'s fallback when `pos_submit_order` is missing (it no longer is); plus INSERT via `OrderRepository.createOrder` | not guarded: money path, CTO decision below |
  | `table_orders.total_price` | `pos_submit_order` | café mirror `_upsertTableOrder` (guest-scoped since 0914) | not guarded; not read for money |
  | `reviews.metadata.sentiment.score` | the device (lexicon) | `reviews_update_own` | not guardable server-side; weight 0.0 |
  | `cart_items.price` | client | `cart_items_own` | harmless: both checkouts recheck it (`price_changed`) |
  | `top_ranks.*` | definer ranking writers | none since 20260914_restrict_ranking_writes | already closed |
  | `posts.comments_count` / `shares_count` / `views_count` | — | — | the columns do not exist |

  **Upload paths, by bucket (none breaks):**
  | bucket | path the app writes | writer | new INSERT rule |
  |---|---|---|---|
  | profile-images | `<uid>/<ms>.jpg` | `SupabaseStorageService.uploadProfileImage` ← `FirestoreService.updateUserProfile` ← `user_profile_form.dart`, `edit_profile_screen.dart` | first folder = your uid |
  | store-images | `stores/<storeId>/store_image.<ext>`, upsert | `add_business_from.dart` `_uploadMedia`; the store row is saved first (`saveStoreDraft`, then `_buildStoreImageObjectPath(saveResult.store.id)`) | `stores/<a store you own>/` |
  | post-media | `<storeId>/<uuid>/<ms>_<name>` | `post_from.dart` `_handlePost` | `<a store you own>/` |
  | product-images | `<ms>_<name>` at the **bucket root** | `Froms/product.dart`, `edit_product_fileds.dart` (no `objectPath`; both require the caller's store) | `<a store you own>/`, **or** a root file name if the caller owns any store |
  | review-images | none reachable | `uploadReviewImage` has no caller | no client INSERT |

  Not Supabase: `web_image_uploader.dart`, `cdn_integration_service.dart`, `video_cache_service.dart` and `video_prefetch_service.dart` import the real `package:firebase_storage`. `lib/compat/firebase_storage_adapter.dart` (bucket `media`) has no importer.
- **Planned:**
  - `risk` The product-images root leg: any store owner can still add a file at that bucket's root. Drop the leg once merchant uploads under a store folder (below).
  - `proposed — needs CTO approval` Guard `orders.total_price`, `items`, `delivery_fee` and `delivery_distance_km` on UPDATE for client roles, the same way. No live client path writes them now that pos calls `pos_submit_order`.
  - `proposed — needs CTO approval` Guard `orders.status` for the shopper, allowing only `cancelled` up to the ladder's limit. This closes baseline item 6 (a self-set `delivered` makes the next review verified). It first needs the till to write status through `marketplace_set_order_status`, or through a till-specific RPC for café statuses outside the ladder.
  - `risk` Baseline item 13 (`users.role` self-set) is still open.
- **Needs from the lead:**
  - STATUS §3: move "A post author can set `likes_count`; a signed-in user can create files in another store's folder" to "fix written, awaiting migrations 13-14".
  - Keep "Product images upload without a store folder" open for merchant.
  - No strings, tokens, routes or OWNERS entries (`supabase/` is backend's).
- **Needs from other teams:**
  - **merchant** → `lib/Widgets/Froms/product.dart` (`uploadToSupabaseStorage` for `product-images`) and `lib/Widgets/Froms/edit_product_fileds.dart` → pass `objectPath: '<storeId>/<uuid>_<fileName>'`, keeping upsert off and using a new name per upload. `product_review_images_update_uploader` is uploader-only, so re-using one path would need an UPDATE rule. `edit_product_fileds.dart` also needs the store id at upload time. When this ships, tell backend to drop the root leg.
  - **pos** → `CoffeeShopService.updateOrderStatus` writes `orders.status` directly. It is the one live client writer blocking an `orders.status` guard. For the proposal above: which café statuses does the till need beyond the ladder?
  - **feed** → none. The composer's `likes_count` on insert is coerced silently.
  - **storefront / merchant** → none. `updateStore` already strips `rating`, `review_count` and `ranking_score`.
- **Needs from the CTO:** apply in this order, after migrations 1-12 (all applied 2026-09-15). The two files are independent of each other. Stop and tell the lead if an opening check or the closing assertion aborts: each file is one transaction, so nothing changes when one does.
  13. **`20260917_guard_derived_counts.sql`**
     - **Prerequisites:** `20260907_wire_post_likes`, `20260910_wire_review_helpful`, `20260317_fix_top_ranks_and_rls` (update_store_stats). All are applied. Safe before any client release: no app path writes these columns on purpose.
     - **Unblocks:** a post's like count, a review's Helpful count (and its ranking boost), the verified badge and a store's star rating can no longer be set by the author or owner. Values already spoofed are repaired once.
     - **Until applied:** all of the above stay client-writable. The cron job and live ranking still recompute `top_ranks` from `reviews.likes_count` as stored, so a spoofed count keeps counting.
  14. **`20260917_scope_store_folders.sql`**
     - **Prerequisites:** `20260914_scope_storage_objects` (applied; checked). `stores_select_all` must still exist (checked).
     - **Unblocks:** a signed-in user can upload only to their own profile folder, their own store's store-images and post-media folders, and product-images (own store folder, or the root if they own a store). review-images and unknown buckets are closed to clients.
     - **Until applied:** any signed-in user can create files anywhere (not overwrite or delete; 0914 closed those).
     - **If a NOTICE lists extra buckets:** they lose client uploads. Tell the lead which, before anyone relies on them.
  - **Before applying 13 (optional):** run the three "counts agree" queries at the bottom of the file to see how many rows the repair will change.
  - **After applying:** the read-only checks at the bottom of each file:
    - 13: three guard triggers enabled; guards `prosecdef` false, writers true with owner postgres; reviews BEFORE ROW order guard, reject_self, set_verified; three mismatch counts = 0.
    - 14: exactly four INSERT policies on `storage.objects`; the two wide ones gone; the eight 0914 UPDATE/DELETE policies present.
  - **Then test, signed in:**
    - As a post author, PATCH `likes_count` and see it unchanged.
    - As a review author, PATCH `likes_count` + `is_verified` and see both unchanged, with `top_ranks.updated_at` not moving.
    - As an owner, PATCH `stores.rating` and see it unchanged, while a description edit still saves.
    - Like a post and mark a review Helpful from another account: both counts move, and `top_ranks` updates within seconds.
    - Change a store photo, publish a post with a photo, add and edit a product photo, change a profile photo, and open a new store with a photo: all save.
    - Upload to another store's post-media or store-images folder, another uid's profile folder, or (as a shopper with no store) product-images: each is refused with 403.
  - **Decision:** the two `orders` proposals under Planned.
- **Files touched:**
  - `supabase/migrations/20260917_guard_derived_counts.sql` (new)
  - `supabase/migrations/20260917_scope_store_folders.sql` (new)
  - `docs/engineering/teams/backend.md`
  - `docs/engineering/reports/backend.md`
  - No Dart. Deleted: none (this lane has no dead files).
- **Verified:**
  - `node %TEMP%\plpgparser\check.mjs` (`@libpg-query/parser`, function bodies included; the broken-body control was rejected), re-run after the last header edit:
    - `PASS 20260917_guard_derived_counts.sql — SQL, 21 statements`; plpgsql function bodies parsed; DO blocks 1-2 parsed
    - `PASS 20260917_scope_store_folders.sql — SQL, 14 statements`; DO blocks 1-2 parsed
    - `ALL PARSED (SQL + PL/pgSQL)`
  - `bash tool/team_verify.sh --team backend` on both migrations, `teams/backend.md` and `reports/backend.md` (final run): `ok every file is backend's`; `ok no Dart files`; `ok invisible characters: 4/4 files add none`; `ok strings: 0 uses checked against 1605 AppLocalizations members, 0 missing`; `ok l10n: app_localizations.dart unchanged from HEAD`; `ok 468 total`; `PASS`.
  - Upload paths were read from the writers named in the table. The bucket-root product path came from `_cachedFileName` (the uploader's `<ms>_<name>`) with no `objectPath`.
  - **Two facts checked because the new policies depend on them:**
    - **Profile folder = auth uid.** Both callers pass `currentUserIdProvider` (`supabase_auth_providers.dart`: `supabaseUserStreamProvider.value?.id`). `user_profile_form.dart` falls back to `Supabase.instance.client.auth.currentUser?.id`.
    - **Product file names never contain `/`.** `_cachedFileName` is `'<ms>_' + PlatformFile.name` (`MediaUploader._pickAndCacheFile`), and FilePicker gives a bare name. Images pass `uploadName = uploadFileNameFor(fileName, format)` (`image_resize_rules.dart`, mobile crop and web resize alike), which only swaps the extension. So `strpos(name, '/') = 0` holds for today's product uploads. Store row before photo: `add_business_from.dart` saves at `saveResult`, then builds the path. Firebase imports were resolved by path.
  - Derived columns were cross-checked against every `CREATE TRIGGER` in `supabase/migrations/`. BEFORE ROW triggers on reviews: `reviews_reject_self` and `reviews_set_verified` only; posts and stores have none.
  - Dart writers of the guarded columns: `updateStoreRating` has no caller; `updateStore` strips all three; `addReview` omits `is_verified`/`likes_count`; `updatePostCaption` sends only `content`.
- **Not verified:**
  - No SQL was executed.
  - These rest on Postgres and Supabase semantics, not a probe: that `current_user` inside SECURITY INVOKER triggers fired under a SECURITY DEFINER function is the definer; that PostgREST and the Storage API run requests as `authenticated`; that a Storage upsert needs both INSERT and UPDATE policies; that `storage.foldername` of a root object yields NULL at `[1]`. The root leg uses `strpos(name, '/') = 0` so it does not depend on the last one.
  - That the live `update_store_stats` is still owned by postgres. The opening check aborts if it is owned by a client role or is not SECURITY DEFINER.
  - No signed-in upload or PATCH was made.

## 2026-09-17 — Wave B SQL (A): checkout fee rounded to whole pounds, delivery refused without a location, server-side "open now"

Filed by the team lead (the agent was briefed not to touch the map or report).

- **Built:**
  - `supabase/migrations/20260918_checkout_rounding_location.sql`: both checkouts keep 0916's signatures (CREATE OR REPLACE, no new overload). `marketplace_delivery_fee_egp` rounds to the nearest 1 EGP (halves up; distance unrounded). New refusal `delivery_location_required` before any write, when the order is a delivery, the store is locatable (COALESCE(store, product) lat/lng non-null, non-zero, in range) and the shopper point is missing or 0. New `orders.delivery_lat/delivery_lng` with range and pair constraints; response data adds both. Helper `marketplace_delivery_point_is_locatable` (EXECUTE closed). Opening checks stop the file unchanged; read-only checks 1-7 at the bottom.
  - `supabase/migrations/20260918_store_open_now.sql`: `store_is_open_now(jsonb, timestamptz = now())` and computed column `is_open_now(stores)`, STABLE, invoker, granted to anon and authenticated. Cairo time, the three 0916 rules. Ends with a runnable 33-assertion SELECT (overnight, 24:00, closed days, April/October 2026 DST, NULL/invalid input).
- **Fixed:** known issue 20 (fee-0 delivery orders without a shopper point), once applied.
- **Client contracts:**
  - Checkout: Dart fee `(distanceKm * 5.0).roundToDouble()`; handle `delivery_location_required`; show `data.delivery_fee` / `data.amount_due` from the response. Before applying nothing breaks.
  - Open now: `select('*, is_open_now')`, filter `.eq('is_open_now', true)`; NULL = unknown hours, never "closed". Before applying, naming the column fails with **42703** (plus PGRST200/PGRST204 defensively), which is not in the app's existing fallback codes.
- **Needs from the CTO:** apply 16 (checkout) after the commerce release handling the new code or after enabling the web Geocoding API (otherwise web shoppers with a typed address are refused); 17 (open now) any time, then check all 33 rows pass.
- **Verified:** libpg-query parse (22 and 13 statements, PL/pgSQL bodies too); diff against 0916 shows only the intended additions; test expectations computed separately in Node; gate PASS.
- **Not verified:** nothing ran in Postgres; the 42703 code is from PostgREST knowledge, not a probe.

## 2026-09-17 — Wave B SQL (B): Hotels & Travel rename, invented descriptions cleared, order status set only by the server

Filed by the team lead.

- **Built:**
  - `supabase/migrations/20260918_hotels_travel_and_descriptions.sql`: renames whole entries 'Hoteles & Travel' -> 'Hotels & Travel' (trimmed, case-insensitive) in comma lists (`stores.category`, `top_ranks.store_category`, other entries byte for byte) and single-value columns (products and both mirrors, posts, top_ranks.category, ranking_snapshots, leaderboards). On the two unique keys (top_ranks, ranking_snapshots) an existing correct row wins and the old one is deleted. Runs under `pg_advisory_xact_lock(hashtext('public.top_ranks'))` and re-ranks only `hotels & travel`. Clears `stores.description` only where it equals 'Store located in ' || city, or exactly 'Store located in'; near-misses are counted in a NOTICE. Closing check aborts if the old spelling survives.
  - `supabase/migrations/20260918_order_status_server_only.sql`: `pos_set_order_status(uuid, text) -> jsonb` (SECURITY DEFINER, owner postgres, authenticated only; store owner of a café/table order; also writes table_orders.status) and trigger `orders_guard_status` (invoker) that keeps OLD.status for anon/authenticated writers instead of raising. Opening check requires the four existing status writers to be SECURITY DEFINER owned by postgres.
- **Fixed (once applied):** shoppers PATCHing their own order to `delivered` to get a verified review (issue 6, update path); misspelled category data; invented descriptions.
- **Planned / proposed, needs CTO:** also force `pending` on client INSERTs into orders (the verified-review hole stays open through inserts); money columns still open to PATCH; `marketplace_set_order_status` search_path lacks pg_temp.
- **Client contract (pos):** `rpc('pos_set_order_status', {p_order_id, p_status})` -> {success, status, data{id, order_number, store_id, table_id, status, previous_status, updated_at}, warnings[], error{code, message, action}}. Fall back to the direct write only on PGRST202/PGRST203/42883; never on success:false.
- **Needs from the CTO:** apply the rename with the app release that spells 'Hotels & Travel' (independent of other files). Apply the status guard LAST, only after the pos release is live: applied early, every till status tap silently does nothing (204, old status kept, tables freed while orders stay open, café revenue missing from analytics).
- **Verified:** libpg-query parse (20 and 16 statements, DO blocks and bodies as PL/pgSQL); gate PASS.
- **Not verified:** nothing executed; live owners of the status writers (the opening check stops the file if wrong); the pg_temp helper in the dashboard session; live row counts.

## 2026-09-17 — Client-created orders always start as pending (INSERT guard)
- **Built:** `supabase/migrations/20260918_order_insert_pending.sql`. Invoker trigger function `guard_orders_insert_status()` + BEFORE INSERT row trigger `orders_guard_insert_status` on `public.orders`. For anon/authenticated only: `NEW.status := COALESCE(<stored status of a row with NEW.id the caller can see>, 'pending')`. It never raises. Server writers (SECURITY DEFINER, owner postgres) are untouched. Opening checks: the orders columns; a NOTICE if `status` is not `NOT NULL DEFAULT 'pending'`; the three order inserters `marketplace_checkout`, `marketplace_checkout_single_product` and `pos_submit_order` must exist, and every overload must be SECURITY DEFINER owned by postgres, or the file stops. A NOTICE lists any other function that inserts into orders with client rights, and any other BEFORE INSERT row trigger. Closing assertion: the function is invoker and the trigger is enabled. One transaction, safe to re-run, no NOTIFY (nothing PostgREST exposes changes).
- **Fixed (once applied):** the INSERT half of known issue 6. A shopper could POST their own `orders` row as `delivered`, which made their next review of that store `is_verified`. The UPDATE half is `20260918_order_status_server_only.sql`.
  - **Server inserters (all migrations checked):** both checkouts INSERT `'pending'`, then UPDATE to `'confirmed'` in the same call (0912, 0916, 0918_checkout_rounding_location). `pos_submit_order` INSERTs `'pending'` for a new order and never re-inserts an attached one (0915:751). The older 0318/0320 bodies were replaced by 0912. None inserts a non-pending status, and all run as postgres.
  - **Client insert paths in lib/:**
    - LIVE: none. Checkout goes through the RPCs.
    - DORMANT: `CoffeeShopService._createOrderDirect` upserts `orders` (onConflict id). It sends `'pending'` for a new order and the stored open status for another round. It runs only on PGRST202/203/42883 from `pos_submit_order`, which is applied.
    - DEAD: `OrderRepository.createOrder`. Its callers `createOrderProvider` (sends `'pending'`, no consumer) and `placeOrder` / `changeOrderStatus` in `change_notifiiers.dart` have no callers.
    - Coercing to pending changes nothing any path sends.
  - **Upsert trap handled:** a BEFORE INSERT trigger also fires on `INSERT ... ON CONFLICT DO UPDATE`, and `EXCLUDED` carries the value the trigger set. Forcing `'pending'` would have pushed pending into the update branch, so the dormant pos upsert would reset a `preparing` order whenever the 0918 status guard was absent. The trigger therefore keeps the stored status of a row the caller can see (it reads with the caller's rights). A row the caller cannot see gets `'pending'`, and that insert fails anyway (primary key, or RLS on the conflict update).
  - **NULL:** a missing `status` gets the default before the trigger runs. An explicit null is coerced to `'pending'` before NOT NULL is checked, so it now succeeds instead of failing with 23502.
- **Planned:** money columns (`total_price`, `delivery_fee`) are still client-settable on direct INSERT and UPDATE. That is the open CTO decision, and this file does not touch them.
- **Needs from the lead:** none
- **Needs from other teams:** none. Optional clean-up for commerce: `OrderRepository.createOrder`, `createOrderProvider` and `placeOrder` / `changeOrderStatus` are dead.
- **Needs from the CTO:** apply `supabase/migrations/20260918_order_insert_pending.sql`. It is **independent**: it needs no app release and can go before or after `20260918_order_status_server_only.sql`, which still waits for the pos release. The verified-review hole closes only when both are applied. Until this file is applied, a shopper can still insert an order with any status. Then run the read-only checks at the bottom of the file. Check 4 lists past non-pending orders that look client-inserted; nothing is repaired. Then run signed-in tests a–e: POST as `delivered` comes back pending; null or no status gives pending; an upsert onto an own confirmed order stays confirmed; checkout is still confirmed; a café second round keeps `preparing`. **Unblocks:** nothing. No release depends on it, and applying it early breaks nothing (unlike the status guard). **Existing damage:** reviews already stamped `is_verified` through a forged `delivered` order stay stamped. The one-time repair in `20260917_guard_derived_counts.sql` clears `is_verified` only where no `delivered` order exists, so it keeps those stamps while the forged order stands. Settle the rows from check 4 first (a CTO decision), then apply 0917 or re-run its repair.
- **Files touched:** `D:\Fanterlin's Projects\MyAgora\supabase\migrations\20260918_order_insert_pending.sql` (new), `D:\Fanterlin's Projects\MyAgora\docs\engineering\teams\backend.md` (§Schema today orders row, trap 7, trigger functions, migration history, known issue 6), `D:\Fanterlin's Projects\MyAgora\docs\engineering\reports\backend.md` (this entry)
- **Verified:** libpg-query `parse`: 8 statements OK. `parsePlPgSQL` OK (a deliberately broken control file failed). Gate `bash tool/team_verify.sh --team backend supabase/migrations/20260918_order_insert_pending.sql`: `ok every file is backend's` / `ok no Dart files` / `ok invisible characters: 1/1 files add none` / `ok strings: 0 uses checked against 1617 AppLocalizations members, 0 missing` / `ok l10n: app_localizations.dart unchanged from HEAD` / `ok 400 total` / `PASS`
- **Not verified:** nothing was executed against a database. Not checked: the live owners of the three inserters (the opening check stops the file if they are wrong), the live `status` default, whether past client-inserted non-pending orders exist, and the ON CONFLICT/EXCLUDED behaviour live (standard Postgres semantics; signed-in test c covers it).

## 2026-09-17 — Fix pass C: exact Search category facet counts (`search_product_category_counts`)
- **Built:** `supabase/migrations/20260918_search_product_category_counts.sql` (not applied). `public.search_product_category_counts(p_name_pattern text = null, p_city_pattern text = null, p_min_price double precision = null, p_max_price double precision = null) returns table (category text, product_count bigint)`. LANGUAGE sql, STABLE, SECURITY INVOKER, `search_path = public, pg_temp`, owner postgres. EXECUTE is revoked from PUBLIC and granted to anon and authenticated. It counts products per raw `products.category`, leaving out NULL or whitespace-only categories, ordered by count desc, then category (`COLLATE "C"`).
  - **Predicates checked against the grid** (`ProductRepository._searchFilters`, `_searchSelect`, `searchProductsPage`; `foldedMatchOrFilter` / `foldedMatchPattern` in `search_pattern.dart`; `foldedEqualsPattern` in `lib/Models/search_page.dart`): `product_type = 'DELIVERY'`; `is_active IS TRUE` (the column is nullable, and `eq.true` drops NULL too); `(name ~* P OR description ~* P)` as one group, the same as the grid's `or=(name.imatch."P",description.imatch."P")`; the city through `EXISTS (store with s.id = p.store_id AND s.city ~* C)`, the same as `stores!inner(city)` plus `stores.city=imatch.C`, which is only added when a city pattern exists; `price >= MIN` / `<= MAX`. An empty string counts as no filter.
  - **No store-active rule, on purpose.** With no city the grid never reads `stores`, so products of inactive stores are in the results and are counted here too. The only Dart pass after a page (`enrichDiscoveryProducts`, location 'All') re-checks `product_type`, which the server already fixed.
  - **Discovery's proposal, corrected:** the price params are `double precision` (the `products.price` type), not numeric. `pg_temp` is on the search_path. The city is an EXISTS rather than a LEFT JOIN, so no later edit turns it into an inner join that requires a store row when no city is given. PUBLIC EXECUTE is revoked; without that the grant is a no-op. Argument names are unchanged, so the client call is the same.
  - **Rights:** invoker, so RLS applies. `products_select_all` and `stores_select_all` (`USING (true)`) mean anon counts every row the grid can read. The opening checks abort if either policy is missing or changed.
  - **Regex:** an invalid pattern raises SQLSTATE 2201B (HTTP 400) and is deliberately not caught, because an empty result would blank the rail as if nothing matched. `foldedMatchPattern` only emits literals, `.`, bracket classes and `[[:space:]]+`, so the app cannot produce an invalid one. A pattern that reaches no candidate row may not raise. This opens nothing beyond `imatch` today, and `statement_timeout` bounds a slow pattern.
  - **File shape:** BEGIN; opening checks (10 columns; `products.store_id` and `stores.id` of the same type, else abort; NOTICE if there is no products -> stores FK; the two SELECT policies); a `pg_proc` loop that drops every overload; CREATE; owner, revoke, grant, comment; closing assertion (exactly one overload, invoker, STABLE); COMMIT; `NOTIFY pgrst, 'reload schema'`. Six commented read-only checks follow: grants; a call as anon inside a rolled-back transaction; one category against a plain count; RPC total + blank-category rows = all matches; a city filter against a plain inner join; price bounds with a name pattern.
- **Fixed:** none in code. Once discovery switches to it, this fixes the rail showing a sampled category list (STATUS §3).
- **Planned:** none.
- **Needs from the lead:** none
- **Needs from other teams:**
  - **discovery** → `lib/ui/pages/product discovery/search_providers.dart` `searchCategoryFacetsProvider`. Client contract:
    ```dart
    rpc('search_product_category_counts', params: {
      'p_name_pattern': foldedMatchPattern(query),   // null = any
      'p_city_pattern': location == 'All' ? null : foldedEqualsPattern(location),
      'p_min_price': minPrice,                        // double?, null = no bound
      'p_max_price': maxPrice,
    })
    // -> [{"category": "<raw>", "product_count": <int>}, ...]
    ```
    Pass the patterns exactly as the grid builds them (null when the helper returns null), and on the Stores half pass null prices, as the facets do now. Tapping a facet sends `category` exactly as returned (raw). Before the migration is applied, the call fails with **PGRST202** (or **42883**). Keep the 200-row sample and `searchCategoriesSampledNote` as the fallback on those codes and on any other error. The sum of `product_count` is not the grid's total, because blank-category products are left out. PostgREST's max-rows (1000) caps the number of category rows. The server sorts in byte order, so the client may keep its own sort.
- **Needs from the CTO:** apply `supabase/migrations/20260918_search_product_category_counts.sql`. **Apply order:** independent of every other unapplied file (0917, 0918), and it needs no app release: it adds one function and changes nothing else. Afterwards, run the six read-only checks at the bottom of the file; each states the equality to expect. If an opening check aborts (for example a changed SELECT policy), nothing has been written, because the file is one transaction, and it can be re-run once the cause is confirmed. **Unblocks:** discovery's exact category facets. **While unapplied:** the rail keeps its 200-row sample with the "first 200 matching products" note. Nothing breaks.
- **Files touched:** `D:\Fanterlin's Projects\MyAgora\supabase\migrations\20260918_search_product_category_counts.sql` (new), `D:\Fanterlin's Projects\MyAgora\docs\engineering\teams\backend.md` (§RPCs today row, §Migration history entry), `D:\Fanterlin's Projects\MyAgora\docs\engineering\reports\backend.md` (this entry)
- **Verified:**
  - libpg-query (`%TEMP%\plpgparser\check.mjs`, `@libpg-query/parser`): `PASS 20260918_search_product_category_counts.sql — SQL, 11 statements`, and DO blocks 1–3 parsed as PL/pgSQL (the broken-body control was rejected). The SQL function body parsed on its own, with the params substituted (1 statement). The commented read-only checks parsed, uncommented (9 statements).
  - Gate `bash tool/team_verify.sh --team backend supabase/migrations/20260918_search_product_category_counts.sql`: `ok every file is backend's` / `ok no Dart files` / `ok invisible characters: 1/1 files add none` / `ok strings: 0 uses checked against 1620 AppLocalizations members, 0 missing` / `ok l10n: keys en 1637 -> 1640, ar 1681 -> 1684; Arabic characters 32554 -> 32633 (+79); parity en-only 11 -> 11, ar-only 55 -> 55` (the lead's uncommitted strings from other batches, not this team's; re-run after the ORDER BY edit) / `ok 394 total` / `PASS`
- **Not verified:** nothing was executed against a database. Not checked: the live type of `products.store_id` and whether the FK exists (the opening check aborts or warns); the live policy text of `pg_policies.qual` (the check expects exactly `true`); anon's `statement_timeout` against a large count; that PostgREST returns `bigint` as a JSON number (standard behaviour, not probed); the error code before apply (PGRST202 is from PostgREST's documented behaviour, not probed).

## 2026-09-20 — Café suite Phase 0: rounds, options, `pos_submit_order` v2, shop and table settings
- **Built:** four migrations, written and parsed, **none applied**. They give the café suite (`docs/design/CAFE_SUITE_SPEC.txt`) the data it hangs off, without changing one answer the shopper app, commerce or analytics gets today.
  - `supabase/migrations/20260920_cafe_rounds.sql` — **A. Rounds.** New `public.cafe_rounds` (order_id → the tab, store_id, table_id, round_number unique per tab, `source` till|qr, submitted_by, sent_at, served_at, cancelled_at with a CHECK that it is never both, note ≤ 500, total_price) and `public.cafe_round_lines` (round_id, order_id, store_id, product_id nullable and deliberately not a FK, product_name, photo_url, line_no, line_key, quantity, unit_price, options_total, `options` jsonb behind an IMMUTABLE CHECK, and `subtotal GENERATED ALWAYS AS ((unit_price + options_total) * quantity) STORED`, which puts SPEC 6.1's formula in the schema so it cannot drift). Five indexes, RLS on, **SELECT-only** policies, privileges revoked from anon/authenticated then `GRANT SELECT` to authenticated only, realtime membership, `set_row_updated_at`, and the read helper `cafe_tab_total(uuid)` (STABLE, SECURITY INVOKER).
    **Why two new tables and not `order_items.round_id`** (asked for in the brief; the full argument is in the file header): `order_items` is the **tab's** bill and another team's read path — pos analytics and commerce's order screens read it, and `20260915` gave it UNIQUE (order_id, product_id, line_key) precisely so a drink ordered over three rounds is one line. A round FK forces either breaking that uniqueness or stopping the merge, both behaviour changes on the money path. A round line also needs validated per-option money and its own lifecycle (a cancelled round's lines stay readable but leave the total), neither of which fits a column on `order_items`. Additive tables with no client writer cannot change an existing query's answer, so the file is safe to apply early and safe to leave applied.
    The cost is a third representation of the same money, named in the header **and in `COMMENT ON TABLE public.cafe_rounds`** so it outlives the file, as the invariant: for a tab **opened under v2**, `round(orders.total_price,2)` = `round(Σ non-cancelled cafe_round_lines.subtotal,2)` = `round(Σ order_items.subtotal,2)`, all four written in one transaction. File B ships the query that lists every row where they disagree, and the exclusion for tabs that predate rounds (below).
  - `supabase/migrations/20260920_cafe_item_options.sql` — **D. Availability and options.** `products` + both mirrors gain `off_since`, `off_reason` (≤ 120), `group_index` (0..3, the slot in `stores."productType0..3"`, backfilled where `products.category` already matches). Invoker BEFORE trigger `products_sync_cafe_availability` makes `is_available` the one real flag: an **IN_STORE** row with `GREATEST(stock_count, quantity) = 0` is forced unavailable (SPEC 12.4, "Stock 0 and Off are the same state"), `off_since` is stamped once and kept, and both fields are cleared when the item comes back. A DELIVERY row **returns on the first line, untouched**. One-time repair of IN_STORE rows already at zero stock, reported by NOTICE. `tr_sync_product_mirror_zz_cafe_fields` copies the three columns onto the mirrors (the `zz_` name is deliberate: same-timing triggers fire in name order and it must run after `tr_sync_product_mirror_from_products` has created the mirror row; the closing assertion checks that ordering still holds). New `public.product_options` (kind size|milk|addon, name unique per item+kind case-folded, price_on_top, is_default behind a partial unique index) with RLS — SELECT true like `products`, write only the store owner, and the WITH CHECK also requires the product to belong to that store — plus two triggers that keep **exactly one** default per kind: the first option of a kind becomes the default, the only default cannot be un-set, setting a new one clears its siblings, and deleting the default promotes the next. Both use `pg_trigger_depth()` to stop the recursive pass.
  - `supabase/migrations/20260920_pos_submit_order_rounds.sql` — **B. `pos_submit_order` v2**, plus `pos_set_round_state`. Detail below.
  - `supabase/migrations/20260920_cafe_shop_and_table_settings.sql` — **C. Settings and table fields.** `stores.late_minutes` (NOT NULL DEFAULT 10, CHECK 3–25), `stores.show_zone_revenue` (default FALSE), `stores.table_zones` jsonb behind the IMMUTABLE `store_table_zones_are_valid` (≤ 8 distinct non-empty names ≤ 40 chars) — **a per-café list, not an enum, and not a FK target**, so a basement or a garden needs no migration and renaming a zone cannot move a table. `tables.zone` (free text ≤ 40) and `tables.out_of_order_reason` (≤ 120). A guarded `tables_status_known` CHECK (available | occupied | reserved | out_of_order, plus NULL and '') that **surveys the live values and aborts with the list** rather than failing on a constraint whose cause is invisible; `table_models.dart:9` already documents exactly those four. `tables_out_of_order_reason` makes SPEC 7's "Requires a reason string" real. Invoker trigger `tables_guard_out_of_order` implements SPEC 5B's "one action, two effects": going out of order also sets `metadata.qr.disabled = true`; coming back clears the reason and deliberately does **not** re-enable the code. Finally the one-open-tab invariant, below.
- **Fixed:** the gaps the Phase 0 survey named, with three corrections to it. `source` is no longer validated and discarded; the late rule has an input (`cafe_rounds.sent_at` + `stores.late_minutes`); options have storage and server-side money; "one open tab per table" becomes an enforced invariant instead of a comment on a shape.

  **How B keeps the old and the new client both correct.** The signature does not change: it is a `CREATE OR REPLACE` of the same eight argument **names**, the same defaults and the same JSONB envelope. No new parameter was needed — `source` is derived from `p_qr_token` being non-blank (the till has no token, a guest always has one), the round's kitchen note is the existing `p_notes`, and the client still sends no prices. So:
  - **PGRST203 is impossible.** The opening guard aborts unless the live function is *exactly one* overload whose identity arguments are `uuid, uuid, jsonb, uuid, text, text, text, text`, and `CREATE OR REPLACE` on an identical signature cannot create a second. The closing assertion re-counts.
  - **PGRST202** is the only code an old/new mismatch could give, and only if some future client sent an argument name the function does not have. Neither shipped client does.
  - **42883** would need the function dropped; it is not dropped, and `CREATE OR REPLACE` also keeps the existing grants.
  - The old client keeps working because everything it reads is still written exactly as before: `orders.items`, `orders.total_price`, `order_items`, `user_orders`, `store_orders`, `table_orders`, `data.id`. It ignores the new `data.round_*` keys and debugPrints the new warnings.

  **Behaviour changes in B, stated plainly.**
  1. A round with no `p_order_id`, or with an unusable one, now **joins the table's open tab** instead of opening a second one (SPEC 7). A per-table advisory lock serialises two simultaneous first rounds. Consequence for the old client: the returned `data.id` can be a tab it did not create — `_updateTable(activeOrderId: orderId)` still does the right thing with it — and `data.attached` is now true for that case too. `order_not_attached` keeps its **exact v1 text** and now fires only when a new tab really was started; joining emits the new warning `tab_joined`.
  2. **Options now cost money**, server-side only: `unit charged = products.price + Σ product_options.price_on_top` for the options the line names, matched case-insensitively on (kind, name). Before file D there are no option rows, so every price-on-top is 0 and the money is identical to today's. After D, only options an owner actually created with a non-zero price add anything. A customisation whose kind is not size/milk/addon, or whose name is not one of that item's options, is still carried as text and still costs nothing.
  3. An item whose `is_available` is false is **still sent**, with the new warning `item_off_menu`. v1 checked only `is_active`; turning that into a refusal would strand a till whose grid is stale, and the real gate is that the item is not in the grid. Making it a refusal is proposed below.
  No error code was added, renamed or reworded.

  **The invariant applies to tabs *opened* under v2, and the file says so.** A tab that was already open when file 3 is applied carries lines no round accounts for. v2 serves it correctly — the merge carries those lines exactly and nobody is charged twice — but its `total_price` is prior lines **plus** its rounds, so it can never equal the sum of its round lines. Left unhandled, the invariant query would have reported a fault on the **first real send after apply**. v2 therefore marks such a tab at its first round with `cafe_rounds.metadata.tab_round_based = false` and the warning `tab_predates_rounds`, computed arithmetically (same test as the cancel guard, and derived for the same reason), and read-only check 1 skips those tabs. Check 1b lists them, so the CTO can see the exclusion rather than wonder about it. Both marks age out as the tabs are closed at the counter.

  **`pos_set_round_state(p_round_id, p_state)`** covers SPEC 7's "Mark served" and "Cancel a round". Store owner only (both surfaces that may clear a ticket are staff surfaces). Cancel stamps `cancelled_at` and rebuilds `orders.items` / `orders.total_price` / `order_items` / `table_orders` from the surviving rounds — and refuses with `tab_not_round_based` unless the non-cancelled round lines **already** equal `orders.total_price` to 2 dp. That test is **derived, never read from a stored flag**: `orders.metadata` is client-writable today (`orders_user_access` is FOR ALL USING with no WITH CHECK and no column list, trap 7), so a "rounds_complete" marker could be forged onto a legacy tab and the recompute would then delete lines no round accounts for.

  **The one-open-tab rule and its reconciliation.** A partial unique index on `orders`, keyed on `COALESCE(metadata->>'table_id', metadata->>'tableId')` — verified against `_createOrderDirect`, which stamps `metadata.table_id`, and `_tableIdFromOrderRow`, which reads `tableId` as the legacy fallback — with the same "open" predicate `pos_submit_order` attaches on, so index and function can never disagree about what open means. The migration **surveys first and aborts with the list** of offending tables; it never closes a bill by itself. Live café data is 2 orders, both completed, so it is expected to find nothing. If it does, the file ends with a hand-run reconciliation block: settle each surplus tab through the app's own status path, and never auto-merge, because two tabs on one table means two groups were served and the database cannot know whose bill is whose.
- **Corrections to the Phase 0 survey** (verified against `supabase/migrations/*.sql` as applied and the client code; see **Not verified** for what I could not check against the live database):
  1. Gap 5 said `is_available` "exists on products/in_store_products and nothing reads it". **It is read**: `lib/services/supabase/database/repositories/cart_repository.dart:260` — `product['is_active'] != false && product['is_available'] != false && availableStock > 0` — in commerce's cart reconciliation. That is exactly why D's stock-implies-off rule is scoped to `product_type = 'IN_STORE'` and returns on the first line for a delivery row: `products.stock_count` is NOT NULL DEFAULT 0 and much of the delivery catalogue sits at 0 while still being sold, so a blanket rule would empty the shopper catalogue.
  2. Gap 6 is right about the zone, and it is built as a per-café list. But the café item **group** is not only "bound by free-text category": `products.category` is free text, while the four group **names** already exist as `stores."productType0..3"`. D adds the missing link (`products.group_index`) rather than a new name store.
  3. Gap 7 is right that "one open tab per table" is not an invariant, and the evidence is stronger than stated: `clearTable` closes a **batch** of orders for one table and refuses to free the table unless every one closed (`servicescoffee_shop_service.dart`, and the comment block at `table_management_grid.dart:67-76`). That only makes sense if several can be open.
  4. Everything else in the survey checked out: no round entity, `orders.created_at` the only timestamp, `metadata.source` the constant `'pos_in_store'` for both callers, no option storage, no `lateMinutes` / `showZoneRevenue` / `zone` / `outOfOrderReason`.
- **Planned:** **proposed — needs CTO approval**, in this order: (a) turn `is_available = false` into a refusal in `pos_submit_order` once the menu data is clean, so SPEC 12.4 is enforced on the server and not only by the grid; (b) a `pos_close_tab` RPC so "Close · cash" is one server transaction (today the till PATCHes `orders.status`, which the unapplied `20260918_order_status_server_only.sql` will close off); (c) a `pos_move_tab` RPC for SPEC 7's "Move tab", which must move `orders.metadata.table_id`, every `cafe_rounds.table_id` and the `table_orders` row together, and which the new unique index makes unsafe to do from the client; (d) an `#trade` read function for the order-to-table median over `served_at - sent_at`, which is the only defensible source for SPEC 11's second blocked line.
- **Needs from the lead:** none. No string, token, route, shared-file edit or OWNERS entry: `supabase/` maps to backend by prefix (OWNERS:55), so the four new files need no OWNERS line.
- **Needs from other teams:**
  - **pos → `lib/systems/servicescoffee_shop_service.dart`, `table_management_grid.dart`, `providerstable_providers.dart`:** (1) read `data.round_id` / `round_number` / `round_source` / `round_sent_at` from the `pos_submit_order` envelope and stop assuming a second send merges into the first; (2) call `pos_set_round_state` for "Mark served" and "Cancel a round", with the PGRST202/PGRST203/42883 fallback pattern (before file B it does not exist, so leave the ticket where it is rather than faking a served state); (3) after file C, a `tables` PATCH that sets `status = 'out_of_order'` **must carry `out_of_order_reason` in the same PATCH** or it is refused with `23514 tables_out_of_order_reason` — that is a PostgrestException, not an envelope; (4) after file C, a direct write that would open a second in-store order on one table is `23505 idx_orders_one_open_tab_per_table` — treat it as "the table already has a tab, open that one"; (5) `clearTable` should stop assuming several open tabs per table.
  - **pos → `lib/services/supabase/database/repositories/table_repository.dart`, `menu_repository.dart`:** a pre-existing bug, not mine to fix. Both filter `tables` on `is_available`, a column `public.tables` has never had (init:593-601), at `table_repository.dart:59,108,123` and `menu_repository.dart:184,207,226`. Those calls raise PGRST204/42703 or count on a key that is always null. **Do not add the column**: `status` is the real flag and file C gives it a CHECK.
  - **merchant → the product form files:** after file D, the item panel writes `group_index` (0..3) alongside `category`, and `off_reason` alongside `is_available`; to put a sold-out café item back it must send a stock **greater than 0 in the same PATCH** as `is_available = true`, because stock 0 forces the item off. Option definitions are rows in `product_options`, not a jsonb blob. Every read needs a PGRST204 fallback until D is applied.
  - **storefront → the QR menu:** options come from `product_options` (SELECT is open to anon and authenticated), and an item is off when `is_available` is false — one flag, no separate sold-out test. `cafe_tab_total(uuid)` is SECURITY INVOKER: a QR guest sees only the round they sent, so it returns **their** subtotal, not the table's. Use `orders.total_price` for the till total; the function's `COMMENT` says so.
  - **commerce → `cart_repository.dart`:** no change required. Told for awareness: D stamps `off_since`/`off_reason` on café items only and never changes `is_available` on a DELIVERY product, so line 260's reconciliation behaves exactly as it does today.
- **Needs from the CTO:** four migrations, **in this apply order**. Each is one transaction, so a file that aborts changes nothing.
  1. `supabase/migrations/20260920_cafe_rounds.sql` — **unblocks:** every café surface that groups by round (table detail, wall, slip, the late rule, the trade median). **Needs first:** `20260915_pos_submit_order.sql` (applied). **While unapplied:** nothing changes and nothing breaks; the café suite cannot be built. Safe alone: it adds two tables with no writer.
  2. `supabase/migrations/20260920_cafe_item_options.sql` — **unblocks:** the menu manager's off-strip ("Off since 11:04 · beans ran out"), "Put them all back", the four item groups, the three option kinds. **Needs first:** nothing; independent of file 1. **Must precede file 3** (file 3 prices options from `product_options` and names the table directly; applied without it, every café order fails with `pos_order_internal_failure`, sqlstate 42P01). **While unapplied:** stock 0 and Off stay two states, options carry no money, groups stay free text. Applies one-time data repairs; the NOTICEs say what changed.
  3. `supabase/migrations/20260920_pos_submit_order_rounds.sql` — **unblocks:** rounds actually being written, `source` being recorded, options being charged, "Mark served" and "Cancel a round". **Needs first: files 1 and 2**, and the guard aborts if either is missing. **While unapplied:** v1 stays live and correct; no round is ever written, so `cafe_rounds` stays empty and every round-shaped surface has no data. **This file's read-only check 1 is the money invariant** — run it after applying and after every café release; it must return 0 rows.
  4. `supabase/migrations/20260920_cafe_shop_and_table_settings.sql` — **unblocks:** the late rule's input, zone bands, zone revenue, out-of-order with a reason, one open tab per table. **Needs first:** nothing for the columns; the last section is **best after file 3**, because file 3 is what makes `pos_submit_order` join the table's open tab. Applied before file 3, a second round with a stale `p_order_id` is refused (23505, surfaced as `pos_order_internal_failure`) instead of joining the tab in front of it — nothing is lost, but the till sees an unexplained failure. **While unapplied:** no late state may be shown at all (SPEC 4 forbids a hard-coded 10), no zones, no reason string, several open tabs per table stay possible. **May abort** if a table's status is outside the five states or a table carries more than one open tab; it prints the list and changes nothing. The reconciliation block at the foot of the file is run by hand.

  Also: the **permission classifier** refuses a migration that rewrites the live checkout money functions. File 3 rewrites `pos_submit_order`, a money function, so it will likely need explicit CTO approval or the dashboard SQL editor.
- **Files touched:** `D:\Fanterlin's Projects\MyAgora\supabase\migrations\20260920_cafe_rounds.sql` (new), `D:\Fanterlin's Projects\MyAgora\supabase\migrations\20260920_cafe_item_options.sql` (new), `D:\Fanterlin's Projects\MyAgora\supabase\migrations\20260920_pos_submit_order_rounds.sql` (new), `D:\Fanterlin's Projects\MyAgora\supabase\migrations\20260920_cafe_shop_and_table_settings.sql` (new), `D:\Fanterlin's Projects\MyAgora\docs\engineering\teams\backend.md` (header note; §Schema today rows for stores, products, the mirrors, tables, orders and three new tables; §RPCs today, four new rows; the trigger-function list; §Migration history, four entries; §Data access index; §Contracts; §Known issues 21 and 22), `D:\Fanterlin's Projects\MyAgora\docs\engineering\reports\backend.md` (this entry)
- **Verified:**
  - Gate: `bash tool/team_verify.sh --team backend supabase/migrations/20260920_cafe_rounds.sql supabase/migrations/20260920_cafe_item_options.sql supabase/migrations/20260920_pos_submit_order_rounds.sql supabase/migrations/20260920_cafe_shop_and_table_settings.sql` → `== 4 file(s) for backend` / `ok every file is backend's` / `ok no Dart files` / `ok invisible characters: 4/4 files add none` / `ok strings: 0 uses checked against 1622 AppLocalizations members, 0 missing` / `ok l10n: app_localizations.dart unchanged from HEAD` / `ok 398 total` / `PASS`
  - libpg-query (`@libpg-query/parser`, `parse` + `parsePlPgSQL`): `PASS SQL 20260920_cafe_rounds.sql — 47 statements`, `PASS SQL 20260920_cafe_item_options.sql — 50 statements`, `PASS SQL 20260920_pos_submit_order_rounds.sql — 19 statements`, `PASS SQL 20260920_cafe_shop_and_table_settings.sql — 25 statements`. **Every `CREATE FUNCTION` and every `DO` block in all four files parsed as PL/pgSQL** — 39 blocks, 0 failures, the two large bodies `public.pos_submit_order` and `public.pos_set_round_state` included. A deliberately broken control body (`IF` with no `END IF`) was rejected with `syntax error at or near ";"`, so the harness is not silently passing everything.
  - The commented read-only checks were uncommented and parsed as SQL: the money-invariant query (both before and after the `tab_round_based` exclusion was added), check 1b's exclusion listing, the duplicate-open-tab query, the one-default-per-kind query, the reconciliation listing and the generated-column probe — 7 statements across two runs, PASS.
  - Signature arithmetic for the PGRST203 trap: v1's live identity arguments are `uuid, uuid, jsonb, uuid, text, text, text, text` (20260915_pos_submit_order.sql:350-359 and its GRANT lines); v2 declares the same eight, in the same order, with the same names and defaults, so `CREATE OR REPLACE` replaces in place. Asserted twice in the file (opening guard and closing assertion).
  - Metadata-key check for the one-open-tab index: `_createOrderDirect` writes `metadata['table_id']` (`servicescoffee_shop_service.dart`, the `orderData` map) and `_tableIdFromOrderRow` reads `metadata['table_id'] ?? metadata['tableId'] ?? row['table_id'] ?? row['tableId']`. `orders` has no `table_id` column (init:167-181), so the index's `COALESCE(metadata->>'table_id', metadata->>'tableId')` covers both live spellings and cannot silently index nothing.
  - Status-vocabulary check for `tables_status_known`: `table_models.dart:9` documents `available, occupied, reserved, out_of_order`; the only literals any writer sends to `tables.status` are `'available'` (`servicestable_service.dart:167`) and `'occupied'` (`_updateTable`). The `'confirmed'` / `'cancelled'` literals in `table_repository.dart` are on `table_reservations`, not `tables`.
  - Trigger firing order: same-timing triggers fire in name order, so `tr_sync_product_mirror_zz_cafe_fields` runs after `tr_sync_product_mirror_from_products`; asserted in file 2's closing block.
- **Not verified:** nothing was executed against a database — this session had no Supabase MCP tools, so every claim about the live schema is against `supabase/migrations/*.sql` as applied plus the client code, not against `information_schema`. Specifically not checked: that the four files apply cleanly (only that they parse); the live values in `tables.status`, and whether any table already carries more than one open tab (both are exactly what file 4's guards survey and abort on); the live type of `products.store_id` (Known issue 14 — file 2's WITH CHECK compares it as text for that reason); whether Supabase's default privileges really grant anon/authenticated on new tables (the files revoke first either way); that v2 produces the same tab as v1 for the same input (this needs a signed-in till test and a signed-in QR-guest test after apply); the generated-column expression text Postgres stores; and anything visual.
