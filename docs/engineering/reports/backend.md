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
