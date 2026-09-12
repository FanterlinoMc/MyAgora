-- ============================================================
-- RANKING: compute the board on the server
-- ============================================================
-- The live ranking is the product. Nothing writes it in production.
--
-- `SupabaseTopRanksWriter` is the only thing that has ever populated
-- `top_ranks`, and it is gated behind `AppConfig.enableTopRanksWriter`, which
-- is dev-only, and `main.dart` skips it on web entirely. So the board every
-- shopper sees holds whatever a developer's laptop last uploaded, at whatever
-- moment it happened to be running. `20260907_add_monthly_movers.sql` already
-- says this in its design notes and works around it by deriving rank itself.
-- This migration removes the cause.
--
-- ── The formula ─────────────────────────────────────────────────────────────
--
-- Transcribed from the SHIPPED implementation,
-- `lib/ui/reviews/realtime_ranking_service.dart:calculateRankingScore` —
-- not from ENHANCED_RANKING_SYSTEM.md, which documents a file that does not
-- exist:
--
--   rankingScore     = (averageRating x confidence)
--                      + helpfulnessBoost + freshnessBoost   -> clamped 0..5
--   confidence       = min(1, log10(reviewCount + 1))
--   helpfulnessBoost = min(0.3, helpfulCount / max(1, reviewCount))
--   freshnessBoost   = min(0.2, reviewsLast30Days / max(1, reviewCount))
--
-- ── The sentiment term is deliberately ABSENT ───────────────────────────────
--
-- The Dart formula has a fifth term, `sentimentModifier` (+/-0.05), produced by
-- `SentimentService.overallSentiment` — a keyword lexicon applied to review
-- text in Dart. It cannot be computed in SQL and it is NOT approximated here:
-- a guess at sentiment would move a public ranking on the strength of
-- something nobody had implemented. Scores from this function therefore differ
-- from a dev machine's by at most 0.05 in either direction, and every store is
-- treated identically, so the ORDER of the board is unaffected except where
-- two stores sit within 0.05 of each other.
--
-- Anyone reinstating sentiment should do it as a stored column on `reviews`
-- written by the app at review time, not as a SQL reimplementation of the
-- lexicon.
--
-- ── helpfulCount is 0 until a pending migration is applied ──────────────────
--
-- `helpfulCount` sums `reviews.likes_count`, which is `INTEGER DEFAULT 0` and
-- is only ever written by the trigger in `20260910_wire_review_helpful.sql`.
-- Until that migration is applied, `helpfulnessBoost` evaluates to 0 for every
-- store — exactly as it does in the app today. That is honest, not broken.
--
-- ── Why SECURITY DEFINER is load-bearing here ───────────────────────────────
--
-- `top_ranks_write_auth` (20260317_fix_top_ranks_and_rls.sql:34) requires
-- `auth.role() = 'authenticated'`. A pg_cron job carries no JWT, so that
-- expression is NULL and every single write would be silently filtered out —
-- the function would run, report success, and change nothing. It must run as
-- its owner, and the owner must hold rights on `top_ranks`.
-- ============================================================

-- ── 1. Recompute ────────────────────────────────────────────────────────────

CREATE OR REPLACE FUNCTION public.refresh_top_ranks()
RETURNS INTEGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_rows INTEGER := 0;
BEGIN
  -- ── 1a. Score every active store, then explode it across its categories ──
  --
  -- `stores.category` is a single TEXT column holding a comma-separated list
  -- ("Coffee, Bakery"); `SupabaseTopRanksWriter._extractCategories` splits it
  -- the same way and always appends 'All' for the global board. Casing is
  -- stored EXACTLY as the store wrote it, because `get_monthly_movers`
  -- lowercases on read (20260908_fix_movers_category_case.sql) and
  -- normalising here would diverge from the rows already in the table.
  --
  -- Only `is_active` stores are scored, matching
  -- `StoreRepository.getAllStores`, which filters on it.
  WITH store_stats AS (
    SELECT
      s.id                      AS store_id,
      s.business_name           AS store_name,
      s.photo_url               AS photo_url,
      COALESCE(s.category, '')  AS store_category,
      COALESCE(AVG(r.rating), 0)::DOUBLE PRECISION AS average_rating,
      COUNT(r.id)::INTEGER                         AS review_count,
      COALESCE(SUM(GREATEST(COALESCE(r.likes_count, 0), 0)), 0)::INTEGER
                                                   AS helpful_count,
      COUNT(r.id) FILTER (
        WHERE r.created_at >= timezone('utc', now()) - INTERVAL '30 days'
      )::INTEGER                                   AS reviews_last_30_days
    FROM public.stores s
    LEFT JOIN public.reviews r ON r.store_id = s.id
    WHERE s.is_active
    GROUP BY s.id, s.business_name, s.photo_url, s.category
  ),
  scored AS (
    SELECT
      st.*,
      -- `log(numeric)` is base-10 in PostgreSQL, so this is log10 directly.
      -- `GREATEST(1, review_count)` mirrors Dart's `max(1, reviewCount)`,
      -- which is what keeps a zero-review store from dividing by zero.
      LEAST(5.0::DOUBLE PRECISION, GREATEST(0.0::DOUBLE PRECISION,
          (
            LEAST(5.0::DOUBLE PRECISION,
                  GREATEST(0.0::DOUBLE PRECISION, st.average_rating))
            * LEAST(1.0::DOUBLE PRECISION,
                    log((st.review_count + 1)::NUMERIC)::DOUBLE PRECISION)
          )
        + LEAST(0.3::DOUBLE PRECISION,
                st.helpful_count::DOUBLE PRECISION / GREATEST(1, st.review_count))
        + LEAST(0.2::DOUBLE PRECISION,
                st.reviews_last_30_days::DOUBLE PRECISION / GREATEST(1, st.review_count))
      )) AS ranking_score
    FROM store_stats st
  ),
  exploded AS (
    SELECT sc.*, cat.c AS category
    FROM scored sc
    CROSS JOIN LATERAL (
      -- DISTINCT after trimming, so "Coffee, Coffee " cannot produce two rows
      -- for the same (store_id, category) — which ON CONFLICT DO UPDATE would
      -- reject with "cannot affect row a second time".
      SELECT DISTINCT btrim(x) AS c
      FROM unnest(string_to_array(sc.store_category || ',All', ',')) AS x
      WHERE btrim(x) <> ''
    ) cat
  )
  INSERT INTO public.top_ranks (
    store_id,
    category,
    store_category,
    store_name,
    photo_url,
    ranking_score,
    average_rating,
    review_count,
    helpful_count,
    reviews_last_30_days,
    updated_at
  )
  SELECT
    e.store_id,
    e.category,
    e.store_category,
    e.store_name,
    e.photo_url,
    e.ranking_score,
    e.average_rating,
    e.review_count,
    e.helpful_count,
    e.reviews_last_30_days,
    timezone('utc', now())
  FROM exploded e
  ON CONFLICT (store_id, category) DO UPDATE SET
    store_category       = EXCLUDED.store_category,
    store_name           = EXCLUDED.store_name,
    photo_url            = EXCLUDED.photo_url,
    ranking_score        = EXCLUDED.ranking_score,
    average_rating       = EXCLUDED.average_rating,
    review_count         = EXCLUDED.review_count,
    helpful_count        = EXCLUDED.helpful_count,
    reviews_last_30_days = EXCLUDED.reviews_last_30_days,
    updated_at           = timezone('utc', now());

  GET DIAGNOSTICS v_rows = ROW_COUNT;

  -- ── 1b. Drop rows that no longer describe anything ───────────────────────
  -- A store that changes its category, or is deactivated, leaves its old
  -- top_ranks rows behind. The Dart writer never cleaned these up, so the
  -- board can still list a store under a category it left. This IS a
  -- deliberate divergence from the shipped writer: `top_ranks` is entirely
  -- derived from `stores` + `reviews`, so anything not reproduced by the
  -- statement above is stale by definition and re-running this function
  -- rebuilds it. `ranking_snapshots` keeps the historical record and is not
  -- touched.
  DELETE FROM public.top_ranks t
  WHERE NOT EXISTS (
    SELECT 1
    FROM public.stores s
    CROSS JOIN LATERAL (
      SELECT btrim(x) AS c
      FROM unnest(string_to_array(COALESCE(s.category, '') || ',All', ',')) AS x
      WHERE btrim(x) <> ''
    ) cat
    WHERE s.id = t.store_id
      AND s.is_active
      -- EXACT comparison, not lower(). The upsert above writes the store's own
      -- casing, so a legacy row that differs only in case ("coffee" written by
      -- a dev machine against a store that says "Coffee") is NOT reproduced by
      -- it and must be deleted. Matching case-insensitively here would keep
      -- that row alive beside the fresh one, and since the rank pass below
      -- partitions by lower(category) the same store would then appear twice
      -- on one board, at two different ranks.
      AND cat.c = t.category
  );

  -- ── 1c. Assign rank / last_rank ──────────────────────────────────────────
  -- `SupabaseTopRanksWriter._assignRanks` sorts by ranking_score descending
  -- and writes rank, last_rank = the previous rank, and rank_updated_at.
  -- Reproduced here, with two differences, both stated on purpose:
  --   * partitioned by lower(category), because get_monthly_movers compares
  --     categories case-insensitively;
  --   * `rank_updated_at` only moves when the rank actually moved, so the
  --     column means "when this store last changed position" rather than
  --     "when the job last ran".
  -- `store_id` is the tie-break, matching capture_monthly_ranking_snapshot()
  -- so a tie is ordered the same way in both places.
  WITH ranked AS (
    SELECT
      t.id,
      ROW_NUMBER() OVER (
        PARTITION BY lower(t.category)
        ORDER BY t.ranking_score DESC, t.store_id
      )::INTEGER AS rnk
    FROM public.top_ranks t
  )
  UPDATE public.top_ranks t
  SET
    -- A row that has never been ranked has rank 0 (the column default); treat
    -- that as "no previous position" rather than reporting a climb from 0.
    last_rank = CASE
                  WHEN COALESCE(t.rank, 0) = 0 THEN r.rnk
                  ELSE t.rank
                END,
    rank = r.rnk,
    rank_updated_at = CASE
                        WHEN COALESCE(t.rank, 0) <> r.rnk THEN timezone('utc', now())
                        ELSE t.rank_updated_at
                      END
  FROM ranked r
  WHERE t.id = r.id;

  RETURN v_rows;
END;
$$;

COMMENT ON FUNCTION public.refresh_top_ranks() IS
  'Recomputes public.top_ranks from stores + reviews using the shipped ranking formula (sentiment term omitted - it is a Dart lexicon). Returns the number of top_ranks rows written.';

-- SECURITY DEFINER runs as the function's owner, and that owner must be able
-- to write `top_ranks` past its authenticated-only RLS policy. Without this
-- the job runs and changes nothing. Same guarded pattern as
-- 20260910_wire_review_helpful.sql.
DO $$
BEGIN
  EXECUTE 'ALTER FUNCTION public.refresh_top_ranks() OWNER TO postgres';
EXCEPTION WHEN insufficient_privilege OR undefined_object THEN
  RAISE NOTICE 'Could not set owner on refresh_top_ranks; it must be owned by a role that can write public.top_ranks or the job will silently do nothing.';
END $$;

-- ── 2. Who may run it ───────────────────────────────────────────────────────
-- Not shoppers: a full recompute is an expensive statement and no client needs
-- to trigger one. This is unlike capture_monthly_ranking_snapshot(), which is
-- granted to anon/authenticated precisely because it is cheap and idempotent
-- per month.

REVOKE ALL ON FUNCTION public.refresh_top_ranks() FROM PUBLIC;

DO $$
BEGIN
  EXECUTE 'GRANT EXECUTE ON FUNCTION public.refresh_top_ranks() TO service_role';
EXCEPTION WHEN undefined_object THEN
  RAISE NOTICE 'Role service_role does not exist here; skipping that grant.';
END $$;

-- ── 3. Schedule ─────────────────────────────────────────────────────────────
-- Only if pg_cron is ALREADY installed. `CREATE EXTENSION pg_cron` is
-- deliberately not attempted: on Supabase it must be enabled from the
-- dashboard, needs to live in the `cron` schema of the `postgres` database,
-- and a failed attempt here would abort the whole migration.
--
-- `cron.schedule` is not idempotent on its own, so the job is unscheduled by
-- name first. Both calls are wrapped: a permissions failure must not cost you
-- the function above, which is the part that matters.
--
-- IF THIS BLOCK PRINTS "pg_cron is not installed", the function still has to
-- be scheduled by hand. Supabase Dashboard -> Integrations -> Cron -> new job,
-- every 15 minutes, running exactly:
--
--     SELECT public.refresh_top_ranks();
--
-- Until something calls it on a schedule, the board is still whatever was
-- written last — this migration only makes a correct recompute POSSIBLE
-- server-side; the schedule is what makes it happen.

DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM pg_extension WHERE extname = 'pg_cron') THEN
    BEGIN
      PERFORM cron.unschedule('refresh_top_ranks');
    EXCEPTION WHEN OTHERS THEN
      NULL; -- no such job yet, which is the normal first-run case
    END;

    BEGIN
      PERFORM cron.schedule(
        'refresh_top_ranks',
        '*/15 * * * *',
        'SELECT public.refresh_top_ranks();'
      );
      RAISE NOTICE 'refresh_top_ranks scheduled with pg_cron, every 15 minutes.';
    EXCEPTION WHEN OTHERS THEN
      RAISE NOTICE 'pg_cron is installed but the job could not be scheduled (%). Schedule "SELECT public.refresh_top_ranks();" by hand.', SQLERRM;
    END;
  ELSE
    RAISE NOTICE 'pg_cron is not installed. Schedule "SELECT public.refresh_top_ranks();" from the Supabase dashboard (Integrations -> Cron), every 15 minutes.';
  END IF;
END $$;

-- ── 4. First run ────────────────────────────────────────────────────────────
-- Populate the board immediately rather than leaving it stale until the first
-- scheduled tick.

SELECT public.refresh_top_ranks() AS top_ranks_rows_written;

NOTIFY pgrst, 'reload schema';
