-- ============================================================
-- STORES: "open now" on the server, so Search can filter by it
-- ============================================================
-- CTO-approved 2026-09-17 (docs/engineering/STATUS.md §1.7, Wave B). Near me
-- works out "open now" in the app from the rows it has; Search pages on the
-- server, so it needs the answer as a column it can filter on.
--
-- REQUIRES 20260916_store_opening_hours.sql (applied 2026-09-15): the column
-- stores.opening_hours and public.store_opening_hours_is_valid. Independent of
-- the three 20260917_* files and of 20260918_checkout_rounding_location.sql.
-- No table, policy or existing function changes: two new read-only functions.
--
-- ── The source of truth: contract B (20260916_store_opening_hours.sql) ─────
--
--   {"v":1,"tz":"Africa/Cairo","days":{"sat":[["09:00","23:00"]], ...all seven}}
--
-- Open at Cairo local weekday D, minute M since midnight (seconds ignored) when
--   (a) some range of D has open <= M < close, with close "24:00" = 1440, or
--   (b) some OVERNIGHT range of D (close < open) has M >= open, or
--   (c) the LAST range of the day before D is overnight and M < its close.
-- ["18:00","00:00"] is overnight with close 0, so it is open from 18:00 to
-- midnight and (c) never adds anything. A "24:00" close ends at midnight and
-- does not carry into the next day. The validator allows an overnight range
-- only as the last of its day, so (c) needs to look at that one range only.
-- This is the same answer as OpeningHours.stateAt in lib/Models/opening_hours.dart
-- (a union of the same spans, laid on one timeline).
--
-- ── Time zone ───────────────────────────────────────────────────────────────
--
-- Cairo local time is `p_at AT TIME ZONE 'Africa/Cairo'`, so Postgres's tz
-- database decides summer time for any year. The Dart model hardcodes the
-- 2023+ rule and answers "unknown" outside 2023-2027; this function has no
-- such window. It is only as right as the server's tzdata: Egypt's summer
-- time returned in 2023 (tzdata 2023c). The first rows of the test query at
-- the bottom (the April and October switches, and July) fail on older tzdata.
--
-- ── Unknown is NULL, never "closed" ─────────────────────────────────────────
--
-- NULL when opening_hours is NULL, when it fails store_opening_hours_is_valid
-- (cannot happen for a stored row while the CHECK stands, but the function
-- takes any jsonb), or when p_at is NULL or infinite.
--
-- ── Functions ───────────────────────────────────────────────────────────────
--
-- public.store_is_open_now(p_hours jsonb, p_at timestamptz DEFAULT now())
--   RETURNS boolean. STABLE, not IMMUTABLE: the result depends on the server's
--   tz database, and callers default p_at to now().
-- public.is_open_now(public.stores) RETURNS boolean
--   The computed column PostgREST exposes on `stores`:
--   store_is_open_now(opening_hours, now()). STABLE. Its one parameter is
--   unnamed on purpose (PostgREST's documented pattern for a computed column
--   in the exposed schema): it cannot be called through /rpc with a named
--   argument, so it is meant to be reached only as a column of `stores`.
-- Both SECURITY INVOKER: they read only the row they are handed. EXECUTE to
-- anon and authenticated, who can already read every store row
-- (stores_select_all).
--
-- ── How a client reads it ───────────────────────────────────────────────────
--
-- A computed column is NOT part of `*`; name it:
--   GET /rest/v1/stores?select=*,is_open_now
-- Filter on it like a column (NULL rows are excluded by both forms):
--   GET /rest/v1/stores?select=*,is_open_now&is_open_now=is.true
--   supabase_flutter: .from('stores').select('*, is_open_now').eq('is_open_now', true)
-- Through an embed: select=...,stores!inner(is_open_now)&stores.is_open_now=is.true
-- It cannot use an index: Postgres evaluates it for each row that the other
-- filters leave.
-- Before this file is applied, naming is_open_now in select or a filter fails
-- with 42703 (column stores.is_open_now does not exist).
--
-- Idempotent: CREATE OR REPLACE only.
-- ============================================================

BEGIN;

-- ── 1. Opening guard ────────────────────────────────────────────────────────

DO $$
DECLARE
  v_type TEXT;
BEGIN
  SELECT c.data_type
    INTO v_type
  FROM information_schema.columns c
  WHERE c.table_schema = 'public'
    AND c.table_name = 'stores'
    AND c.column_name = 'opening_hours';

  IF v_type IS DISTINCT FROM 'jsonb' THEN
    RAISE EXCEPTION 'store_open_now aborted: public.stores.opening_hours is missing or not jsonb (found %)', COALESCE(v_type, 'nothing')
      USING HINT = 'Apply 20260916_store_opening_hours.sql first. Nothing was changed.';
  END IF;

  IF to_regprocedure('public.store_opening_hours_is_valid(jsonb)') IS NULL THEN
    RAISE EXCEPTION 'store_open_now aborted: public.store_opening_hours_is_valid(jsonb) is missing'
      USING HINT = 'Apply 20260916_store_opening_hours.sql first. Nothing was changed.';
  END IF;

  -- A real column by that name would shadow the computed column.
  IF EXISTS (
    SELECT 1 FROM information_schema.columns c
    WHERE c.table_schema = 'public'
      AND c.table_name = 'stores'
      AND c.column_name = 'is_open_now'
  ) THEN
    RAISE EXCEPTION 'store_open_now aborted: public.stores already has a column named is_open_now'
      USING HINT = 'Rename or drop that column first. Nothing was changed.';
  END IF;

  -- CREATE OR REPLACE cannot change a return type; name the clash instead of
  -- failing on it half-way.
  IF EXISTS (
    SELECT 1 FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace
    WHERE n.nspname = 'public'
      AND p.proname IN ('is_open_now', 'store_is_open_now')
      AND p.prorettype <> 'boolean'::regtype
  ) THEN
    RAISE EXCEPTION 'store_open_now aborted: a function named is_open_now or store_is_open_now already exists with a non-boolean return type'
      USING HINT = 'Inspect it in pg_proc before applying. Nothing was changed.';
  END IF;
END $$;

-- ── 2. The rule ─────────────────────────────────────────────────────────────

CREATE OR REPLACE FUNCTION public.store_is_open_now(
  p_hours JSONB,
  p_at TIMESTAMPTZ DEFAULT now()
)
RETURNS BOOLEAN
LANGUAGE plpgsql
STABLE
SET search_path = pg_catalog, pg_temp
AS $$
DECLARE
  -- extract(dow) numbering: 0 = Sunday ... 6 = Saturday.
  c_day_keys CONSTANT TEXT[] := ARRAY['sun', 'mon', 'tue', 'wed', 'thu', 'fri', 'sat'];
  v_local TIMESTAMP;
  v_dow INTEGER;
  v_minute INTEGER;
  v_range JSONB;
  v_prev_day JSONB;
  v_open INTEGER;
  v_close INTEGER;
BEGIN
  IF p_hours IS NULL OR p_at IS NULL OR NOT isfinite(p_at) THEN
    RETURN NULL;
  END IF;

  -- The validator accepts NULL (handled above) and never raises.
  IF NOT public.store_opening_hours_is_valid(p_hours) THEN
    RETURN NULL;
  END IF;

  v_local := p_at AT TIME ZONE 'Africa/Cairo';
  v_dow := extract(dow FROM v_local)::INTEGER;
  v_minute := extract(hour FROM v_local)::INTEGER * 60
            + extract(minute FROM v_local)::INTEGER;

  -- (a) and (b): the ranges of today.
  FOR v_range IN
    SELECT r.value
    FROM jsonb_array_elements(p_hours->'days'->(c_day_keys[v_dow + 1])) AS r(value)
  LOOP
    v_open := substr(v_range->>0, 1, 2)::INTEGER * 60 + substr(v_range->>0, 4, 2)::INTEGER;
    v_close := substr(v_range->>1, 1, 2)::INTEGER * 60 + substr(v_range->>1, 4, 2)::INTEGER;

    IF v_close > v_open THEN
      IF v_minute >= v_open AND v_minute < v_close THEN
        RETURN TRUE;
      END IF;
    ELSIF v_minute >= v_open THEN
      -- Overnight (the validator refuses open = close).
      RETURN TRUE;
    END IF;
  END LOOP;

  -- (c): yesterday's last range, when it runs past midnight.
  v_prev_day := p_hours->'days'->(c_day_keys[((v_dow + 6) % 7) + 1]);
  IF jsonb_array_length(v_prev_day) > 0 THEN
    v_range := v_prev_day -> -1;
    v_open := substr(v_range->>0, 1, 2)::INTEGER * 60 + substr(v_range->>0, 4, 2)::INTEGER;
    v_close := substr(v_range->>1, 1, 2)::INTEGER * 60 + substr(v_range->>1, 4, 2)::INTEGER;
    IF v_close < v_open AND v_minute < v_close THEN
      RETURN TRUE;
    END IF;
  END IF;

  RETURN FALSE;
END;
$$;

COMMENT ON FUNCTION public.store_is_open_now(JSONB, TIMESTAMPTZ) IS
  'Open at p_at in Cairo time under stores.opening_hours version 1 (rules: 20260916_store_opening_hours.sql and 20260918_store_open_now.sql headers). NULL when the hours are NULL or invalid, or p_at is NULL or infinite: unknown, never closed.';

-- ── 3. The computed column ──────────────────────────────────────────────────

CREATE OR REPLACE FUNCTION public.is_open_now(public.stores)
RETURNS BOOLEAN
LANGUAGE sql
STABLE
SET search_path = pg_catalog, pg_temp
AS $$
  SELECT public.store_is_open_now($1.opening_hours, now());
$$;

COMMENT ON FUNCTION public.is_open_now(public.stores) IS
  'PostgREST computed column on stores: select=*,is_open_now and filter is_open_now=is.true. NULL when the store has no structured hours.';

ALTER FUNCTION public.store_is_open_now(JSONB, TIMESTAMPTZ) OWNER TO postgres;
ALTER FUNCTION public.is_open_now(public.stores) OWNER TO postgres;

-- Readable by the roles that read stores. PUBLIC's default EXECUTE is left in
-- place (service_role and the dashboard read stores too); the grants make the
-- two client roles explicit.
GRANT EXECUTE ON FUNCTION public.store_is_open_now(JSONB, TIMESTAMPTZ) TO anon, authenticated;
GRANT EXECUTE ON FUNCTION public.is_open_now(public.stores) TO anon, authenticated;

COMMIT;

-- PostgREST learns about computed columns from its schema cache: without this
-- reload, is_open_now answers 42703 until the next restart.
NOTIFY pgrst, 'reload schema';

-- ── Read-only checks, after applying ────────────────────────────────────────
-- 1. Functions, volatility, grants:
--    select p.oid::regprocedure, p.provolatile, p.prosecdef
--    from pg_proc p join pg_namespace n on n.oid = p.pronamespace
--    where n.nspname = 'public' and p.proname in ('store_is_open_now', 'is_open_now');
--    -> 2 rows, provolatile 's', prosecdef false
--    select has_function_privilege('anon', 'public.is_open_now(public.stores)', 'execute'),
--           has_function_privilege('anon', 'public.store_is_open_now(jsonb,timestamptz)', 'execute');
--    -> true, true
-- 2. The server's tzdata knows Egypt's summer time (2023c or later):
--    select ('2026-07-01 12:00:00+00'::timestamptz at time zone 'Africa/Cairo');
--    -> 2026-07-01 15:00:00 (14:00:00 means stale tzdata: every summer answer
--       would be an hour off)
-- 3. On real rows (NULL for every store without structured hours):
--    select id, business_name, opening_hours is not null as has_hours, public.is_open_now(s)
--    from public.stores s order by has_hours desc limit 10;
-- 4. Through PostgREST, with the anon key (no SQL):
--    GET /rest/v1/stores?select=id,is_open_now&is_open_now=is.true&limit=5
--    -> 200 (an empty list is fine while no store has hours), not 42703
-- 5. The assertion set: the query below runs as the last statement of this
--    file, so the SQL editor shows its rows after applying. Re-run it on its
--    own at any time. Failures sort first: every row must read pass = true.
--    Fixture H1: sat 09:00-23:00; sun 09:00-13:00 and 17:00-02:00 (overnight);
--    mon 10:00-24:00; tue closed; wed 22:00-24:00; thu 08:00-12:00 and
--    20:00-00:00 (overnight to midnight); fri 00:30-02:00. H2: every day
--    00:00-24:00. Expected values were computed independently (Node, ICU tz
--    2025c, the Dart model's merged timeline).

WITH fixtures AS (
  SELECT
    '{"v":1,"tz":"Africa/Cairo","days":{"sat":[["09:00","23:00"]],"sun":[["09:00","13:00"],["17:00","02:00"]],"mon":[["10:00","24:00"]],"tue":[],"wed":[["22:00","24:00"]],"thu":[["08:00","12:00"],["20:00","00:00"]],"fri":[["00:30","02:00"]]}}'::jsonb AS h1,
    '{"v":1,"tz":"Africa/Cairo","days":{"sat":[["00:00","24:00"]],"sun":[["00:00","24:00"]],"mon":[["00:00","24:00"]],"tue":[["00:00","24:00"]],"wed":[["00:00","24:00"]],"thu":[["00:00","24:00"]],"fri":[["00:00","24:00"]]}}'::jsonb AS h2,
    '{"v":1,"tz":"UTC","days":{"sat":[["00:00","24:00"]],"sun":[],"mon":[],"tue":[],"wed":[],"thu":[],"fri":[]}}'::jsonb AS bad_tz,
    '{"v":1,"tz":"Africa/Cairo","days":{"sat":[["17:00","02:00"],["09:00","13:00"]],"sun":[],"mon":[],"tue":[],"wed":[],"thu":[],"fri":[]}}'::jsonb AS bad_order
),
cases (n, label, fixture, at_utc, expected) AS (
  VALUES
    ( 1, 'Sat 10:00 inside a plain range',                     'h1', '2026-01-03 08:00:00+00'::timestamptz, TRUE),
    ( 2, 'Sat 23:00 close is exclusive',                       'h1', '2026-01-03 21:00:00+00'::timestamptz, FALSE),
    ( 3, 'Sun 01:00 Saturday''s range did not cross midnight', 'h1', '2026-01-03 23:00:00+00'::timestamptz, FALSE),
    ( 4, 'Sun 12:59 first of two ranges',                      'h1', '2026-01-04 10:59:00+00'::timestamptz, TRUE),
    ( 5, 'Sun 13:00 the gap between ranges',                   'h1', '2026-01-04 11:00:00+00'::timestamptz, FALSE),
    ( 6, 'Sun 17:00 overnight range opens',                    'h1', '2026-01-04 15:00:00+00'::timestamptz, TRUE),
    ( 7, 'Sun 23:59 overnight range, same day',                'h1', '2026-01-04 21:59:00+00'::timestamptz, TRUE),
    ( 8, 'Mon 01:59 Sunday''s overnight range, next day',      'h1', '2026-01-04 23:59:00+00'::timestamptz, TRUE),
    ( 9, 'Mon 02:00 overnight close is exclusive',             'h1', '2026-01-05 00:00:00+00'::timestamptz, FALSE),
    (10, 'Mon 23:59 inside 10:00-24:00',                       'h1', '2026-01-05 21:59:00+00'::timestamptz, TRUE),
    (11, 'Tue 00:00 a 24:00 close does not carry over',        'h1', '2026-01-05 22:00:00+00'::timestamptz, FALSE),
    (12, 'Tue 12:00 closed day []',                            'h1', '2026-01-06 10:00:00+00'::timestamptz, FALSE),
    (13, 'Wed 22:00 open is inclusive',                        'h1', '2026-01-07 20:00:00+00'::timestamptz, TRUE),
    (14, 'Thu 00:00 after Wednesday 22:00-24:00',              'h1', '2026-01-07 22:00:00+00'::timestamptz, FALSE),
    (15, 'Thu 23:30 inside 20:00-00:00',                       'h1', '2026-01-08 21:30:00+00'::timestamptz, TRUE),
    (16, 'Fri 00:15 a 00:00 close adds nothing next day',      'h1', '2026-01-08 22:15:00+00'::timestamptz, FALSE),
    (17, 'Fri 00:30 Friday opens',                             'h1', '2026-01-08 22:30:00+00'::timestamptz, TRUE),
    (18, 'Tue 23:59 all day',                                  'h2', '2026-01-06 21:59:00+00'::timestamptz, TRUE),
    (19, 'Wed 00:00 all day, midnight',                        'h2', '2026-01-06 22:00:00+00'::timestamptz, TRUE),
    (20, 'DST April: Thu 23:59 EET, last minute before switch','h1', '2026-04-23 21:59:00+00'::timestamptz, TRUE),
    (21, 'DST April: Fri 01:15 EEST (UTC+2 would say 00:15)',  'h1', '2026-04-23 22:15:00+00'::timestamptz, TRUE),
    (22, 'Summer: Sat 09:30 EEST (UTC+2 would say 08:30)',     'h1', '2026-07-04 06:30:00+00'::timestamptz, TRUE),
    (23, 'Summer: Sat 22:59 EEST',                             'h1', '2026-07-04 19:59:00+00'::timestamptz, TRUE),
    (24, 'Summer: Sat 23:00 EEST (UTC+2 would say open)',      'h1', '2026-07-04 20:00:00+00'::timestamptz, FALSE),
    (25, 'DST October: Thu 23:30 EEST, first pass',            'h1', '2026-10-29 20:30:00+00'::timestamptz, TRUE),
    (26, 'DST October: Thu 23:10 EET, repeated hour',          'h1', '2026-10-29 21:10:00+00'::timestamptz, TRUE),
    (27, 'DST October: Thu 23:59 EET',                         'h1', '2026-10-29 21:59:00+00'::timestamptz, TRUE),
    (28, 'DST October: Fri 00:00 EET (UTC+3 would say open)',  'h1', '2026-10-29 22:00:00+00'::timestamptz, FALSE),
    (29, 'NULL hours: unknown',                                'null', '2026-01-03 08:00:00+00'::timestamptz, NULL::boolean),
    (30, 'Invalid tz: unknown, not closed',                    'bad_tz', '2026-01-03 08:00:00+00'::timestamptz, NULL::boolean),
    (31, 'Invalid order of ranges: unknown',                   'bad_order', '2026-01-03 08:00:00+00'::timestamptz, NULL::boolean),
    (32, 'NULL instant: unknown',                              'h2', NULL::timestamptz, NULL::boolean),
    (33, 'Infinite instant: unknown',                          'h2', 'infinity'::timestamptz, NULL::boolean)
),
results AS (
  SELECT
    c.n,
    c.label,
    c.at_utc,
    CASE WHEN isfinite(c.at_utc) THEN (c.at_utc AT TIME ZONE 'Africa/Cairo') END AS cairo_local,
    public.store_is_open_now(
      CASE c.fixture
        WHEN 'h1' THEN f.h1
        WHEN 'h2' THEN f.h2
        WHEN 'bad_tz' THEN f.bad_tz
        WHEN 'bad_order' THEN f.bad_order
      END,
      c.at_utc
    ) AS got,
    c.expected
  FROM cases c
  CROSS JOIN fixtures f
)
SELECT
  r.n,
  r.label,
  r.at_utc,
  r.cairo_local,
  r.got,
  r.expected,
  r.got IS NOT DISTINCT FROM r.expected AS pass
FROM results r
ORDER BY (r.got IS NOT DISTINCT FROM r.expected), r.n;
