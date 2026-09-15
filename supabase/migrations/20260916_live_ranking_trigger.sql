-- ============================================================
-- LIVE RANKING: rescore a store the moment its reviews change
-- ============================================================
-- CTO-approved feature 3 with feature 19 folded in (STATUS.md 1.8 item 3).
-- Condition: movement stays live, with no 15-minute delay.
--
-- Until now `top_ranks` moved only when pg_cron ran `refresh_top_ranks()`
-- (every 15 minutes), and the board hid that by recomputing scores for up to
-- 24 stores per emission in Dart. This migration moves "live" to the server:
--
--   * A statement-level trigger on `reviews` rescores only the stores the
--     statement touched and re-ranks only the categories those stores are in.
--   * Realtime already publishes `top_ranks`, so every open board sees the new
--     score and rank within a second, and the client stops recomputing.
--   * The `*/15` job stays as the backstop: it rebuilds everything, deletes
--     stale rows, and repairs anything a skipped trigger run left behind.
--
-- APPLY ORDER: after 20260912_refresh_top_ranks.sql (applied) and after
-- 20260914_restrict_ranking_writes.sql. Block 0 refuses to run otherwise.
-- The Supabase SQL editor runs this file as one transaction, so any
-- RAISE EXCEPTION below rolls the whole file back.
--
-- ── The formula (one copy, used by the trigger AND the cron job) ────────────
--
-- `public.ranking_score(...)`, transcribed from
-- `lib/ui/reviews/realtime_ranking_service.dart` `calculateRankingScore`:
--
--   score = clamp0..5( clamp0..5(avgRating) x min(1, log10(n + 1))
--                      + min(0.3, helpful / max(1, n))
--                      + min(0.2, last30 / max(1, n))
--                      + sentimentModifier )
--
-- ── The sentiment term (feature 19) ─────────────────────────────────────────
--
-- Dart defines it in two steps:
--   1. `SentimentService.overallSentiment(texts)` (sentiment_service.dart):
--      mean of the per-review lexicon scores (each in -1..1) over reviews whose
--      text is not blank; mean > 0.1 -> 'positive', mean < -0.1 -> 'negative',
--      otherwise 'neutral'; no non-blank text -> null.
--   2. `calculateRankingScore(overallSentiment:)`: 'positive' -> +weight,
--      'negative' -> -weight, 'neutral' or null -> 0.
--
-- The server reproduces both steps, from the score the app already stores at
-- write time (`reviews.metadata.sentiment.score`, since 2026-09-07; written by
-- `ReviewRepository.addReview` from `SentimentService.analyzeSync`). The lexicon
-- is NOT reimplemented in SQL:
--   * sentiment_mean = AVG over the store's reviews with non-blank `comment` of
--       the stored score clamped to -1..1, or 0 where the row has none (reviews
--       before 2026-09-07, or a non-numeric value);
--     NULL when the store has no non-blank review text.
--   * modifier = +weight if mean > 0.1, -weight if mean < -0.1, else 0.
--
-- One deliberate difference from step 1: Dart re-analyses every text, while
-- the server reads the stored score and counts a row without one as 0 (the
-- CTO's rule for old reviews). A store whose reviews all predate 2026-09-07
-- therefore gets 0 on the server even if Dart would read it as positive.
-- `RealtimeRankingService.overallSentimentFromStored` is the Dart mirror of the
-- server rule.
--
-- ⚠️ THE WEIGHT SHIPS AT 0.00. `public.ranking_sentiment_weight()` below.
-- The ranking team measured the classifier before this term went live
-- (reports/ranking.md, 2026-09-16): English 18/22 correct, Arabic 12/22, and
-- at store level an Arabic-reviewed store that is 2:1 happy reads 'neutral'
-- (mean 0.022) where the same English store reads 'positive' (mean 0.167).
-- At 0.05 that is a language-dependent handicap in a public ranking. The term
-- is fully wired; turning it on is this one statement, after the Arabic
-- lexicon is fixed and stored scores are re-analysed:
--
--     CREATE OR REPLACE FUNCTION public.ranking_sentiment_weight()
--     RETURNS DOUBLE PRECISION LANGUAGE sql STABLE PARALLEL SAFE
--     AS $w$ SELECT 0.05::DOUBLE PRECISION $w$;
--
-- and the Dart mirror `RealtimeRankingService.sentimentWeight`, in one batch.
--
-- ── Why statement-level, and why only on `reviews` ──────────────────────────
--
--   * Statement-level with transition tables collects the distinct stores a
--     statement touched and rescores each once. Row-level would rescore a
--     store once per row: a table-wide UPDATE such as the likes_count backfill
--     in 20260910_wire_review_helpful.sql would re-rank the 'All' board once
--     per review in the database. PostgreSQL does not allow transition tables
--     on a multi-event trigger, hence three triggers on one function.
--   * Star ratings live on `reviews.rating`; there is no separate ratings
--     table (20260314_init_schema.sql).
--   * Helpful votes reach this trigger without a trigger of their own: a
--     `review_reactions` change runs `sync_review_helpful_count()`
--     (20260910_wire_review_helpful.sql), which UPDATEs `reviews.likes_count`,
--     and that UPDATE fires the trigger below after likes_count is written.
--     A second trigger on `review_reactions` would rescore the same store
--     twice per vote. Block 0 warns if that sync trigger is missing.
--   * An UPDATE that changes none of the columns the formula reads (e.g. a
--     `title` edit) rescores nothing.
--
-- ── Cheap re-ranking ────────────────────────────────────────────────────────
--
--   * Rescoring reads only the touched stores' reviews (index below).
--   * Re-ranking is one ROW_NUMBER() over the `top_ranks` rows of the touched
--     categories; no other store's score is recomputed.
--   * Only rows whose rank actually changed are written, so one review does
--     not rewrite, and push over realtime, every row of its category. The cron
--     job now uses the same rule. Trade-off, stated on purpose: `last_rank` now
--     means "the rank held before the most recent move", not "the rank at the
--     previous cron run". Nothing reads `last_rank` (no Dart reader;
--     get_monthly_movers reads ranking_snapshots).
--   * `rank_updated_at` moves only when the rank moves. `updated_at` is stamped
--     on every rescored row, as the cron job does, so it still shows whether
--     the job is alive.
--
-- ── Safety ──────────────────────────────────────────────────────────────────
--
--   * Every function that writes `top_ranks` is SECURITY DEFINER, owned by
--     postgres, with a fixed search_path. After
--     20260914_restrict_ranking_writes.sql no client role may write
--     `top_ranks`; an invoker-rights trigger would run as the reviewer and
--     write nothing. Block 5 re-runs that migration's assertion.
--   * No client can call the writers: EXECUTE on refresh_top_ranks,
--     ranking_upsert_stores and ranking_rerank is revoked from PUBLIC, anon
--     and authenticated (the trigger function cannot be called directly). That also closes a gap in 20260912: it revoked
--     `refresh_top_ranks()` from PUBLIC only, while Supabase grants EXECUTE on
--     new public functions to anon and authenticated directly.
--   * A failure inside the trigger is caught and logged as a WARNING, never
--     raised: a ranking bug must not make reviews unwritable. The cron job
--     repairs the board within 15 minutes.
--   * Trigger re-ranks and the cron job serialise on one transaction-level
--     advisory lock, so two review writes cannot deadlock re-ranking the same
--     'All' board.
--   * No recursion: the trigger writes only `top_ranks`, which has no trigger.
--
-- Also changed in `refresh_top_ranks()`: the 30-day cutoff and the stamps use
-- `now()` rather than `timezone('utc', now())`. The old expression is a
-- timestamp WITHOUT time zone, re-read in the session time zone; the two agree
-- only in a UTC session (Supabase's default). `now()` is right in every session.
-- ============================================================


-- ── 0. Opening checks ───────────────────────────────────────────────────────

DO $$
DECLARE
  v_missing TEXT;
BEGIN
  IF to_regclass('public.top_ranks') IS NULL THEN
    RAISE EXCEPTION 'live_ranking_trigger aborted: public.top_ranks does not exist.';
  END IF;

  SELECT string_agg(c, ', ')
    INTO v_missing
  FROM unnest(ARRAY[
    'id', 'store_id', 'category', 'store_category', 'store_name', 'photo_url',
    'ranking_score', 'average_rating', 'review_count', 'helpful_count',
    'reviews_last_30_days', 'rank', 'last_rank', 'rank_updated_at', 'updated_at'
  ]) AS c
  WHERE NOT EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'top_ranks' AND column_name = c
  );
  IF v_missing IS NOT NULL THEN
    RAISE EXCEPTION 'live_ranking_trigger aborted: top_ranks lacks column(s): %', v_missing;
  END IF;

  SELECT string_agg(c, ', ')
    INTO v_missing
  FROM unnest(ARRAY[
    'id', 'store_id', 'rating', 'comment', 'likes_count', 'metadata', 'created_at'
  ]) AS c
  WHERE NOT EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'reviews' AND column_name = c
  );
  IF v_missing IS NOT NULL THEN
    RAISE EXCEPTION 'live_ranking_trigger aborted: reviews lacks column(s): %', v_missing;
  END IF;

  IF to_regprocedure('public.refresh_top_ranks()') IS NULL THEN
    RAISE EXCEPTION 'live_ranking_trigger aborted: apply 20260912_refresh_top_ranks.sql first.';
  END IF;

  IF EXISTS (
    SELECT 1 FROM pg_policies
    WHERE schemaname = 'public'
      AND tablename = 'top_ranks'
      AND policyname = 'top_ranks_write_auth'
  ) THEN
    RAISE EXCEPTION 'live_ranking_trigger aborted: apply 20260914_restrict_ranking_writes.sql first (top_ranks_write_auth still lets clients write top_ranks).';
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_trigger
    WHERE tgrelid = 'public.review_reactions'::regclass
      AND tgname = 'review_reactions_sync_helpful'
      AND NOT tgisinternal
  ) THEN
    RAISE NOTICE 'review_reactions_sync_helpful is missing: helpful votes will not reach reviews.likes_count, so they will not move the ranking at all.';
  END IF;
END $$;


-- ── 1. Lookup path for one store's reviews ─────────────────────────────────
-- No migration indexes reviews(store_id): the unique index is
-- (user_id, store_id), which a store lookup cannot use.

CREATE INDEX IF NOT EXISTS reviews_store_id_idx
  ON public.reviews (store_id);


-- ── 2. The formula ──────────────────────────────────────────────────────────

-- The sentiment weight. 0.00 on purpose; see the header before changing it.
CREATE OR REPLACE FUNCTION public.ranking_sentiment_weight()
RETURNS DOUBLE PRECISION
LANGUAGE sql
STABLE
PARALLEL SAFE
AS $$
  SELECT 0.0::DOUBLE PRECISION
$$;

-- Step 2 of the Dart definition: the store's mean stored sentiment -> modifier.
-- Thresholds are SentimentService.overallSentiment's (> 0.1 / < -0.1).
CREATE OR REPLACE FUNCTION public.ranking_sentiment_modifier(
  p_sentiment_mean DOUBLE PRECISION
)
RETURNS DOUBLE PRECISION
LANGUAGE sql
STABLE
PARALLEL SAFE
AS $$
  SELECT CASE
           WHEN p_sentiment_mean IS NULL THEN 0.0
           WHEN p_sentiment_mean > 0.1 THEN public.ranking_sentiment_weight()
           WHEN p_sentiment_mean < -0.1 THEN -public.ranking_sentiment_weight()
           ELSE 0.0
         END::DOUBLE PRECISION
$$;

-- RealtimeRankingService.calculateRankingScore, term for term.
-- `log(numeric)` is base-10 in PostgreSQL.
CREATE OR REPLACE FUNCTION public.ranking_score(
  p_average_rating       DOUBLE PRECISION,
  p_review_count         INTEGER,
  p_helpful_count        INTEGER,
  p_reviews_last_30_days INTEGER,
  p_sentiment_mean       DOUBLE PRECISION
)
RETURNS DOUBLE PRECISION
LANGUAGE sql
STABLE
PARALLEL SAFE
AS $$
  SELECT LEAST(5.0::DOUBLE PRECISION, GREATEST(0.0::DOUBLE PRECISION,
      (
        LEAST(5.0::DOUBLE PRECISION,
              GREATEST(0.0::DOUBLE PRECISION, COALESCE(p_average_rating, 0.0)))
        * LEAST(1.0::DOUBLE PRECISION,
                log((GREATEST(COALESCE(p_review_count, 0), 0) + 1)::NUMERIC)::DOUBLE PRECISION)
      )
    + LEAST(0.3::DOUBLE PRECISION,
            GREATEST(COALESCE(p_helpful_count, 0), 0)::DOUBLE PRECISION
              / GREATEST(1, COALESCE(p_review_count, 0)))
    + LEAST(0.2::DOUBLE PRECISION,
            GREATEST(COALESCE(p_reviews_last_30_days, 0), 0)::DOUBLE PRECISION
              / GREATEST(1, COALESCE(p_review_count, 0)))
    + public.ranking_sentiment_modifier(p_sentiment_mean)
  ))
$$;


-- ── 3. Writers ──────────────────────────────────────────────────────────────

-- Rescore stores and upsert their rows, one per category. NULL = every active
-- store (the cron path). Same scope and category explosion as the 20260912
-- function: active stores only, comma list trimmed and de-duplicated, plus
-- 'All', category casing exactly as the store wrote it.
CREATE OR REPLACE FUNCTION public.ranking_upsert_stores(p_store_ids UUID[])
RETURNS INTEGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_rows INTEGER := 0;
BEGIN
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
        WHERE r.created_at >= now() - INTERVAL '30 days'
      )::INTEGER                                   AS reviews_last_30_days,
      -- Stored per-review sentiment, clamped to -1..1 in NUMERIC before the
      -- cast so an absurd stored value cannot overflow DOUBLE PRECISION and
      -- abort the cron run. Rows without a numeric score count 0. Blank text is
      -- left out, as SentimentService.overallSentiment skips it.
      AVG(
        CASE
          WHEN jsonb_typeof(r.metadata -> 'sentiment' -> 'score') = 'number'
            THEN LEAST(1, GREATEST(-1,
                   (r.metadata -> 'sentiment' ->> 'score')::NUMERIC))::DOUBLE PRECISION
          ELSE 0.0::DOUBLE PRECISION
        END
      ) FILTER (
        WHERE r.id IS NOT NULL AND btrim(COALESCE(r.comment, '')) <> ''
      )::DOUBLE PRECISION                          AS sentiment_mean
    FROM public.stores s
    LEFT JOIN public.reviews r ON r.store_id = s.id
    WHERE s.is_active
      AND (p_store_ids IS NULL OR s.id = ANY (p_store_ids))
    GROUP BY s.id, s.business_name, s.photo_url, s.category
  ),
  scored AS (
    SELECT
      st.*,
      public.ranking_score(
        st.average_rating,
        st.review_count,
        st.helpful_count,
        st.reviews_last_30_days,
        st.sentiment_mean
      ) AS ranking_score
    FROM store_stats st
  ),
  exploded AS (
    SELECT sc.*, cat.c AS category
    FROM scored sc
    CROSS JOIN LATERAL (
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
    now()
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
    updated_at           = now();

  GET DIAGNOSTICS v_rows = ROW_COUNT;
  RETURN v_rows;
END;
$$;

-- Re-rank categories by lower(category). NULL = every category (cron path).
-- Writes only rows whose rank changed. Tie-break store_id, matching
-- capture_monthly_ranking_snapshot() and the board's Dart sort.
CREATE OR REPLACE FUNCTION public.ranking_rerank(p_category_keys TEXT[])
RETURNS INTEGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_rows INTEGER := 0;
BEGIN
  WITH ranked AS (
    SELECT
      t.id,
      ROW_NUMBER() OVER (
        PARTITION BY lower(t.category)
        ORDER BY t.ranking_score DESC NULLS LAST, t.store_id
      )::INTEGER AS rnk
    FROM public.top_ranks t
    WHERE p_category_keys IS NULL
       OR lower(t.category) = ANY (p_category_keys)
  )
  UPDATE public.top_ranks t
  SET
    -- A row never ranked has rank 0 (the column default): no previous
    -- position, rather than a climb from 0.
    last_rank = CASE
                  WHEN COALESCE(t.rank, 0) = 0 THEN r.rnk
                  ELSE t.rank
                END,
    rank = r.rnk,
    rank_updated_at = now()
  FROM ranked r
  WHERE t.id = r.id
    AND t.rank IS DISTINCT FROM r.rnk;

  GET DIAGNOSTICS v_rows = ROW_COUNT;
  RETURN v_rows;
END;
$$;

-- The cron job: same signature, same grants, same return value (rows written
-- by the upsert). Now built from the shared writers above.
CREATE OR REPLACE FUNCTION public.refresh_top_ranks()
RETURNS INTEGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_rows INTEGER := 0;
BEGIN
  -- Serialise with the review trigger (block 4).
  PERFORM pg_advisory_xact_lock(hashtext('public.top_ranks'));

  v_rows := public.ranking_upsert_stores(NULL);

  -- Drop rows that no longer describe anything (unchanged from 20260912,
  -- including the EXACT category comparison and its reason: a legacy row that
  -- differs only in case would otherwise sit beside the fresh one and list the
  -- same store twice on one lower(category) board). Left to this job only; the
  -- trigger never deletes.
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
      AND cat.c = t.category
  );

  PERFORM public.ranking_rerank(NULL);

  RETURN v_rows;
END;
$$;

COMMENT ON FUNCTION public.refresh_top_ranks() IS
  'Backstop full recompute of public.top_ranks (pg_cron */15). Formula: public.ranking_score. Live updates come from the reviews_live_ranking_* triggers.';


-- ── 4. The trigger ──────────────────────────────────────────────────────────

CREATE OR REPLACE FUNCTION public.ranking_on_reviews_change()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_store_ids UUID[];
  v_keys      TEXT[];
BEGIN
  -- Transition tables are named per trigger (block 4 below). PL/pgSQL plans a
  -- statement only when it runs, so a branch naming old_rows is never planned
  -- by the INSERT trigger, which has no old_rows.
  IF TG_OP = 'INSERT' THEN
    SELECT array_agg(DISTINCT n.store_id)
      INTO v_store_ids
    FROM new_rows n
    WHERE n.store_id IS NOT NULL;

  ELSIF TG_OP = 'DELETE' THEN
    SELECT array_agg(DISTINCT o.store_id)
      INTO v_store_ids
    FROM old_rows o
    WHERE o.store_id IS NOT NULL;

  ELSE
    -- Only rows whose ranking inputs changed. A moved review rescores both
    -- the store it left and the store it joined.
    SELECT array_agg(DISTINCT x.store_id)
      INTO v_store_ids
    FROM (
      SELECT n.store_id, o.store_id AS old_store_id
      FROM new_rows n
      JOIN old_rows o ON o.id = n.id
      WHERE n.store_id    IS DISTINCT FROM o.store_id
         OR n.rating      IS DISTINCT FROM o.rating
         OR n.likes_count IS DISTINCT FROM o.likes_count
         OR n.created_at  IS DISTINCT FROM o.created_at
         OR n.comment     IS DISTINCT FROM o.comment
         OR (n.metadata -> 'sentiment') IS DISTINCT FROM (o.metadata -> 'sentiment')
    ) changed
    CROSS JOIN LATERAL (
      VALUES (changed.store_id), (changed.old_store_id)
    ) AS x (store_id)
    WHERE x.store_id IS NOT NULL;
  END IF;

  IF v_store_ids IS NULL OR cardinality(v_store_ids) = 0 THEN
    RETURN NULL;
  END IF;

  BEGIN
    PERFORM pg_advisory_xact_lock(hashtext('public.top_ranks'));

    PERFORM public.ranking_upsert_stores(v_store_ids);

    SELECT array_agg(DISTINCT lower(t.category))
      INTO v_keys
    FROM public.top_ranks t
    WHERE t.store_id = ANY (v_store_ids);

    IF v_keys IS NOT NULL THEN
      PERFORM public.ranking_rerank(v_keys);
    END IF;
  EXCEPTION WHEN OTHERS THEN
    -- Never block a review write on the ranking. The */15 job catches up.
    RAISE WARNING 'live ranking update skipped for stores % (% %); refresh_top_ranks will repair it',
      v_store_ids, SQLSTATE, SQLERRM;
  END;

  RETURN NULL;
END;
$$;

DROP TRIGGER IF EXISTS reviews_live_ranking_insert ON public.reviews;
CREATE TRIGGER reviews_live_ranking_insert
  AFTER INSERT ON public.reviews
  REFERENCING NEW TABLE AS new_rows
  FOR EACH STATEMENT
  EXECUTE FUNCTION public.ranking_on_reviews_change();

DROP TRIGGER IF EXISTS reviews_live_ranking_update ON public.reviews;
CREATE TRIGGER reviews_live_ranking_update
  AFTER UPDATE ON public.reviews
  REFERENCING OLD TABLE AS old_rows NEW TABLE AS new_rows
  FOR EACH STATEMENT
  EXECUTE FUNCTION public.ranking_on_reviews_change();

DROP TRIGGER IF EXISTS reviews_live_ranking_delete ON public.reviews;
CREATE TRIGGER reviews_live_ranking_delete
  AFTER DELETE ON public.reviews
  REFERENCING OLD TABLE AS old_rows
  FOR EACH STATEMENT
  EXECUTE FUNCTION public.ranking_on_reviews_change();


-- ── 5. Ownership, grants, and the write-restriction assertion ──────────────

DO $$
DECLARE
  v_fn TEXT;
BEGIN
  FOREACH v_fn IN ARRAY ARRAY[
    'public.refresh_top_ranks()',
    'public.ranking_upsert_stores(uuid[])',
    'public.ranking_rerank(text[])',
    'public.ranking_on_reviews_change()'
  ] LOOP
    BEGIN
      EXECUTE format('ALTER FUNCTION %s OWNER TO postgres', v_fn);
    EXCEPTION WHEN insufficient_privilege OR undefined_object THEN
      RAISE NOTICE 'Could not set owner on %; it must be owned by a role that can write public.top_ranks, or live ranking silently does nothing.', v_fn;
    END;
  END LOOP;

  -- Writers: no client may call them. `ranking_on_reviews_change()` is left
  -- out on purpose: a trigger function cannot be called over RPC or directly
  -- at all, and revoking EXECUTE on it gains nothing while any doubt about
  -- fire-time privilege checks would put every review write at risk.
  FOREACH v_fn IN ARRAY ARRAY[
    'public.refresh_top_ranks()',
    'public.ranking_upsert_stores(uuid[])',
    'public.ranking_rerank(text[])'
  ] LOOP
    EXECUTE format('REVOKE ALL ON FUNCTION %s FROM PUBLIC', v_fn);
    BEGIN
      EXECUTE format('REVOKE ALL ON FUNCTION %s FROM anon', v_fn);
    EXCEPTION WHEN undefined_object THEN
      NULL;
    END;
    BEGIN
      EXECUTE format('REVOKE ALL ON FUNCTION %s FROM authenticated', v_fn);
    EXCEPTION WHEN undefined_object THEN
      NULL;
    END;
  END LOOP;

  BEGIN
    EXECUTE 'GRANT EXECUTE ON FUNCTION public.refresh_top_ranks() TO service_role';
  EXCEPTION WHEN undefined_object THEN
    RAISE NOTICE 'Role service_role does not exist here; skipping that grant.';
  END;
END $$;

DO $$
DECLARE
  v_bad TEXT;
BEGIN
  -- 20260914_restrict_ranking_writes.sql's own assertion, re-run: every
  -- function that writes top_ranks must be SECURITY DEFINER.
  SELECT string_agg(p.oid::regprocedure::text, ', ')
    INTO v_bad
  FROM pg_proc p
  JOIN pg_namespace n ON n.oid = p.pronamespace
  WHERE n.nspname = 'public'
    AND NOT p.prosecdef
    AND p.prosrc ~* '(insert\s+into|update|delete\s+from)\s+(public\.)?top_ranks\M';
  IF v_bad IS NOT NULL THEN
    RAISE EXCEPTION 'live_ranking_trigger aborted: SECURITY INVOKER function(s) write top_ranks: %', v_bad;
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_proc
    WHERE oid = 'public.ranking_on_reviews_change()'::regprocedure
      AND prosecdef
  ) THEN
    RAISE EXCEPTION 'live_ranking_trigger aborted: ranking_on_reviews_change is not SECURITY DEFINER.';
  END IF;

  -- Client writes stay closed: the only policy on top_ranks is a SELECT.
  SELECT string_agg(policyname || ' (' || cmd || ')', ', ')
    INTO v_bad
  FROM pg_policies
  WHERE schemaname = 'public'
    AND tablename = 'top_ranks'
    AND cmd <> 'SELECT';
  IF v_bad IS NOT NULL THEN
    RAISE EXCEPTION 'live_ranking_trigger aborted: top_ranks has write policies: %', v_bad;
  END IF;
END $$;


-- ── 6. First run ────────────────────────────────────────────────────────────
-- Rebuild once under the shared formula, so every row and rank is consistent
-- before the first trigger fires. The existing pg_cron job keeps calling
-- `SELECT public.refresh_top_ranks();` unchanged; it is not rescheduled here.

SELECT public.refresh_top_ranks() AS top_ranks_rows_written;

NOTIFY pgrst, 'reload schema';


-- ============================================================
-- READ-ONLY CHECKS, after applying (run one at a time)
-- ============================================================
--
-- 1. The four writers are SECURITY DEFINER and owned by postgres:
--      SELECT p.oid::regprocedure, p.prosecdef, pg_get_userbyid(p.proowner)
--      FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace
--      WHERE n.nspname = 'public'
--        AND p.proname IN ('refresh_top_ranks', 'ranking_upsert_stores',
--                          'ranking_rerank', 'ranking_on_reviews_change');
--    Expect 4 rows, prosecdef true, owner postgres.
--
-- 2. No client can call them:
--      SELECT routine_name, grantee, privilege_type
--      FROM information_schema.routine_privileges
--      WHERE routine_schema = 'public'
--        AND routine_name IN ('refresh_top_ranks', 'ranking_upsert_stores',
--                             'ranking_rerank')
--        AND grantee IN ('PUBLIC', 'anon', 'authenticated');
--    Expect 0 rows.
--
-- 3. The three triggers exist and are enabled:
--      SELECT tgname, tgenabled FROM pg_trigger
--      WHERE tgrelid = 'public.reviews'::regclass
--        AND tgname LIKE 'reviews_live_ranking_%';
--    Expect 3 rows, tgenabled 'O'.
--
-- 4. Client writes are still closed:
--      SELECT policyname, cmd FROM pg_policies WHERE tablename = 'top_ranks';
--    Expect one row: top_ranks_read_all, SELECT.
--
-- 5. Both cron jobs exist and have run:
--      SELECT jobid, jobname, schedule, active FROM cron.job
--      WHERE jobname IN ('refresh_top_ranks', 'capture_monthly_ranking_snapshot');
--      SELECT j.jobname, d.status, d.start_time
--      FROM cron.job_run_details d JOIN cron.job j USING (jobid)
--      WHERE j.jobname = 'refresh_top_ranks'
--      ORDER BY d.start_time DESC LIMIT 3;
--
-- 6. Every row is ranked, and ranks are 1..n with no gaps or repeats:
--      SELECT count(*) FROM public.top_ranks WHERE COALESCE(rank, 0) = 0;
--    Expect 0.
--      SELECT lower(category), count(*), count(DISTINCT rank), max(rank)
--      FROM public.top_ranks GROUP BY 1
--      HAVING count(*) <> count(DISTINCT rank) OR max(rank) <> count(*);
--    Expect 0 rows.
--
-- 7. Liveness (the job is alive if nothing is older than one tick):
--      SELECT max(now() - updated_at) FROM public.top_ranks;
--    Expect under 16 minutes.
--
-- 8. The sentiment weight is what was decided:
--      SELECT public.ranking_sentiment_weight();
--    Expect 0 until the CTO turns it on.
--
-- 9. How many reviews carry a stored sentiment score (what the term would read):
--      SELECT count(*) FILTER (
--               WHERE jsonb_typeof(metadata -> 'sentiment' -> 'score') = 'number'
--             ) AS with_score,
--             count(*) AS with_text
--      FROM public.reviews WHERE btrim(COALESCE(comment, '')) <> '';
--
-- 10. Real Arabic reviews, to repeat the accuracy check on live wording:
--      SELECT comment, metadata -> 'sentiment' ->> 'label' AS label,
--             metadata -> 'sentiment' ->> 'score' AS score
--      FROM public.reviews
--      WHERE comment ~ '[ا-ي]'
--      ORDER BY created_at DESC LIMIT 50;
--
-- 11. The formula agrees with itself (every row equals a fresh computation):
--      SELECT count(*) FROM public.top_ranks t
--      JOIN LATERAL (
--        SELECT public.ranking_score(t.average_rating, t.review_count,
--                 t.helpful_count, t.reviews_last_30_days, NULL) AS s
--      ) f ON true
--      WHERE abs(t.ranking_score - f.s) > 1e-9;
--    Expect 0 while the weight is 0 (the stored rows carry no sentiment mean,
--    so this check is exact only at weight 0).
--
-- SIGNED-IN TEST (writes; not read-only): write or edit one review, then
--      SELECT category, ranking_score, rank, last_rank, updated_at, rank_updated_at
--      FROM public.top_ranks WHERE store_id = '<that store>';
--    `updated_at` should be seconds old, not up to 15 minutes. Then mark a
--    review Helpful and check `helpful_count` moves the same way.
-- ============================================================
