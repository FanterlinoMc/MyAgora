-- ============================================================
-- MONTHLY MOVERS
-- ============================================================
-- Adds month-over-month rank movement for stores.
--
-- Design notes (read before changing anything here):
--
-- 1. Rank is computed with ROW_NUMBER() over `ranking_score`, NOT read from
--    `top_ranks.rank`. That column is only maintained by the in-app writer
--    (`SupabaseTopRanksWriter._assignRanks`), which is dev-only and skipped on
--    web, so it is unreliable in production. Deriving rank here means snapshots
--    are correct regardless of whether any client writer has ever run.
--
-- 2. `capture_monthly_ranking_snapshot()` is idempotent per calendar month and
--    safe to call from any client, on any platform, in release builds. It is
--    NOT equivalent to the score writer and must not be gated behind
--    `AppConfig.enableTopRanksWriter`. Concurrency is bounded by the UNIQUE
--    constraint plus ON CONFLICT DO NOTHING, so N clients racing converge to a
--    single snapshot without locking or trust assumptions.
--
-- 3. A store must have actually moved (delta <> 0) to count as a mover, and a
--    category needs a minimum number of ranked stores before movement is
--    meaningful at all. With a handful of stores every store is trivially a
--    "mover", which is noise, not a signal.
-- ============================================================

-- ── 1. Snapshot table ────────────────────────────────────────────────────────

CREATE TABLE IF NOT EXISTS public.ranking_snapshots (
  id            UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  store_id      UUID NOT NULL REFERENCES public.stores(id) ON DELETE CASCADE,
  category      TEXT NOT NULL DEFAULT 'All',
  -- First day of the month the snapshot represents, e.g. 2026-09-01.
  period_month  DATE NOT NULL,
  rank          INTEGER NOT NULL,
  ranking_score DOUBLE PRECISION DEFAULT 0.0,
  store_name    TEXT,
  photo_url     TEXT,
  captured_at   TIMESTAMPTZ DEFAULT NOW(),
  UNIQUE (store_id, category, period_month)
);

CREATE INDEX IF NOT EXISTS ranking_snapshots_category_period_idx
  ON public.ranking_snapshots (category, period_month DESC);

-- ── 2. RLS: world-readable, writable only through the SECURITY DEFINER fn ────

ALTER TABLE public.ranking_snapshots ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "ranking_snapshots_read_all" ON public.ranking_snapshots;
CREATE POLICY "ranking_snapshots_read_all"
  ON public.ranking_snapshots FOR SELECT USING (true);

-- Deliberately no INSERT/UPDATE/DELETE policy: capture goes through
-- capture_monthly_ranking_snapshot(), which is SECURITY DEFINER. This keeps
-- clients from writing arbitrary history while still letting them trigger a
-- capture.

-- ── 3. Capture: idempotent per month ─────────────────────────────────────────

CREATE OR REPLACE FUNCTION public.capture_monthly_ranking_snapshot()
RETURNS INTEGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_period DATE := date_trunc('month', NOW())::date;
  v_inserted INTEGER := 0;
BEGIN
  INSERT INTO public.ranking_snapshots (
    store_id, category, period_month, rank, ranking_score, store_name, photo_url
  )
  SELECT
    t.store_id,
    t.category,
    v_period,
    ROW_NUMBER() OVER (
      PARTITION BY t.category ORDER BY t.ranking_score DESC, t.store_id
    ),
    t.ranking_score,
    t.store_name,
    t.photo_url
  FROM public.top_ranks t
  ON CONFLICT (store_id, category, period_month) DO NOTHING;

  GET DIAGNOSTICS v_inserted = ROW_COUNT;
  RETURN v_inserted;
END;
$$;

GRANT EXECUTE ON FUNCTION public.capture_monthly_ranking_snapshot() TO anon, authenticated;

-- ── 4. Read: month-over-month movers ─────────────────────────────────────────

CREATE OR REPLACE FUNCTION public.get_monthly_movers(
  p_category   TEXT DEFAULT 'All',
  p_limit      INTEGER DEFAULT 10,
  p_min_stores INTEGER DEFAULT 5
)
RETURNS TABLE (
  store_id       UUID,
  -- stores.owner_id. The app opens a store by profile (`profile_direct`
  -- route), not by store id, so this must travel with the row or the cards
  -- cannot navigate anywhere.
  profile_id     TEXT,
  store_name     TEXT,
  photo_url      TEXT,
  category       TEXT,
  current_rank   INTEGER,
  previous_rank  INTEGER,
  delta          INTEGER,
  ranking_score  DOUBLE PRECISION,
  average_rating DOUBLE PRECISION,
  review_count   INTEGER
)
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
#variable_conflict use_column
DECLARE
  v_current_period DATE := date_trunc('month', NOW())::date;
  v_baseline       DATE;
  v_store_count    INTEGER;
BEGIN
  -- NOTE: the RETURNS TABLE names above (store_id, category, delta, rank, ...)
  -- are also PL/pgSQL variables, so an *unqualified* reference to any of them
  -- inside a query is ambiguous and raises at runtime, not at CREATE time.
  -- Every column reference below is therefore table-qualified, and
  -- `#variable_conflict use_column` makes the column win if one is ever missed.
  -- Locals are `v_`/`p_`-prefixed so they can never collide.
  -- Most recent snapshot from a month before the current one. Using "before
  -- current month" rather than "exactly last month" means a gap in capture
  -- (nobody opened the app for a month) degrades to a longer comparison window
  -- instead of showing nothing.
  SELECT s.period_month INTO v_baseline
  FROM public.ranking_snapshots s
  WHERE s.category = p_category
    AND s.period_month < v_current_period
  ORDER BY s.period_month DESC
  LIMIT 1;

  IF v_baseline IS NULL THEN
    RETURN; -- No history yet. Caller renders the "building history" state.
  END IF;

  SELECT COUNT(*) INTO v_store_count
  FROM public.top_ranks t
  WHERE t.category = p_category;

  IF v_store_count < p_min_stores THEN
    RETURN; -- Too few stores for movement to carry information.
  END IF;

  RETURN QUERY
  WITH current_ranks AS (
    SELECT
      t.store_id,
      st.owner_id AS profile_id,
      t.store_name,
      t.photo_url,
      t.category,
      t.ranking_score,
      t.average_rating,
      t.review_count,
      ROW_NUMBER() OVER (
        PARTITION BY t.category ORDER BY t.ranking_score DESC, t.store_id
      )::INTEGER AS rnk
    FROM public.top_ranks t
    JOIN public.stores st ON st.id = t.store_id
    WHERE t.category = p_category
  )
  SELECT
    c.store_id,
    c.profile_id,
    c.store_name,
    c.photo_url,
    c.category,
    c.rnk,
    s.rank,
    (s.rank - c.rnk)::INTEGER AS delta,
    c.ranking_score,
    c.average_rating,
    c.review_count
  FROM current_ranks c
  -- INNER JOIN: a store with no baseline row is new, not a mover. Showing it
  -- as a huge climber would overstate movement that never happened.
  JOIN public.ranking_snapshots s
    ON s.store_id = c.store_id
   AND s.category = c.category
   AND s.period_month = v_baseline
  WHERE s.rank <> c.rnk
  ORDER BY abs(s.rank - c.rnk) DESC, c.rnk ASC
  LIMIT p_limit;
END;
$$;

GRANT EXECUTE ON FUNCTION public.get_monthly_movers(TEXT, INTEGER, INTEGER) TO anon, authenticated;
