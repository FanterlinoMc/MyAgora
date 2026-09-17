-- ============================================================
-- 20260918_hotels_travel_and_descriptions.sql
-- ============================================================
-- CTO-approved, Wave B (docs/engineering/STATUS.md §1.7, 2026-09-17).
-- Two data fixes, no schema change. The lead changes the app's category list
-- (`store_categories.dart`, `category_theme.dart`, l10n) in the same release.
--
-- ── 1. The category `Hoteles & Travel` becomes `Hotels & Travel` ────────────
--
-- Columns that hold a STORE category string (grep over every migration and
-- over the Dart writers):
--
--   stores.category                  comma list, the source of truth
--   products.category                a product form pre-fills the store's main
--   delivery_products.category       category (Froms/product.dart); the two
--   in_store_products.category       mirrors are rewritten here too, so a stale
--                                    mirror row cannot keep the old spelling
--   posts.category                   copied from the store row by post_from.dart
--   top_ranks.category               one exploded entry per row
--   top_ranks.store_category         the store's whole comma list, copied
--   ranking_snapshots.category       one exploded entry per monthly row
--   leaderboards.category            legacy, single value, no reader
--
-- Deliberately NOT changed:
--   rankings            has no category column (init_schema: period, metadata)
--   menu_items.category a café menu section typed by the owner, not a store
--                       category
--
-- Matching: a whole entry, trimmed, case-insensitive (`hoteles & travel`).
-- In a comma list only the matching entry is replaced; every other entry is
-- kept byte for byte, and the replaced entry keeps its surrounding spaces. If a
-- list already holds `Hotels & Travel`, the old entry is dropped instead, so
-- no store lists the category twice.
--
-- Unique keys: top_ranks UNIQUE (store_id, category) and ranking_snapshots
-- UNIQUE (store_id, category, period_month). Both spellings can sit side by
-- side for one store (the ranking writers compare categories exactly), so a
-- plain UPDATE could raise 23505. Where the correct spelling already exists
-- for the same key, the old-spelled row is deleted; otherwise it is renamed.
-- A renamed top_ranks row keeps its rank, last_rank and rank_updated_at.
--
-- The ranking (20260916_live_ranking_trigger.sql), checked:
--   * ranking_upsert_stores explodes stores.category with btrim and writes
--     top_ranks.category exactly as the store spells it;
--   * refresh_top_ranks (*/15) DELETES every top_ranks row whose category is
--     not exactly an entry of its store's list, then re-ranks;
--   * ranking_rerank partitions by lower(category).
-- So stores and top_ranks are renamed in ONE transaction, under the same
-- advisory lock the trigger and the cron take. Otherwise the cron could run
-- between the two and recreate or delete rows. After the rename the section
-- re-ranks the one board key `hotels & travel`; nothing else needs changing.
-- The live review trigger only fires on reviews, so it is not involved.
--
-- ── 2. Invented store descriptions are cleared ──────────────────────────────
--
-- Until 9b952362 the store form built a fresh StoreModel with
--   description: 'Store located in $_city'
-- and wrote it over the real value. Cleared here, to '' (the column is
-- NOT NULL DEFAULT ''), only where the trimmed description equals, ignoring
-- case:
--   'Store located in ' || the store's own trimmed city   (city not blank), or
--   'Store located in'                                    (what a blank city
--                                                          produced, trimmed)
-- No regex: a description that names another city, or says anything more, is
-- not touched. Rows that START with the phrase but do not match are counted in
-- a NOTICE for the CTO to look at by hand; they are not changed.
--
-- 20260917_guard_derived_counts.sql does not cover `description`:
-- guard_stores_derived_columns pins only rating, review_count and
-- ranking_score, and it returns NEW untouched when current_user is not anon or
-- authenticated. This file runs as postgres in the SQL editor, so the guard
-- does not touch it whether or not that migration is applied first.
--
-- ── Apply ───────────────────────────────────────────────────────────────────
--
-- Independent of every other unapplied file (20260917_*). Safe in any
-- position. If 20260917_delete_test_store_great_day.sql runs first, that store
-- (description "Store located in Cairo") is already gone; if this file runs
-- first, its description is cleared and the delete still matches (it checks
-- name and category, not description).
--
-- One transaction. Re-running it changes nothing: every UPDATE and DELETE only
-- matches rows still in the old state.
-- ============================================================


-- ── 0. Read-only: what this file will change (run alone, before applying) ──
-- The dashboard shows only the last result, so the same counts are also
-- raised as NOTICEs by the opening block below.
--
--   SELECT 'stores.category' AS col, count(*) FROM public.stores
--     WHERE EXISTS (SELECT 1 FROM unnest(string_to_array(category, ',')) e
--                   WHERE lower(btrim(e)) = 'hoteles & travel')
--   UNION ALL SELECT 'products.category', count(*) FROM public.products
--     WHERE lower(btrim(category)) = 'hoteles & travel'
--   UNION ALL SELECT 'posts.category', count(*) FROM public.posts
--     WHERE lower(btrim(category)) = 'hoteles & travel'
--   UNION ALL SELECT 'top_ranks.category', count(*) FROM public.top_ranks
--     WHERE lower(btrim(category)) = 'hoteles & travel'
--   UNION ALL SELECT 'ranking_snapshots.category', count(*) FROM public.ranking_snapshots
--     WHERE lower(btrim(category)) = 'hoteles & travel'
--   UNION ALL SELECT 'leaderboards.category', count(*) FROM public.leaderboards
--     WHERE lower(btrim(category)) = 'hoteles & travel'
--   UNION ALL SELECT 'stores.description (invented)', count(*) FROM public.stores s
--     WHERE (btrim(COALESCE(s.city, '')) <> ''
--            AND lower(btrim(s.description)) = lower('Store located in ' || btrim(s.city)))
--        OR lower(btrim(s.description)) = 'store located in';


BEGIN;

-- ── 1. Opening checks ───────────────────────────────────────────────────────

DO $$
DECLARE
  v_missing TEXT;
  v_n       BIGINT;
BEGIN
  SELECT string_agg(req.t || '.' || req.c, ', ')
    INTO v_missing
  FROM (VALUES
    ('stores', 'id'), ('stores', 'category'), ('stores', 'city'), ('stores', 'description'),
    ('products', 'category'), ('delivery_products', 'category'), ('in_store_products', 'category'),
    ('posts', 'category'),
    ('top_ranks', 'store_id'), ('top_ranks', 'category'), ('top_ranks', 'store_category'),
    ('top_ranks', 'ranking_score'),
    ('ranking_snapshots', 'store_id'), ('ranking_snapshots', 'category'),
    ('ranking_snapshots', 'period_month'),
    ('leaderboards', 'category')
  ) AS req (t, c)
  WHERE NOT EXISTS (
    SELECT 1 FROM information_schema.columns ic
    WHERE ic.table_schema = 'public'
      AND ic.table_name = req.t
      AND ic.column_name = req.c
  );
  IF v_missing IS NOT NULL THEN
    RAISE EXCEPTION 'hotels_travel_and_descriptions aborted: missing column(s): %', v_missing;
  END IF;

  IF to_regprocedure('public.ranking_rerank(text[])') IS NULL THEN
    RAISE EXCEPTION 'hotels_travel_and_descriptions aborted: public.ranking_rerank(text[]) is missing (20260916_live_ranking_trigger.sql)';
  END IF;

  -- The column must still be NOT NULL DEFAULT '' (cleared descriptions are '').
  IF NOT EXISTS (
    SELECT 1 FROM information_schema.columns ic
    WHERE ic.table_schema = 'public' AND ic.table_name = 'stores'
      AND ic.column_name = 'description' AND ic.is_nullable = 'NO'
  ) THEN
    RAISE NOTICE 'stores.description is nullable now; this file still writes '''' (not NULL).';
  END IF;

  -- Counts, before any change.
  SELECT count(*) INTO v_n FROM public.stores s
  WHERE EXISTS (SELECT 1 FROM unnest(string_to_array(s.category, ',')) e
                WHERE lower(btrim(e)) = 'hoteles & travel');
  RAISE NOTICE 'stores listing Hoteles & Travel: %', v_n;

  SELECT count(*) INTO v_n FROM public.products WHERE lower(btrim(category)) = 'hoteles & travel';
  RAISE NOTICE 'products rows: %', v_n;
  SELECT count(*) INTO v_n FROM public.delivery_products WHERE lower(btrim(category)) = 'hoteles & travel';
  RAISE NOTICE 'delivery_products rows: %', v_n;
  SELECT count(*) INTO v_n FROM public.in_store_products WHERE lower(btrim(category)) = 'hoteles & travel';
  RAISE NOTICE 'in_store_products rows: %', v_n;
  SELECT count(*) INTO v_n FROM public.posts WHERE lower(btrim(category)) = 'hoteles & travel';
  RAISE NOTICE 'posts rows: %', v_n;
  SELECT count(*) INTO v_n FROM public.top_ranks WHERE lower(btrim(category)) = 'hoteles & travel';
  RAISE NOTICE 'top_ranks rows (category): %', v_n;
  SELECT count(*) INTO v_n FROM public.top_ranks t
  WHERE EXISTS (SELECT 1 FROM unnest(string_to_array(t.store_category, ',')) e
                WHERE lower(btrim(e)) = 'hoteles & travel');
  RAISE NOTICE 'top_ranks rows (store_category): %', v_n;
  SELECT count(*) INTO v_n FROM public.ranking_snapshots WHERE lower(btrim(category)) = 'hoteles & travel';
  RAISE NOTICE 'ranking_snapshots rows: %', v_n;
  SELECT count(*) INTO v_n FROM public.leaderboards WHERE lower(btrim(category)) = 'hoteles & travel';
  RAISE NOTICE 'leaderboards rows: %', v_n;

  SELECT count(*) INTO v_n FROM public.stores s
  WHERE (btrim(COALESCE(s.city, '')) <> ''
         AND lower(btrim(s.description)) = lower('Store located in ' || btrim(s.city)))
     OR lower(btrim(s.description)) = 'store located in';
  RAISE NOTICE 'invented descriptions to clear: %', v_n;

  SELECT count(*) INTO v_n FROM public.stores s
  WHERE lower(btrim(s.description)) LIKE 'store located in%'
    AND NOT (
      (btrim(COALESCE(s.city, '')) <> ''
       AND lower(btrim(s.description)) = lower('Store located in ' || btrim(s.city)))
      OR lower(btrim(s.description)) = 'store located in'
    );
  IF v_n > 0 THEN
    RAISE NOTICE '% description(s) start with "Store located in" but do not match the store''s city. NOT changed; review by hand (read-only check 4).', v_n;
  END IF;
END $$;


-- ── 2. Helper for comma lists (session-only, dropped at the end) ────────────
-- Replaces each entry equal to 'hoteles & travel' (trimmed, any case) with
-- 'Hotels & Travel', keeping its surrounding spaces; drops it instead when the
-- list already holds 'hotels & travel'. Other entries are kept verbatim.

CREATE FUNCTION pg_temp.rename_hotels_travel(p_list TEXT)
RETURNS TEXT
LANGUAGE sql
IMMUTABLE
AS $$
  SELECT CASE
    WHEN p_list IS NULL THEN NULL
    ELSE (
      SELECT string_agg(
               CASE
                 WHEN lower(btrim(u.e)) = 'hoteles & travel'
                   THEN COALESCE(substring(u.e FROM '^\s*'), '')
                        || 'Hotels & Travel'
                        || COALESCE(substring(u.e FROM '\s*$'), '')
                 ELSE u.e
               END,
               ',' ORDER BY u.ord)
      FROM unnest(string_to_array(p_list, ',')) WITH ORDINALITY AS u (e, ord)
      WHERE NOT (
        lower(btrim(u.e)) = 'hoteles & travel'
        AND EXISTS (
          SELECT 1 FROM unnest(string_to_array(p_list, ',')) AS v (e)
          WHERE lower(btrim(v.e)) = 'hotels & travel'
        )
      )
    )
  END;
$$;


-- ── 3. Rename the category ──────────────────────────────────────────────────

-- Same lock as ranking_on_reviews_change and refresh_top_ranks: neither can
-- run between the stores rename and the top_ranks rename.
SELECT pg_advisory_xact_lock(hashtext('public.top_ranks'));

-- 3a. stores.category (comma list). A list reduced to nothing keeps ''.
UPDATE public.stores s
SET category = COALESCE(pg_temp.rename_hotels_travel(s.category), '')
WHERE EXISTS (SELECT 1 FROM unnest(string_to_array(s.category, ',')) e
              WHERE lower(btrim(e)) = 'hoteles & travel');

-- 3b. Products and their mirrors (single value, no unique key on category).
UPDATE public.products
SET category = 'Hotels & Travel'
WHERE lower(btrim(category)) = 'hoteles & travel';

UPDATE public.delivery_products
SET category = 'Hotels & Travel'
WHERE lower(btrim(category)) = 'hoteles & travel';

UPDATE public.in_store_products
SET category = 'Hotels & Travel'
WHERE lower(btrim(category)) = 'hoteles & travel';

-- 3c. Posts.
UPDATE public.posts
SET category = 'Hotels & Travel'
WHERE lower(btrim(category)) = 'hoteles & travel';

-- 3d. top_ranks.category: drop the old-spelled row where the store already
-- has a correctly spelled one (UNIQUE (store_id, category)), rename the rest.
DELETE FROM public.top_ranks t
WHERE lower(btrim(t.category)) = 'hoteles & travel'
  AND EXISTS (
    SELECT 1 FROM public.top_ranks k
    WHERE k.store_id = t.store_id
      AND k.category = 'Hotels & Travel'
  );

UPDATE public.top_ranks
SET category = 'Hotels & Travel'
WHERE lower(btrim(category)) = 'hoteles & travel';

-- 3e. top_ranks.store_category (the store's list, as copied).
UPDATE public.top_ranks t
SET store_category = COALESCE(pg_temp.rename_hotels_travel(t.store_category), '')
WHERE EXISTS (SELECT 1 FROM unnest(string_to_array(t.store_category, ',')) e
              WHERE lower(btrim(e)) = 'hoteles & travel');

-- 3f. ranking_snapshots: UNIQUE (store_id, category, period_month).
DELETE FROM public.ranking_snapshots r
WHERE lower(btrim(r.category)) = 'hoteles & travel'
  AND EXISTS (
    SELECT 1 FROM public.ranking_snapshots k
    WHERE k.store_id = r.store_id
      AND k.period_month = r.period_month
      AND k.category = 'Hotels & Travel'
  );

UPDATE public.ranking_snapshots
SET category = 'Hotels & Travel'
WHERE lower(btrim(category)) = 'hoteles & travel';

-- 3g. leaderboards (legacy, no reader).
UPDATE public.leaderboards
SET category = 'Hotels & Travel'
WHERE lower(btrim(category)) = 'hoteles & travel';

-- 3h. Re-rank the one board the rename touched (a no-op when it is empty).
SELECT public.ranking_rerank(ARRAY['hotels & travel']::TEXT[]);


-- ── 4. Clear invented descriptions ──────────────────────────────────────────

UPDATE public.stores s
SET description = ''
WHERE s.description IS NOT NULL
  AND s.description <> ''
  AND (
    (btrim(COALESCE(s.city, '')) <> ''
     AND lower(btrim(s.description)) = lower('Store located in ' || btrim(s.city)))
    OR lower(btrim(s.description)) = 'store located in'
  );


-- ── 5. Closing assertion ────────────────────────────────────────────────────

DO $$
DECLARE
  v_left BIGINT;
BEGIN
  SELECT
      (SELECT count(*) FROM public.stores s
        WHERE EXISTS (SELECT 1 FROM unnest(string_to_array(s.category, ',')) e
                      WHERE lower(btrim(e)) = 'hoteles & travel'))
    + (SELECT count(*) FROM public.top_ranks WHERE lower(btrim(category)) = 'hoteles & travel')
    + (SELECT count(*) FROM public.ranking_snapshots WHERE lower(btrim(category)) = 'hoteles & travel')
    + (SELECT count(*) FROM public.top_ranks t
        WHERE EXISTS (SELECT 1 FROM unnest(string_to_array(t.store_category, ',')) e
                      WHERE lower(btrim(e)) = 'hoteles & travel'))
    + (SELECT count(*) FROM public.products WHERE lower(btrim(category)) = 'hoteles & travel')
    + (SELECT count(*) FROM public.delivery_products WHERE lower(btrim(category)) = 'hoteles & travel')
    + (SELECT count(*) FROM public.in_store_products WHERE lower(btrim(category)) = 'hoteles & travel')
    + (SELECT count(*) FROM public.posts WHERE lower(btrim(category)) = 'hoteles & travel')
    + (SELECT count(*) FROM public.leaderboards WHERE lower(btrim(category)) = 'hoteles & travel')
    INTO v_left;
  IF v_left > 0 THEN
    RAISE EXCEPTION 'hotels_travel_and_descriptions aborted: % row(s) still spell Hoteles & Travel; nothing was changed.', v_left;
  END IF;
END $$;

DROP FUNCTION pg_temp.rename_hotels_travel(TEXT);

COMMIT;


-- ============================================================
-- READ-ONLY CHECKS, after applying (run one at a time)
-- ============================================================
--
-- 1. No old spelling left anywhere (expect every count 0): run the query in
--    section 0 again. The last row (invented descriptions) must also be 0.
--
-- 2. The new category exists where stores use it (expect the stores that were
--    counted in section 0):
--      SELECT id, business_name, category FROM public.stores
--      WHERE EXISTS (SELECT 1 FROM unnest(string_to_array(category, ',')) e
--                    WHERE btrim(e) = 'Hotels & Travel');
--
-- 3. Its board is ranked 1..n with no gaps (expect max = n = distinct):
--      SELECT count(*) AS n, count(DISTINCT rank), max(rank)
--      FROM public.top_ranks WHERE lower(category) = 'hotels & travel';
--
-- 4. Descriptions that start with the phrase but were left alone (review by
--    hand; a real owner may have written one):
--      SELECT id, business_name, city, description FROM public.stores
--      WHERE lower(btrim(description)) LIKE 'store located in%';
--
-- 5. Within 15 minutes (after the next refresh_top_ranks run), top_ranks still
--    has no old spelling and updated_at has moved:
--      SELECT max(updated_at) FROM public.top_ranks;
-- ============================================================
