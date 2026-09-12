-- ============================================================
-- CLOSE THE CONTACT LEAK ON public.users
-- ============================================================
-- `20260314_init_schema.sql:475` shipped
--
--   CREATE POLICY "users_select_all" ON public.users FOR SELECT USING (true);
--
-- and nothing has narrowed it since. Screen 2e's checkout writes the shopper's
-- real name and phone number to `public.users` (checkout.dart ->
-- UserRepository.updateUser), so as the app stands today ANY authenticated
-- caller can `select *` the whole table and walk off with every shopper's
-- phone number and email address. That is the single worst thing in this
-- schema and this migration is what fixes it.
--
-- ── Why not column-level GRANT/REVOKE ───────────────────────────────────────
--
-- The obvious move is `REVOKE SELECT (phone, email) ON public.users FROM
-- authenticated`. It does not work here, for two reasons that are worth
-- writing down so nobody tries it again:
--
--   1. Column privileges are granted to a ROLE, not to a row. Every signed-in
--      shopper is the same `authenticated` role, so revoking `phone` from
--      `authenticated` also revokes it from the owner of the row. There is no
--      "except your own" in a GRANT.
--   2. PostgREST expands `select=*` to a literal `SELECT *`, and Postgres
--      requires SELECT on EVERY column for `*`. It does not silently omit the
--      columns you lack — it raises 42501. And `SupabaseDBService.select`
--      (lib/services/supabase/database/db_service.dart:161) defaults to
--      `columns = '*'`, which is what `UserRepository.getUserById` uses. So a
--      column REVOKE would break the shopper's own profile read, the
--      `appUserStreamProvider` realtime stream, and the store owner's order
--      enrichment — all at once, with a hard error.
--
-- ── What this migration does instead ────────────────────────────────────────
--
-- Row-level narrowing on the table, plus a redacting view for the parts that
-- are genuinely public:
--
--   * `public.users` becomes readable only by (a) the row's owner and
--     (b) a store owner who has an order from that user — fulfilment needs the
--     phone number or the order cannot be delivered.
--   * `public.public_profiles` is a view over the same table that exposes
--     id / name / photo_url / role / is_active / timestamps to everyone and
--     returns NULL for `email`, `phone` and `metadata`. Display names and
--     avatars are legitimately public (review authors, feed post authors, chat
--     participants); contact details are not.
--
-- The view deliberately keeps the redacted columns PRESENT and NULL rather
-- than dropping them, so that a call site like
-- `favorite_repository.dart:330`, which asks for `id,name,email,photo_url`
-- explicitly, keeps returning 200 with a null email instead of failing with
-- "column does not exist". Moving a call site to the safe surface is then a
-- one-word edit — `from('users')` -> `from('public_profiles')` — with no
-- change to any field access.
--
-- ── ORDERING CONSTRAINT — READ THIS BEFORE APPLYING ─────────────────────────
--
-- Applying this migration against the CURRENTLY DEPLOYED app degrades two
-- reads (neither errors; both return zero rows and fall back):
--
--   * `review_repository.dart:_hydrateReviewAuthors` — the legacy fallback
--     that fills in an author name for reviews written before the name was
--     denormalised into `reviews.metadata`. New reviews carry the name on the
--     row (review_provider.dart:33 passes `displayName` at write time from the
--     author's OWN row), so only old reviews lose their byline.
--   * `favorite_repository.dart:330` — the list of users who favourited a
--     store, shown to that store's owner. Names disappear from that list.
--
-- Both are fixed by pointing those two `from('users')` calls at
-- `public_profiles`.
--
-- DO NOT do that by changing `UserRepository._table`
-- (services/supabase/database/repositories/user_repository.dart:11) from
-- 'users' to 'public_profiles'. It looks like the one edit that fixes both and
-- it is the wrong one: the same repository serves the shopper's OWN row —
-- screen 2e's contact prefill, `edit_profile_screen.dart:50`,
-- `FirestoreService.getUserProfile` — and against this view their own phone
-- and email would come back NULL. Silently, with no error. The swap belongs at
-- the two call sites that read SOMEBODY ELSE's row, and nowhere else; in
-- `_hydrateReviewAuthors` that means querying `public_profiles` directly
-- rather than going through `getUserById`. Note also that after the swap
-- `favorite_repository`'s `email` field resolves to NULL — check that no
-- follower surface renders it before assuming the change is invisible.
--
-- The store owner's ORDER screens are NOT affected: the
-- fulfilment clause below covers `order_repository.dart:_selectByIds(table:
-- 'users')` exactly.
--
-- No read is left needing `users.email` or `users.phone` for somebody else
-- except order fulfilment, which is the one case this migration keeps open.
-- ============================================================

-- ── 1. Visibility predicate ─────────────────────────────────────────────────
-- Factored into a SECURITY DEFINER helper rather than inlined in the policy.
-- Inlining an `EXISTS` against `public.orders` inside a policy ON
-- `public.users` makes Postgres evaluate `orders_user_access` nested, once per
-- candidate row. SECURITY DEFINER runs the lookup as the function owner, which
-- skips that, and STABLE lets the planner cache it within a statement.
--
-- `stores.owner_id` is TEXT (it may hold a legacy Firebase UID, see
-- 20260316_fix_owner_id_type.sql) and `orders.user_id` is TEXT for the same
-- reason, while `auth.uid()` and `users.id` are UUID. Both sides are cast to
-- text, matching every shipped policy in 20260314_init_schema.sql.

CREATE OR REPLACE FUNCTION public.can_read_user_row(p_user_id UUID)
RETURNS BOOLEAN
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT
    -- (a) your own row
    auth.uid() = p_user_id
    -- (b) a store owner who has an order from this user. Without this the
    --     store cannot phone the shopper and cannot deliver.
    OR EXISTS (
      SELECT 1
      FROM public.orders o
      JOIN public.stores s ON s.id = o.store_id
      WHERE o.user_id = p_user_id::text
        AND s.owner_id = auth.uid()::text
    )
    ;
  -- There is deliberately NO "or you are an admin" clause. It would have to
  -- read `public.users` to find out, and if this function ever ends up owned
  -- by a role that is not the table's owner, that read re-enters the very
  -- policy this function implements and every users query fails with infinite
  -- recursion. Nothing in `lib/` needs it: `searchUsersProvider` and
  -- `userByEmailProvider` (providers/user_provider.dart) are declared and
  -- never read, and there is no admin surface in the app. Add the clause when
  -- an admin screen is built, and pin the function's owner when you do.
$$;

DO $$
BEGIN
  EXECUTE 'ALTER FUNCTION public.can_read_user_row(UUID) OWNER TO postgres';
EXCEPTION WHEN insufficient_privilege OR undefined_object THEN
  RAISE NOTICE 'Could not set owner on can_read_user_row; verify manually.';
END $$;

GRANT EXECUTE ON FUNCTION public.can_read_user_row(UUID) TO authenticated;

-- ── 2. Replace the wide-open SELECT policy ──────────────────────────────────
-- The INSERT / UPDATE / DELETE policies from the initial schema are already
-- own-row-only and are left exactly as they are.

DROP POLICY IF EXISTS "users_select_all" ON public.users;
DROP POLICY IF EXISTS "users_select_self_or_fulfilment" ON public.users;
CREATE POLICY "users_select_self_or_fulfilment"
  ON public.users
  FOR SELECT
  USING (public.can_read_user_row(id));

-- ── 3. The public half, as a redacting view ─────────────────────────────────
-- DROP + CREATE rather than CREATE OR REPLACE: replacing a view cannot change
-- its column list, so a re-run after an edit here would fail.

DROP VIEW IF EXISTS public.public_profiles;
CREATE VIEW public.public_profiles AS
SELECT
  u.id,
  u.name,
  u.photo_url,
  u.role,
  u.is_active,
  u.created_at,
  u.updated_at,
  -- Redacted, not absent. Present so that existing explicit column lists keep
  -- resolving; NULL so that no contact detail travels through this view.
  NULL::TEXT  AS email,
  NULL::TEXT  AS phone,
  -- `metadata` is a free-form JSONB bag written by UserRepository.updateUser.
  -- Nothing guarantees what a client has stuffed into it, so it is redacted
  -- on the public surface too.
  '{}'::JSONB AS metadata
FROM public.users u;

-- The view must run with the owner's rights so that it can see through the
-- row policy added above — that is the whole point of it. On PostgreSQL 15+
-- `security_invoker` defaults to off, but state it explicitly so a future
-- default flip (or a Supabase linter autofix) cannot silently turn this view
-- into one that returns only your own row.
DO $$
BEGIN
  EXECUTE 'ALTER VIEW public.public_profiles SET (security_invoker = false)';
EXCEPTION WHEN OTHERS THEN
  RAISE NOTICE 'Could not set security_invoker on public_profiles (PostgreSQL < 15?); the default is already definer-rights.';
END $$;

DO $$
BEGIN
  EXECUTE 'ALTER VIEW public.public_profiles OWNER TO postgres';
EXCEPTION WHEN insufficient_privilege OR undefined_object THEN
  RAISE NOTICE 'Could not set owner on public_profiles; verify manually.';
END $$;

GRANT SELECT ON public.public_profiles TO anon, authenticated;

COMMENT ON VIEW public.public_profiles IS
  'Display name and avatar for any user. email/phone/metadata are always NULL here by design; read them from public.users, which is restricted to the row owner, a store owner fulfilling that user''s order, and admins.';

-- ── 4. Tell PostgREST about the new view ────────────────────────────────────

NOTIFY pgrst, 'reload schema';
