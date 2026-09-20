-- ============================================================
-- CAFE TRADE: the read functions #trade and the floor plan need
-- ============================================================
-- Cafe suite Phase 4. One file, two functions, no schema change:
--
--   public.cafe_trade_day_figures(p_store_id, p_day, p_window_days) -> jsonb
--   public.cafe_zone_revenue(p_store_id)                             -> jsonb
--
-- APPLY AFTER, and only after, BOTH of:
--   * 20260920_cafe_rounds.sql                  (cafe_rounds: served_at, sent_at)
--   * 20260920_cafe_shop_and_table_settings.sql (stores.show_zone_revenue, tables.zone)
-- The opening guard names the missing file for each missing object and aborts
-- before anything is created. This file adds no table, no column, no policy and
-- no trigger; it reads.
--
-- ── While this file is unapplied ────────────────────────────────────────────
--
-- Both calls fail with **PGRST202** (PostgREST: no such function; **42883** if
-- it is called by a path that reaches Postgres directly). Nothing else changes:
-- no existing query's answer moves, because nothing existing is touched.
-- What the client cannot do:
--   * #trade cannot be drawn at all. There is no other honest source for a
--     day's takings: reading `orders` from the client and summing in Dart would
--     be capped by PostgREST's row limit, would have to guess the cafe-local
--     day boundary from the device clock, and could not honour
--     `show_zone_revenue` server-side.
--   * the floor plan's zone money (SPEC 5A) cannot be shown. The zone BANDS
--     still work: they come from `stores.table_zones` and `tables.zone`, which
--     are file 4's columns, not this file's.
--   * the order-to-table median cannot be shown at all. It is the one figure
--     #trade holds that is not money, and nothing else in the schema computes
--     it. (SPEC 11.2's guest-facing timing sentence is CUT by the CTO's
--     2026-09-20 ruling either way, so nothing guest-facing waits on this.)
-- Degradation is total for #trade and partial for the floor plan, and in both
-- cases it is "the figure is absent", never "the figure is wrong".
--
-- While `20260920_cafe_rounds.sql` is unapplied this file cannot be applied at
-- all (no `cafe_rounds`), so there is no state in which the median is silently
-- zero. While `20260920_cafe_shop_and_table_settings.sql` is unapplied this
-- file cannot be applied either (no `tables.zone`, no `stores.show_zone_revenue`),
-- so there is no state in which zone money is shown on a shared tablet that was
-- never given the switch. Both of those are deliberate: a half-answer on a
-- money screen is worse than no screen.
--
-- ── What "closed" means here, and why Trade is closed tabs only ─────────────
--
-- SPEC 5H, first line: "Closed tabs only." SPEC 7: "Close . cash -- Closes the
-- tab at its total, table -> available, tab drops into 'Earlier today' and into
-- Trade." An open tab is not trade yet: nobody has paid, the total can still
-- move, and a round can still be cancelled off it.
--
--   closed tab   order_type = 'in_store' AND status = 'completed'
--   open tab     order_type = 'in_store' AND status NOT IN
--                  ('completed', 'cancelled', 'delivered')
--
-- The open predicate is copied, word for word, from the partial unique index
-- `idx_orders_one_open_tab_per_table` (20260920_cafe_shop_and_table_settings.sql)
-- and from what `pos_submit_order` attaches on, so "open" cannot mean two
-- things in this database. `clearTable` (servicescoffee_shop_service.dart:885)
-- is what writes 'completed'.
--
-- 'cancelled' is deliberately NOT trade: a cancelled tab is money that was
-- never taken. 'delivered' is a courier state a cafe tab never reaches; if one
-- ever exists it is counted as neither open nor closed, and read-only check 9
-- lists any such row rather than leaving it invisible.
--
-- `order_type` is compared case-folded (`lower(btrim(...))`), which is what the
-- client does when it reads the column back (servicescoffee_shop_service.dart:1305),
-- so a legacy row spelled 'IN_STORE' still counts as trade. That is
-- deliberately one notch more permissive than the unique index's exact match:
-- an index that guards one extra row is safe, a takings figure that silently
-- drops one is not. Read-only check 9 lists the live spellings.
--
-- ── The day a tab belongs to ───────────────────────────────────────────────
--
-- Takings are bucketed by the cafe-local day the tab CLOSED, not the day it
-- opened: a tab opened at 23:50 and settled at 00:10 is the new day's money,
-- because that is when the cash was taken. The local day is
-- `(orders.updated_at AT TIME ZONE 'Africa/Cairo')::date`. Cairo is the app's
-- one timezone everywhere else it matters (opening hours, 20260918_store_open_now.sql),
-- and it is named as a constant in both functions and echoed in the payload as
-- `time_zone`, so no client has to assume it.
--
-- ⚠ `orders.updated_at` is the close moment AT THE MOMENT OF CLOSING, and it is
-- mutable afterwards. There is no immutable close time in the schema:
-- `set_row_updated_at` re-stamps it on any UPDATE, and `orders_user_access` is
-- FOR ALL with no WITH CHECK and no column list, so the shopper or the owner
-- can PATCH a completed row and move its takings to another day. This is named
-- rather than papered over. It is NOT solved by reading
-- `metadata ->> 'closed_at'` as well: `orders.metadata` is client-writable, so
-- that would hand an owner a switch for shifting their own takings between
-- days. When the proposed `pos_close_tab` RPC lands it should stamp an
-- immutable close time, and these two functions should then read it instead;
-- until then read-only check 10 surfaces the symptom (a completed tab whose
-- `updated_at` is long after its last round) and pos is asked not to PATCH a
-- completed order row.
--
-- `orders.total_price` is client-writable for the same reason. It is still the
-- right money source: it is the total the counter closed the tab at, it is what
-- `pos_submit_order` and `pos_set_round_state` maintain, and on a tab opened
-- under `pos_submit_order` v2 it equals the sum of the non-cancelled round
-- lines to 2 dp by the invariant in 20260920_cafe_rounds.sql. A cancelled round
-- is ALREADY out of it, because `pos_set_round_state` rebuilds `total_price`
-- from the surviving rounds -- so nothing here subtracts cancelled rounds a
-- second time.
--
-- ── Today solid, last Tuesday's shape beside it ─────────────────────────────
--
-- SPEC 5H: "Today's bars are solid; the rest of the day is drawn as last
-- Tuesday's shape and the caption says exactly that -- it is a comparison, not
-- a forecast." So the comparison day is `p_day - 7`, ALWAYS, and it is not a
-- parameter. A client cannot ask this function to draw a Wednesday next to a
-- Tuesday and then print a caption that says the weekday matched. The payload
-- returns `day_weekday` and `compare_weekday` (ISO 1-7) so the caption can be
-- built from the server's arithmetic rather than the device's.
--
-- Two granularities, because the screen needs both:
--   `days`   one entry per cafe-local day in the window, ZERO-FILLED, so "no
--            trade that day" is distinguishable from "day not in the window".
--   `hours`  one entry per (day, hour) that actually closed a tab, for exactly
--            two days: `day` and `compare_day`. SPARSE: an hour that is absent
--            closed no tab, which is zero. This is what draws the bars -- the
--            per-day figures alone cannot draw "the rest of the day".
-- `takings` and `tabs` are money-grade: they come from `orders.total_price` and
-- from counting rows. `covers` is NOT: it is `orders.metadata.covers`, written
-- by the pos client, read behind a `^[0-9]{1,4}$` guard, and counted as 0 when
-- it is absent or unparseable. It is reported so the screen can show "n covers"
-- and must never be used as a divisor for an average that is presented as fact.
-- The window is the `p_window_days` days ending at `p_day`, and it is widened
-- when necessary so that it always contains `compare_day`:
--   from = p_day - GREATEST(p_window_days - 1, 7)
-- so a caller asking for 3 days still gets last week's same weekday in `days`.
--
-- Nothing in the payload projects forward (SPEC 2: "Times shown to anyone are
-- elapsed counts of events that happened ... Never a countdown, never a
-- prediction"). Every figure is a past figure. `as_of_hour` is the current
-- Cairo hour and is present only when `day` IS today; it marks where solid
-- ends, and it is a count of what has happened, not a claim about the rest.
--
-- ── The order-to-table median ──────────────────────────────────────────────
--
-- SPEC 5H: "The order-to-table median lives here (6:40 in the design) and is
-- the only defensible source for any timing prose elsewhere."
--
-- SPEC 11.2's prose -- "Usually five to seven minutes at this hour" -- is CUT
-- (CTO, 2026-09-20, docs/engineering/CAFE_BUILD_PLAN.md: "No timing prose
-- anywhere on a guest surface. Elapsed counts of events that happened stay
-- allowed"). So this median has exactly ONE reader: #trade, an owner surface,
-- where it is a past figure shown beside the number of rounds it was drawn
-- from. It must not travel to a guest surface in any wording.
--
-- It is a real median of recorded rounds: `percentile_cont(0.5) WITHIN GROUP
-- (ORDER BY (served_at - sent_at) in seconds)` over `cafe_rounds`, not a mean,
-- not a bucketed approximation. Both ends are server-stamped and no client can
-- set either (20260920_cafe_rounds.sql), which is what makes it defensible.
-- Included: `served_at IS NOT NULL AND cancelled_at IS NULL AND served_at >=
-- sent_at`, with `sent_at`'s cafe-local date inside the same window as the day
-- figures.
--
-- It is measured over ROUNDS, not over closed tabs, and that is not a
-- contradiction of "closed tabs only": a round that was sent and served is a
-- recorded order-to-table time whether or not the table has settled its bill
-- yet. The money is closed-tabs-only; the timing is served-rounds-only. The
-- payload keeps them in separate objects so the two rules can never be read as
-- one.
--
-- `rounds` is returned ALWAYS and beside the figure, because a median of three
-- rounds is not a fact worth printing. `median_seconds` is NULL when `rounds`
-- is 0, and the warning `order_to_table_median_unavailable` is raised, so a
-- client cannot mistake an absent median for a fast one. **No minimum sample
-- size is encoded here on purpose.** With the prose cut there is no sentence
-- for a threshold to gate, and a floor invented in SQL would be a product rule
-- hidden in a function: it would silently blank the owner's own figure on a
-- quiet week, which is precisely the week they want to look at it. The honest
-- shape is the figure and its n, side by side, and the screen decides how to
-- word "drawn from 3 rounds".
--
-- ── Zone revenue, and honouring the flag server-side ───────────────────────
--
-- SPEC 6 contract table, two separate rows:
--   Trade figures   Closed tabs
--   Zone revenue    Closed + open tabs in a zone   Behind showZoneRevenue;
--                                                  off by default on a shared
--                                                  tablet
-- So they are TWO functions, not one, for three reasons: the rules differ
-- (closed only vs closed + open), the screens differ (#trade, owner, loads
-- once; #floor-tablet, counter, re-reads constantly), and a counter tablet
-- refreshing its zone money must not drag 28 days of history and a percentile
-- with it. Two names also make it impossible to confuse which rule produced a
-- number.
--
-- The flag is honoured INSIDE `cafe_zone_revenue`, in SQL. When
-- `stores.show_zone_revenue` is false the function returns
-- `{"shown": false}` with no `zones` key at all and the warning
-- `zone_revenue_hidden`. There is no parameter that overrides it, no second
-- code path, and no shape of request that returns the numbers instead. A shared
-- counter tablet cannot read the money by asking differently, because the money
-- never leaves the database. That is `success: true`, not an error: "you may
-- not show this" is the configured answer, not a failure.
--
-- Zone revenue's window: closed tabs from TODAY (cafe-local) PLUS every open
-- tab regardless of when it opened, because an open tab is money on the floor
-- now and the floor plan is a picture of now. A tab with no readable table, or
-- whose table was deleted, or whose table has an empty `zone`, falls in the
-- zone `''` -- the "Unzoned" band the client already renders (file 4's header).
-- A zone the shop declared in `stores.table_zones` but that closed and opened
-- nothing today is ABSENT from `zones`; the client has the declared list and
-- draws it at zero. There is deliberately NO day parameter: closed-today plus
-- open-now add up to one coherent figure, while some past day's takings plus
-- today's open tabs would not, and SPEC 5A has no historical zone view to
-- justify it. Past days are `#trade`'s job, and `#trade` is closed tabs only.
-- The `day` key in the payload says which day the closed half covers.
--
-- ── Access: SECURITY INVOKER, plus an explicit owner check ──────────────────
--
-- Both functions are SECURITY **INVOKER**, and both ALSO check that
-- `auth.uid()` owns `p_store_id`. Both halves earn their place:
--
--   * INVOKER means neither function can become a disclosure channel. Every
--     row either one counts is a row `orders_user_access`, the `cafe_rounds`
--     SELECT policy and `tables_write_owner` would already return to the
--     caller on a plain PostgREST read. A bug in the owner check below
--     therefore cannot over-disclose; it can only refuse.
--   * The explicit owner check exists because without it a signed-in shopper
--     or QR guest calling `cafe_trade_day_figures` on someone's cafe would get
--     a well-formed payload built from their OWN tabs and rounds -- a small,
--     truthful-looking number that is not the cafe's trade. Refusing with
--     `store_only` is the honest answer. This is the house rule: render
--     nothing you cannot source from real data.
--
-- A DEFINER function was rejected: it would have to re-implement, in its body,
-- the three access rules RLS already states, and it is owner data with no
-- cross-user leg to justify the escalation (unlike `pos_submit_order`, which
-- must write tables no client may write).
--
-- Grants: EXECUTE revoked from PUBLIC and from `anon`, granted to
-- `authenticated` only. This is owner data, not guest data -- #trade and the
-- zone money are the two figures a QR guest must never see, and `anon` cannot
-- even reach the name. Owner is pinned to postgres for consistency with every
-- other function here, though INVOKER makes it immaterial to the rights used.
--
-- ── Envelope ───────────────────────────────────────────────────────────────
--
-- Both return the marketplace JSONB envelope
-- `{success, status, data, warnings, error{code,message,action}}`, decoded by
-- `MarketplaceOperationResult.fromMap` (operation_result.dart), which pos
-- already uses for `pos_submit_order` and `pos_set_round_state`. A refusal is a
-- code, not an exception, so the till shows a sentence instead of a raw
-- PostgrestException. Codes, shared by both functions:
--   unauthorized       not signed in
--   invalid_request    no store id, or p_window_days outside 1..92, or a day
--                      outside 2020-01-01 .. tomorrow (cafe-local)
--   store_missing      no such store
--   store_only         signed in, but not this store's owner
--   cafe_trade_internal_failure  anything unforeseen; carries `sqlstate`
-- Warnings are '<code>: <sentence>' strings, the shape `pos_submit_order` v2
-- and `pos_set_round_state` already emit:
--   compare_day_has_no_trade            last week's same weekday closed nothing,
--                                       so there is no shape to draw beside today
--   order_to_table_median_unavailable   no served round in the window
--   zone_revenue_hidden                 the store's switch is off
--
-- Idempotent: every overload of both names is dropped in a pg_proc loop before
-- CREATE, so no PGRST203 overload can survive a re-run.
-- ============================================================

BEGIN;

-- ── 1. Opening guard: the objects this file reads ───────────────────────────
-- One row per required object, each naming the file that supplies it, so an
-- abort says what to apply rather than what is missing.

DO $$
DECLARE
  v_missing TEXT;
BEGIN
  SELECT string_agg(r.obj || '  <- ' || r.src, E'\n       ' ORDER BY r.src, r.obj)
    INTO v_missing
  FROM (
    VALUES
      -- Already applied long ago; listed so a rebuilt database fails loudly.
      ('orders.id',                  '20260314_init_schema.sql'),
      ('orders.store_id',            '20260314_init_schema.sql'),
      ('orders.status',              '20260314_init_schema.sql'),
      ('orders.total_price',         '20260314_init_schema.sql'),
      ('orders.metadata',            '20260314_init_schema.sql'),
      ('orders.updated_at',          '20260314_init_schema.sql'),
      ('orders.order_type',          '20260315_add_missing_columns.sql'),
      ('stores.id',                  '20260314_init_schema.sql'),
      ('stores.owner_id',            '20260316_fix_owner_id_type.sql'),
      ('tables.id',                  '20260314_init_schema.sql'),
      ('tables.store_id',            '20260314_init_schema.sql'),
      -- Cafe suite Phase 0.
      ('cafe_rounds.store_id',       '20260920_cafe_rounds.sql'),
      ('cafe_rounds.sent_at',        '20260920_cafe_rounds.sql'),
      ('cafe_rounds.served_at',      '20260920_cafe_rounds.sql'),
      ('cafe_rounds.cancelled_at',   '20260920_cafe_rounds.sql'),
      ('stores.show_zone_revenue',   '20260920_cafe_shop_and_table_settings.sql'),
      ('tables.zone',                '20260920_cafe_shop_and_table_settings.sql')
  ) AS r(obj, src)
  WHERE NOT EXISTS (
    SELECT 1
    FROM information_schema.columns c
    WHERE c.table_schema = 'public'
      AND c.table_name = split_part(r.obj, '.', 1)
      AND c.column_name = split_part(r.obj, '.', 2)
  );

  IF v_missing IS NOT NULL THEN
    RAISE EXCEPTION E'cafe trade read aborted: missing:\n       %', v_missing
      USING HINT = 'Apply the file named beside each missing object first. This file only reads; nothing was changed.';
  END IF;
END $$;

-- ── 2. Opening guard: the read paths this file relies on ────────────────────
-- SECURITY INVOKER means RLS decides what the owner may count. If the policies
-- the owner reads through are gone, the functions would return quietly small
-- numbers instead of failing, so this is checked rather than assumed. A NOTICE,
-- not an abort: a policy may legitimately have been renamed, and the read-only
-- checks at the foot of the file compare the answers against plain SQL.

DO $$
DECLARE
  v_orders  INTEGER;
  v_rounds  INTEGER;
  v_tables  INTEGER;
BEGIN
  SELECT count(*) INTO v_orders
  FROM pg_policies
  WHERE schemaname = 'public' AND tablename = 'orders' AND cmd IN ('ALL', 'SELECT');

  SELECT count(*) INTO v_rounds
  FROM pg_policies
  WHERE schemaname = 'public' AND tablename = 'cafe_rounds' AND cmd IN ('ALL', 'SELECT');

  SELECT count(*) INTO v_tables
  FROM pg_policies
  WHERE schemaname = 'public' AND tablename = 'tables' AND cmd IN ('ALL', 'SELECT');

  IF v_orders = 0 THEN
    RAISE NOTICE 'No SELECT/ALL policy on public.orders: cafe_trade_day_figures will return zeroes for every owner.';
  END IF;
  IF v_rounds = 0 THEN
    RAISE NOTICE 'No SELECT/ALL policy on public.cafe_rounds: the order-to-table median will always be null.';
  END IF;
  IF v_tables = 0 THEN
    RAISE NOTICE 'No SELECT/ALL policy on public.tables: cafe_zone_revenue will report every tab as unzoned.';
  END IF;
END $$;

-- ── 3. Drop every overload of both names ────────────────────────────────────
-- PostgREST resolves by argument NAME; a surviving old overload is PGRST203 on
-- every call. Neither name has shipped before, so this is a re-run guard.

DO $$
DECLARE
  v_sig TEXT;
BEGIN
  FOR v_sig IN
    SELECT 'public.' || quote_ident(p.proname) || '(' || pg_get_function_identity_arguments(p.oid) || ')'
    FROM pg_proc p
    JOIN pg_namespace n ON n.oid = p.pronamespace
    WHERE n.nspname = 'public'
      AND p.proname IN ('cafe_trade_day_figures', 'cafe_zone_revenue')
  LOOP
    EXECUTE 'DROP FUNCTION IF EXISTS ' || v_sig;
  END LOOP;
END $$;

-- ── 4. cafe_trade_day_figures ───────────────────────────────────────────────

CREATE FUNCTION public.cafe_trade_day_figures(
  p_store_id    UUID,
  p_day         DATE    DEFAULT NULL,   -- cafe-local day; NULL = today in Cairo
  p_window_days INTEGER DEFAULT 28      -- days ending at p_day, 1..92
)
RETURNS JSONB
LANGUAGE plpgsql
STABLE
SECURITY INVOKER
SET search_path = public, pg_temp
AS $$
DECLARE
  c_tz        CONSTANT TEXT := 'Africa/Cairo';
  v_uid       UUID := auth.uid();
  v_owner     TEXT;
  v_now_local TIMESTAMP;
  v_today     DATE;
  v_day       DATE;
  v_compare   DATE;
  v_from      DATE;
  v_span      INTEGER;
  v_data      JSONB;
  v_warnings  JSONB := '[]'::jsonb;
BEGIN
  -- ── Caller ──
  IF v_uid IS NULL THEN
    RETURN jsonb_build_object(
      'success', false, 'status', 'error', 'data', NULL, 'warnings', '[]'::jsonb,
      'error', jsonb_build_object(
        'code', 'unauthorized',
        'message', 'You are not signed in.',
        'action', 'Sign in again to see the day figures.'));
  END IF;

  IF p_store_id IS NULL THEN
    RETURN jsonb_build_object(
      'success', false, 'status', 'error', 'data', NULL, 'warnings', '[]'::jsonb,
      'error', jsonb_build_object(
        'code', 'invalid_request',
        'message', 'No cafe was named.',
        'action', 'Reopen Trade from the cafe you own.'));
  END IF;

  -- ── The store, and the owner check (see the header for why both) ──
  SELECT s.owner_id INTO v_owner
  FROM public.stores s
  WHERE s.id = p_store_id;

  IF NOT FOUND THEN
    RETURN jsonb_build_object(
      'success', false, 'status', 'error', 'data', NULL, 'warnings', '[]'::jsonb,
      'error', jsonb_build_object(
        'code', 'store_missing',
        'message', 'That cafe no longer exists.',
        'action', 'Go back and open Trade again.'));
  END IF;

  IF v_owner IS NULL OR v_owner IS DISTINCT FROM v_uid::text THEN
    RETURN jsonb_build_object(
      'success', false, 'status', 'error', 'data', NULL, 'warnings', '[]'::jsonb,
      'error', jsonb_build_object(
        'code', 'store_only',
        'message', 'Day figures are for the cafe''s owner.',
        'action', 'Sign in as the owner of this cafe.'));
  END IF;

  -- ── The window ──
  v_now_local := (now() AT TIME ZONE c_tz);
  v_today     := v_now_local::date;
  v_day       := COALESCE(p_day, v_today);
  v_span      := COALESCE(p_window_days, 28);

  IF v_span < 1 OR v_span > 92 THEN
    RETURN jsonb_build_object(
      'success', false, 'status', 'error', 'data', NULL, 'warnings', '[]'::jsonb,
      'error', jsonb_build_object(
        'code', 'invalid_request',
        'message', 'The window must be between 1 and 92 days.',
        'action', 'Ask for a shorter range.'));
  END IF;

  IF v_day < DATE '2020-01-01' OR v_day > v_today + 1 THEN
    RETURN jsonb_build_object(
      'success', false, 'status', 'error', 'data', NULL, 'warnings', '[]'::jsonb,
      'error', jsonb_build_object(
        'code', 'invalid_request',
        'message', 'That day is outside the range this cafe has traded in.',
        'action', 'Pick a day up to today.'));
  END IF;

  -- The comparison day is the SAME WEEKDAY one week back, always (SPEC 5H).
  -- Not a parameter: the caption claims the weekday matched, so the server,
  -- not the client, decides which day that is.
  v_compare := v_day - 7;
  -- Widen the window when necessary so `days` always contains the comparison.
  v_from    := v_day - GREATEST(v_span - 1, 7);

  -- ── The figures. One statement, so the closed-tab predicate is written once ──
  WITH closed AS MATERIALIZED (
    SELECT
      (o.updated_at AT TIME ZONE c_tz)::date                   AS local_day,
      EXTRACT(HOUR FROM (o.updated_at AT TIME ZONE c_tz))::int AS local_hour,
      round(COALESCE(o.total_price, 0)::numeric, 2)            AS takings,
      CASE
        WHEN COALESCE(o.metadata ->> 'covers', '') ~ '^[0-9]{1,4}$'
          THEN (o.metadata ->> 'covers')::int
        ELSE 0
      END                                                      AS covers
    FROM public.orders o
    WHERE o.store_id = p_store_id
      AND lower(btrim(COALESCE(o.order_type, ''))) = 'in_store'
      AND lower(btrim(COALESCE(o.status, ''))) = 'completed'
      AND (o.updated_at AT TIME ZONE c_tz)::date BETWEEN v_from AND v_day
  ),
  per_day AS (
    SELECT
      g.ts::date                            AS day,
      round(COALESCE(SUM(c.takings), 0), 2) AS takings,
      count(c.local_day)                    AS tabs,
      COALESCE(SUM(c.covers), 0)            AS covers
    FROM generate_series(v_from::timestamp, v_day::timestamp, INTERVAL '1 day') AS g(ts)
    LEFT JOIN closed c ON c.local_day = g.ts::date
    GROUP BY g.ts::date
  ),
  days_json AS (
    SELECT COALESCE(
             jsonb_agg(
               jsonb_build_object(
                 'day',      to_char(p.day, 'YYYY-MM-DD'),
                 'weekday',  EXTRACT(ISODOW FROM p.day)::int,
                 'takings',  p.takings,
                 'tabs',     p.tabs,
                 'covers',   p.covers)
               ORDER BY p.day),
             '[]'::jsonb) AS v
    FROM per_day p
  ),
  per_hour AS (
    SELECT
      c.local_day             AS day,
      c.local_hour            AS hour,
      round(SUM(c.takings), 2) AS takings,
      count(*)                AS tabs
    FROM closed c
    WHERE c.local_day IN (v_day, v_compare)
    GROUP BY c.local_day, c.local_hour
  ),
  hours_json AS (
    SELECT COALESCE(
             jsonb_agg(
               jsonb_build_object(
                 'day',     to_char(h.day, 'YYYY-MM-DD'),
                 'hour',    h.hour,
                 'takings', h.takings,
                 'tabs',    h.tabs)
               ORDER BY h.day, h.hour),
             '[]'::jsonb) AS v
    FROM per_hour h
  ),
  med AS (
    SELECT
      count(*) AS rounds,
      percentile_cont(0.5) WITHIN GROUP (
        ORDER BY EXTRACT(EPOCH FROM (r.served_at - r.sent_at))::double precision
      ) AS median_seconds
    FROM public.cafe_rounds r
    WHERE r.store_id = p_store_id
      AND r.served_at IS NOT NULL
      AND r.cancelled_at IS NULL
      AND r.served_at >= r.sent_at
      AND (r.sent_at AT TIME ZONE c_tz)::date BETWEEN v_from AND v_day
  )
  SELECT jsonb_build_object(
    'store_id',        p_store_id,
    'time_zone',       c_tz,
    'now_local',       to_char(v_now_local, 'YYYY-MM-DD"T"HH24:MI:SS'),
    'day',             to_char(v_day, 'YYYY-MM-DD'),
    'day_weekday',     EXTRACT(ISODOW FROM v_day)::int,
    'day_is_today',    (v_day = v_today),
    -- Present only for today: where the solid bars stop. A count of hours that
    -- have happened, never a claim about the hours that have not.
    'as_of_hour',      CASE WHEN v_day = v_today
                            THEN EXTRACT(HOUR FROM v_now_local)::int
                            ELSE NULL END,
    'compare_day',     to_char(v_compare, 'YYYY-MM-DD'),
    'compare_weekday', EXTRACT(ISODOW FROM v_compare)::int,
    'from',            to_char(v_from, 'YYYY-MM-DD'),
    'to',              to_char(v_day, 'YYYY-MM-DD'),
    'days',            (SELECT d.v FROM days_json d),
    'hours',           (SELECT h.v FROM hours_json h),
    'day_total',       COALESCE(
                         (SELECT jsonb_build_object(
                                   'takings', p.takings, 'tabs', p.tabs, 'covers', p.covers)
                            FROM per_day p WHERE p.day = v_day),
                         jsonb_build_object('takings', 0, 'tabs', 0, 'covers', 0)),
    'compare_total',   COALESCE(
                         (SELECT jsonb_build_object(
                                   'takings', p.takings, 'tabs', p.tabs, 'covers', p.covers)
                            FROM per_day p WHERE p.day = v_compare),
                         jsonb_build_object('takings', 0, 'tabs', 0, 'covers', 0)),
    'order_to_table',  jsonb_build_object(
                         'median_seconds', CASE WHEN m.rounds > 0
                                                THEN round(m.median_seconds::numeric, 0)
                                                ELSE NULL END,
                         'rounds',         m.rounds,
                         'from',           to_char(v_from, 'YYYY-MM-DD'),
                         'to',             to_char(v_day, 'YYYY-MM-DD'))
  )
    INTO v_data
  FROM med m;

  -- ── Warnings: an absent figure must never read as a good one ──
  IF COALESCE((v_data -> 'compare_total' ->> 'tabs')::int, 0) = 0 THEN
    v_warnings := v_warnings || jsonb_build_array(
      'compare_day_has_no_trade: last week''s same weekday closed no tab, so there is no shape to draw beside today.');
  END IF;

  IF COALESCE((v_data -> 'order_to_table' ->> 'rounds')::int, 0) = 0 THEN
    v_warnings := v_warnings || jsonb_build_array(
      'order_to_table_median_unavailable: no round was marked served in this window, so there is no median to show.');
  END IF;

  RETURN jsonb_build_object(
    'success', true, 'status', 'success', 'data', v_data,
    'warnings', v_warnings, 'error', NULL);

EXCEPTION WHEN OTHERS THEN
  RETURN jsonb_build_object(
    'success', false, 'status', 'error', 'data', NULL, 'warnings', '[]'::jsonb,
    'error', jsonb_build_object(
      'code', 'cafe_trade_internal_failure',
      'message', 'The day figures could not be read.',
      'action', 'Try again. If it keeps failing, report the code below.',
      'sqlstate', SQLSTATE));
END;
$$;

COMMENT ON FUNCTION public.cafe_trade_day_figures(UUID, DATE, INTEGER) IS
  'SPEC 5H #trade, CLOSED TABS ONLY (order_type in_store, status completed), bucketed by the Africa/Cairo day the tab closed (orders.updated_at). Returns the marketplace envelope; data holds: days (zero-filled, one per day in the window), hours (sparse, for day and compare_day only, which is what draws the bars), day_total, compare_total, and order_to_table {median_seconds, rounds}. compare_day is always day - 7, the same weekday, because the caption claims that; it is not a parameter. The median is a real percentile_cont(0.5) over served_at - sent_at across recorded rounds (timings are a property of the round, not of a closed tab) and rounds is always returned beside it: a median of three rounds is not a fact worth printing. NO minimum sample size is encoded: SPEC 11.2''s guest-facing timing prose is CUT (CTO, 2026-09-20), so this median has one reader, #trade, an owner surface, and a floor invented in SQL would silently blank the owner''s own figure on a quiet week. SECURITY INVOKER plus an explicit owner check: RLS keeps it from disclosing anything, the check keeps a non-owner from getting a truthful-looking partial total. Nothing here projects forward. Reasoning: supabase/migrations/20260921_cafe_trade_read.sql header.';

DO $$
BEGIN
  EXECUTE 'ALTER FUNCTION public.cafe_trade_day_figures(UUID, DATE, INTEGER) OWNER TO postgres';
EXCEPTION WHEN insufficient_privilege OR undefined_object THEN
  RAISE NOTICE 'Could not set owner on cafe_trade_day_figures; verify manually.';
END $$;

REVOKE ALL ON FUNCTION public.cafe_trade_day_figures(UUID, DATE, INTEGER) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.cafe_trade_day_figures(UUID, DATE, INTEGER) FROM anon;
GRANT EXECUTE ON FUNCTION public.cafe_trade_day_figures(UUID, DATE, INTEGER) TO authenticated;

-- ── 5. cafe_zone_revenue ────────────────────────────────────────────────────
-- SPEC 5A / SPEC 6: closed + open tabs in a zone, behind show_zone_revenue.

CREATE FUNCTION public.cafe_zone_revenue(
  p_store_id UUID
)
RETURNS JSONB
LANGUAGE plpgsql
STABLE
SECURITY INVOKER
SET search_path = public, pg_temp
AS $$
DECLARE
  c_tz        CONSTANT TEXT := 'Africa/Cairo';
  c_uuid_re   CONSTANT TEXT := '^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$';
  v_uid       UUID := auth.uid();
  v_owner     TEXT;
  v_shown     BOOLEAN;
  v_now_local TIMESTAMP;
  v_today     DATE;
  v_day       DATE;
  v_zones     JSONB;
BEGIN
  IF v_uid IS NULL THEN
    RETURN jsonb_build_object(
      'success', false, 'status', 'error', 'data', NULL, 'warnings', '[]'::jsonb,
      'error', jsonb_build_object(
        'code', 'unauthorized',
        'message', 'You are not signed in.',
        'action', 'Sign in again to see the floor.'));
  END IF;

  IF p_store_id IS NULL THEN
    RETURN jsonb_build_object(
      'success', false, 'status', 'error', 'data', NULL, 'warnings', '[]'::jsonb,
      'error', jsonb_build_object(
        'code', 'invalid_request',
        'message', 'No cafe was named.',
        'action', 'Reopen the floor plan from the cafe you own.'));
  END IF;

  SELECT s.owner_id, COALESCE(s.show_zone_revenue, FALSE)
    INTO v_owner, v_shown
  FROM public.stores s
  WHERE s.id = p_store_id;

  IF NOT FOUND THEN
    RETURN jsonb_build_object(
      'success', false, 'status', 'error', 'data', NULL, 'warnings', '[]'::jsonb,
      'error', jsonb_build_object(
        'code', 'store_missing',
        'message', 'That cafe no longer exists.',
        'action', 'Go back and open the floor plan again.'));
  END IF;

  IF v_owner IS NULL OR v_owner IS DISTINCT FROM v_uid::text THEN
    RETURN jsonb_build_object(
      'success', false, 'status', 'error', 'data', NULL, 'warnings', '[]'::jsonb,
      'error', jsonb_build_object(
        'code', 'store_only',
        'message', 'Zone revenue is for the cafe''s owner.',
        'action', 'Sign in as the owner of this cafe.'));
  END IF;

  -- There is deliberately no day parameter. The closed half is TODAY and the
  -- open half is NOW, so the two add up to one coherent "money in this zone".
  -- A p_day would have summed some past day's settled takings with today's
  -- open tabs into a single figure, and SPEC 5A has no historical zone view to
  -- justify it. Past days are #trade's job, and #trade is closed tabs only.
  v_now_local := (now() AT TIME ZONE c_tz);
  v_today     := v_now_local::date;
  v_day       := v_today;

  -- ── The switch, honoured here and nowhere else ──
  -- No parameter overrides this, and there is no second code path. The money
  -- does not leave the database when the switch is off, so a shared counter
  -- tablet cannot read it by asking differently.
  IF NOT v_shown THEN
    RETURN jsonb_build_object(
      'success', true, 'status', 'success',
      'data', jsonb_build_object(
        'store_id',  p_store_id,
        'time_zone', c_tz,
        'day',       to_char(v_day, 'YYYY-MM-DD'),
        'as_of',     to_char(v_now_local, 'YYYY-MM-DD"T"HH24:MI:SS'),
        'shown',     false),
      'warnings', jsonb_build_array('zone_revenue_hidden: this cafe has zone revenue switched off, so no money is reported per zone.'),
      'error', NULL);
  END IF;

  WITH tabs AS MATERIALIZED (
    SELECT
      CASE WHEN lower(btrim(COALESCE(o.status, ''))) = 'completed'
           THEN 'closed' ELSE 'open' END                AS bucket,
      round(COALESCE(o.total_price, 0)::numeric, 2)      AS takings,
      -- Same two spellings the one-open-tab index keys on, and the same order.
      -- The regex runs before the cast, inside a CASE, so a non-uuid value can
      -- never raise 22P02.
      CASE
        WHEN NULLIF(btrim(COALESCE(o.metadata ->> 'table_id',
                                   o.metadata ->> 'tableId', '')), '') ~ c_uuid_re
          THEN (btrim(COALESCE(o.metadata ->> 'table_id',
                               o.metadata ->> 'tableId')))::uuid
        ELSE NULL
      END                                               AS table_id
    FROM public.orders o
    WHERE o.store_id = p_store_id
      AND lower(btrim(COALESCE(o.order_type, ''))) = 'in_store'
      AND (
        -- closed today (cafe-local)
        (lower(btrim(COALESCE(o.status, ''))) = 'completed'
          AND (o.updated_at AT TIME ZONE c_tz)::date = v_day)
        -- or open now, whenever it opened: it is money on the floor
        OR lower(btrim(COALESCE(o.status, '')))
             NOT IN ('completed', 'cancelled', 'delivered')
      )
  ),
  placed AS (
    SELECT
      t.bucket,
      t.takings,
      COALESCE(NULLIF(btrim(x.zone), ''), '') AS zone
    FROM tabs t
    LEFT JOIN public.tables x ON x.id = t.table_id
  ),
  zones AS (
    SELECT
      p.zone,
      round(SUM(CASE WHEN p.bucket = 'closed' THEN p.takings ELSE 0 END), 2) AS closed_takings,
      count(*) FILTER (WHERE p.bucket = 'closed')                           AS closed_tabs,
      round(SUM(CASE WHEN p.bucket = 'open'   THEN p.takings ELSE 0 END), 2) AS open_takings,
      count(*) FILTER (WHERE p.bucket = 'open')                             AS open_tabs,
      round(SUM(p.takings), 2)                                              AS takings
    FROM placed p
    GROUP BY p.zone
  )
  SELECT COALESCE(
           jsonb_agg(
             jsonb_build_object(
               'zone',           z.zone,
               'closed_takings', z.closed_takings,
               'closed_tabs',    z.closed_tabs,
               'open_takings',   z.open_takings,
               'open_tabs',      z.open_tabs,
               'takings',        z.takings)
             ORDER BY z.zone),
           '[]'::jsonb)
    INTO v_zones
  FROM zones z;

  RETURN jsonb_build_object(
    'success', true, 'status', 'success',
    'data', jsonb_build_object(
      'store_id',  p_store_id,
      'time_zone', c_tz,
      'day',       to_char(v_day, 'YYYY-MM-DD'),
      'as_of',     to_char(v_now_local, 'YYYY-MM-DD"T"HH24:MI:SS'),
      'shown',     true,
      'zones',     v_zones),
    'warnings', '[]'::jsonb, 'error', NULL);

EXCEPTION WHEN OTHERS THEN
  RETURN jsonb_build_object(
    'success', false, 'status', 'error', 'data', NULL, 'warnings', '[]'::jsonb,
    'error', jsonb_build_object(
      'code', 'cafe_trade_internal_failure',
      'message', 'The zone figures could not be read.',
      'action', 'Try again. If it keeps failing, report the code below.',
      'sqlstate', SQLSTATE));
END;
$$;

COMMENT ON FUNCTION public.cafe_zone_revenue(UUID) IS
  'SPEC 5A / SPEC 6 zone revenue: CLOSED tabs from TODAY (Africa/Cairo) PLUS every OPEN tab whenever it opened (money on the floor now), grouped by tables.zone, with zone '''' as the Unzoned band. There is no day parameter on purpose: closed-today plus open-now is one coherent figure, some past day plus today''s open tabs is not, and past days are cafe_trade_day_figures''s job. Behind stores.show_zone_revenue, honoured HERE, in SQL: when the switch is off the payload is {"shown": false} with no zones key and the warning zone_revenue_hidden, there is no parameter that overrides it, and the money never leaves the database - a shared counter tablet cannot read it by asking differently. Deliberately separate from cafe_trade_day_figures because the rules differ (closed+open vs closed only) and the counter tablet re-reads this constantly. SECURITY INVOKER plus an explicit owner check. Reasoning: supabase/migrations/20260921_cafe_trade_read.sql header.';

DO $$
BEGIN
  EXECUTE 'ALTER FUNCTION public.cafe_zone_revenue(UUID) OWNER TO postgres';
EXCEPTION WHEN insufficient_privilege OR undefined_object THEN
  RAISE NOTICE 'Could not set owner on cafe_zone_revenue; verify manually.';
END $$;

REVOKE ALL ON FUNCTION public.cafe_zone_revenue(UUID) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.cafe_zone_revenue(UUID) FROM anon;
GRANT EXECUTE ON FUNCTION public.cafe_zone_revenue(UUID) TO authenticated;

-- ── 6. Closing assertion ────────────────────────────────────────────────────

DO $$
DECLARE
  v_rec RECORD;
  v_n   INTEGER;
BEGIN
  FOR v_rec IN
    SELECT p.proname, p.prosecdef, p.provolatile,
           pg_get_function_identity_arguments(p.oid) AS args
    FROM pg_proc p
    JOIN pg_namespace n ON n.oid = p.pronamespace
    WHERE n.nspname = 'public'
      AND p.proname IN ('cafe_trade_day_figures', 'cafe_zone_revenue')
  LOOP
    IF v_rec.prosecdef THEN
      RAISE EXCEPTION 'cafe trade read aborted: public.%(%) is SECURITY DEFINER; it must be INVOKER so RLS decides what the owner may count.',
        v_rec.proname, v_rec.args;
    END IF;
    IF v_rec.provolatile <> 's' THEN
      RAISE EXCEPTION 'cafe trade read aborted: public.%(%) is not STABLE (volatility %).',
        v_rec.proname, v_rec.args, v_rec.provolatile;
    END IF;
  END LOOP;

  SELECT count(*) INTO v_n
  FROM pg_proc p
  JOIN pg_namespace n ON n.oid = p.pronamespace
  WHERE n.nspname = 'public' AND p.proname = 'cafe_trade_day_figures';
  IF v_n <> 1 THEN
    RAISE EXCEPTION 'cafe trade read aborted: % overload(s) of cafe_trade_day_figures; PostgREST would answer PGRST203.', v_n;
  END IF;

  SELECT count(*) INTO v_n
  FROM pg_proc p
  JOIN pg_namespace n ON n.oid = p.pronamespace
  WHERE n.nspname = 'public' AND p.proname = 'cafe_zone_revenue';
  IF v_n <> 1 THEN
    RAISE EXCEPTION 'cafe trade read aborted: % overload(s) of cafe_zone_revenue; PostgREST would answer PGRST203.', v_n;
  END IF;

  -- anon must not be able to reach either name.
  IF has_function_privilege('anon', 'public.cafe_trade_day_figures(uuid,date,integer)', 'EXECUTE')
     OR has_function_privilege('anon', 'public.cafe_zone_revenue(uuid)', 'EXECUTE') THEN
    RAISE EXCEPTION 'cafe trade read aborted: anon can execute a cafe trade function; this is owner data, not guest data.';
  END IF;
END $$;

COMMIT;

NOTIFY pgrst, 'reload schema';

-- ============================================================
-- READ-ONLY CHECKS, after applying
-- ============================================================
-- Parsing proves syntax, not resolution. These checks are written so that the
-- first run exercises every non-trivial expression in the file: the timezone
-- chain, the percentile, both metadata casts, and BOTH branches of the zone
-- switch. Run them in order. Replace <store> with the cafe's uuid and <owner>
-- with that store's owner_id.
--
-- 1. Both functions exist exactly once, INVOKER, STABLE, and only
--    `authenticated` may execute them:
--    select p.proname,
--           p.prosecdef                          as security_definer,
--           p.provolatile                        as volatility,
--           pg_get_function_identity_arguments(p.oid) as args,
--           has_function_privilege('anon', p.oid, 'EXECUTE')          as anon_may,
--           has_function_privilege('authenticated', p.oid, 'EXECUTE') as auth_may
--      from pg_proc p join pg_namespace n on n.oid = p.pronamespace
--     where n.nspname = 'public'
--       and p.proname in ('cafe_trade_day_figures','cafe_zone_revenue')
--     order by 1;
--    -> two rows; security_definer false, volatility 's', anon_may false,
--       auth_may true.
--
-- 2. The timezone chain, on real rows. This is the expression the day bucket
--    rests on, printed next to its input so a boundary case is visible:
--    select id, status, total_price, updated_at,
--           updated_at at time zone 'Africa/Cairo'             as cairo_time,
--           (updated_at at time zone 'Africa/Cairo')::date      as cairo_day,
--           extract(hour from (updated_at at time zone 'Africa/Cairo'))::int as cairo_hour
--      from public.orders
--     where store_id = '<store>'
--       and lower(btrim(coalesce(order_type,''))) = 'in_store'
--     order by updated_at desc
--     limit 20;
--    -> cairo_time is 2 or 3 hours ahead of updated_at (Egypt runs DST), and
--       cairo_day/cairo_hour agree with it. A tab settled just after midnight
--       Cairo must show the LATER date.
--
-- 3. The percentile, standalone, before trusting it inside the function.
--    Returns null and 0 until rounds are being served (file 3 of Phase 0 is
--    what writes them), which is the correct answer, not a failure:
--    select count(*)                                             as rounds,
--           percentile_cont(0.5) within group (
--             order by extract(epoch from (served_at - sent_at))::double precision
--           )                                                    as median_seconds,
--           min(extract(epoch from (served_at - sent_at)))        as fastest_seconds,
--           max(extract(epoch from (served_at - sent_at)))        as slowest_seconds
--      from public.cafe_rounds
--     where store_id = '<store>'
--       and served_at is not null and cancelled_at is null
--       and served_at >= sent_at;
--    -> rounds = 0 and median null on a fresh cafe. Once rounds exist, 400 s
--       is the design's 6:40. `rounds` is what tells you whether the figure may
--       be printed; this file sets no minimum on purpose (SPEC 11.2 is blocked
--       pending a ruling).
--
-- 4. Both metadata casts, on real rows. Neither may ever raise, whatever the
--    client wrote:
--    select id,
--           metadata ->> 'covers'                                  as covers_raw,
--           coalesce(metadata ->> 'covers','') ~ '^[0-9]{1,4}$'     as covers_usable,
--           coalesce(metadata ->> 'table_id', metadata ->> 'tableId') as table_raw,
--           nullif(btrim(coalesce(metadata ->> 'table_id',
--                                 metadata ->> 'tableId','')), '')
--             ~ '^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$'
--                                                                  as table_usable
--      from public.orders
--     where store_id = '<store>'
--       and lower(btrim(coalesce(order_type,''))) = 'in_store'
--     order by updated_at desc
--     limit 20;
--    -> every row answers true or false; nothing errors. A false in
--       table_usable means that tab lands in the Unzoned band.
--
-- 5. Call both functions AS THE OWNER, inside a transaction that is rolled
--    back. This is the only check that exercises the function bodies:
--    begin;
--      set local role authenticated;
--      set local request.jwt.claims = '{"sub":"<owner>","role":"authenticated"}';
--      select public.cafe_trade_day_figures('<store>'::uuid);
--      select public.cafe_zone_revenue('<store>'::uuid);
--    rollback;
--    -> both return success true. In the day figures, check by eye:
--       * data.day is today's Cairo date and data.compare_day is exactly 7 days
--         earlier, with data.day_weekday = data.compare_weekday;
--       * data.days has (window) entries, oldest first, none missing;
--       * data.order_to_table.rounds is present even when median_seconds is null;
--       * warnings names compare_day_has_no_trade and/or
--         order_to_table_median_unavailable when those figures are absent.
--
-- 6. The owner check refuses a non-owner instead of answering with their own
--    tabs. Use any other signed-in user's uuid as <other>:
--    begin;
--      set local role authenticated;
--      set local request.jwt.claims = '{"sub":"<other>","role":"authenticated"}';
--      select public.cafe_trade_day_figures('<store>'::uuid) -> 'error' ->> 'code';
--      select public.cafe_zone_revenue('<store>'::uuid) -> 'error' ->> 'code';
--    rollback;
--    -> 'store_only' twice. Not a payload of small numbers.
--
-- 7. The zone switch is honoured server-side, in BOTH positions. Flip it inside
--    a transaction and roll back, so the live setting is untouched:
--    begin;
--      update public.stores set show_zone_revenue = false where id = '<store>';
--      set local role authenticated;
--      set local request.jwt.claims = '{"sub":"<owner>","role":"authenticated"}';
--      select public.cafe_zone_revenue('<store>'::uuid) -> 'data' as off_payload;
--    rollback;
--    begin;
--      update public.stores set show_zone_revenue = true where id = '<store>';
--      set local role authenticated;
--      set local request.jwt.claims = '{"sub":"<owner>","role":"authenticated"}';
--      select public.cafe_zone_revenue('<store>'::uuid) -> 'data' as on_payload;
--    rollback;
--    -> off_payload has "shown": false and NO "zones" key, and the envelope
--       carries the warning zone_revenue_hidden. on_payload has "shown": true
--       and a "zones" array. If off_payload contains any money figure, stop and
--       report it: that is the shared-tablet leak this check exists to catch.
--
-- 8. The day figures agree with plain SQL. Run as postgres (RLS bypassed), and
--    compare against check 5's payload for the same day:
--    select (updated_at at time zone 'Africa/Cairo')::date as cairo_day,
--           round(sum(total_price)::numeric, 2)            as takings,
--           count(*)                                       as tabs
--      from public.orders
--     where store_id = '<store>'
--       and lower(btrim(coalesce(order_type,''))) = 'in_store'
--       and lower(btrim(coalesce(status,''))) = 'completed'
--       and (updated_at at time zone 'Africa/Cairo')::date
--             >= ((now() at time zone 'Africa/Cairo')::date - 27)
--     group by 1 order by 1;
--    -> the same takings and tabs, day for day, as data.days. A difference
--       means RLS is hiding rows from the owner (see the section 2 NOTICEs).
--
-- 9. What Trade deliberately leaves out. Neither query should surprise anyone,
--    and both are the reason the predicates are spelled the way they are:
--    select lower(btrim(coalesce(order_type,''))) as order_type_spelling,
--           lower(btrim(coalesce(status,'')))     as status,
--           count(*), round(sum(total_price)::numeric, 2) as money
--      from public.orders
--     where store_id = '<store>'
--     group by 1, 2 order by 1, 2;
--    -> every in_store row is 'in_store' exactly. A row whose status is neither
--       'completed' nor an open status (i.e. 'cancelled', or the courier state
--       'delivered') is counted by NEITHER function; if 'delivered' appears on
--       an in_store row, report it.
--
-- 10. The mutable close time, watched. `orders.updated_at` is the day bucket
--     and it moves on any later UPDATE, so this lists completed tabs whose
--     updated_at is long after their last round -- the symptom of a PATCH after
--     closing:
--     select o.id,
--            o.updated_at,
--            max(r.sent_at)                                          as last_round_sent,
--            round((extract(epoch from (o.updated_at - max(r.sent_at)))/3600.0)::numeric, 2)
--                                                                    as hours_after,
--            (o.updated_at at time zone 'Africa/Cairo')::date         as counted_on
--       from public.orders o
--       join public.cafe_rounds r on r.order_id = o.id
--      where o.store_id = '<store>'
--        and lower(btrim(coalesce(o.order_type,''))) = 'in_store'
--        and lower(btrim(coalesce(o.status,''))) = 'completed'
--      group by o.id, o.updated_at
--     having extract(epoch from (o.updated_at - max(r.sent_at))) > 12 * 3600
--      order by hours_after desc;
--     -> expected empty. A row here is a tab counted on a day it was not
--        settled on. Until an immutable close time exists (the proposed
--        pos_close_tab), this is the check that keeps the figures honest.
