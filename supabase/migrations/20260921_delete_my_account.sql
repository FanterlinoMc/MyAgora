-- ============================================================
-- 20260921_delete_my_account.sql
-- ============================================================
-- CTO, 2026-09-21: Google Play requires an in-app way to delete an account for
-- any app that has sign-in. This file is the server half. NOT APPLIED.
--
-- It adds ONE function, `public.delete_my_account(p_confirm, p_close_stores)`,
-- and ONE table, `public.account_deletion_requests` (the tombstone the auth
-- clean-up is driven from). No existing table, column, policy, trigger or
-- function is changed, so applying it cannot break the live app; before it is
-- applied a call answers PGRST202 and the client must hide the button.
--
-- ── 0. THE ONE THING TO READ IF YOU READ NOTHING ELSE ───────────────────────
--
-- **SQL alone cannot finish this job on Supabase.** `auth.users` belongs to
-- `supabase_auth_admin`, not to `postgres`. On most projects created after
-- GoTrue's schema was locked down, `postgres` has no DELETE on it, so a
-- SECURITY DEFINER function owned by postgres cannot remove the sign-in
-- record. This file therefore:
--
--   * erases everything in `public` (and the profile photo in storage) in one
--     transaction, then
--   * ATTEMPTS `DELETE FROM auth.users` inside a nested block, and
--   * REPORTS THE TRUTH in the envelope: `data.auth_user_deleted` and
--     `data.requires_auth_delete`, plus the warning `auth_user_not_deleted`.
--
-- Opening check 3 below prints, at apply time, which of the two worlds this
-- project is in, so the CTO learns it from the apply log and not from a
-- support ticket.
--
-- If `auth_user_deleted` comes back false the account is NOT yet deleted: the
-- credential still exists and a sign-in would succeed against a schema where
-- the person's `public.users` row is gone. Finishing it needs the service-role
-- key, which must never reach the app (`supabase_config.dart:21` has a
-- placeholder `serviceRoleKey` field that stays empty — CLAUDE.md). One of:
--
--   a. an Edge Function `delete-account`, invoked by the client straight after
--      this RPC with the user's JWT, which reads `auth.uid()` from the JWT,
--      checks `public.account_deletion_requests` has a row for that uid with
--      `completed_at IS NULL`, calls `auth.admin.deleteUser(uid)` with the
--      service-role key, and stamps `completed_at`. The tombstone is what makes
--      this safe: the edge function deletes only a uid the RPC has already
--      cleared, so a stolen JWT cannot use it to delete anyone else. **This is
--      the recommended path** and it is a CTO deploy, not a migration.
--   b. the CTO deleting the listed uids in the dashboard (Authentication →
--      Users) — fine for a handful, not a policy.
--
-- Until (a) exists, `account_deletion_requests` is the work list:
--   SELECT user_id, requested_at FROM public.account_deletion_requests
--   WHERE completed_at IS NULL ORDER BY requested_at;
--
-- **Tokens.** Deleting the `auth.users` row cascades `auth.sessions` and
-- `auth.refresh_tokens`, so no new access token can be minted — but an access
-- token already in the phone's memory stays valid until it expires (one hour
-- by default). The client contract therefore ends with `signOut()`, always,
-- whichever branch the envelope reports. Without it the app keeps a working
-- `auth.uid()` for up to an hour against a schema where that user's rows no
-- longer exist, and every own-row read returns empty.
--
-- ── 1. WHAT HAPPENS TO EACH THING THE USER LEAVES BEHIND ────────────────────
--
-- Every one of these is written out as its own statement in the function.
-- NOTHING here is left to an FK cascade, even where a cascade would do the
-- same thing, for three reasons: a cascade is invisible at the call site, the
-- FK could be changed by a later migration without anyone noticing this file,
-- and the per-table row counts are what the envelope reports back so the app
-- can show the user what was removed. (The cascades are still there as a
-- backstop: `public.users.id REFERENCES auth.users(id) ON DELETE CASCADE`, and
-- 13 tables reference `public.users(id)`.)
--
-- | thing                      | decision   | why                              |
-- |----------------------------|------------|----------------------------------|
-- | users                      | DELETE     | the profile IS the account       |
-- | customers                  | DELETE     | second profile table, same person|
-- | user_roles                 | DELETE     | role of a person who is gone     |
-- | reviews                    | DELETE     | `reviews.user_id` is NOT NULL, so|
-- |                            |            | it cannot be anonymised in place.|
-- |                            |            | Deleting re-scores the store     |
-- |                            |            | through the triggers that already|
-- |                            |            | cover DELETE (`tr_update_store_  |
-- |                            |            | stats`, `reviews_live_ranking_   |
-- |                            |            | delete`), which is correct: a    |
-- |                            |            | rank must not rest on the opinion|
-- |                            |            | of an account that no longer     |
-- |                            |            | exists                           |
-- | review_reactions,          | DELETE     | helpful votes; deleting them     |
-- | review_likes               |            | decrements `reviews.likes_count` |
-- |                            |            | via `review_reactions_sync_      |
-- |                            |            | helpful`, so no rank keeps a     |
-- |                            |            | boost from a deleted account     |
-- | likes                      | DELETE     | `likes_sync_post_count` corrects |
-- |                            |            | `posts.likes_count`              |
-- | favorites, saved_posts,    | DELETE     | private lists, no one else's     |
-- | store_follows, cart_items  |            | record depends on them           |
-- | notifications              | DELETE     | addressed to the person          |
-- | conversations (theirs)     | DELETE     | a conversation whose `user_id` is|
-- |                            |            | this person is private           |
-- |                            |            | correspondence between exactly   |
-- |                            |            | two parties, one of whom is      |
-- |                            |            | leaving; `messages` cascades     |
-- | conversations (others')    | KEPT, the  | ⚠ `participant_ids` holds BOTH   |
-- |                            | uid pulled | the shopper AND the store owner  |
-- |                            | out of     | (20260319_favorites_and_chat_    |
-- |                            | participant| hardening.sql:98-103). Deleting  |
-- |                            | _ids       | by `uid = ANY(participant_ids)`  |
-- |                            |            | would wipe EVERY chat a departing|
-- |                            |            | store owner's store ever had,    |
-- |                            |            | including other shoppers' words. |
-- |                            |            | Never do that                    |
-- | messages they sent         | DELETE     | `sender_id` is NOT NULL, so they |
-- |                            |            | cannot be anonymised. In a kept  |
-- |                            |            | conversation this leaves the     |
-- |                            |            | other side one-sided; warned as  |
-- |                            |            | `chat_history_one_sided`         |
-- | posts                      | KEPT,      | only a store owner can post      |
-- |                            | user_id    | (`posts_insert_author_store_     |
-- |                            | NULLed     | owner`) and the feed renders the |
-- |                            |            | STORE's name and avatar, never   |
-- |                            |            | the author's: a post is the      |
-- |                            |            | shop's voice, not the person's.  |
-- |                            |            | The FK is already ON DELETE SET  |
-- |                            |            | NULL; this does it explicitly    |
-- | orders                     | KEPT,      | **the café's and the             |
-- |                            | link       | marketplace's financial record.  |
-- |                            | anonymised | Never deleted.** `orders.user_id`|
-- |                            |            | is TEXT with no FK, so it can be |
-- |                            |            | set NULL in place. Money columns |
-- |                            |            | (`total_price`, `delivery_fee`,  |
-- |                            |            | `items`, `status`, timestamps)   |
-- |                            |            | are untouched; the personal      |
-- |                            |            | columns are cleared              |
-- | order_items, store_orders  | KEPT       | the goods and the store's half of|
-- |                            | untouched  | the record; neither names a user |
-- | user_orders                | DELETE     | the shopper's half of the join;  |
-- |                            |            | it is a pointer, not money       |
-- | table_orders               | KEPT,      | the café's till record; only the |
-- |                            | user_id    | `user_id` added by 20260914 links|
-- |                            | NULLed     | it to a person                   |
-- | cafe_rounds (0920)         | KEPT       | `submitted_by` is a till/guest   |
-- |                            |            | marker inside the financial      |
-- |                            |            | record; the tables are unapplied |
-- |                            |            | today, see §5                    |
-- | deliveries.driver_id       | SET NULL   | courier hook (M-16); no driver   |
-- |                            |            | app exists yet                   |
-- | table_reservations         | KEPT,      | the café's booking record;       |
-- |                            | user_id    | `contact_phone` is the person's  |
-- |                            | NULLed,    | number and goes. A future        |
-- |                            | phone      | booking becomes uncontactable —  |
-- |                            | cleared    | that is the price of deletion    |
-- | marketplace_idempotency_   | DELETE     | the stored `response` bodies hold|
-- | keys                       |            | whole checkout envelopes         |
-- | storage profile-images/    | DELETE     | a public bucket at a stable URL: |
-- | <uid>/…                    | (best      | an account whose avatar still    |
-- |                            | effort)    | resolves is not deleted. See §4  |
-- | storage review-images      | DELETE     | uploaded by this person, attached|
-- | owned by the uid           | (best      | to reviews that are going        |
-- |                            | effort)    |                                  |
-- | storage store-images,      | KEPT       | the shop's assets, not the       |
-- | product-images, post-media |            | person's                         |
-- | stores they own            | KEPT,      | see §2                           |
-- |                            | closed,    |                                  |
-- |                            | contact    |                                  |
-- |                            | cleared    |                                  |
--
-- `top_ranks` is not touched here. It is written only by the SECURITY DEFINER
-- ranking functions, both of which already score `WHERE s.is_active`
-- (20260912_refresh_top_ranks.sql:95, 20260916_live_ranking_trigger.sql:312).
-- Deleting the reviews fires `reviews_live_ranking_delete` in this same
-- transaction, and the `refresh_top_ranks` cron settles the rest within 15
-- minutes.
--
-- ── 2. A STORE OWNER CANNOT SIMPLY VANISH ───────────────────────────────────
--
-- `stores.owner_id` is a single TEXT column: a store has exactly one owner and
-- there is no way to hand it over. If the person were deleted while the store
-- were live, the store would keep taking orders with nobody able to sign in
-- and fulfil them — and it would keep its place on the board.
--
-- So deletion is BOTH refused and offered, in two steps, because a permanent
-- refusal would fail the Play requirement (there must be an in-app path) and
-- there is no "close my shop" control in the app today:
--
--   1. `p_close_stores => false` (the default) with a live store
--      -> refused, code `store_owner_must_close_store`, and — unusually for
--         this codebase — `data` IS POPULATED on the refusal, with
--         `data.stores[]` = {id, business_name}. `MarketplaceOperationResult
--         .fromMap` decodes `data` whether or not `success` is true
--         (operation_result.dart), so the client can name the shops in the
--         confirmation sheet without a second round trip.
--   2. `p_close_stores => true` -> every store they own is set
--      `is_active = false` and its `phone` / `email` are cleared, and the
--      deletion proceeds. `business_name` stays: it is the commercial name
--      printed on receipts the store's shoppers keep.
--
-- The store ROWS are never deleted. `orders.store_id` and `order_items
-- .store_id` point at them, and a deleted store would take the other side of
-- every sale with it.
--
-- One hard refusal that no flag overrides: `store_has_open_orders`, when a
-- store they own has an order that is not completed / cancelled / delivered.
-- Someone is waiting for that food. The owner clears it at the till and comes
-- back; the envelope lists the order numbers.
--
-- ── 3. THE SHOPPER'S OWN OPEN ORDERS ARE NOT A REFUSAL ──────────────────────
--
-- Deliberately. A shopper can only cancel up to `preparing`
-- (20260912_order_status_ladder.sql), so an `out_for_delivery` order would
-- lock them out of deleting their account for as long as the store took to
-- press a button — which is exactly the failure Play's requirement exists to
-- prevent. Their open orders are anonymised like the rest and reported as the
-- warning `open_orders_anonymised`, with the order references, so the client
-- can say "these orders may not reach you" before the user confirms.
--
-- The cost is real: `can_read_user_row`'s fulfilment clause
-- (20260912_protect_user_contact.sql) is what lets the store read the
-- shopper's phone, and after anonymisation there is no row to read and no
-- `delivery_address` on the order. **Decision for the CTO** (report, §Needs
-- from the CTO): denormalise name/phone onto `orders` at checkout so an
-- in-flight delivery survives its shopper's deletion. That means keeping
-- personal data after a deletion request, with a retention window, and is a
-- policy call, not an engineering one.
--
-- ── 4. STORAGE ──────────────────────────────────────────────────────────────
--
-- The avatar lives at `profile-images/<uid>/<ms>.jpg`
-- (`SupabaseStorageService.uploadProfileImage`) in a bucket that is
-- `public = true`. Deleting the `storage.objects` row makes the URL 404, which
-- is what matters. It is NOT a guarantee the bytes are gone: the Storage API
-- owns the object lifecycle, and rows removed behind its back can leave
-- orphaned blobs in the backend until a storage-side clean-up. Removing the
-- bytes properly is the same edge function as the auth row (`storage.remove`
-- with the service-role key). Said plainly here rather than implied.
--
-- The delete is guarded with `has_table_privilege` and wrapped: this project
-- can certainly MANAGE storage policies (20260914_scope_storage_objects.sql is
-- applied) but that is not the same privilege as DELETE on the rows, so the
-- function tests it rather than assuming, and downgrades to the warning
-- `profile_photo_not_removed`.
--
-- ⚠ The avatar is found by PATH (`profile-images/<uid>/…`), which is always
-- true. The review photo is found by `storage.objects.owner = uid`, which may
-- not be: `owner` is deprecated in newer storage versions in favour of
-- `owner_id` (TEXT), and it is NULL for objects some clients upload. If it is
-- NULL here, that leg quietly matches nothing and NO warning fires, because
-- the statement succeeds. **Run read-only check 10 before trusting it**; if
-- `with_owner` is 0 for review-images, review photos need the same edge
-- function as the auth row, and this file's storage leg covers avatars only.
--
-- ── 5. APPLY ORDER AND DEPENDENCIES ─────────────────────────────────────────
--
-- Independent of every other pending migration. It requires only columns that
-- are applied today (through `20260916_*`, plus `table_orders.user_id` from
-- 20260914). Columns that may or may not exist are handled at CALL time, not
-- apply time:
--
--   * `orders.delivery_street / delivery_area` (0916, applied) and
--     `orders.delivery_lat / delivery_lng` (0918, unapplied) are cleared only
--     if `information_schema` says they exist, via a SET list built per call.
--     That keeps one function correct on both sides of 0918.
--   * `cafe_rounds` / `cafe_round_lines` (0920, unapplied) are not referenced
--     at all. When those land, `cafe_rounds.submitted_by` (TEXT, the till or
--     guest marker) will hold departed uids inside closed tabs. That is the
--     financial record and stays; re-read this paragraph when applying the
--     café files and decide again.
--
-- Nothing degrades while this file is unapplied except the feature itself:
-- the RPC answers PGRST202 and Delete my account cannot ship.
--
-- One transaction. Re-runnable: CREATE TABLE IF NOT EXISTS, DROP POLICY IF
-- EXISTS, the overload loop, CREATE OR REPLACE.
-- ============================================================

BEGIN;

-- ── 1. Opening checks ───────────────────────────────────────────────────────

DO $do$
DECLARE
  v_missing TEXT;
  v_note    TEXT;
BEGIN
  -- Every column the function touches unconditionally.
  SELECT string_agg(req.t || '.' || req.c, ', ')
    INTO v_missing
  FROM (VALUES
    ('users', 'id'),
    ('customers', 'id'),
    ('user_roles', 'user_id'),
    ('stores', 'id'), ('stores', 'owner_id'), ('stores', 'business_name'),
    ('stores', 'is_active'), ('stores', 'phone'), ('stores', 'email'),
    ('stores', 'updated_at'),
    ('orders', 'id'), ('orders', 'user_id'), ('orders', 'store_id'),
    ('orders', 'status'), ('orders', 'order_number'),
    ('orders', 'delivery_address'), ('orders', 'notes'), ('orders', 'metadata'),
    ('user_orders', 'user_id'),
    ('order_items', 'order_id'),
    ('deliveries', 'driver_id'),
    ('reviews', 'user_id'),
    ('review_reactions', 'user_id'),
    ('review_likes', 'user_id'),
    ('likes', 'user_id'),
    ('posts', 'user_id'),
    ('saved_posts', 'user_id'),
    ('favorites', 'user_id'),
    ('store_follows', 'user_id'),
    ('cart_items', 'user_id'),
    ('conversations', 'user_id'), ('conversations', 'participant_ids'),
    ('messages', 'sender_id'),
    ('notifications', 'user_id'),
    ('table_orders', 'user_id'),
    ('table_reservations', 'user_id'), ('table_reservations', 'contact_phone'),
    ('marketplace_idempotency_keys', 'user_id')
  ) AS req (t, c)
  WHERE NOT EXISTS (
    SELECT 1 FROM information_schema.columns ic
    WHERE ic.table_schema = 'public'
      AND ic.table_name = req.t
      AND ic.column_name = req.c
  );
  IF v_missing IS NOT NULL THEN
    RAISE EXCEPTION 'delete_my_account aborted: missing column(s): %. table_orders.user_id comes from 20260914_scope_cafe_guest_tables.sql; everything else from 20260314_init_schema.sql and 20260318_marketplace_reliability.sql.', v_missing;
  END IF;

  -- `orders.user_id` must be TEXT, or `user_id = NULL` on a UUID column would
  -- still be right but the `= $1` comparison in the anonymise statement would
  -- raise 42883 at run time (trap 6: a text <> uuid comparison in plpgsql is
  -- only caught when it executes).
  SELECT ic.data_type INTO v_note
  FROM information_schema.columns ic
  WHERE ic.table_schema = 'public' AND ic.table_name = 'orders'
    AND ic.column_name = 'user_id';
  IF v_note IS DISTINCT FROM 'text' THEN
    RAISE EXCEPTION 'delete_my_account aborted: orders.user_id is % , expected text (20260316_fix_owner_id_type.sql).', v_note;
  END IF;

  -- The name must be free, or already an ordinary table of ours.
  IF to_regclass('public.account_deletion_requests') IS NOT NULL
     AND NOT EXISTS (
       SELECT 1 FROM pg_class c
       WHERE c.oid = to_regclass('public.account_deletion_requests')
         AND c.relkind = 'r'
     ) THEN
    RAISE EXCEPTION 'delete_my_account aborted: public.account_deletion_requests exists and is not an ordinary table.';
  END IF;
END $do$;

-- Check 2: can this project's `postgres` role remove the sign-in record?
-- A NOTICE, never an abort — the function works either way and reports which
-- world it is in. Read this line in the apply log: it decides whether the
-- `delete-account` edge function is optional or mandatory.
DO $do$
BEGIN
  IF to_regclass('auth.users') IS NULL THEN
    RAISE NOTICE 'AUTH DELETE: auth.users is not visible from here. delete_my_account will always report auth_user_deleted = false; an edge function with the service-role key is REQUIRED.';
  ELSIF has_table_privilege('auth.users', 'DELETE') THEN
    RAISE NOTICE 'AUTH DELETE: % can DELETE auth.users. delete_my_account will finish the job in one call (auth_user_deleted = true) and the edge function is a belt-and-braces backstop only.', current_user;
  ELSE
    RAISE NOTICE 'AUTH DELETE: % CANNOT delete auth.users (expected on Supabase: the schema belongs to supabase_auth_admin). Every call will report auth_user_deleted = false and the `delete-account` edge function is REQUIRED before Delete my account may ship. Work list: SELECT user_id FROM public.account_deletion_requests WHERE completed_at IS NULL;', current_user;
  END IF;
END $do$;

-- Check 3: the same question for the profile photo.
DO $do$
BEGIN
  IF to_regclass('storage.objects') IS NULL THEN
    RAISE NOTICE 'STORAGE DELETE: storage.objects is not visible; profile photos will be left behind (warning profile_photo_not_removed).';
  ELSIF has_table_privilege('storage.objects', 'DELETE') THEN
    RAISE NOTICE 'STORAGE DELETE: % can delete storage.objects rows; the avatar URL will 404 after a deletion. The bytes still need the Storage API to be reclaimed.', current_user;
  ELSE
    RAISE NOTICE 'STORAGE DELETE: % cannot delete storage.objects rows; avatars stay reachable at their public URL until the edge function removes them (warning profile_photo_not_removed).', current_user;
  END IF;
END $do$;

-- Check 4: report, do not abort, on the optional columns the SET list handles.
DO $do$
DECLARE
  v_absent TEXT;
BEGIN
  SELECT string_agg(c.name, ', ')
    INTO v_absent
  FROM (VALUES ('delivery_street'), ('delivery_area'),
               ('delivery_lat'), ('delivery_lng')) AS c (name)
  WHERE NOT EXISTS (
    SELECT 1 FROM information_schema.columns ic
    WHERE ic.table_schema = 'public' AND ic.table_name = 'orders'
      AND ic.column_name = c.name
  );
  IF v_absent IS NOT NULL THEN
    RAISE NOTICE 'orders has no %; delete_my_account skips those columns at call time and will pick them up automatically once 20260916/20260918 are applied.', v_absent;
  END IF;
END $do$;


-- ── 2. The tombstone ────────────────────────────────────────────────────────
-- What the edge function (or the CTO) works from, and what the client polls to
-- learn that the sign-in record is finally gone.
--
-- It holds NO personal data: a uuid, timestamps, row counts and the store ids
-- that were closed (store ids are public). Putting the email here so support
-- could "find the deleted account" would defeat the whole exercise.
--
-- No FK to auth.users or public.users: both rows are meant to be gone.

CREATE TABLE IF NOT EXISTS public.account_deletion_requests (
  user_id           UUID PRIMARY KEY,
  requested_at      TIMESTAMPTZ NOT NULL DEFAULT now(),
  auth_user_deleted BOOLEAN     NOT NULL DEFAULT FALSE,
  completed_at      TIMESTAMPTZ,
  removed           JSONB       NOT NULL DEFAULT '{}'::jsonb,
  stores_closed     UUID[]      NOT NULL DEFAULT ARRAY[]::UUID[],
  notes             TEXT        NOT NULL DEFAULT ''
);

CREATE INDEX IF NOT EXISTS idx_account_deletion_requests_pending
  ON public.account_deletion_requests (requested_at)
  WHERE completed_at IS NULL;

COMMENT ON TABLE public.account_deletion_requests IS
  'One row per delete_my_account call. completed_at IS NULL means the auth.users row still exists and the account is NOT yet deleted. Contains no personal data. 20260921_delete_my_account.sql';

-- Access rules, closed by default (README: every new table gets RLS in the
-- same migration). Written ONLY by the SECURITY DEFINER function below, which
-- runs as the table's owner and so is not subject to these policies.
ALTER TABLE public.account_deletion_requests ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "account_deletion_requests_select_own"
  ON public.account_deletion_requests;
CREATE POLICY "account_deletion_requests_select_own"
  ON public.account_deletion_requests
  FOR SELECT
  USING (auth.uid() = user_id);

-- No INSERT / UPDATE / DELETE policy exists, on purpose: a client must not be
-- able to forge a pending deletion for anybody, because the edge function
-- trusts this table.
REVOKE ALL ON TABLE public.account_deletion_requests FROM PUBLIC;
REVOKE ALL ON TABLE public.account_deletion_requests FROM anon;
REVOKE ALL ON TABLE public.account_deletion_requests FROM authenticated;
GRANT SELECT ON TABLE public.account_deletion_requests TO authenticated;

DO $do$
BEGIN
  EXECUTE 'ALTER TABLE public.account_deletion_requests OWNER TO postgres';
EXCEPTION WHEN insufficient_privilege OR undefined_object THEN
  RAISE NOTICE 'Could not set owner on account_deletion_requests; verify manually.';
END $do$;


-- ── 3. Drop every overload of the function name (PGRST203) ──────────────────
-- No earlier version exists; the loop runs anyway, so that the day this
-- function gains a parameter the pattern is already here (trap 2).

DO $do$
DECLARE
  v_sig TEXT;
BEGIN
  FOR v_sig IN
    SELECT p.oid::regprocedure::text
    FROM pg_proc p
    JOIN pg_namespace n ON n.oid = p.pronamespace
    WHERE n.nspname = 'public' AND p.proname = 'delete_my_account'
  LOOP
    EXECUTE 'DROP FUNCTION IF EXISTS ' || v_sig;
  END LOOP;
END $do$;


-- ── 4. delete_my_account ────────────────────────────────────────────────────
--
-- The user is taken from `auth.uid()` and from nowhere else. There is NO
-- p_user_id parameter and there must never be one: with SECURITY DEFINER
-- rights, a uid parameter would be an "delete any account" endpoint for every
-- signed-in caller. The only inputs are the two booleans, and neither of them
-- can name a different person.
--
-- All-or-nothing: the outer EXCEPTION handler rolls the whole function's work
-- back to the entry point, so a failure half-way leaves the account exactly as
-- it was. The two nested blocks (auth, storage) are the deliberate exceptions —
-- each catches its own privilege error so that a locked-down `auth` schema
-- does not undo an otherwise complete erasure.

CREATE OR REPLACE FUNCTION public.delete_my_account(
  p_confirm       BOOLEAN DEFAULT FALSE,
  p_close_stores  BOOLEAN DEFAULT FALSE
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $fn$
DECLARE
  v_uid          UUID := auth.uid();
  v_uid_text     TEXT;
  v_warnings     JSONB := '[]'::jsonb;
  v_counts       JSONB := '{}'::jsonb;
  v_n            BIGINT;
  v_store_ids    UUID[];
  v_live_stores  JSONB;
  v_busy_orders  JSONB;
  v_open_orders  JSONB;
  v_closed       UUID[] := ARRAY[]::UUID[];
  v_orders_anon  BIGINT := 0;
  v_storage_gone BIGINT := 0;
  v_auth_deleted BOOLEAN := FALSE;
  v_sets         TEXT;
  v_col          TEXT;
BEGIN
  -- ── guard: signed in ──────────────────────────────────────────────────────
  IF v_uid IS NULL THEN
    RETURN jsonb_build_object(
      'success', false, 'status', 'error', 'data', NULL, 'warnings', '[]'::jsonb,
      'error', jsonb_build_object(
        'code', 'unauthorized',
        'message', 'You are not signed in.',
        'action', 'Sign in again before deleting your account.'));
  END IF;

  v_uid_text := v_uid::text;

  -- ── guard: explicit confirmation ──────────────────────────────────────────
  -- A boolean, not a typed word, because the app is bilingual and a typed
  -- 'DELETE' cannot be asked for in Arabic without shipping an English word.
  IF p_confirm IS NOT TRUE THEN
    RETURN jsonb_build_object(
      'success', false, 'status', 'error', 'data', NULL, 'warnings', '[]'::jsonb,
      'error', jsonb_build_object(
        'code', 'confirmation_required',
        'message', 'Deleting your account cannot be undone.',
        'action', 'Ask the user to confirm, then call again with p_confirm = true.'));
  END IF;

  -- ── the stores they own ───────────────────────────────────────────────────
  -- stores.owner_id is TEXT, auth.uid() is UUID (trap 6).
  SELECT COALESCE(array_agg(s.id), ARRAY[]::UUID[]),
         jsonb_agg(jsonb_build_object('id', s.id, 'business_name', s.business_name))
           FILTER (WHERE s.is_active)
    INTO v_store_ids, v_live_stores
  FROM public.stores s
  WHERE s.owner_id = v_uid_text;

  -- Hard refusal: somebody is waiting for an order from their store. No flag
  -- overrides this one.
  IF array_length(v_store_ids, 1) IS NOT NULL THEN
    SELECT jsonb_agg(jsonb_build_object(
             'order_id', o.id,
             'order_number', o.order_number,
             'store_id', o.store_id,
             'status', o.status))
      INTO v_busy_orders
    FROM public.orders o
    WHERE o.store_id = ANY (v_store_ids)
      AND lower(btrim(COALESCE(o.status, ''))) NOT IN ('completed', 'cancelled', 'delivered');

    IF v_busy_orders IS NOT NULL THEN
      RETURN jsonb_build_object(
        'success', false, 'status', 'error', 'warnings', '[]'::jsonb,
        'data', jsonb_build_object('open_orders', v_busy_orders),
        'error', jsonb_build_object(
          'code', 'store_has_open_orders',
          'message', 'Your store still has orders that are not finished.',
          'action', 'Complete or cancel them at the till, then delete your account.'));
    END IF;
  END IF;

  -- Consent gate: a live store must be closed first, and the user must say so.
  IF v_live_stores IS NOT NULL AND p_close_stores IS NOT TRUE THEN
    RETURN jsonb_build_object(
      'success', false, 'status', 'error', 'warnings', '[]'::jsonb,
      'data', jsonb_build_object('stores', v_live_stores),
      'error', jsonb_build_object(
        'code', 'store_owner_must_close_store',
        'message', 'Your store is still open. Deleting your account closes it for good.',
        'action', 'Confirm, then call again with p_close_stores = true.'));
  END IF;

  -- ── close the stores ──────────────────────────────────────────────────────
  -- The rows stay: orders and order_items point at them. `business_name` stays
  -- (it is on receipts shoppers keep); the owner's phone and email go.
  IF v_live_stores IS NOT NULL THEN
    WITH closed AS (
      UPDATE public.stores s
      SET is_active = FALSE,
          phone = '',
          email = '',
          updated_at = now()
      WHERE s.owner_id = v_uid_text
        AND s.is_active
      RETURNING s.id
    )
    SELECT COALESCE(array_agg(closed.id), ARRAY[]::UUID[]) INTO v_closed FROM closed;

    v_warnings := v_warnings || to_jsonb(
      'store_closed: ' || COALESCE(array_length(v_closed, 1), 0)::text ||
      ' store(s) were closed and will not appear on the board again.');
  END IF;

  -- Stores that were already inactive keep their contact details cleared too:
  -- they belong to a person who is leaving.
  UPDATE public.stores s
  SET phone = '', email = '', updated_at = now()
  WHERE s.owner_id = v_uid_text
    AND (COALESCE(s.phone, '') <> '' OR COALESCE(s.email, '') <> '');

  IF array_length(v_store_ids, 1) IS NOT NULL THEN
    v_warnings := v_warnings || to_jsonb(
      ('store_kept_as_sales_record: the shop''s sales history is kept; its page is closed and nobody can sign in to it again.')::text);
  END IF;

  -- ── the shopper's own open orders: a warning, never a refusal (§3) ────────
  SELECT jsonb_agg(jsonb_build_object(
           'order_id', o.id,
           'order_number', o.order_number,
           'store_id', o.store_id,
           'status', o.status))
    INTO v_open_orders
  FROM public.orders o
  WHERE o.user_id = v_uid_text
    AND lower(btrim(COALESCE(o.status, ''))) NOT IN ('completed', 'cancelled', 'delivered');

  IF v_open_orders IS NOT NULL THEN
    v_warnings := v_warnings || to_jsonb(
      'open_orders_anonymised: ' || jsonb_array_length(v_open_orders)::text ||
      ' order(s) are still open. The store will no longer have your name, phone number or address for them.');
  END IF;

  -- ── private lists and reactions ───────────────────────────────────────────

  WITH gone AS (DELETE FROM public.cart_items WHERE user_id = v_uid RETURNING 1)
  SELECT count(*) INTO v_n FROM gone;
  v_counts := v_counts || jsonb_build_object('cart_items', v_n);

  WITH gone AS (DELETE FROM public.favorites WHERE user_id = v_uid RETURNING 1)
  SELECT count(*) INTO v_n FROM gone;
  v_counts := v_counts || jsonb_build_object('favorites', v_n);

  WITH gone AS (DELETE FROM public.saved_posts WHERE user_id = v_uid RETURNING 1)
  SELECT count(*) INTO v_n FROM gone;
  v_counts := v_counts || jsonb_build_object('saved_posts', v_n);

  WITH gone AS (DELETE FROM public.store_follows WHERE user_id = v_uid RETURNING 1)
  SELECT count(*) INTO v_n FROM gone;
  v_counts := v_counts || jsonb_build_object('store_follows', v_n);

  -- `likes_sync_post_count` corrects posts.likes_count on each delete.
  WITH gone AS (DELETE FROM public.likes WHERE user_id = v_uid RETURNING 1)
  SELECT count(*) INTO v_n FROM gone;
  v_counts := v_counts || jsonb_build_object('likes', v_n);

  -- `review_reactions_sync_helpful` corrects reviews.likes_count, so no
  -- store's helpfulnessBoost keeps resting on a deleted account's vote.
  WITH gone AS (DELETE FROM public.review_reactions WHERE user_id = v_uid RETURNING 1)
  SELECT count(*) INTO v_n FROM gone;
  v_counts := v_counts || jsonb_build_object('review_reactions', v_n);

  WITH gone AS (DELETE FROM public.review_likes WHERE user_id = v_uid RETURNING 1)
  SELECT count(*) INTO v_n FROM gone;
  v_counts := v_counts || jsonb_build_object('review_likes', v_n);

  WITH gone AS (DELETE FROM public.notifications WHERE user_id = v_uid RETURNING 1)
  SELECT count(*) INTO v_n FROM gone;
  v_counts := v_counts || jsonb_build_object('notifications', v_n);

  -- ── reviews ───────────────────────────────────────────────────────────────
  -- Fires tr_update_store_stats (row) and reviews_live_ranking_delete
  -- (statement) in this transaction: the stores they reviewed are re-scored
  -- and their categories re-ranked before this function returns.
  WITH gone AS (DELETE FROM public.reviews WHERE user_id = v_uid RETURNING 1)
  SELECT count(*) INTO v_n FROM gone;
  v_counts := v_counts || jsonb_build_object('reviews', v_n);

  -- ── chat ──────────────────────────────────────────────────────────────────
  -- Their own conversations first; `messages` cascades from them.
  WITH gone AS (DELETE FROM public.conversations WHERE user_id = v_uid RETURNING 1)
  SELECT count(*) INTO v_n FROM gone;
  v_counts := v_counts || jsonb_build_object('conversations', v_n);

  -- Then anything they said in a conversation that BELONGS TO SOMEBODY ELSE
  -- (the store side of a chat, when the person leaving is the store owner).
  -- `messages.sender_id` is NOT NULL, so these cannot be anonymised in place.
  WITH gone AS (DELETE FROM public.messages WHERE sender_id = v_uid RETURNING 1)
  SELECT count(*) INTO v_n FROM gone;
  v_counts := v_counts || jsonb_build_object('messages', v_n);

  IF v_n > 0 THEN
    v_warnings := v_warnings || to_jsonb(
      ('chat_history_one_sided: replies you sent from a shop are removed from chats that belong to other people, so those chats will read one-sided.')::text);
  END IF;

  -- ⚠ NEVER `DELETE ... WHERE v_uid = ANY(participant_ids)`. participant_ids
  -- holds the shopper AND the store owner, so that would destroy every chat
  -- the shop ever had, including other shoppers' words. Pull the uid out and
  -- leave the row.
  WITH freed AS (
    UPDATE public.conversations
    SET participant_ids = array_remove(participant_ids, v_uid)
    WHERE v_uid = ANY (participant_ids)
    RETURNING 1
  )
  SELECT count(*) INTO v_n FROM freed;
  v_counts := v_counts || jsonb_build_object('conversations_unlinked', v_n);

  -- ── things that stay, with the person taken out ───────────────────────────

  -- Posts are the shop's voice (see the table in the header).
  WITH freed AS (
    UPDATE public.posts SET user_id = NULL WHERE user_id = v_uid RETURNING 1
  )
  SELECT count(*) INTO v_n FROM freed;
  v_counts := v_counts || jsonb_build_object('posts_unlinked', v_n);

  WITH freed AS (
    UPDATE public.deliveries SET driver_id = NULL WHERE driver_id = v_uid RETURNING 1
  )
  SELECT count(*) INTO v_n FROM freed;
  v_counts := v_counts || jsonb_build_object('deliveries_unlinked', v_n);

  WITH freed AS (
    UPDATE public.table_reservations
    SET user_id = NULL, contact_phone = ''
    WHERE user_id = v_uid
    RETURNING 1
  )
  SELECT count(*) INTO v_n FROM freed;
  v_counts := v_counts || jsonb_build_object('table_reservations_unlinked', v_n);

  WITH freed AS (
    UPDATE public.table_orders SET user_id = NULL
    WHERE user_id = v_uid_text
    RETURNING 1
  )
  SELECT count(*) INTO v_n FROM freed;
  v_counts := v_counts || jsonb_build_object('table_orders_unlinked', v_n);

  -- ── orders: the financial record, kept, link anonymised ───────────────────
  -- The SET list is built per call so that one function is correct both before
  -- and after 20260918_checkout_rounding_location.sql adds delivery_lat/lng.
  --
  -- `metadata` is MERGED, never replaced: 20260920's partial unique index
  -- idx_orders_one_open_tab_per_table is keyed on metadata->>'table_id' /
  -- 'tableId', so replacing the object would silently change which rows that
  -- index covers on an open café tab. Named contact keys are subtracted; the
  -- rest of the bag is left exactly as it is.
  v_sets :=
    'user_id = NULL, '
    || 'delivery_address = '''', '
    || 'notes = '''', '
    || 'metadata = (COALESCE(metadata, ''{}''::jsonb) '
    || '  - ''customer_name'' - ''customerName'' - ''customer_phone'' '
    || '  - ''customerPhone'' - ''phone'' - ''user_name'' - ''userName'' '
    || '  - ''user_email'' - ''email'' - ''delivery_address'' - ''address'' '
    || '  - ''contact'' - ''contact_phone'' - ''contactPhone'') '
    || '  || jsonb_build_object(''account_deleted'', true, '
    || '                        ''anonymised_at'', to_jsonb(now()))';

  FOREACH v_col IN ARRAY ARRAY['delivery_street', 'delivery_area',
                               'delivery_lat', 'delivery_lng'] LOOP
    IF EXISTS (
      SELECT 1 FROM information_schema.columns ic
      WHERE ic.table_schema = 'public' AND ic.table_name = 'orders'
        AND ic.column_name = v_col
    ) THEN
      -- NULL, not '': the 0916 CHECKs refuse a blank street or area.
      v_sets := v_sets || ', ' || quote_ident(v_col) || ' = NULL';
    END IF;
  END LOOP;

  EXECUTE 'UPDATE public.orders SET ' || v_sets || ' WHERE user_id = $1'
    USING v_uid_text;
  GET DIAGNOSTICS v_orders_anon = ROW_COUNT;

  -- The shopper's half of the order join is a pointer, not money.
  WITH gone AS (DELETE FROM public.user_orders WHERE user_id = v_uid RETURNING 1)
  SELECT count(*) INTO v_n FROM gone;
  v_counts := v_counts || jsonb_build_object('user_orders', v_n);

  -- Stored RPC responses hold whole checkout envelopes.
  WITH gone AS (
    DELETE FROM public.marketplace_idempotency_keys
    WHERE user_id = v_uid_text
    RETURNING 1
  )
  SELECT count(*) INTO v_n FROM gone;
  v_counts := v_counts || jsonb_build_object('idempotency_keys', v_n);

  -- ── the profile photo (best effort, §4) ───────────────────────────────────
  IF to_regclass('storage.objects') IS NOT NULL
     AND has_table_privilege('storage.objects', 'DELETE') THEN
    BEGIN
      WITH gone AS (
        DELETE FROM storage.objects o
        WHERE (o.bucket_id = 'profile-images'
               AND (storage.foldername(o.name))[1] = v_uid_text)
           OR (o.bucket_id = 'review-images' AND o.owner = v_uid)
        RETURNING 1
      )
      SELECT count(*) INTO v_storage_gone FROM gone;
    EXCEPTION
      WHEN insufficient_privilege OR undefined_table OR undefined_column
        OR undefined_function THEN
        v_storage_gone := 0;
        v_warnings := v_warnings || to_jsonb(
          ('profile_photo_not_removed: your photo could not be removed from storage here and is still on a public URL until it is cleared server-side.')::text);
    END;
  ELSE
    v_warnings := v_warnings || to_jsonb(
      ('profile_photo_not_removed: your photo could not be removed from storage here and is still on a public URL until it is cleared server-side.')::text);
  END IF;

  -- ── the profile rows ──────────────────────────────────────────────────────

  WITH gone AS (DELETE FROM public.user_roles WHERE user_id = v_uid RETURNING 1)
  SELECT count(*) INTO v_n FROM gone;
  v_counts := v_counts || jsonb_build_object('user_roles', v_n);

  WITH gone AS (DELETE FROM public.customers WHERE id = v_uid RETURNING 1)
  SELECT count(*) INTO v_n FROM gone;
  v_counts := v_counts || jsonb_build_object('customers', v_n);

  WITH gone AS (DELETE FROM public.users WHERE id = v_uid RETURNING 1)
  SELECT count(*) INTO v_n FROM gone;
  v_counts := v_counts || jsonb_build_object('users', v_n);

  -- ── the sign-in record (§0) ───────────────────────────────────────────────
  -- Nested so that a locked-down auth schema costs us a warning, not the whole
  -- erasure. Deleting the row cascades auth.identities / sessions /
  -- refresh_tokens; an access token already issued lives until it expires,
  -- which is why the client must sign out.
  BEGIN
    DELETE FROM auth.users au WHERE au.id = v_uid;
    GET DIAGNOSTICS v_n = ROW_COUNT;
    v_auth_deleted := (v_n > 0);
  EXCEPTION
    WHEN insufficient_privilege OR undefined_table OR undefined_object THEN
      v_auth_deleted := FALSE;
  END;

  IF NOT v_auth_deleted THEN
    v_warnings := v_warnings || to_jsonb(
      ('auth_user_not_deleted: your data is gone, but the sign-in record itself has to be removed by the server. It is queued.')::text);
  END IF;

  -- ── the tombstone ─────────────────────────────────────────────────────────
  -- Every column on the conflict path is MONOTONIC. A second call (the client
  -- still holds a valid access token, signed-in test b) finds nothing left to
  -- delete, so its `removed` is all zeroes and its `stores_closed` is empty:
  -- plain `EXCLUDED` assignment, or `adr.removed || EXCLUDED.removed`, would
  -- overwrite the real audit record with zeroes and flip auth_user_deleted
  -- back to false. The first call's figures are the true ones and they win.
  INSERT INTO public.account_deletion_requests AS adr (
    user_id, requested_at, auth_user_deleted, completed_at, removed, stores_closed
  )
  VALUES (
    v_uid, now(), v_auth_deleted,
    CASE WHEN v_auth_deleted THEN now() ELSE NULL END,
    v_counts, v_closed
  )
  ON CONFLICT (user_id) DO UPDATE
  SET auth_user_deleted = adr.auth_user_deleted OR EXCLUDED.auth_user_deleted,
      completed_at      = COALESCE(adr.completed_at, EXCLUDED.completed_at),
      removed           = CASE WHEN adr.removed = '{}'::jsonb
                               THEN EXCLUDED.removed ELSE adr.removed END,
      stores_closed     = CASE WHEN COALESCE(array_length(adr.stores_closed, 1), 0) = 0
                               THEN EXCLUDED.stores_closed ELSE adr.stores_closed END;

  RETURN jsonb_build_object(
    'success', true, 'status', 'success', 'error', NULL,
    'warnings', v_warnings,
    'data', jsonb_build_object(
      'user_id', v_uid,
      'auth_user_deleted', v_auth_deleted,
      'requires_auth_delete', NOT v_auth_deleted,
      'must_sign_out', true,
      'removed', v_counts,
      'orders_anonymised', v_orders_anon,
      'stores_closed', to_jsonb(v_closed),
      'storage_objects_removed', v_storage_gone,
      'requested_at', now()));
EXCEPTION
  WHEN OTHERS THEN
    RETURN jsonb_build_object(
      'success', false, 'status', 'error', 'data', NULL, 'warnings', '[]'::jsonb,
      'error', jsonb_build_object(
        'code', 'account_delete_internal_failure',
        'message', 'Your account could not be deleted.',
        'action', 'Nothing was changed. Try again, and tell support if it keeps failing.',
        'sqlstate', SQLSTATE));
END;
$fn$;

-- Not inside an exception handler: if this fails the file stops. A function
-- that deletes rows across the whole schema must run as postgres or it does
-- nothing useful.
ALTER FUNCTION public.delete_my_account(BOOLEAN, BOOLEAN) OWNER TO postgres;

REVOKE ALL ON FUNCTION public.delete_my_account(BOOLEAN, BOOLEAN) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.delete_my_account(BOOLEAN, BOOLEAN) FROM anon;
GRANT EXECUTE ON FUNCTION public.delete_my_account(BOOLEAN, BOOLEAN) TO authenticated;

COMMENT ON FUNCTION public.delete_my_account(BOOLEAN, BOOLEAN) IS
  'Deletes the CALLER''S own account (auth.uid(), never a parameter). Orders are kept and anonymised; a live store must be closed first (store_owner_must_close_store) and open store orders refuse outright (store_has_open_orders). Returns the marketplace envelope; data.auth_user_deleted says whether the sign-in record itself went. 20260921_delete_my_account.sql';


-- ── 5. Closing assertion ────────────────────────────────────────────────────

DO $do$
DECLARE
  v_bad TEXT;
BEGIN
  IF (SELECT count(*) FROM pg_proc p
      JOIN pg_namespace n ON n.oid = p.pronamespace
      WHERE n.nspname = 'public' AND p.proname = 'delete_my_account') <> 1 THEN
    RAISE EXCEPTION 'delete_my_account aborted: exactly one signature is required (PGRST203).';
  END IF;

  SELECT string_agg(
           format('%s (security definer: %s, owner: %s)',
                  p.oid::regprocedure, p.prosecdef, pg_get_userbyid(p.proowner)),
           '; ')
    INTO v_bad
  FROM pg_proc p
  JOIN pg_namespace n ON n.oid = p.pronamespace
  WHERE n.nspname = 'public'
    AND p.proname = 'delete_my_account'
    AND (NOT p.prosecdef OR pg_get_userbyid(p.proowner) <> 'postgres');
  IF v_bad IS NOT NULL THEN
    RAISE EXCEPTION 'delete_my_account aborted: wrong rights: %', v_bad;
  END IF;

  -- The function must never take a user id.
  --
  -- FIXED 2026-10-03 (lead): this guard used
  -- `pg_get_function_identity_arguments(p.oid) <> 'boolean, boolean'`, which
  -- **always** fired and made the whole file impossible to apply — the CTO hit
  -- it in the SQL editor and the transaction rolled back, so nothing was ever
  -- created. That function returns the argument list WITH the parameter names
  -- ('p_confirm boolean, p_close_stores boolean' here), not the bare types, so
  -- the comparison could never be equal. `oidvectortypes(proargtypes)` is the
  -- one that yields 'boolean, boolean', and it is what this file's sibling
  -- 20260922_pos_close_tab.sql already uses for the same kind of assertion.
  -- The intent is unchanged: refuse any signature that could name a victim.
  IF EXISTS (
    SELECT 1 FROM pg_proc p
    JOIN pg_namespace n ON n.oid = p.pronamespace
    WHERE n.nspname = 'public' AND p.proname = 'delete_my_account'
      AND oidvectortypes(p.proargtypes) <> 'boolean, boolean'
  ) THEN
    RAISE EXCEPTION 'delete_my_account aborted: the signature must be (boolean, boolean), found (%); a user-id parameter would make this a delete-anybody endpoint.',
      (SELECT oidvectortypes(p.proargtypes) FROM pg_proc p
       JOIN pg_namespace n ON n.oid = p.pronamespace
       WHERE n.nspname = 'public' AND p.proname = 'delete_my_account' LIMIT 1);
  END IF;

  -- anon must not be able to call it.
  IF has_function_privilege('anon', 'public.delete_my_account(boolean, boolean)', 'EXECUTE') THEN
    RAISE EXCEPTION 'delete_my_account aborted: anon can execute delete_my_account.';
  END IF;

  -- The tombstone must be closed by default.
  IF NOT EXISTS (
    SELECT 1 FROM pg_class c
    WHERE c.oid = 'public.account_deletion_requests'::regclass AND c.relrowsecurity
  ) THEN
    RAISE EXCEPTION 'delete_my_account aborted: RLS is off on account_deletion_requests.';
  END IF;

  SELECT string_agg(pol.polname, ', ')
    INTO v_bad
  FROM pg_policy pol
  WHERE pol.polrelid = 'public.account_deletion_requests'::regclass
    AND pol.polcmd <> 'r';
  IF v_bad IS NOT NULL THEN
    RAISE EXCEPTION 'delete_my_account aborted: account_deletion_requests must have no write policy, found: %', v_bad;
  END IF;
END $do$;

COMMIT;

NOTIFY pgrst, 'reload schema';


-- ============================================================
-- READ-ONLY CHECKS, after applying (run one at a time)
-- ============================================================
--
-- 1. One signature, definer, owner postgres, authenticated only:
--      SELECT p.oid::regprocedure, p.prosecdef, pg_get_userbyid(p.proowner),
--             p.proconfig, p.proacl
--      FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace
--      WHERE n.nspname = 'public' AND p.proname = 'delete_my_account';
--    Expect 1 row: true, postgres, {search_path=public, pg_temp}, an ACL with
--    authenticated=X and no anon and no bare =X (PUBLIC).
--
-- 2. Does THIS project let SQL remove the sign-in record? (the apply-log
--    NOTICE again, runnable on its own)
--      SELECT current_user,
--             to_regclass('auth.users') IS NOT NULL      AS auth_visible,
--             has_table_privilege('auth.users','DELETE') AS can_delete_auth,
--             has_table_privilege('storage.objects','DELETE') AS can_delete_objects;
--    `can_delete_auth = false` means the edge function is MANDATORY before the
--    client ships the button.
--
-- 3. The tombstone is closed:
--      SELECT relrowsecurity, relforcerowsecurity FROM pg_class
--      WHERE oid = 'public.account_deletion_requests'::regclass;
--      SELECT polname, polcmd, pg_get_expr(polqual, polrelid)
--      FROM pg_policy WHERE polrelid = 'public.account_deletion_requests'::regclass;
--    Expect relrowsecurity true and exactly one policy, polcmd 'r'.
--
-- 4. Which optional order columns the SET list will clear here:
--      SELECT column_name FROM information_schema.columns
--      WHERE table_schema='public' AND table_name='orders'
--        AND column_name IN ('delivery_street','delivery_area','delivery_lat','delivery_lng');
--
-- 5. How many accounts would hit each refusal today (nothing is written):
--      SELECT count(*) FILTER (WHERE live_stores > 0)  AS would_need_close,
--             count(*) FILTER (WHERE busy_orders > 0)  AS would_be_refused
--      FROM (
--        SELECT u.id,
--               (SELECT count(*) FROM public.stores s
--                 WHERE s.owner_id = u.id::text AND s.is_active) AS live_stores,
--               (SELECT count(*) FROM public.orders o
--                  JOIN public.stores s ON s.id = o.store_id
--                 WHERE s.owner_id = u.id::text
--                   AND lower(btrim(coalesce(o.status,''))) NOT IN
--                       ('completed','cancelled','delivered')) AS busy_orders
--        FROM public.users u
--      ) q;
--
-- 6. Statuses actually in use, to prove the open/closed split above is right:
--      SELECT lower(btrim(status)), count(*) FROM public.orders GROUP BY 1 ORDER BY 2 DESC;
--
-- 7. participant_ids really does hold two people (the reason the chat rule is
--    what it is):
--      SELECT array_length(participant_ids,1) AS n, count(*)
--      FROM public.conversations GROUP BY 1 ORDER BY 1;
--    Expect a large bucket at n = 2.
--
-- 8. The work list for the edge function (empty until someone deletes):
--      SELECT user_id, requested_at, auth_user_deleted
--      FROM public.account_deletion_requests
--      WHERE completed_at IS NULL ORDER BY requested_at;
--
-- 9. A full dry run against a REAL account, rolled back — the one check worth
--    the trouble, because it exercises every statement:
--      BEGIN;
--        SET LOCAL role postgres;
--        -- pick a disposable account:
--        SELECT id, email FROM auth.users ORDER BY created_at DESC LIMIT 5;
--        -- stand in for auth.uid():
--        SELECT set_config('request.jwt.claims',
--                          json_build_object('sub','<uid>','role','authenticated')::text,
--                          true);
--        SELECT public.delete_my_account(p_confirm => true, p_close_stores => true);
--      ROLLBACK;
--    Read the envelope: success, the warnings, `removed`, `orders_anonymised`,
--    and above all `auth_user_deleted`. ROLLBACK undoes everything, including
--    the tombstone.
--
-- 10. Is `storage.objects.owner` actually populated? (§4 — the review-photo
--     leg is silent when it is not):
--      SELECT bucket_id, count(*) AS objects, count(owner) AS with_owner
--      FROM storage.objects
--      WHERE bucket_id IN ('profile-images', 'review-images')
--      GROUP BY 1 ORDER BY 1;
--    `with_owner` = 0 on review-images means this file removes avatars only
--    and review photos must go through the edge function. (The avatar leg is
--    matched by path and does not depend on `owner`.)
--
-- ============================================================
-- SIGNED-IN TESTS (these WRITE; use throwaway accounts)
-- ============================================================
--
--  a. Plain shopper, no store, no open order: call with p_confirm = true.
--     Expect success; their reviews, favourites, cart, chats and notifications
--     are gone; their past orders are still in the store's list with no name,
--     no phone and no address; the store's rating has moved by exactly the
--     reviews that went.
--  b. The same account calls again from the still-valid access token: expect
--     success with everything at zero (idempotent) — and confirm the client
--     signed out instead of making that call.
--  c. p_confirm omitted -> confirmation_required, and NOTHING was written
--     (re-read their cart).
--  d. Store owner with a LIVE store, p_close_stores = false ->
--     store_owner_must_close_store, and data.stores names the shop.
--  e. The same owner with an OPEN order on that store ->
--     store_has_open_orders, whatever p_close_stores says. Complete it at the
--     till, then (d) again.
--  f. Store owner, p_close_stores = true -> success; the store disappears from
--     Ranked and from Search within 15 minutes (refresh_top_ranks), its page
--     is closed, its past orders and order_items are intact, its posts are
--     still there with no author, and `stores.phone` / `email` are blank.
--  g. A shopper who had chatted with that shop: their conversation still
--     exists, the shop's replies are gone (chat_history_one_sided), and
--     opening the chat does not crash.
--  h. Another shopper's chat with the SAME shop is untouched — the check that
--     the participant_ids rule held.
--  i. Sign in again with the same email: a NEW account (new uid), empty
--     profile. If `auth_user_deleted` was false, the OLD uid signs in and the
--     app finds no public.users row: that is the state the edge function
--     exists to prevent, and it is why the button must not ship until check 2
--     says the auth row goes.
--  j. Read `public.account_deletion_requests` as another signed-in user ->
--     zero rows (RLS).
--  k. `POST /rest/v1/rpc/delete_my_account` with the anon key -> 42501/401.
-- ============================================================
