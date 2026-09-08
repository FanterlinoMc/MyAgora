-- ============================================================
-- FIX: case-insensitive category matching in get_monthly_movers
-- ============================================================
-- Found by the design/2b child workspace: get_monthly_movers compared
-- t.category = p_category case-sensitively, while the Dart side
-- (rankingStreamProvider, normalizeDiscoverCategory) matches categories
-- case-insensitively. A store whose category casing differs between
-- stores.category and top_ranks.category could show a rank with no movement.
--
-- Shipped as a new migration (CREATE OR REPLACE) rather than an edit to
-- 20260907_add_monthly_movers.sql, because that file may already be applied.
-- Body otherwise identical to the original.
-- ============================================================

CREATE OR REPLACE FUNCTION public.get_monthly_movers(
  p_category   TEXT DEFAULT 'All',
  p_limit      INTEGER DEFAULT 10,
  p_min_stores INTEGER DEFAULT 5
)
RETURNS TABLE (
  store_id       UUID,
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
  SELECT s.period_month INTO v_baseline
  FROM public.ranking_snapshots s
  WHERE lower(s.category) = lower(p_category)
    AND s.period_month < v_current_period
  ORDER BY s.period_month DESC
  LIMIT 1;

  IF v_baseline IS NULL THEN
    RETURN;
  END IF;

  SELECT COUNT(*) INTO v_store_count
  FROM public.top_ranks t
  WHERE lower(t.category) = lower(p_category);

  IF v_store_count < p_min_stores THEN
    RETURN;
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
        PARTITION BY lower(t.category)
        ORDER BY t.ranking_score DESC, t.store_id
      )::INTEGER AS rnk
    FROM public.top_ranks t
    JOIN public.stores st ON st.id = t.store_id
    WHERE lower(t.category) = lower(p_category)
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
  JOIN public.ranking_snapshots s
    ON s.store_id = c.store_id
   AND lower(s.category) = lower(c.category)
   AND s.period_month = v_baseline
  WHERE s.rank <> c.rnk
  ORDER BY abs(s.rank - c.rnk) DESC, c.rnk ASC
  LIMIT p_limit;
END;
$$;
