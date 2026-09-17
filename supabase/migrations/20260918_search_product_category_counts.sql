-- ============================================================
-- SEARCH: exact category facet counts in one round trip
-- ============================================================
-- Fix pass C (lead, 2026-09-17), proposed by discovery
-- (docs/engineering/reports/discovery.md, "Fix pass C"). NOT APPLIED: the CTO
-- applies it by hand in the dashboard SQL editor.
--
-- Search's category rail counts products per category from a 200-row sample,
-- so a busy search shows a partial list. This function counts every match,
-- grouped by the raw products.category, with the same predicates as the
-- results grid.
--
-- REQUIRES nothing newer than 20260314_init_schema.sql. Independent of every
-- 0916-0918 file. No table, column, policy or existing function changes: one
-- new read-only function.
--
-- ── The predicates, copied from the grid ────────────────────────────────────
--
-- ProductRepository._searchFilters / _searchSelect / searchProductsPage
-- (lib/services/supabase/database/repositories/product_repository.dart):
--
--   grid (PostgREST)                               here
--   product_type=eq.DELIVERY                       p.product_type = 'DELIVERY'
--   is_active=eq.true                              p.is_active IS TRUE
--   or=(name.imatch."P",description.imatch."P")   (p.name ~* P OR p.description ~* P)
--   category=eq.<raw>  (the facet the shopper taps) GROUP BY p.category (raw)
--   stores!inner(city) + stores.city=imatch.C      EXISTS (store row with city ~* C)
--   price=gte.MIN / price=lte.MAX                  p.price >= MIN / p.price <= MAX
--
-- Nothing else: no is_available, no has_offer, and NO store predicate. With no
-- city the grid never reads `stores`, so products of an inactive store are in
-- the grid, and they are counted here too. The Dart pass after the page
-- (enrichDiscoveryProducts, location 'All') only re-checks product_type, which
-- the server already fixed to 'DELIVERY'.
--
-- imatch is Postgres `~*`, so the patterns are passed through unchanged:
-- the client sends foldedMatchPattern(query) and foldedEqualsPattern(city)
-- (lib/helpers/search_pattern.dart, lib/Models/search_page.dart), exactly
-- what it sends the grid. NULL or '' means "no filter".
--
-- City: `stores!inner` with a filter on the embed keeps a product only when
-- its store row is readable and its city matches. EXISTS says the same thing.
-- products.store_id is NOT NULL REFERENCES stores(id) and stores.id is the
-- primary key, so there is at most one store per product: no fan-out, and
-- counts cannot be inflated. A NULL city fails `~*`, as it does in PostgREST.
-- Do not turn the EXISTS into a join on `stores`: with no city pattern the
-- grid does not require a store row at all.
--
-- Categories that are NULL or only whitespace are not returned (the rail skips
-- them). The rail's tap sends `category=eq.<value>` with the value as
-- returned here, so it is grouped raw, not trimmed or folded.
--
-- ── Rights ──────────────────────────────────────────────────────────────────
--
-- SECURITY INVOKER: RLS on products and stores applies with the caller's
-- rights, so the counts are over the rows the grid itself can read. Today both
-- tables have a `USING (true)` SELECT policy (products_select_all,
-- stores_select_all, init:494/504); the opening checks stop the file if either
-- is gone. EXECUTE is revoked from PUBLIC and granted to anon and
-- authenticated.
--
-- ── Regular expressions from the client ─────────────────────────────────────
--
-- The patterns are regexes supplied by the caller, exactly as `imatch` already
-- accepts today, so this opens nothing new. An invalid regex RAISES
-- (SQLSTATE 2201B invalid_regular_expression; PostgREST answers HTTP 400).
-- It is deliberately not caught: an empty result would read as "no matches"
-- and blank the rail. foldedMatchPattern only emits literals, `.`, bracket
-- classes and [[:space:]]+, so the app cannot produce one. A pattern is only
-- compiled when a row reaches it, so a bad pattern over zero candidate rows
-- may return an empty set instead of raising. A slow pattern is bounded by
-- the role's statement_timeout, as with imatch.
--
-- ── Client contract (discovery) ─────────────────────────────────────────────
--
--   rpc('search_product_category_counts', params: {
--     'p_name_pattern': foldedMatchPattern(query),     // null = any
--     'p_city_pattern': location == 'All' ? null : foldedEqualsPattern(location),
--     'p_min_price': minPrice,                          // double? , null = no bound
--     'p_max_price': maxPrice,
--   })
--   -> [ {"category": "<raw>", "product_count": <int>}, ... ]
--      ordered by product_count desc, then category (byte order, "C").
--
-- Before this file is applied: PGRST202 (no function with those argument
-- names) or 42883. Keep the 200-row sample and searchCategoriesSampledNote as
-- the fallback on those, and on any other error. The sum of product_count is
-- NOT the grid's total (blank-category products are left out). PostgREST's
-- max-rows (1000) caps the number of categories returned.
-- ============================================================

BEGIN;

-- ── 1. Opening checks ───────────────────────────────────────────────────────
DO $$
DECLARE
  v_missing text[] := ARRAY[]::text[];
  v_col record;
BEGIN
  FOR v_col IN
    SELECT * FROM (VALUES
      ('products', 'id'), ('products', 'store_id'), ('products', 'name'),
      ('products', 'description'), ('products', 'category'),
      ('products', 'price'), ('products', 'product_type'),
      ('products', 'is_active'), ('stores', 'id'), ('stores', 'city')
    ) AS t(tbl, col)
  LOOP
    IF NOT EXISTS (
      SELECT 1 FROM information_schema.columns c
      WHERE c.table_schema = 'public'
        AND c.table_name = v_col.tbl
        AND c.column_name = v_col.col
    ) THEN
      v_missing := v_missing || (v_col.tbl || '.' || v_col.col);
    END IF;
  END LOOP;
  IF array_length(v_missing, 1) IS NOT NULL THEN
    RAISE EXCEPTION 'search_product_category_counts: missing columns %', v_missing;
  END IF;

  -- The EXISTS compares products.store_id with stores.id. The grid's
  -- stores!inner embed needs the foreign key, and 20260316 may have turned
  -- store_id into TEXT on some databases (backend map, known issue 14).
  IF (SELECT atttypid FROM pg_attribute
      WHERE attrelid = 'public.products'::regclass AND attname = 'store_id')
     IS DISTINCT FROM
     (SELECT atttypid FROM pg_attribute
      WHERE attrelid = 'public.stores'::regclass AND attname = 'id') THEN
    RAISE EXCEPTION 'search_product_category_counts: products.store_id and stores.id have different types; the grid''s stores!inner embed cannot work either';
  END IF;
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE contype = 'f'
      AND conrelid = 'public.products'::regclass
      AND confrelid = 'public.stores'::regclass
  ) THEN
    RAISE NOTICE 'search_product_category_counts: no foreign key products -> stores; the grid''s city filter (stores!inner) would fail, so city counts cannot be compared with it';
  END IF;

  -- Invoker rights are only "the rows the grid can read" while both tables
  -- keep an open SELECT policy for everyone.
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies
    WHERE schemaname = 'public' AND tablename = 'products'
      AND policyname = 'products_select_all' AND cmd = 'SELECT'
      AND permissive = 'PERMISSIVE' AND qual = 'true'
  ) THEN
    RAISE EXCEPTION 'search_product_category_counts: policy products_select_all (SELECT USING true) is missing or changed; review the counts'' visibility before applying';
  END IF;
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies
    WHERE schemaname = 'public' AND tablename = 'stores'
      AND policyname = 'stores_select_all' AND cmd = 'SELECT'
      AND permissive = 'PERMISSIVE' AND qual = 'true'
  ) THEN
    RAISE EXCEPTION 'search_product_category_counts: policy stores_select_all (SELECT USING true) is missing or changed; review the counts'' visibility before applying';
  END IF;
END
$$;

-- ── 2. Drop every overload (PGRST203 trap) ──────────────────────────────────
DO $$
DECLARE
  v_sig text;
BEGIN
  FOR v_sig IN
    SELECT p.oid::regprocedure::text
    FROM pg_proc p
    JOIN pg_namespace n ON n.oid = p.pronamespace
    WHERE n.nspname = 'public'
      AND p.proname = 'search_product_category_counts'
  LOOP
    EXECUTE 'DROP FUNCTION ' || v_sig;
  END LOOP;
END
$$;

-- ── 3. The function ─────────────────────────────────────────────────────────
CREATE FUNCTION public.search_product_category_counts(
  p_name_pattern text DEFAULT NULL,
  p_city_pattern text DEFAULT NULL,
  p_min_price double precision DEFAULT NULL,
  p_max_price double precision DEFAULT NULL
)
RETURNS TABLE (category text, product_count bigint)
LANGUAGE sql
STABLE
SECURITY INVOKER
SET search_path = public, pg_temp
AS $$
  SELECT p.category, count(*)::bigint
  FROM public.products AS p
  WHERE p.product_type = 'DELIVERY'
    AND p.is_active IS TRUE
    AND p.category !~ '^[[:space:]]*$'
    AND (
      NULLIF(p_name_pattern, '') IS NULL
      OR p.name ~* p_name_pattern
      OR p.description ~* p_name_pattern
    )
    AND (
      NULLIF(p_city_pattern, '') IS NULL
      OR EXISTS (
        SELECT 1
        FROM public.stores AS s
        WHERE s.id = p.store_id
          AND s.city ~* p_city_pattern
      )
    )
    AND (p_min_price IS NULL OR p.price >= p_min_price)
    AND (p_max_price IS NULL OR p.price <= p_max_price)
  GROUP BY p.category
  ORDER BY count(*) DESC, p.category COLLATE "C";
$$;

ALTER FUNCTION public.search_product_category_counts(text, text, double precision, double precision)
  OWNER TO postgres;

REVOKE ALL ON FUNCTION public.search_product_category_counts(text, text, double precision, double precision)
  FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.search_product_category_counts(text, text, double precision, double precision)
  TO anon, authenticated;

COMMENT ON FUNCTION public.search_product_category_counts(text, text, double precision, double precision) IS
  'Search category facets: products per raw category with the results grid''s predicates (ProductRepository._searchFilters). Invoker; patterns are ~* regexes (foldedMatchPattern / foldedEqualsPattern); NULL = no filter. 20260918_search_product_category_counts.sql';

-- ── 4. Closing assertion ────────────────────────────────────────────────────
DO $$
DECLARE
  v_count int;
  v_bad int;
BEGIN
  SELECT count(*),
         count(*) FILTER (WHERE p.prosecdef OR p.provolatile <> 's')
    INTO v_count, v_bad
  FROM pg_proc p
  JOIN pg_namespace n ON n.oid = p.pronamespace
  WHERE n.nspname = 'public'
    AND p.proname = 'search_product_category_counts';
  IF v_count <> 1 OR v_bad <> 0 THEN
    RAISE EXCEPTION 'search_product_category_counts: expected one STABLE invoker function, found % (% wrong)', v_count, v_bad;
  END IF;
END
$$;

COMMIT;

NOTIFY pgrst, 'reload schema';

-- ============================================================
-- READ-ONLY CHECKS (run after applying; nothing below writes)
-- ============================================================
--
-- 1. One function, invoker, STABLE, anon and authenticated may run it,
--    PUBLIC may not. Expect one row: f | s | true | true.
-- SELECT p.prosecdef, p.provolatile,
--        has_function_privilege('anon', p.oid, 'EXECUTE') AS anon_exec,
--        has_function_privilege('authenticated', p.oid, 'EXECUTE') AS auth_exec
-- FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace
-- WHERE n.nspname = 'public' AND p.proname = 'search_product_category_counts';
--
-- 2. As anon (as the app calls it). The transaction is rolled back.
--    Top ten categories with no filters:
-- BEGIN;
-- SET LOCAL ROLE anon;
-- SELECT * FROM public.search_product_category_counts() LIMIT 10;
-- ROLLBACK;
--
-- 3. One category: the RPC's count must equal a plain count written the way
--    PostgREST writes the grid's query. Expect rpc_count = plain_count.
-- WITH pick AS (
--   SELECT category FROM public.search_product_category_counts() LIMIT 1
-- )
-- SELECT pick.category,
--        (SELECT r.product_count FROM public.search_product_category_counts() r
--         WHERE r.category = pick.category) AS rpc_count,
--        (SELECT count(*) FROM public.products p
--         WHERE p.product_type = 'DELIVERY' AND p.is_active = true
--           AND p.category = pick.category) AS plain_count
-- FROM pick;
--
-- 4. Nothing lost or double counted: the RPC's total plus the blank-category
--    matches equals every match. Expect rpc_total + blank = all_matches.
-- SELECT (SELECT coalesce(sum(product_count), 0) FROM public.search_product_category_counts()) AS rpc_total,
--        (SELECT count(*) FROM public.products p
--         WHERE p.product_type = 'DELIVERY' AND p.is_active = true
--           AND (p.category IS NULL OR p.category ~ '^[[:space:]]*$')) AS blank,
--        (SELECT count(*) FROM public.products p
--         WHERE p.product_type = 'DELIVERY' AND p.is_active = true) AS all_matches;
--
-- 5. City-filtered, for the most common store city: the RPC's total equals a
--    plain inner join (the grid's stores!inner). Expect rpc_total = plain_total.
--    The pattern here is a plain anchored, case-insensitive match; the app
--    sends the folded form.
-- WITH c AS (
--   SELECT s.city FROM public.stores s
--   JOIN public.products p ON p.store_id = s.id
--   WHERE coalesce(btrim(s.city), '') <> ''
--   GROUP BY s.city ORDER BY count(*) DESC LIMIT 1
-- ), pat AS (
--   SELECT city,
--          '^[[:space:]]*' || regexp_replace(city, '([^[:alnum:][:space:]])', '.', 'g') || '[[:space:]]*$' AS pattern
--   FROM c
-- )
-- SELECT pat.city,
--        (SELECT coalesce(sum(r.product_count), 0)
--         FROM public.search_product_category_counts(NULL, pat.pattern) r) AS rpc_total,
--        (SELECT count(*) FROM public.products p
--         JOIN public.stores s ON s.id = p.store_id
--         WHERE p.product_type = 'DELIVERY' AND p.is_active = true
--           AND p.category !~ '^[[:space:]]*$'
--           AND s.city ~* pat.pattern) AS plain_total
-- FROM pat;
--
-- 6. Price-bounded and name-matched (50 to 500 EGP, name or description
--    containing "a"). Expect rpc_total = plain_total.
-- SELECT (SELECT coalesce(sum(product_count), 0)
--         FROM public.search_product_category_counts('a', NULL, 50, 500)) AS rpc_total,
--        (SELECT count(*) FROM public.products p
--         WHERE p.product_type = 'DELIVERY' AND p.is_active = true
--           AND p.category !~ '^[[:space:]]*$'
--           AND (p.name ~* 'a' OR p.description ~* 'a')
--           AND p.price >= 50 AND p.price <= 500) AS plain_total;
