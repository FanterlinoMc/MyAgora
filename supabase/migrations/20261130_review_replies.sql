-- ============================================================
-- REVIEW REPLIES: a store owner answers a review, publicly
-- ============================================================
-- CTO, 2026-11-30: "don't allow the store owner to write reviews he can only
-- reply". The first half already holds server-side: `reject_self_review`
-- (20260907_improve_reviews.sql) refuses a review whose author owns the
-- reviewed store, 42501 `self_review_not_allowed`. The second half did not
-- exist: nothing in the schema could hold an owner's answer (the app's
-- Review model has an unused `replyCount`). This migration adds it.
--
-- Shape: ONE reply per review, keyed on the review. The ranking team writes
-- the Dart against exactly these names; do not rename them.
--
-- Who may write: only the owner of the REVIEWED store, as themself.
--   * RLS: `author_id = auth.uid()` AND the caller owns `store_id`.
--   * `store_id` is never trusted from the client. A BEFORE trigger overwrites
--     it with the review's own `reviews.store_id` before RLS WITH CHECK runs
--     (PostgreSQL evaluates WITH CHECK on the row the BEFORE triggers return),
--     so a spoofed store_id cannot attach a reply to another store's review:
--     the check then sees the real store, which the caller does not own.
--   * `stores.owner_id` is TEXT (it may hold a legacy Firebase UID), so the
--     comparison is `owner_id = auth.uid()::text`, as in `reject_self_review`
--     and `product_options_write_store_owner`.
--
-- Who may read: everyone, anon included, like `reviews` (SELECT true).
--
-- What this does NOT touch, on purpose:
--   * the ranking. No trigger here calls `ranking_score`,
--     `refresh_top_ranks`, `ranking_upsert_stores` or `ranking_rerank`, and
--     no column is added to `reviews` or `stores`. A reply is not a review and
--     moves no score, count or rank. There is no `reply_count` column; the
--     model's `replyCount` stays unused.
--   * `delete_my_account` (20260921). Its deletes reach these rows by
--     cascade, and cascades cannot fail here:
--       - it deletes the user's `reviews` (replies to them go with
--         `review_id ON DELETE CASCADE`);
--       - it deletes the `public.users` row (the user's own replies go with
--         `author_id ON DELETE CASCADE`), including those of an owner whose
--         store is kept closed (`is_active = false`), since the store row is
--         not deleted;
--       - cascades bypass RLS and do not fire this table's INSERT/UPDATE
--         trigger.
--     The rows do not appear in that function's returned counts.
--
-- Idempotent: IF NOT EXISTS, DROP ... IF EXISTS, CREATE OR REPLACE, and a
-- guarded publication add. Safe to re-run. Independent of every pending
-- migration; needs only the applied base schema (reviews, stores, users).
-- ============================================================

-- ── 1. The table ────────────────────────────────────────────────────────────

CREATE TABLE IF NOT EXISTS public.review_replies (
  review_id  UUID PRIMARY KEY REFERENCES public.reviews(id) ON DELETE CASCADE,  -- one reply per review
  store_id   UUID NOT NULL REFERENCES public.stores(id) ON DELETE CASCADE,
  author_id  UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
  body       TEXT NOT NULL CHECK (char_length(btrim(body)) BETWEEN 1 AND 1000),
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

COMMENT ON TABLE public.review_replies IS
  'The reviewed store owner''s public reply to a review, one per review. store_id is forced from reviews.store_id by trigger review_replies_enforce. Moves no ranking input. 20261130_review_replies.sql';

-- "This store's replies" (store page, owner space).
CREATE INDEX IF NOT EXISTS idx_review_replies_store_id
  ON public.review_replies (store_id);

-- So the users cascade (account deletion) does not scan the table.
CREATE INDEX IF NOT EXISTS idx_review_replies_author_id
  ON public.review_replies (author_id);

-- ── 2. The enforcing trigger ────────────────────────────────────────────────
-- SECURITY DEFINER so the review lookup never depends on the caller's rights
-- (reviews are SELECT true today, but that is reviews' policy, not ours).
-- It raises rather than coerces on identity changes, because a reply silently
-- moved to another review would be worse than a refused edit.
--
-- Error codes (the Dart side relies on these):
--   23503 review_reply_review_not_found   review_id names no review
--   23514 review_reply_review_has_no_store the review is a product-only review
--   42501 review_reply_identity_immutable  an UPDATE changed review_id/author_id

CREATE OR REPLACE FUNCTION public.enforce_review_reply()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_store_id UUID;
  v_found    BOOLEAN;
BEGIN
  IF TG_OP = 'UPDATE' THEN
    IF NEW.review_id IS DISTINCT FROM OLD.review_id
       OR NEW.author_id IS DISTINCT FROM OLD.author_id THEN
      RAISE EXCEPTION 'review_reply_identity_immutable'
        USING ERRCODE = '42501',
              DETAIL = 'A reply''s review_id and author_id cannot change; delete it and write a new one.';
    END IF;
  END IF;

  SELECT r.store_id, TRUE
    INTO v_store_id, v_found
    FROM public.reviews r
   WHERE r.id = NEW.review_id;

  IF v_found IS NOT TRUE THEN
    RAISE EXCEPTION 'review_reply_review_not_found'
      USING ERRCODE = '23503';
  END IF;

  IF v_store_id IS NULL THEN
    RAISE EXCEPTION 'review_reply_review_has_no_store'
      USING ERRCODE = '23514';
  END IF;

  -- Never the client's value: the reviewed store, always (also re-derived on
  -- UPDATE, so a PATCH cannot move a reply's store either).
  NEW.store_id := v_store_id;

  IF TG_OP = 'INSERT' THEN
    NEW.created_at := now();
  ELSE
    NEW.created_at := OLD.created_at;
  END IF;
  NEW.updated_at := now();

  RETURN NEW;
END;
$$;

COMMENT ON FUNCTION public.enforce_review_reply() IS
  'BEFORE INSERT OR UPDATE ON review_replies: forces store_id to the review''s store (raises if the review is missing or has no store), refuses a change of review_id/author_id, stamps created_at/updated_at. 20261130_review_replies.sql';

DO $$
BEGIN
  EXECUTE 'ALTER FUNCTION public.enforce_review_reply() OWNER TO postgres';
EXCEPTION WHEN insufficient_privilege OR undefined_object THEN
  RAISE NOTICE 'Could not set owner on enforce_review_reply; verify manually (it must be owned by postgres).';
END $$;

-- A trigger function is never called from the API. EXECUTE is checked when the
-- trigger is created, not when it fires, so closing it costs nothing.
REVOKE ALL ON FUNCTION public.enforce_review_reply() FROM PUBLIC;
DO $$
BEGIN
  EXECUTE 'REVOKE ALL ON FUNCTION public.enforce_review_reply() FROM anon, authenticated';
EXCEPTION WHEN undefined_object THEN
  RAISE NOTICE 'Roles anon/authenticated not present; skipped the REVOKE.';
END $$;

DROP TRIGGER IF EXISTS review_replies_enforce ON public.review_replies;
CREATE TRIGGER review_replies_enforce
  BEFORE INSERT OR UPDATE ON public.review_replies
  FOR EACH ROW
  EXECUTE FUNCTION public.enforce_review_reply();

-- ── 3. Access ───────────────────────────────────────────────────────────────
-- Supabase's default privileges grant anon and authenticated everything on a
-- new relation in `public`. Take it all back, then grant what the policies
-- below are written for (the product_options pattern, 20260920).

ALTER TABLE public.review_replies ENABLE ROW LEVEL SECURITY;

REVOKE ALL ON public.review_replies FROM PUBLIC;
REVOKE ALL ON public.review_replies FROM anon, authenticated;
GRANT SELECT ON public.review_replies TO anon, authenticated;
GRANT INSERT, UPDATE, DELETE ON public.review_replies TO authenticated;

DROP POLICY IF EXISTS "review_replies_select_all" ON public.review_replies;
CREATE POLICY "review_replies_select_all"
  ON public.review_replies
  FOR SELECT
  USING (true);

DROP POLICY IF EXISTS "review_replies_insert_store_owner" ON public.review_replies;
CREATE POLICY "review_replies_insert_store_owner"
  ON public.review_replies
  FOR INSERT
  TO authenticated
  WITH CHECK (
    review_replies.author_id = auth.uid()
    AND EXISTS (
      SELECT 1 FROM public.stores s
      WHERE s.id = review_replies.store_id
        AND s.owner_id = auth.uid()::text
    )
  );

DROP POLICY IF EXISTS "review_replies_update_store_owner" ON public.review_replies;
CREATE POLICY "review_replies_update_store_owner"
  ON public.review_replies
  FOR UPDATE
  TO authenticated
  USING (
    review_replies.author_id = auth.uid()
    AND EXISTS (
      SELECT 1 FROM public.stores s
      WHERE s.id = review_replies.store_id
        AND s.owner_id = auth.uid()::text
    )
  )
  WITH CHECK (
    review_replies.author_id = auth.uid()
    AND EXISTS (
      SELECT 1 FROM public.stores s
      WHERE s.id = review_replies.store_id
        AND s.owner_id = auth.uid()::text
    )
  );

DROP POLICY IF EXISTS "review_replies_delete_store_owner" ON public.review_replies;
CREATE POLICY "review_replies_delete_store_owner"
  ON public.review_replies
  FOR DELETE
  TO authenticated
  USING (
    review_replies.author_id = auth.uid()
    AND EXISTS (
      SELECT 1 FROM public.stores s
      WHERE s.id = review_replies.store_id
        AND s.owner_id = auth.uid()::text
    )
  );

-- ── 4. Realtime ─────────────────────────────────────────────────────────────
-- reviews, review_reactions and review_likes are all in supabase_realtime
-- (20260317_enable_realtime_and_rankings.sql, 20260317_fix_top_ranks_and_rls.sql),
-- so a reply streams the same way. A DELETE event carries only the primary
-- key (review_id), which is enough to drop the reply from a list.
-- Guarded: ALTER PUBLICATION raises duplicate_object on a second run.

DO $$
BEGIN
  ALTER PUBLICATION supabase_realtime ADD TABLE public.review_replies;
EXCEPTION
  WHEN duplicate_object THEN NULL;
  WHEN undefined_object THEN
    RAISE NOTICE 'Publication supabase_realtime is missing; review_replies will not stream.';
END $$;

-- ── 5. Let PostgREST see the new table at once ──────────────────────────────
NOTIFY pgrst, 'reload schema';

-- ============================================================
-- READ-ONLY CHECKS, after applying (each should match the comment)
-- ============================================================
-- 1. RLS on:                                                 -> t
--    select relrowsecurity from pg_class where oid = 'public.review_replies'::regclass;
--
-- 2. Four policies: select_all (SELECT, {public}), insert/update/delete_store_owner
--    ({authenticated}):
--    select policyname, cmd, roles, qual, with_check
--      from pg_policies where schemaname = 'public' and tablename = 'review_replies'
--     order by policyname;
--
-- 3. Grants: anon SELECT only; authenticated SELECT, INSERT, UPDATE, DELETE;
--    no PUBLIC row:
--    select grantee, privilege_type from information_schema.role_table_grants
--     where table_schema = 'public' and table_name = 'review_replies'
--       and grantee in ('anon', 'authenticated', 'PUBLIC')
--     order by grantee, privilege_type;
--
-- 4. Trigger present and enabled ('O'):
--    select tgname, tgenabled from pg_trigger
--     where tgrelid = 'public.review_replies'::regclass and not tgisinternal;
--
-- 5. Function is SECURITY DEFINER, owned by postgres, search_path pinned,
--    and no EXECUTE for anon/authenticated:                  -> t | postgres | {search_path=public}
--    select p.prosecdef, pg_get_userbyid(p.proowner), p.proconfig, p.proacl
--      from pg_proc p where p.oid = 'public.enforce_review_reply()'::regprocedure;
--
-- 6. All three foreign keys cascade (confdeltype 'c'):       -> 3 rows, all 'c'
--    select conname, confrelid::regclass, confdeltype from pg_constraint
--     where conrelid = 'public.review_replies'::regclass and contype = 'f';
--
-- 7. Published for realtime:                                 -> 1 row
--    select tablename from pg_publication_tables
--     where pubname = 'supabase_realtime' and tablename = 'review_replies';
--
-- 8. No ranking hook was added: no trigger on review_replies other than
--    review_replies_enforce (check 4), and reviews' trigger list unchanged:
--    select tgname from pg_trigger
--     where tgrelid = 'public.reviews'::regclass and not tgisinternal order by tgname;
--
-- 9. Store/reply agreement (should stay 0 forever):          -> 0
--    select count(*) from public.review_replies rr
--      join public.reviews r on r.id = rr.review_id
--     where r.store_id is distinct from rr.store_id;
-- ============================================================
