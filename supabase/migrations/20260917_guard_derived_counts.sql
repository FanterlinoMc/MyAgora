-- ============================================================
-- GUARD DERIVED COUNTERS against direct client writes
-- ============================================================
-- STATUS.md §3 (backend): "A post author can set likes_count". The same hole
-- exists on three tables, because their write policies have no column list:
--
--   column                  derived by (the only legitimate writer)            client path that could set it
--   posts.likes_count       sync_post_likes_count()  (trigger on likes,         posts_update_author_or_store_owner
--                           SECURITY DEFINER, 20260907_wire_post_likes.sql)     (20260914_scope_post_writes.sql), and on
--                                                                               INSERT: ShoppingFeedModel.toMap sends it
--   reviews.likes_count     sync_review_helpful_count() (trigger on             reviews_update_own (init:546); feeds up to
--                           review_reactions, SECURITY DEFINER,                 +0.30 of the public ranking score
--                           20260910_wire_review_helpful.sql)
--   reviews.is_verified     set_review_verified_purchase() (BEFORE INSERT OR    reviews_update_own: a PATCH of is_verified
--                           UPDATE OF store_id, user_id; 20260907_improve_       alone does not fire that trigger
--                           reviews.sql)
--   stores.rating,          update_store_stats() (trigger on reviews,           stores_update_owner (init:498): an owner can
--   stores.review_count     SECURITY DEFINER, 20260317_fix_top_ranks_and_       set their own star rating and count.
--                           rls.sql)                                            StoreRepository.updateStoreRating has no caller
--   stores.ranking_score    nothing (legacy; the board reads top_ranks)         stores_update_owner
--
-- ── How a trusted write is told apart: the role, not a flag ────────────────
--
-- Every client write reaches Postgres as role `anon` or `authenticated`
-- (PostgREST and the Storage API SET ROLE per request). Every legitimate
-- writer of these columns runs as the owner of a SECURITY DEFINER function
-- (postgres): the three sync triggers, the ranking writers, cron, and the CTO's
-- SQL editor. Inside a SECURITY DEFINER function `current_user` is the owner,
-- and that includes the triggers fired by the statements it runs. So the guard
-- (SECURITY INVOKER on purpose) reads `current_user`:
--   * anon / authenticated  -> the guarded columns are coerced (below)
--   * anything else         -> the write passes untouched (service_role too)
--
-- Rejected alternatives:
--   * pg_trigger_depth() > 1: trusts every nested trigger, not the ones that
--     compute counts, and adds nothing: a sync function that lost SECURITY
--     DEFINER is already refused by RLS (the liker is not the author, the
--     reviewer is not the store owner). Block 0 aborts in that case instead.
--   * A transaction-local setting (set_config) set by the sync functions:
--     needs every writer restated (three triggers, and any future RPC), and a
--     setting left on for the rest of a transaction is trust by accident.
--
-- ── Coerce, never raise ─────────────────────────────────────────────────────
--
-- The composer sends likes_count on every post insert and model-based updates
-- may carry stale counts. Raising would break those writes, so the guard keeps
-- OLD values on UPDATE and forces the empty value on INSERT (a new row has no
-- likes, reactions or reviews: those tables reference it by foreign key).
-- `is_verified` is not forced on INSERT: reviews_set_verified fires on every
-- INSERT and derives it.
--
-- ── Trigger order on reviews ────────────────────────────────────────────────
--
-- BEFORE ROW triggers fire in name order. `reviews_guard_derived_columns`
-- sorts before `reviews_reject_self` and `reviews_set_verified`, so when a
-- PATCH names store_id or user_id, reviews_set_verified still recomputes
-- is_verified AFTER the guard pinned it. A PATCH of is_verified alone keeps
-- the stored value.
--
-- ── Live ranking is not affected ────────────────────────────────────────────
--
-- 20260916_live_ranking_trigger.sql rescores from the AFTER STATEMENT
-- transition tables, which hold rows as BEFORE ROW triggers left them:
--   * a client PATCH of likes_count leaves new.likes_count = old.likes_count,
--     so nothing is rescored (correct: nothing real changed);
--   * sync_review_helpful_count() runs as postgres, passes the guard, and its
--     new count reaches new_rows, so a Helpful vote still rescores.
--
-- ── Listed, deliberately NOT guarded here (CTO decision) ───────────────────
--
--   orders.total_price / delivery_fee / delivery_distance_km / status / items:
--     orders_user_access is FOR ALL with no WITH CHECK, so the shopper and the
--     store owner can PATCH them. Client writers still exist:
--     * status, LIVE: the café till (wall_display.dart, table_management_grid.
--       dart -> CoffeeShopService.updateOrderStatus -> OrderRepository.
--       updateOrderStatus) writes orders.status directly. Pinning it breaks
--       the till.
--     * total_price / items, fallback only: CoffeeShopService.createOrder
--       upserts them only when pos_submit_order is missing (PGRST202/203/
--       42883), which it no longer is. Guarding them on UPDATE is possible
--       now, but it is the money path: proposed to the CTO, not done here.
--   table_orders.total_price: café mirror written by the same service.
--   reviews.metadata.sentiment.score: computed on the device (lexicon), read by
--     ranking_score at weight 0.0.
--   cart_items.price: client-written, but both checkout RPCs recheck it
--     against products.price (price_changed).
--   top_ranks: already closed (20260914_restrict_ranking_writes.sql).
--   posts has no comments_count / shares_count / views_count column.
--
-- Section 3 repairs values a client may already have set. Every UPDATE there
-- touches only rows whose stored value differs, and runs as postgres.
--
-- Apply after every 20260914-20260916 migration (all applied 2026-09-15).
-- Wrapped in one transaction: any RAISE EXCEPTION changes nothing.
-- ============================================================

BEGIN;

-- ── 0. Opening checks ───────────────────────────────────────────────────────

DO $$
DECLARE
  v_missing TEXT;
  v_bad     TEXT;
BEGIN
  SELECT string_agg(req.t || '.' || req.c, ', ')
    INTO v_missing
  FROM (VALUES
    ('posts', 'id'), ('posts', 'likes_count'),
    ('reviews', 'id'), ('reviews', 'store_id'), ('reviews', 'user_id'),
    ('reviews', 'rating'), ('reviews', 'likes_count'), ('reviews', 'is_verified'),
    ('stores', 'id'), ('stores', 'rating'), ('stores', 'review_count'),
    ('stores', 'ranking_score'),
    ('likes', 'post_id'), ('likes', 'type'),
    ('review_reactions', 'review_id'), ('review_reactions', 'reaction_type'),
    ('orders', 'store_id'), ('orders', 'user_id'), ('orders', 'status')
  ) AS req (t, c)
  WHERE NOT EXISTS (
    SELECT 1 FROM information_schema.columns ic
    WHERE ic.table_schema = 'public'
      AND ic.table_name = req.t
      AND ic.column_name = req.c
  );
  IF v_missing IS NOT NULL THEN
    RAISE EXCEPTION 'guard_derived_counts aborted: missing column(s): %', v_missing;
  END IF;

  -- The two count writers must exist.
  SELECT string_agg(f.sig, ', ')
    INTO v_missing
  FROM (VALUES
    ('public.sync_post_likes_count()'),
    ('public.sync_review_helpful_count()')
  ) AS f (sig)
  WHERE to_regprocedure(f.sig) IS NULL;
  IF v_missing IS NOT NULL THEN
    RAISE EXCEPTION 'guard_derived_counts aborted: missing function(s): % (apply 20260907_wire_post_likes.sql / 20260910_wire_review_helpful.sql first)', v_missing;
  END IF;

  -- Every legitimate writer must run as a non-client role, or the guard would
  -- freeze its column. Their ALTER OWNER ran inside an exception handler that
  -- only raised a NOTICE, so this is checked, not assumed.
  SELECT string_agg(
           format('%s (security definer: %s, owner: %s)',
                  p.oid::regprocedure, p.prosecdef, pg_get_userbyid(p.proowner)),
           '; ')
    INTO v_bad
  FROM (VALUES
    ('public.sync_post_likes_count()'),
    ('public.sync_review_helpful_count()'),
    ('public.update_store_stats()')
  ) AS f (sig)
  JOIN pg_proc p ON p.oid = to_regprocedure(f.sig)
  WHERE NOT p.prosecdef
     OR pg_get_userbyid(p.proowner) IN ('anon', 'authenticated');
  IF v_bad IS NOT NULL THEN
    RAISE EXCEPTION 'guard_derived_counts aborted: these writers would be frozen by the guard: %', v_bad;
  END IF;

  IF to_regprocedure('public.update_store_stats()') IS NULL THEN
    RAISE NOTICE 'update_store_stats() is missing: nothing derives stores.rating / review_count. The guard still stops clients setting them; section 3 repairs them once.';
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_trigger
    WHERE tgrelid = 'public.likes'::regclass
      AND tgname = 'likes_sync_post_count' AND NOT tgisinternal
  ) THEN
    RAISE NOTICE 'likes_sync_post_count is missing on public.likes: posts.likes_count will not move on a like.';
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_trigger
    WHERE tgrelid = 'public.review_reactions'::regclass
      AND tgname = 'review_reactions_sync_helpful' AND NOT tgisinternal
  ) THEN
    RAISE NOTICE 'review_reactions_sync_helpful is missing: reviews.likes_count will not move on a Helpful vote.';
  END IF;

  -- Any other function that updates these tables and names a guarded column
  -- while running with a client role's rights will now have that column
  -- ignored. The regex is approximate, so this reports and does not abort.
  SELECT string_agg(p.oid::regprocedure::text, ', ')
    INTO v_bad
  FROM pg_proc p
  JOIN pg_namespace n ON n.oid = p.pronamespace
  WHERE n.nspname = 'public'
    AND (NOT p.prosecdef OR pg_get_userbyid(p.proowner) IN ('anon', 'authenticated'))
    AND p.prosrc ~* 'update\s+(public\.)?(posts|reviews|stores)\M'
    AND p.prosrc ~* '(likes_count|review_count|ranking_score|is_verified)';
  IF v_bad IS NOT NULL THEN
    RAISE NOTICE 'Invoker-rights function(s) update a guarded column; their writes will be ignored when called by a client: %', v_bad;
  END IF;
END $$;


-- ── 1. Guard functions (SECURITY INVOKER: they must see the caller's role) ─

CREATE OR REPLACE FUNCTION public.guard_posts_derived_columns()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = public, pg_temp
AS $$
BEGIN
  IF current_user::text NOT IN ('anon', 'authenticated') THEN
    RETURN NEW;
  END IF;

  IF TG_OP = 'INSERT' THEN
    NEW.likes_count := 0;
  ELSE
    NEW.likes_count := OLD.likes_count;
  END IF;

  RETURN NEW;
END;
$$;

CREATE OR REPLACE FUNCTION public.guard_reviews_derived_columns()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = public, pg_temp
AS $$
BEGIN
  IF current_user::text NOT IN ('anon', 'authenticated') THEN
    RETURN NEW;
  END IF;

  IF TG_OP = 'INSERT' THEN
    NEW.likes_count := 0;
    -- is_verified: reviews_set_verified (fires after this trigger) derives it.
  ELSE
    NEW.likes_count := OLD.likes_count;
    -- Recomputed afterwards by reviews_set_verified when the statement names
    -- store_id or user_id; otherwise the stored value stands.
    NEW.is_verified := OLD.is_verified;
  END IF;

  RETURN NEW;
END;
$$;

CREATE OR REPLACE FUNCTION public.guard_stores_derived_columns()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = public, pg_temp
AS $$
BEGIN
  IF current_user::text NOT IN ('anon', 'authenticated') THEN
    RETURN NEW;
  END IF;

  IF TG_OP = 'INSERT' THEN
    NEW.rating        := 0.0;
    NEW.review_count  := 0;
    NEW.ranking_score := 0.0;
  ELSE
    NEW.rating        := OLD.rating;
    NEW.review_count  := OLD.review_count;
    NEW.ranking_score := OLD.ranking_score;
  END IF;

  RETURN NEW;
END;
$$;

COMMENT ON FUNCTION public.guard_posts_derived_columns() IS
  'BEFORE INSERT OR UPDATE on posts: anon/authenticated cannot set likes_count (derived by sync_post_likes_count). 20260917_guard_derived_counts.sql';
COMMENT ON FUNCTION public.guard_reviews_derived_columns() IS
  'BEFORE INSERT OR UPDATE on reviews: anon/authenticated cannot set likes_count or is_verified. Must sort before reviews_set_verified. 20260917_guard_derived_counts.sql';
COMMENT ON FUNCTION public.guard_stores_derived_columns() IS
  'BEFORE INSERT OR UPDATE on stores: anon/authenticated cannot set rating, review_count or ranking_score. 20260917_guard_derived_counts.sql';


-- ── 2. Triggers ─────────────────────────────────────────────────────────────

DROP TRIGGER IF EXISTS posts_guard_derived_columns ON public.posts;
CREATE TRIGGER posts_guard_derived_columns
  BEFORE INSERT OR UPDATE ON public.posts
  FOR EACH ROW
  EXECUTE FUNCTION public.guard_posts_derived_columns();

DROP TRIGGER IF EXISTS reviews_guard_derived_columns ON public.reviews;
CREATE TRIGGER reviews_guard_derived_columns
  BEFORE INSERT OR UPDATE ON public.reviews
  FOR EACH ROW
  EXECUTE FUNCTION public.guard_reviews_derived_columns();

DROP TRIGGER IF EXISTS stores_guard_derived_columns ON public.stores;
CREATE TRIGGER stores_guard_derived_columns
  BEFORE INSERT OR UPDATE ON public.stores
  FOR EACH ROW
  EXECUTE FUNCTION public.guard_stores_derived_columns();

-- The reviews guard must fire before reviews_set_verified (name order).
DO $$
DECLARE
  v_first TEXT;
BEGIN
  SELECT string_agg(t.tgname, ', ' ORDER BY t.tgname)
    INTO v_first
  FROM pg_trigger t
  WHERE t.tgrelid = 'public.reviews'::regclass
    AND NOT t.tgisinternal
    AND (t.tgtype & 1) = 1          -- ROW
    AND (t.tgtype & 2) = 2          -- BEFORE
    AND t.tgname < 'reviews_guard_derived_columns';
  IF v_first IS NOT NULL THEN
    RAISE NOTICE 'BEFORE ROW trigger(s) on reviews fire before the guard: %. Check none of them derives likes_count or is_verified.', v_first;
  END IF;
END $$;


-- ── 3. Repair values a client may already have set (runs as postgres) ─────

-- posts.likes_count = its post likes.
UPDATE public.posts p
SET likes_count = x.n
FROM (
  SELECT p2.id, COUNT(l.id)::INTEGER AS n
  FROM public.posts p2
  LEFT JOIN public.likes l
    ON l.post_id = p2.id AND l.type = 'post'
  GROUP BY p2.id
) x
WHERE x.id = p.id
  AND p.likes_count IS DISTINCT FROM x.n;

-- reviews.likes_count = its Helpful reactions. Changed rows fire the live
-- ranking trigger once for the statement, rescoring only their stores.
UPDATE public.reviews r
SET likes_count = x.n
FROM (
  SELECT r2.id,
         COUNT(rr.review_id) FILTER (WHERE rr.reaction_type = 'helpful')::INTEGER AS n
  FROM public.reviews r2
  LEFT JOIN public.review_reactions rr ON rr.review_id = r2.id
  GROUP BY r2.id
) x
WHERE x.id = r.id
  AND r.likes_count IS DISTINCT FROM x.n;

-- reviews.is_verified: only clears a badge with no delivered order behind it.
-- It never grants one (a review written before its order was delivered keeps
-- today's value, as the trigger would).
UPDATE public.reviews r
SET is_verified = FALSE
WHERE r.is_verified IS TRUE
  AND NOT (
    r.store_id IS NOT NULL
    AND EXISTS (
      SELECT 1
      FROM public.orders o
      WHERE o.store_id = r.store_id
        AND o.user_id = r.user_id::text
        AND o.status = 'delivered'
    )
  );

-- stores.rating / review_count, with update_store_stats()'s own expressions.
UPDATE public.stores s
SET rating = x.avg_rating,
    review_count = x.n
FROM (
  SELECT s2.id,
         COALESCE(AVG(rv.rating), 0)::DOUBLE PRECISION AS avg_rating,
         COUNT(rv.id)::INTEGER AS n
  FROM public.stores s2
  LEFT JOIN public.reviews rv ON rv.store_id = s2.id
  GROUP BY s2.id
) x
WHERE x.id = s.id
  AND (s.rating IS DISTINCT FROM x.avg_rating
       OR s.review_count IS DISTINCT FROM x.n);

NOTIFY pgrst, 'reload schema';

COMMIT;


-- ============================================================
-- READ-ONLY CHECKS, after applying (run one at a time)
-- ============================================================
--
-- 1. The three guards exist, fire BEFORE INSERT OR UPDATE per row, enabled:
--      SELECT tgrelid::regclass, tgname, tgenabled
--      FROM pg_trigger
--      WHERE tgname IN ('posts_guard_derived_columns',
--                       'reviews_guard_derived_columns',
--                       'stores_guard_derived_columns');
--    Expect 3 rows, tgenabled 'O'.
--
-- 2. The guards run with the caller's rights; the writers with postgres':
--      SELECT p.oid::regprocedure, p.prosecdef, pg_get_userbyid(p.proowner)
--      FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace
--      WHERE n.nspname = 'public'
--        AND p.proname IN ('guard_posts_derived_columns',
--                          'guard_reviews_derived_columns',
--                          'guard_stores_derived_columns',
--                          'sync_post_likes_count',
--                          'sync_review_helpful_count',
--                          'update_store_stats');
--    Expect prosecdef false for the three guard_*, true (owner postgres) for
--    the other three.
--
-- 3. BEFORE ROW trigger order on reviews:
--      SELECT tgname FROM pg_trigger
--      WHERE tgrelid = 'public.reviews'::regclass AND NOT tgisinternal
--        AND (tgtype & 3) = 3
--      ORDER BY tgname;
--    Expect reviews_guard_derived_columns, reviews_reject_self,
--    reviews_set_verified, in that order.
--
-- 4. Counts agree with their sources (each expect 0):
--      SELECT count(*) FROM public.posts p
--      WHERE p.likes_count IS DISTINCT FROM (
--        SELECT count(*)::int FROM public.likes l
--        WHERE l.post_id = p.id AND l.type = 'post');
--
--      SELECT count(*) FROM public.reviews r
--      WHERE r.likes_count IS DISTINCT FROM (
--        SELECT count(*)::int FROM public.review_reactions x
--        WHERE x.review_id = r.id AND x.reaction_type = 'helpful');
--
--      SELECT count(*) FROM public.stores s
--      WHERE s.review_count IS DISTINCT FROM (
--        SELECT count(*)::int FROM public.reviews r WHERE r.store_id = s.id);
--
-- 5. Before applying (optional), how many rows section 3 will repair: run the
--    three queries in 4 first.
--
-- SIGNED-IN TESTS (writes; not read-only), from the app's session:
--   a. As a post's author:  PATCH /rest/v1/posts?id=eq.<id>  {"likes_count": 999}
--      -> the returned row still has the real count.
--   b. As a review's author: PATCH /rest/v1/reviews?id=eq.<id>
--      {"likes_count": 999, "is_verified": true}
--      -> both unchanged; top_ranks.updated_at for that store does not move.
--   c. As a store owner:    PATCH /rest/v1/stores?id=eq.<id>  {"rating": 5}
--      -> rating unchanged; an ordinary edit (e.g. description) still saves.
--   d. Like a post, and mark a review Helpful from another account
--      -> posts.likes_count and reviews.likes_count move, and the store's
--         top_ranks row updates within seconds.
--   e. Write a new review -> stores.review_count and rating move.
-- ============================================================
