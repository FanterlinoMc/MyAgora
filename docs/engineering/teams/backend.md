# Team `backend` — Backend & Security
> Agent `eng-backend` · report `docs/engineering/reports/backend.md` · files: `bash tool/check_team_ownership.sh backend` (34 files: 26 migrations, 8 Dart)
> Last verified against the code: 2026-09-13 at commit b77120a8. None of the 34 backend files had uncommitted changes (the dirty `store_repository.dart` / `product_repository.dart` are storefront's).

> **Ownership changes 2026-09-14** (lead's OWNERS review): **Gained** `supabase/verify_20260907.sql`. The checker now scans every `.sql` under `supabase/`, not only `migrations/`.

> **Applied state (CTO, 2026-09-15):** all twelve migrations through `20260916_*` are applied: the seven `20260914_*`, `20260915_pos_submit_order`, and the four `20260916_*` (incl. ranking's `live_ranking_trigger`). The "(0915, unapplied)" / "(0916, unapplied)" markers below are historical: read them as applied.
>
> **2026-09-17 fix pass, written, NOT applied:** `20260917_guard_derived_counts.sql` (BEFORE INSERT OR UPDATE guards on posts, reviews, stores) and `20260917_scope_store_folders.sql` (storage INSERT per bucket and folder). Rows marked "(0917, unapplied)" describe them.
>
> **Fix pass 2026-09-14** (details in `reports/backend.md`): seven migrations `20260914_restrict_ranking_writes`, `_protect_idempotency_keys`, `_fix_notification_rpc_types`, `_scope_post_writes`, `_scope_storage_objects`, `_store_owner_reads_favorites`, `_scope_cafe_guest_tables`. Applied.

> **2026-09-15** (CTO-approved feature): `20260915_pos_submit_order.sql` written, **not applied**, and it must follow all seven `20260914_*` files (its guard requires `table_orders.user_id`). It adds `order_items.line_key`, swaps UNIQUE `(order_id, product_id)` for `(order_id, product_id, line_key)`, and adds RPC `pos_submit_order`, which requires the table's QR token from non-owners. It also closes public reads of `tables`, where the QR token lives (view `public_tables` instead), so it must also wait for the pos release that reads through that view. The rows marked "(0915, unapplied)" below describe it.

> **2026-09-16** (CTO-approved features 4, 6, 7, 11): three migrations written, **not applied**. `20260916_notify_store_on_shopper_cancel.sql` adds an `ordercancelled` arm to `marketplace_create_notification` and must follow migration 3. The other two are independent of 1-8. `20260916_checkout_server_fee_and_address.sql`: both checkout RPCs price delivery on the server from `p_delivery_lat/lng` (client haversine, 5 EGP/km, unrounded), ignore the client fee, take `p_delivery_street/area`, and write `orders.delivery_street/delivery_area` plus the combined `delivery_address`. Apply after the commerce release that sends coordinates. `20260916_store_opening_hours.sql`: `stores.opening_hours` jsonb v1 with a CHECK validator. Rows marked "(0916, unapplied)" below describe them.

## Mission
Own the schema as applied (`supabase/migrations/`), every access rule (RLS, grants, storage policies), the SQL RPCs and triggers, the Supabase client singleton, the generic DB service, the realtime bridge, the storage service, and the marketplace result/retry/merge helpers. Repositories belong to the team whose screens use them; backend owns what they stand on. We cannot run SQL: the CTO applies migrations in the dashboard SQL editor.

## Entry points
- `lib/main.dart:101-103` calls `SupabaseClientManager.initialize(SupabaseConfig.projectUrl, anonKey)`; `:183` starts `supabaseRealtimeServiceProvider.initialize()`.
- `lib/providers/system_provider.dart:15` calls `checkSystemReadiness()` (PGRST205 on `users` means "schema missing"; banner text at `main.dart:527`).
- Every repository in `lib/services/supabase/database/repositories/` and the two POS services in `lib/systems/` construct `SupabaseDBService`.
- Migrations: new file in `supabase/migrations/`, handed to the CTO. `supabase/verify_20260907.sql` is a read-mostly checker for the 0907 batch.

## Map of the code
Dart (all 8 files are imported; no dead file):
- `lib/config/supabase_config.dart` - `SupabaseConfig.projectUrl`, `anonKey` (public by design). `serviceRoleKey` (placeholder), `requestTimeout`, `debugLoggingEnabled` have no readers.
- `lib/services/supabase/supabase_client.dart` - `SupabaseClientManager` singleton: `initialize()`, `client` (throws before init), `rest`, `storage`, `auth`, `userId`, `session`, `isAuthenticated`, `checkSystemReadiness()`, `signOut()`. `testConnection()` and `reset()` have no callers. 22 importers across accounts, commerce, feed, ranking, messaging, platform, storefront, merchant.
- `lib/services/supabase/database/db_service.dart` - `SupabaseDBService`: `insert`, `upsert(onConflict)`, `insertBatch`, `select(columns='*', filters eq-only, ordering, limit, offset)`, `selectOne(id, idColumn)`, `update`, `delete`, `exists`, `count`, `batch` (sequential, no transaction), `rpc(functionName, params)`. Helper `OrderOption`. Error mapping: PGRST205 -> throws `SupabaseSchemaException` (`:45-50`); PGRST116 "0 rows" -> `selectOne` null (`:231`); 22P02 -> `select` returns `[]` (`:196-203`); 42P10 -> logged as warning then rethrown (`:392`).
- `lib/services/supabase/realtime/supabase_realtime_service.dart` - `SupabaseRealtimeService`: one channel `public-db-changes`; per-table listeners for products, stores, reviews, orders, messages, notifications, posts, conversations (`:92-104`) plus a schema-wide catch-all (`:107-115`); maps changes to `EventBus` events (`ProductCreated/Updated/DeletedEvent`, `StoreCreated/UpdatedEvent`, `ReviewCreatedEvent`, `OrderCreated/UpdatedEvent`, `MessageReceivedEvent`, `NotificationReceivedEvent`, `PostCreated/UpdatedEvent`) and always `GenericTableChangeEvent`. Providers `supabaseRealtimeServiceProvider`, `realtimeStatusProvider` (no consumer). Event consumers: `helpers/streams_providers.dart`, `providers/feed_providers.dart`, `providers/product_provider.dart`, `providers/realtime_ranking_providers.dart`, `providers/review_providers.dart`.
- `lib/services/supabase/storage/storage_service.dart` - `SupabaseStorageService`: bucket constants profile-images, product-images, store-images, review-images. Its only importer is `Data/firestore_service.dart`, which calls only `uploadProfileImage` (`:162`); every other method on the class and the `FileUploadExtension` members are unreachable. Real uploads go through platform's `helpers/media_uploader.dart:834` with literal bucket names.
- `lib/services/marketplace/operation_result.dart` - `MarketplaceOperationResult<T>` / `MarketplaceOperationError` / `MarketplaceOperationStatus {idle,loading,success,error,stale}`. `fromMap` reads the RPC envelope `{success,status,data,warnings,error{code,message,action}}`; unknown status decodes as `success`.
- `lib/services/marketplace/retry_queue_service.dart` - `MarketplaceRetryQueueService.instance`: SharedPreferences key `marketplace_retry_queue_v1`; `registerHandler(type)`, `enqueue` (dedupe by idempotency key), `processPending` (backoff 2^n s, capped at 64 s, no max attempts). Handler types: `add_to_cart` (cart_repository.dart:34), `send_message` (message_repository.dart:30), `checkout` (order_repository.dart:35). `processPending` is called only from `cart_repository.dart:146`.
- `lib/services/marketplace/realtime_merge.dart` - `RealtimeMerge.dedupeByLatest(rows, idKey, timestampKeys)`; used by cart, favorite, message, order repositories.

## Schema today
Policies are permissive and OR together. A narrower policy under a new name does not close an old one; every standing policy is listed. "rt" = in the `supabase_realtime` publication per the migrations (membership was added with swallowed errors, so the live list is unverified).

| table | key columns | standing policies (file:line) | rt |
|---|---|---|---|
| users | id uuid = auth.users, email, phone, name, photo_url, role text (customer/store_owner/admin, no CHECK), metadata | SELECT `users_select_self_or_fulfilment` = `can_read_user_row(id)`: own row or owner of a store holding an order from that user (protect_user_contact.sql:150); INSERT/UPDATE/DELETE own (init:477-481; UPDATE has no column limit, so a user can set own `role`) | yes |
| view public_profiles | id, name, photo_url, role, is_active, timestamps; email/phone NULL, metadata `{}` | definer rights, GRANT SELECT anon+authenticated (protect_user_contact.sql:160-198) | no |
| customers | id uuid, name, phone, photo_url, metadata | own SELECT/INSERT/UPDATE, two duplicate sets (init:485-489, 20260315_add_user_roles.sql:36-46); no DELETE | yes |
| user_roles | user_id pk, role CHECK customer/store_owner | own SELECT/INSERT/UPDATE (20260318_fix_auth_role_persistence.sql:22-56) | no |
| stores | id uuid, owner_id TEXT, business_name, category (comma list), latitude/longitude (DEFAULT 0.0; 0 = unlocatable to client and checkout), city, working_hours (free text), (0916, unapplied) opening_hours jsonb v1 + CHECK `store_opening_hours_is_valid`, is_active, rating/review_count (trigger `update_store_stats`), ranking_score (unused by SQL), productType0-3. (0917, unapplied) BEFORE INSERT OR UPDATE `stores_guard_derived_columns`: for anon/authenticated, rating/review_count/ranking_score are forced to 0 on insert and kept on update | SELECT true; INSERT/UPDATE/DELETE `auth.uid()::text = owner_id` (init:494-500) | yes |
| products | store_id uuid (see Known issues), price, original_price, stock_count int default 0, quantity, product_type, is_available, is_active | SELECT true; FOR ALL owner via stores (init:504-507) | yes |
| delivery_products, in_store_products | mirrors of products keyed by same id | same shape as products (init:510-519); written only by trigger `tr_sync_product_mirror_from_products` | yes |
| orders | user_id TEXT, store_id, status text (no CHECK), total_price = goods only, delivery_fee NOT NULL default 0 + CHECK, delivery_distance_km nullable, (0916, unapplied) delivery_street <= 200 / delivery_area <= 100 nullable, blank refused; delivery_address stays the combined text; no latitude/longitude columns, order_type, payment_method, checkout_key, confirmed_at, failure_reason, items jsonb | FOR ALL `orders_user_access`: shopper (`auth.uid()::text = user_id`) or store owner; no WITH CHECK, no column limit (init:523-526) | yes |
| order_items | order_id, product_id, store_id, unit_price, quantity, subtotal, metadata; unique (order_id, product_id). (0915, unapplied): + `line_key TEXT NOT NULL DEFAULT ''`, unique becomes (order_id, product_id, line_key) | SELECT only, shopper or owner (marketplace_reliability.sql:217-230); written only by SECURITY DEFINER RPCs. The POS client's direct DELETE matches 0 rows and its INSERT is 42501, for guest and owner alike | yes |
| user_orders / store_orders | join rows | SELECT own / SELECT store owner (init:529-532); no write policy | yes |
| deliveries | order_id, driver_id (courier hook, M-16), status | FOR ALL shopper of the order or driver (init:535-538); store owner has no access | yes |
| cart_items | user_id uuid, store_id, product_id, quantity, price, metadata; UNIQUE (user_id, product_id) non-partial | FOR ALL own (init:570) | yes |
| reviews | user_id uuid, store_id, product_id, rating 1-5, title, is_verified, likes_count (= helpful reactions); unique (user_id, store_id) where product_id null. BEFORE ROW triggers, in name order: (0917, unapplied) `reviews_guard_derived_columns` (for anon/authenticated: likes_count 0 on insert, likes_count and is_verified kept on update), `reviews_reject_self`, `reviews_set_verified` (recomputes is_verified after the guard when store_id/user_id is in the SET list). AFTER: `tr_update_store_stats` (row), `reviews_live_ranking_*` (statement) | SELECT true; INSERT/UPDATE/DELETE own (init:542-548) | yes |
| review_reactions | pk (review_id, user_id), reaction_type | SELECT true; FOR ALL own (fix_top_ranks_and_rls.sql:50-55) | yes |
| review_likes | pk (review_id, user_id) | SELECT true; FOR ALL own (:68-73); not counted anywhere | yes |
| likes | user_id, post_id / review_id, type; partial uniques per type | SELECT true; INSERT own; DELETE own (init:558-562) | yes |
| posts | store_id, user_id, content, photos, video_url, likes_count (trigger `sync_post_likes_count` on likes). (0917, unapplied) BEFORE INSERT OR UPDATE `posts_guard_derived_columns`: for anon/authenticated likes_count is 0 on insert (the composer sends it via `ShoppingFeedModel.toMap`) and kept on update | SELECT true x2; INSERT `posts_insert_author_store_owner` (author = you AND a store you own); UPDATE/DELETE `posts_update_author_or_store_owner` / `posts_delete_author_or_store_owner` (20260914_scope_post_writes.sql) | yes |
| favorites | user_id, store_id, product_id, type store/product; partial uniques | FOR ALL own (init:552) | yes |
| saved_posts | user_id, post_id | FOR ALL own (init:554) | yes |
| store_follows | user_id uuid, store_id; UNIQUE pair | SELECT true; INSERT own; DELETE own (20260908_add_store_follows.sql:58-69) | yes |
| conversations | participant_ids uuid[], user_id, store_id, is_active; partial unique (user_id, store_id) | FOR ALL participant (init:574-575) | yes |
| messages | conversation_id, sender_id, content, media_url/type, idempotency_key (partial unique), read_at, edited_at | FOR ALL participant of the conversation (init:577-580) | yes |
| notifications | user_id, title, body, type, data | FOR ALL own (init:584) | yes |
| top_ranks | UNIQUE (store_id, category), ranking_score, average_rating, review_count, helpful_count, reviews_last_30_days, rank, last_rank, rank_updated_at, updated_at | SELECT `top_ranks_read_all` only; `top_ranks_write_auth` dropped (20260914_restrict_ranking_writes.sql). Written only by SECURITY DEFINER `ranking_upsert_stores` / `ranking_rerank` (20260916_live_ranking_trigger.sql) | yes |
| ranking_snapshots | UNIQUE (store_id, category, period_month), rank | SELECT true only (add_monthly_movers.sql:51) | no |
| rankings, leaderboards | legacy score tables | SELECT true only (init:588-590) | yes |
| tables | store_id, table_number, capacity, status, qr_code (saved link, carries `qr=<token>`), metadata (`qr: {token, version, regenerated_at, disabled}`, active_order_id, location, notes) | SELECT true; FOR ALL owner (init:594-597). (0915, unapplied): `tables_select_all` dropped, so only the owner reads; view `public_tables` (id, store_id, table_number, capacity, status, created_at, updated_at; owner rights, SELECT-only for anon and authenticated) for everyone else; the guest `table_orders` insert/update policies check against the view | yes |
| table_orders | table_id, store_id, items, total_price | FOR ALL `owner OR true` = anyone (init:599-600) | yes |
| table_reservations | contact_phone, party_size, user_id | FOR ALL `USING (true)` = anyone (init:602) | yes |
| menu_items | store_id, price | SELECT true; FOR ALL owner (init:604-607) | yes |
| marketplace_idempotency_keys | pk (operation, idempotency_key), user_id TEXT, response jsonb | **RLS never enabled** (created marketplace_reliability.sql:3-12; no policy, grant or ENABLE anywhere) | no |

Storage buckets (all `public = true`, init:654-661): profile-images, product-images, store-images, review-images, post-media. Policies on `storage.objects`:
- SELECT: `Public Read Access` true for every bucket (init:664), plus `Allow public read access for posts` (post-media).
- UPDATE/DELETE (20260914_scope_storage_objects.sql, applied): uploader (`owner = auth.uid()`) or path owner: `profile_images_*_own` (first folder = uid), `store_images_*_store_owner` (`stores/<owned store>/`), `post_media_*_store_owner` (`<owned store>/`), `product_review_images_*_uploader` (uploader only).
- INSERT today: `Authenticated Upload` (any bucket, any path, init:666) and `Allow authenticated users to upload posts` (any post-media path). **(0917, unapplied)** both dropped; replaced by `profile_images_insert_own` (`<uid>/`), `store_images_insert_store_owner` (`stores/<owned store>/`), `post_media_insert_store_owner` (`<owned store>/`), `product_images_insert_store_owner` (`<owned store>/`, or a root file name if the caller owns any store). review-images and any other bucket: no client INSERT. The store-scoped legs read `public.stores` with the uploader's rights, so they depend on `stores_select_all`.
- Upload paths the app uses: profile-images `<uid>/<ms>.jpg` (`SupabaseStorageService.uploadProfileImage`); store-images `stores/<storeId>/store_image.<ext>`, upsert, after the store row is saved (`add_business_from.dart` `_uploadMedia`); post-media `<storeId>/<uuid>/<ms>_<name>` (`post_from.dart`); product-images `<ms>_<name>` at the root (`Froms/product.dart`, `edit_product_fileds.dart`, no `objectPath`). `web_image_uploader.dart`, `cdn_integration_service.dart`, `video_*_service.dart` use real Firebase Storage; `compat/firebase_storage_adapter.dart` has no importer.

Supabase image transforms are not enabled for this project (CLAUDE.md).

## RPCs today
Callers resolve by argument NAME through PostgREST. Every marketplace RPC is SECURITY DEFINER, checks `auth.uid()` itself, and returns the JSONB envelope (except create_notification).

| rpc(args) | does | last defined | Dart caller (team) |
|---|---|---|---|
| marketplace_add_to_cart(p_user_id uuid, p_product_id uuid, p_quantity int, p_idempotency_key text=null) | one-store cart, caps at GREATEST(stock_count, quantity) | 20260318_marketplace_reliability.sql:232 | cart_repository.dart:90 (commerce) |
| marketplace_get_or_create_chat(p_user_id uuid, p_store_id uuid, p_idempotency_key=null) | find or create user-store conversation | 20260319_favorites_and_chat_hardening.sql:18 | message_repository.dart:58, 42P10 fallback :82 (messaging) |
| marketplace_send_message(p_conversation_id, p_sender_id, p_content, p_media_url=null, p_media_type=null, p_idempotency_key=null) | insert message, bump conversation | 20260318_marketplace_reliability.sql:558 | message_repository.dart:226, 42P10 fallback :244 (messaging) |
| marketplace_checkout(p_user_id, p_order_type, p_delivery_address=null, p_payment_method='cash', p_notes=null, p_idempotency_key=null, p_delivery_fee float8=null, p_delivery_distance_km float8=null) | cart -> order + order_items + join rows, status confirmed, clears cart; fee 0 for non-delivery. **(0916, unapplied)** + `p_delivery_lat float8, p_delivery_lng float8, p_delivery_street text, p_delivery_area text` (all =null); p_delivery_fee/p_delivery_distance_km kept but ignored; fee = `marketplace_delivery_fee_egp(marketplace_delivery_distance_km(COALESCE(store,product) lat/lng, p_delivery_lat/lng))`, unpriced (0, NULL) when an end is NULL/0; codes `invalid_delivery_location`, `delivery_address_too_long`; data + delivery_address/street/area | 20260912_add_order_delivery_fee.sql:113; 20260916_checkout_server_fee_and_address.sql | order_repository.dart:155, retry without fee :181 (commerce) |
| marketplace_checkout_single_product(p_user_id, p_product_id, p_order_type, p_quantity=1, p_delivery_address, p_payment_method, p_notes, p_idempotency_key, p_delivery_fee, p_delivery_distance_km) | direct buy. **(0916, unapplied)** same four new params and rules as marketplace_checkout | 20260912_add_order_delivery_fee.sql:506; 20260916_checkout_server_fee_and_address.sql | order_repository.dart:273 / :293 (commerce) |
| marketplace_delivery_distance_km(float8 x4) -> float8, marketplace_delivery_fee_egp(float8) -> float8 **(0916, unapplied)** | IMMUTABLE mirrors of `calculateDistanceKm` / `calculateDeliveryFee` (delivery_fee.dart); NULL when unlocatable; EXECUTE revoked from PUBLIC/anon/authenticated | 20260916_checkout_server_fee_and_address.sql | checkout RPCs only |
| store_opening_hours_is_valid(jsonb) -> bool **(0916, unapplied)** | IMMUTABLE validator behind CHECK `stores_opening_hours_valid`; PUBLIC EXECUTE kept (CHECK runs as the writer) | 20260916_store_opening_hours.sql | constraint only |
| marketplace_set_order_status(p_order_id uuid, p_status text) | forward-only ladder, store only; cancel by shopper or store up to preparing; replay = success | 20260912_order_status_ladder.sql:78 | order_repository.dart:430, direct-update fallback :462 (commerce) |
| pos_submit_order(p_store_id uuid, p_table_id uuid, p_items jsonb, p_order_id uuid=null, p_customer_name text=null, p_notes text=null, p_idempotency_key text=null, p_qr_token text=null) **(0915, unapplied)** | café table order in one transaction: checks signed-in, store active, table in store, QR token (unless caller owns the store: must equal `tables.metadata.qr.token`, not disabled; SHA-256 digest compare; failure `invalid_table_token`, stale), products in store and not inactive; prices new lines from products.price; merges into the table's open order (product + customisations + unit price 2 dp, recorded subtotals kept); writes orders, order_items (one row per line, `line_key`), user_orders (order's user), store_orders, table_orders (user_id). Idempotency op `pos_submit_order`, served only to the key's user. EXECUTE authenticated only | 20260915_pos_submit_order.sql | none yet; pos to call from `CoffeeShopService.createOrder` with PGRST202/42883 fallback |
| marketplace_create_notification(p_notification_id, p_user_id, p_title, p_body, p_type, p_data jsonb) | insert/upsert notification; cross-user only for newmessage/neworder/orderstatusupdate (+ **(0916, unapplied)** `ordercancelled`: caller is the order's shopper, order status cancelled, recipient = store owner; else 42501 `order_cancel_notification_forbidden`); RAISES 42501 instead of an envelope (unknown type: `cross_user_notification_forbidden`) | 20260321_add_notification_rpc.sql:1 | notification_repository.dart:44 (messaging) |
| capture_monthly_ranking_snapshot() -> int | snapshot top_ranks once per month | 20260907_add_monthly_movers.sql:61 (ranking) | ranking_repository.dart:70 (ranking) |
| get_monthly_movers(p_category='All', p_limit=10, p_min_stores=5) -> table | month-over-month rank delta, case-insensitive | 20260908_fix_movers_category_case.sql:15 (ranking) | ranking_repository.dart:97 (ranking) |
| refresh_top_ranks() -> int | server ranking formula, sentiment omitted; EXECUTE revoked from PUBLIC, granted service_role | 20260912_refresh_top_ranks.sql:60 (ranking) | none (cron) |
| can_read_user_row(uuid) -> bool | users SELECT predicate | 20260912_protect_user_contact.sql:105 | policy only |
| order_status_rank(text) -> int | ladder index | 20260912_order_status_ladder.sql:59 | SQL only |

Trigger functions: `handle_new_user` (auth.users insert -> public.users, init:613), `update_store_stats` (reviews -> stores.rating/review_count, fix_top_ranks_and_rls.sql:77), `set_row_updated_at` (orders, order_items, cart_items, conversations, messages, idempotency keys), `sync_product_mirror_from_products` (sync_product_mirrors.sql:241, not SECURITY DEFINER), `reject_self_review` and `set_review_verified_purchase` (improve_reviews.sql:71,109), `sync_post_likes_count` (wire_post_likes.sql:68), `sync_review_helpful_count` (wire_review_helpful.sql:45), `ranking_on_reviews_change` (live_ranking_trigger.sql, definer, statement-level on reviews). (0917, unapplied) `guard_posts_derived_columns`, `guard_reviews_derived_columns`, `guard_stores_derived_columns`: SECURITY INVOKER on purpose, they coerce derived columns only when `current_user` is anon or authenticated; every legitimate writer runs as the postgres owner of a definer function and passes.

## Cron jobs
- `refresh_top_ranks`, `*/15 * * * *`, `SELECT public.refresh_top_ranks();` Scheduled by 20260912_refresh_top_ranks.sql:288-310 only if pg_cron was already installed. CLAUDE.md records it confirmed running (watch `top_ranks.updated_at`).
- `capture_monthly_ranking_snapshot`, `10 0 * * *`. **No file in this repo creates it.** It exists only as SQL handed to the user on 2026-09-13 (CLAUDE.md); unconfirmed in `cron.job`. A rebuilt database would not have it.

## Migration history
- 20260314_init_schema - consolidated v2: 27 tables, RLS on all, base policies, handle_new_user trigger, backfill users, 5 buckets + storage policies. Header claims "SAFE TO RE-RUN"; it is not (see traps).
- 20260315_add_missing_columns - stores productType0-3, product_type; users role, is_active.
- 20260315_add_product_columns - products/delivery_products/in_store_products offer, store_name, lat/lng, quantity, is_active.
- 20260315_add_user_roles - user_roles table + customers; bare CREATE POLICY (not re-runnable).
- 20260315_fix_backend_fks - stores.owner_id and orders.user_id FKs to auth.users (superseded next file).
- 20260316_fix_owner_id_type - drops those FKs; stores.owner_id and orders.user_id -> TEXT; conditional products*.store_id -> TEXT.
- 20260317_add_missing_posts_columns - posts category, store_name, store_profile, likes_count, video_url.
- 20260317_add_posts_policies - posts SELECT true, INSERT/UPDATE/DELETE for any authenticated.
- 20260317_add_product_favorites - favorites product_id, type; composite unique (dropped 0319).
- 20260317_create_posts_bucket - post-media bucket + 4 storage policies (not re-runnable).
- 20260317_enable_full_realtime - adds 28 tables to supabase_realtime, errors swallowed.
- 20260317_enable_realtime_and_rankings - top_ranks table, its policies, unguarded ADD TABLE (not re-runnable).
- 20260317_fix_top_ranks_and_rls - top_ranks again, review_reactions/review_likes policies, update_store_stats trigger.
- 20260318_fix_auth_role_persistence - recreates user_roles, guarded policies, backfill.
- 20260318_marketplace_reliability - idempotency table (no RLS), order_items, orders/conversations/messages columns, dedupes, unique indexes, updated_at triggers, 4 RPCs.
- 20260319_favorites_and_chat_hardening - favorites partial uniques; get_or_create_chat v2.
- 20260320_add_direct_product_checkout - marketplace_checkout_single_product (8 args, dropped 0912).
- 20260321_add_notification_rpc - marketplace_create_notification.
- 20260321_sync_product_mirrors - backfill mirrors + mirror trigger.
- 20260907_add_monthly_movers (ranking) - ranking_snapshots, capture + movers RPCs.
- 20260907_improve_reviews - reviews title/is_verified, one review per user/store, self-review and verified triggers, index.
- 20260907_wire_post_likes - likes dedupe + partial uniques, posts.likes_count trigger.
- 20260908_add_store_follows - store_follows + RLS + realtime.
- 20260908_fix_movers_category_case (ranking) - movers case-insensitive.
- 20260910_wire_review_helpful - reviews.likes_count derived from helpful reactions.
- 20260912_add_order_delivery_fee - orders.delivery_fee/delivery_distance_km; drops and recreates both checkout RPCs.
- 20260912_order_status_ladder - order_status_rank, marketplace_set_order_status.
- 20260912_protect_user_contact - users SELECT narrowed, public_profiles view.
- 20260912_refresh_top_ranks (ranking) - server ranking + cron.
- 20260914_* (seven files, unapplied) - see the fix-pass note at the top.
- 20260915_pos_submit_order (unapplied; after every 20260914_* AND after the pos release reading `public_tables`) - opening guard on 55 columns incl. table_orders.user_id and tables.metadata; second guard (RLS on `tables`, `tables_write_owner` present, no other read policy on `tables`); drops `tables_select_all`, adds view `public_tables` (token-free columns, SELECT-only grants), recreates the guest `table_orders` insert/update policies against the view; `pos_submit_order` gains `p_qr_token`; order_items.line_key + unique (order_id, product_id, line_key) replacing idx_order_items_order_product; drops every pos_submit_order overload, creates it SECURITY DEFINER, search_path public, pg_temp, owner postgres, EXECUTE revoked from PUBLIC and anon, granted authenticated. Wrapped in BEGIN/COMMIT.
- 20260916_checkout_server_fee_and_address (unapplied; independent of 1-8; after the commerce release sending coordinates) - column guard; orders.delivery_street/delivery_area + guarded length CHECKs; helpers marketplace_delivery_distance_km / marketplace_delivery_fee_egp (owner postgres, EXECUTE closed); drops EVERY overload of both checkout names in a pg_proc loop; recreates them with 12 / 14 args, SECURITY DEFINER, search_path public, pg_temp, owner postgres, GRANT authenticated. Wrapped in BEGIN/COMMIT.
- 20260916_store_opening_hours (unapplied; independent) - guard (columns, existing type, `stores_update_owner` present); store_opening_hours_is_valid; stores.opening_hours jsonb; guarded CHECK stores_opening_hours_valid. No policy change: owners write through `stores_update_owner`.
- 20260916_notify_store_on_shopper_cancel (unapplied; after 20260914_fix_notification_rpc_types only) - guard (columns; exactly one overload with the six-arg signature; live body contains `notification_recipient_mismatch`, proving 0914 applied); CREATE OR REPLACE of the 0914 body verbatim plus the `ordercancelled` arm; owner postgres; GRANT authenticated. Wrapped in BEGIN/COMMIT.
- 20260917_guard_derived_counts (unapplied; after 1-12) - opening checks (columns; `sync_post_likes_count`, `sync_review_helpful_count`, `update_store_stats` SECURITY DEFINER and not owned by anon/authenticated, else abort; NOTICE for missing sync triggers or invoker functions updating guarded columns); three SECURITY INVOKER guard functions + BEFORE INSERT OR UPDATE row triggers on posts, reviews, stores; trigger-order NOTICE; one-time repair of mismatched counts (is_verified only cleared, never granted). Wrapped in BEGIN/COMMIT.
- 20260917_scope_store_folders (unapplied; after 20260914_scope_storage_objects) - opening checks (storage.objects, storage.foldername, the eight 0914 policies, a permissive `USING (true)` SELECT on public.stores; NOTICE for buckets outside the five); drops `Authenticated Upload` and `Allow authenticated users to upload posts`; creates four per-bucket INSERT policies; closing assertion aborts if any other INSERT/ALL policy remains. Wrapped in BEGIN/COMMIT. No NOTIFY.
All ten 0907-0912 files were applied 2026-09-12 (CLAUDE.md); all 0914-0916 files were applied by 2026-09-15 (CTO). The March files predate this repo's history (one commit, 36d3c62c).

## Data access index
Table or RPC -> files (owning team). Direct PostgREST paths that bypass `db_service` are marked (direct).
- users: user_repository.dart (accounts); features/roles/role_repository.dart:37,107 direct (accounts); providers/auth_provider.dart:39 stream (accounts); order_repository.dart:862 `_selectByIds` (commerce, covered by the fulfilment clause); favorite_repository.dart:347 fallback (accounts); ui/reviews/review_repository.dart:183 via `getUserById` (ranking); supabase_client.dart:103 (backend).
- public_profiles: favorite_repository.dart:347 (accounts). Nothing else.
- customers: customer_repository.dart (accounts); onboarding_providers.dart:71 stream; role_repository.dart:38 (accounts).
- user_roles: role_repository.dart:100,116 (accounts).
- stores: store_repository.dart (storefront); auth_provider.dart:55; role_repository.dart:39 (accounts); helpers/streams_providers.dart:1093 (platform); message_repository.dart (messaging); cart_repository.dart, order_repository.dart (commerce); ranking_repository.dart (ranking); systems/servicescoffee_shop_service.dart, systems/servicestable_service.dart (pos).
- products: product_repository.dart (storefront); streams_providers.dart:1078 (platform); cart_repository, order_repository (commerce); servicescoffee_shop_service (pos). in_store_products: servicescoffee_shop_service stream (pos). delivery_products: no Dart reader.
- orders: order_repository.dart (commerce); analytics_repository.dart (pos); servicescoffee_shop_service.dart:452 direct upsert (pos); Data/notification_triggers.dart:34 stream (messaging).
- order_items: RPCs (checkout x2; `pos_submit_order` once applied); analytics_repository.dart `getStoreAnalytics` reads it, falling back to `orders.items` (pos); servicescoffee_shop_service.dart `_replaceOrderItems` writes, DELETE 0 rows + INSERT 42501, swallowed in `_syncProtectedOrderArtifacts` (pos).
- user_orders / store_orders: RPCs; servicescoffee_shop_service.dart `_ensureOrderLinks` inserts, 42501 for guest and store owner, swallowed (pos); order_repository (commerce).
- deliveries: order_repository.dart (commerce).
- cart_items: cart_repository.dart (commerce); servicescoffee_shop_service.dart:184,202 (pos).
- reviews, review_reactions, review_likes: services/.../review_repository.dart (ranking); ui/reviews/review_repository.dart:20 stream (ranking).
- likes: like_repository.dart (feed). posts: shopping_feed_repository.dart (feed). store_follows: follow_repository.dart:30 (feed).
- favorites, saved_posts: favorite_repository.dart (accounts).
- conversations, messages: message_repository.dart (messaging); messages stream notification_triggers.dart:54 (messaging).
- notifications: notification_repository.dart (messaging); notification_triggers.dart:75.
- top_ranks: services/supabase/realtime/supabase_top_ranks_writer.dart:138,185,207 writes (ranking, dev-only); ranking_repository.dart:21 stream (ranking; used by providers/feed_providers.dart:46); ui/pages/explore/discover_providers.dart:46 (discovery).
- rankings, leaderboards: ranking_repository.dart (ranking; inserts at :164 have no INSERT policy).
- tables, table_orders, table_reservations, menu_items: table_repository.dart, menu_repository.dart, systems/servicestable_service.dart, servicescoffee_shop_service.dart (pos). QR token readers (owner-side, keep working after 0915): `TableService.generateTableLink` (metadata.qr.token), `edit_table_v2.dart` / `providerstable_providers.dart` (qr_code link). Non-owner readers of `tables` that go empty after 0915: `TableService.getTableStream` via `tableProvider` on `TablePageV2`; `CoffeeShopService._updateTable` selectOne for a guest (already a no-op). Reachable non-owner reads must move to `public_tables`.
- any table by name: lib/compat/firestore_adapter.dart:102,130 (platform).
- Storage: helpers/media_uploader.dart:834 (platform) with store-images (Froms/add_business_from.dart:599), product-images (edit_product_fileds.dart:1423, Froms/product.dart:760), post-media (Froms/post_from.dart:374); profile-images via storage_service from Data/firestore_service.dart:162; helpers/media_url_resolver.dart maps paths to buckets.
- RPC callers: see RPCs today.

## Contracts
### We depend on
- platform: `helpers/app_logger.dart` (`AppLogger`), `services/event_bus/app_event_bus.dart` (`EventBus`, event classes, `eventBusProvider`).
- shared (lead): `main.dart` init order (`:101`, `:183`).
- packages: supabase_flutter, flutter_riverpod, shared_preferences (retry queue).
- CTO: applies migrations, pg_cron jobs, dashboard settings.
### Others depend on us
- The RPC envelope shape and error codes, read by `MarketplaceOperationResult.fromMap` (commerce, messaging) and by `_isMissingFunctionSignature` (order_repository.dart:651: PGRST202, PGRST203, 42883).
- RPC argument NAMES, not positions. Renaming a parameter breaks the deployed app.
- `public_profiles` column list (id, name, email, photo_url, ...) and the fulfilment clause of `can_read_user_row` (commerce order screens read other users' phone through it).
- `SupabaseDBService` method signatures (every repository, pos services) and `SupabaseClientManager().client` (22 importers).
- Realtime event types emitted by the bridge (5 consumer files, listed above) and publication membership for every `.stream()` caller.
- Retry queue handler type strings `add_to_cart`, `send_message`, `checkout`.
- `top_ranks` column set (discovery, ranking, feed) and `orders.total_price` = goods only (commerce, pos).

## Rules and traps
1. **Protocol.** Never edit an applied migration; ship a new file (20260908_fix_movers_category_case.sql header). Guard everything for re-runs: `DROP POLICY IF EXISTS`, `ADD CONSTRAINT` inside `pg_constraint` check (add_order_delivery_fee.sql:64-100), `ALTER PUBLICATION` inside a DO block catching duplicate_object (add_store_follows.sql:81-89), cron unschedule-then-schedule. End with `NOTIFY pgrst, 'reload schema'`. Pin `OWNER TO postgres` on SECURITY DEFINER functions. Ship the Dart fallback first: the app must work unmigrated. We can only parse SQL (libpg-query), never run it.
2. **PGRST203 overload trap.** Adding parameters creates an overload; PostgREST then matches both by argument name and every call fails. Drop the old signature first and re-GRANT against the new type list (add_order_delivery_fee.sql:105-106, 821-843). `CREATE OR REPLACE` with an identical signature keeps grants; `DROP` loses them.
3. **Partial unique index + ON CONFLICT = 42P10.** `ON CONFLICT (cols)` does not infer a partial index unless the WHERE predicate is repeated. `marketplace_send_message` (marketplace_reliability.sql:667 vs index :149-151) and a new conversation in `marketplace_get_or_create_chat` (0319:118 vs :14-16) therefore raise 42P10, and the Dart fallbacks do the write (message_repository.dart:82, :244).
4. **Permissive policies accumulate.** A new narrow policy does nothing while an old wide one stands. Always DROP the wide one by name (protect_user_contact.sql:148).
5. **init_schema is not safe to re-run** despite line 10: `:36` drops `user_roles` CASCADE (live, used by role_repository) and `:474-475` recreates `users_select_all USING (true)` beside the new policy, reopening the contact leak. Also non-re-runnable: 20260315_add_user_roles.sql, 20260317_create_posts_bucket.sql, 20260317_enable_realtime_and_rankings.sql:43-46. On a fresh database the history does not replay in order: 20260315_fix_backend_fks.sql:13-15 adds a UUID FK to `stores.owner_id`, which init already made TEXT.
6. **TEXT vs UUID ids.** `stores.owner_id` and `orders.user_id` are TEXT; `auth.uid()` and every other `user_id` are UUID. Compare `auth.uid()::text = owner_id`. In PL/pgSQL a `text <> uuid` comparison is not checked at CREATE and raises 42883 at run time; `LANGUAGE sql` bodies are checked at CREATE.
7. **`FOR ALL USING` with no WITH CHECK** reuses USING as the check and restricts no columns. Derived columns are client-writable through PostgREST: `orders.status/total_price/delivery_fee` (still open), and until 20260917_guard_derived_counts.sql is applied `reviews.likes_count/is_verified`, `posts.likes_count`, `stores.rating/review_count/ranking_score`. The guard pattern for a derived column: a SECURITY INVOKER BEFORE ROW trigger that coerces the column when `current_user` is anon/authenticated, never RAISE; legitimate writers must be SECURITY DEFINER owned by postgres. On `reviews`, keep the guard's name sorting before `reviews_set_verified`.
8. **`BEFORE UPDATE OF col` triggers** fire only when those columns are in the SET list (improve_reviews.sql:98, :137). A PATCH of `is_verified` alone skips the verification trigger.
9. **pg_cron has no JWT.** `auth.role()` is NULL there, so anything cron writes must be SECURITY DEFINER (refresh_top_ranks.sql:49-55).
10. **Quote values in `or=(...)`.** Unquoted commas or parentheses return PGRST100, which repositories swallow as "no results". Use `helpers/search_pattern.dart` (discovery).
11. **Error-code map** for fallbacks: PGRST205 table missing; PGRST204 unknown column; PGRST202 no function with those arg names; PGRST203 ambiguous overload; 42883 undefined function OR operator; 42P10 ON CONFLICT target; 42501 RLS denied; PGRST116 `.single()` row count; 22P02 bad uuid text. A denied UPDATE/DELETE is not an error, just 0 rows (order_repository.dart:476).
12. **db_service behaviour that differs from its comments.** The header (`:9-10`) and docstrings (`:66`, `:99`, `:127`, `:158`, `:212`, `:245`, `:278`, `:305`, `:333`) promise a safe default on PGRST205; `_handleMissingTable` throws. `select` with an offset and no limit returns 10 rows (`:185-186`). `count` downloads every id (`:341-351`). `select` hides 22P02 as `[]`.
13. **Realtime.** `.stream()` needs publication membership or it never updates after the snapshot. The bridge's catch-all listener (`:107-115`) receives every change the caller may read in ~30 tables; `refresh_top_ranks` rewrites every `top_ranks` row every 15 minutes (updated_at at refresh_top_ranks.sql:165), so each tick fans out to every open client.
14. **Idempotency keys are global,** not per user (lookups at marketplace_reliability.sql:280-290 and in every RPC). Keys are client UUID v4 (cart_repository.dart:74, message_repository.dart:47, order_repository.dart).
15. **Retry queue** only drains when the cart snapshot loads (cart_repository.dart:146) and never drops an entry.
16. `supabase_config.dart` compiles into `main.dart.js`. The anon key belongs there; a service-role key never does, even though the placeholder field invites it (`:21`).

## Dead code
- No dead file in this lane.
- Dead members: `SupabaseClientManager.testConnection`, `.reset`; `realtimeStatusProvider`, `statusStream`; `SupabaseStorageService` everything except `uploadProfileImage` (sole importer firestore_service.dart), plus `FileUploadExtension`; `SupabaseConfig.serviceRoleKey/requestTimeout/debugLoggingEnabled`.
- SQL effectively dead: `marketplace_send_message` (raises 42P10 on every call by ON CONFLICT inference rules, corroborated by the Dart 42P10 fallback at message_repository.dart:244; unproven against the database); `delivery_products` (no Dart reader); `rankings`/`leaderboards` writes (no INSERT policy).
- **Migration-comment contradiction:** 20260910_wire_review_helpful.sql:28-32 says nothing reads `review_likes`; `lib/services/supabase/database/repositories/review_repository.dart` still references it twice. It is not counted in any score.
- **Contradiction with its own header:** 20260314_init_schema.sql:10 says "SAFE TO RE-RUN"; see trap 5.

## Known issues
| # | issue | where | kind | status |
|---|---|---|---|---|
| 1 | `marketplace_idempotency_keys` has no RLS: if default grants apply, any caller reads every stored checkout/cart/chat response (order ids, totals, conversation rows) and can insert rows | marketplace_reliability.sql:3-12 | risk (security) | open, live state unverified |
| 2 | `table_reservations` world read/write incl. `contact_phone`; `table_orders` `OR true`; `tables` world-readable incl. the QR token (`metadata.qr.token`, `qr_code` link) | init:593-602 | risk (privacy) | fix written: 20260914_scope_cafe_guest_tables.sql (reservations, table_orders) and 20260915_pos_submit_order.sql (tables), both unapplied |
| 3 | posts: any signed-in user can insert as anyone, update or delete any post | 20260317_add_posts_policies.sql:18-33 | risk | fixed: 20260914_scope_post_writes.sql (applied) |
| 4 | storage: any signed-in user can overwrite or delete any object in any bucket; and create files in any folder | init:666-676, create_posts_bucket.sql:11 | risk | overwrite/delete fixed by 20260914_scope_storage_objects.sql (applied); create: fix written, 20260917_scope_store_folders.sql (unapplied). Residual: a store owner can still add files at the product-images root until merchant uploads under `<storeId>/` |
| 5 | top_ranks writable by every signed-in user (cron repairs within 15 min) | fix_top_ranks_and_rls.sql:33-36 | risk (ranking integrity) | fixed: 20260914_restrict_ranking_writes.sql (applied) |
| 6 | shopper can PATCH own order status/total/fee; a self-set `delivered` then makes their next review `is_verified` | init:523-526, improve_reviews.sql:123-129 | risk | open. The till writes `orders.status` directly (`CoffeeShopService.updateOrderStatus`), so a status guard needs a pos change first; money columns guardable now (proposed, CTO decision, reports 2026-09-17) |
| 7 | review author can PATCH `is_verified` and `likes_count`; post author `posts.likes_count`; store owner `stores.rating/review_count/ranking_score` | init:498, :546, improve_reviews.sql:137, 20260914_scope_post_writes.sql | risk (ranking integrity) | fix written: 20260917_guard_derived_counts.sql (unapplied) |
| 8 | `marketplace_create_notification` compares `orders.user_id` (TEXT) with UUID: neworder and orderstatusupdate raise 42883; callers swallow it, so stores never get the in-app new-order row and shoppers never get status rows | add_notification_rpc.sql:118, :157; callers ui/checkout/checkout.dart:425-436, ui/store/components/order_fulfilment.dart:282-296 | bug (likely; needs a signed-in probe) | open |
| 9 | send_message and new-conversation RPCs always 42P10; message idempotency is client-side only | see trap 3 | bug | open, Dart fallback works |
| 10 | POS cart: a second customisation of the same product violates UNIQUE (user_id, product_id) | marketplace_reliability.sql:127 vs servicescoffee_shop_service.dart:202 | bug (likely) | open |
| 11 | POS writes to order_items/user_orders/store_orders are denied by RLS (42501, guest and store owner alike) and swallowed: in-store orders have no item or join rows. Also masked: UNIQUE (order_id, product_id) rejects two customisations of one product | servicescoffee_shop_service.dart `_syncProtectedOrderArtifacts` | gap | fix written: 20260915_pos_submit_order.sql (unapplied) + pos client switch pending |
| 12 | Old reviews lost their author name: `_hydrateReviewAuthors` still reads other users via `users`. **Contradicts CLAUDE.md**, which says "One app read needed pairing" (favorite_repository); the migration header names two, and this one was never moved | ui/reviews/review_repository.dart:183; required by protect_user_contact.sql:60-70 | bug (ranking file) | open |
| 13 | users can self-set `role` including 'admin' (no SQL reads admin today) | init:479 | latent risk | open |
| 14 | products.store_id type: 20260316:31-42 converts it to TEXT if UUID, init:90 keeps UUID and RPCs bind it to UUID; live type unknown | 20260316_fix_owner_id_type.sql | risk | unverifiable here |
| 15 | `orders.status` has no CHECK constraint; any string can be written directly | init:177 | risk | open |
| 16 | Realtime firehose per client (trap 13) | supabase_realtime_service.dart:107-115 | perf risk | open |
| 17 | Monthly snapshot cron not in any file | Cron jobs | risk | open |
| 18 | `public_profiles` comment says admins can read users; the function has no admin clause | protect_user_contact.sql:201 vs :125-132 | doc bug | open |
| 19 | `OrderRepository.createOrder` inserts `latitude`/`longitude` into `orders`, which has no such columns (init:172-185, no later ADD): likely PGRST204 on every call. Callers `helpers/change_notifiiers.dart:147` (platform), `providers/order_cart_provider.dart:36` (commerce). `updateOrderDelivery` writes the same columns and has no caller | order_repository.dart:74-87, :507 | bug (likely, commerce) | reported 2026-09-16 |
| 20 | Delivery fee is still unpriced (0) when a delivery order carries no shopper coordinates; after 0916 the server prices from coordinates the device supplies, so omitting or faking them still changes the fee | 20260916_checkout_server_fee_and_address.sql | risk (money) | open, CTO decision proposed |

## Where to start for common changes
- **New column or table:** new migration (guarded, NOTIFY pgrst), RLS in the same file, publication DO block if anything streams it; tell the owning team to add a PGRST204/PGRST205 fallback.
- **New or changed RPC:** new migration; if the signature changes, DROP old + re-GRANT (trap 2); return the envelope; Dart caller catches PGRST202/203/42883 like order_repository.dart:651.
- **Tighten a policy:** list standing policies for the table (Schema today), DROP the wide one by name, check every Data access index caller for a read that silently returns 0 rows.
- **Cron:** SECURITY DEFINER + OWNER postgres; commit the schedule SQL in a migration, not only in chat.
- **Storage:** policies on `storage.objects` by `bucket_id` and path prefix (`(storage.foldername(name))[1]`); uploads live in platform's media_uploader.dart.
- **Realtime:** publication membership in SQL; bridge listeners in supabase_realtime_service.dart; consumers in the five event-bus files.
- **Client/DB service:** supabase_client.dart, db_service.dart; changing a signature touches every repository.
