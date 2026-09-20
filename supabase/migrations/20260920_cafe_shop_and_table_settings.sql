-- ============================================================
-- CAFE SETTINGS AND TABLE FIELDS: the late rule, zones, zone revenue,
-- out of order with a reason, and one open tab per table
-- ============================================================
-- Cafe suite Phase 0, file 4 of 4. APPLY ORDER:
--   1. 20260920_cafe_rounds.sql
--   2. 20260920_cafe_item_options.sql
--   3. 20260920_pos_submit_order_rounds.sql
--   4. 20260920_cafe_shop_and_table_settings.sql   <- this file
--
-- The COLUMNS here depend on nothing and could be applied at any time. The
-- LAST section - the unique index that makes "one open tab per table" a real
-- invariant - should come AFTER file 3, because file 3 is what teaches
-- `pos_submit_order` to JOIN the table's open tab instead of opening a second
-- one. Applied before file 3, a second round whose `p_order_id` went stale
-- would try to insert a second open tab and be refused (23505 -> the envelope
-- code `pos_order_internal_failure`) instead of joining the tab in front of
-- it. Nothing is lost - the refusal rolls back cleanly - but the till would
-- see an unexplained failure.
--
-- ── While this file is unapplied ────────────────────────────────────────────
--
--   * `lateFor(round) = now - round.sentAt >= lateMinutes` has no lateMinutes,
--     so the waiting-too-long state (SPEC 4, the late banner, the alarm tile,
--     the wall's late ticket, "Waiting 14 minutes") cannot be computed from
--     the cafe's own rule. A client may NOT substitute a hard-coded 10: SPEC 4
--     says "Late is a floor rule, not a constant". With the column missing,
--     show no late state at all.
--   * #floor-tablet cannot draw zone bands (Window / Terrace / Upstairs) and
--     falls back to one flat grid; zone revenue cannot be shown or hidden.
--   * "Out of order" has no reason string, so SPEC 4's tile foot has nothing
--     to print and SPEC 7's "Requires a reason string" cannot be enforced.
--   * Several open tabs per table stay possible, so `clearTable` keeps its
--     batch behaviour and the table detail may show more than one tab.
--
-- ── Zones are a per-cafe list, not an enum ──────────────────────────────────
--
-- The design names Window / Terrace / Upstairs. Those are one cafe's rooms,
-- not a vocabulary: a basement, a garden or a mezzanine must not need a
-- migration. So `stores.table_zones` holds the cafe's own ordered list and
-- `tables.zone` holds free text. There is deliberately NO foreign key between
-- them: renaming a zone must not orphan or silently move a table. A table
-- whose zone is not in the list renders in an "Unzoned" band; the client
-- reconciles, the database does not.
--
-- ── One open tab per table ──────────────────────────────────────────────────
--
-- SPEC 6.1 states it as a comment on the Tab shape ("one open tab per table")
-- and SPEC 7 relies on it ("QR round arrives -> Merges into the open tab").
-- Today it is not an invariant: `clearTable` (servicescoffee_shop_service.dart)
-- closes a BATCH of orders for one table and refuses to free the table unless
-- every one of them closed, which only makes sense if several can be open.
--
-- It is made an invariant with a partial unique index on `orders`, keyed on
-- `metadata.table_id` - the key both writers stamp (`_createOrderDirect` and
-- `pos_submit_order`) - with `metadata.tableId` as the legacy fallback
-- `_tableIdFromOrderRow` still reads. "Open" is the same predicate
-- `pos_submit_order` attaches on: status not completed, cancelled or
-- delivered.
--
-- RECONCILIATION: the guard below ABORTS, listing every table that has more
-- than one open tab, rather than closing anyone's bill by itself. The cafe
-- data is tiny (3 stores; 2 cafe orders, both completed as of 2026-09-20), so
-- this is expected to find nothing. If it does find something, the commented
-- reconciliation block at the foot of this file shows how to fold the surplus
-- tabs into the oldest one by hand, and the CTO re-runs the file. No money is
-- moved automatically.
--
-- ── Two refusals this file introduces, which surface as SQLSTATE, not an
--    envelope ──────────────────────────────────────────────────────────────
--
--   23514 `tables_status_known`         a status outside the five states
--   23514 `tables_out_of_order_reason`  out_of_order with no reason
--   23505 `idx_orders_one_open_tab_per_table`  a second open tab on one table
--
-- The pos client must send the reason in the SAME PATCH as the status, and
-- must treat 23505 on an in-store order as "the table already has a tab; open
-- that one". Both are listed under "Needs from other teams -> pos".
--
-- Idempotent: ADD COLUMN IF NOT EXISTS, guarded constraints, CREATE ... IF
-- NOT EXISTS / OR REPLACE, DROP TRIGGER IF EXISTS before CREATE.
-- ============================================================

BEGIN;

-- ── 1. Opening guard: columns and the owner's write path ────────────────────

DO $$
DECLARE
  v_missing TEXT;
BEGIN
  SELECT string_agg(r.tbl || '.' || r.col, ', ' ORDER BY r.tbl, r.col)
    INTO v_missing
  FROM (
    VALUES
      ('stores', 'id'), ('stores', 'owner_id'),
      ('tables', 'id'), ('tables', 'store_id'), ('tables', 'status'),
      ('tables', 'metadata'),
      ('orders', 'id'), ('orders', 'status'), ('orders', 'order_type'),
      ('orders', 'metadata')
  ) AS r(tbl, col)
  WHERE NOT EXISTS (
    SELECT 1
    FROM information_schema.columns c
    WHERE c.table_schema = 'public'
      AND c.table_name = r.tbl
      AND c.column_name = r.col
  );

  IF v_missing IS NOT NULL THEN
    RAISE EXCEPTION 'cafe settings aborted: missing column(s): %. Nothing was changed.', v_missing;
  END IF;

  -- The owner writes these columns through the policies that already exist.
  -- No policy is added or changed by this file; if the owner's write path is
  -- gone, the new settings would be unreachable.
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies p
    WHERE p.schemaname = 'public' AND p.tablename = 'stores'
      AND p.cmd IN ('UPDATE', 'ALL')
  ) THEN
    RAISE EXCEPTION 'cafe settings aborted: no UPDATE or ALL policy on public.stores, so an owner could not save late_minutes. Nothing was changed.';
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_policies p
    WHERE p.schemaname = 'public' AND p.tablename = 'tables'
      AND p.cmd IN ('UPDATE', 'ALL')
  ) THEN
    RAISE EXCEPTION 'cafe settings aborted: no UPDATE or ALL policy on public.tables, so an owner could not set a zone or take a table out of order. Nothing was changed.';
  END IF;
END $$;

-- ── 2. The zone-list validator ──────────────────────────────────────────────
-- Pure and IMMUTABLE so it can back a CHECK. Never raises. EXECUTE stays with
-- PUBLIC (the default): a CHECK runs its function as the writing user.
--
-- Valid value: a JSON array of 0 to 8 strings, each 1 to 40 characters after
-- trimming, no two the same ignoring case. [] = this shop has no zones and
-- the floor plan is one flat grid.

CREATE OR REPLACE FUNCTION public.store_table_zones_are_valid(p_zones JSONB)
RETURNS BOOLEAN
LANGUAGE plpgsql
IMMUTABLE
SET search_path = pg_catalog, pg_temp
AS $$
DECLARE
  v_count INTEGER;
  v_i     INTEGER;
  v_entry JSONB;
  v_name  TEXT;
  v_seen  TEXT[] := ARRAY[]::TEXT[];
BEGIN
  IF p_zones IS NULL THEN
    RETURN TRUE;
  END IF;

  IF jsonb_typeof(p_zones) <> 'array' THEN
    RETURN FALSE;
  END IF;

  v_count := jsonb_array_length(p_zones);
  IF v_count > 8 THEN
    RETURN FALSE;
  END IF;

  FOR v_i IN 0 .. v_count - 1 LOOP
    v_entry := p_zones -> v_i;

    IF jsonb_typeof(v_entry) <> 'string' THEN
      RETURN FALSE;
    END IF;

    v_name := btrim(p_zones ->> v_i);
    IF v_name = '' OR length(v_name) > 40 THEN
      RETURN FALSE;
    END IF;

    IF lower(v_name) = ANY (v_seen) THEN
      RETURN FALSE;
    END IF;
    v_seen := array_append(v_seen, lower(v_name));
  END LOOP;

  RETURN TRUE;
EXCEPTION WHEN OTHERS THEN
  RETURN FALSE;
END;
$$;

COMMENT ON FUNCTION public.store_table_zones_are_valid(JSONB) IS
  'Validates stores.table_zones: a JSON array of at most 8 distinct non-empty strings of at most 40 characters. [] means the shop has no zones. Schema and meaning: supabase/migrations/20260920_cafe_shop_and_table_settings.sql header.';

DO $$
BEGIN
  EXECUTE 'ALTER FUNCTION public.store_table_zones_are_valid(JSONB) OWNER TO postgres';
EXCEPTION WHEN insufficient_privilege OR undefined_object THEN
  RAISE NOTICE 'Could not set owner on store_table_zones_are_valid; verify manually.';
END $$;

-- ── 3. Shop settings (SPEC 6.1 `Shop`) ──────────────────────────────────────

ALTER TABLE public.stores
  ADD COLUMN IF NOT EXISTS late_minutes      INTEGER NOT NULL DEFAULT 10,
  ADD COLUMN IF NOT EXISTS show_zone_revenue BOOLEAN NOT NULL DEFAULT FALSE,
  ADD COLUMN IF NOT EXISTS table_zones       JSONB   NOT NULL DEFAULT '[]'::jsonb;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint
                 WHERE conrelid = 'public.stores'::regclass
                   AND conname = 'stores_late_minutes_range') THEN
    ALTER TABLE public.stores
      ADD CONSTRAINT stores_late_minutes_range
      CHECK (late_minutes >= 3 AND late_minutes <= 25);
  END IF;

  IF NOT EXISTS (SELECT 1 FROM pg_constraint
                 WHERE conrelid = 'public.stores'::regclass
                   AND conname = 'stores_table_zones_valid') THEN
    ALTER TABLE public.stores
      ADD CONSTRAINT stores_table_zones_valid
      CHECK (public.store_table_zones_are_valid(table_zones));
  END IF;
END $$;

COMMENT ON COLUMN public.stores.late_minutes IS
  'SPEC 4, THE LATE RULE: a round is late when now() - cafe_rounds.sent_at >= late_minutes. 3..25, default 10, set per cafe. Late is DERIVED on a ticking clock and never stored; the screens show the minute count, never a word and never an estimate.';
COMMENT ON COLUMN public.stores.show_zone_revenue IS
  'SPEC 5A: whether the floor plan shows money per zone. FALSE by default, because the counter tablet is shared.';
COMMENT ON COLUMN public.stores.table_zones IS
  'The cafe''s own ordered zone names, e.g. ["Window","Terrace","Upstairs"]. At most 8, distinct ignoring case. [] = no zones, one flat grid. Deliberately not an enum and not a foreign key target for tables.zone: renaming a zone must not move a table.';

-- ── 4. Table fields (SPEC 6.1 `Table`) ──────────────────────────────────────

ALTER TABLE public.tables
  ADD COLUMN IF NOT EXISTS zone                TEXT NOT NULL DEFAULT '',
  ADD COLUMN IF NOT EXISTS out_of_order_reason TEXT;

DO $$
DECLARE
  v_bad TEXT;
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint
                 WHERE conrelid = 'public.tables'::regclass
                   AND conname = 'tables_zone_length') THEN
    ALTER TABLE public.tables
      ADD CONSTRAINT tables_zone_length CHECK (length(zone) <= 40);
  END IF;

  IF NOT EXISTS (SELECT 1 FROM pg_constraint
                 WHERE conrelid = 'public.tables'::regclass
                   AND conname = 'tables_out_of_order_reason_length') THEN
    ALTER TABLE public.tables
      ADD CONSTRAINT tables_out_of_order_reason_length
      CHECK (out_of_order_reason IS NULL OR length(out_of_order_reason) <= 120);
  END IF;

  -- The five states of SPEC 4, minus "waiting too long", which is derived.
  -- `tables.status` has never had a CHECK (init:597 only comments the values),
  -- so survey the live rows first and abort with the list rather than fail on
  -- a constraint the CTO cannot see the cause of.
  IF NOT EXISTS (SELECT 1 FROM pg_constraint
                 WHERE conrelid = 'public.tables'::regclass
                   AND conname = 'tables_status_known') THEN
    SELECT string_agg(DISTINCT COALESCE(t.status, '<null>'), ', ')
      INTO v_bad
    FROM public.tables t
    WHERE t.status IS NOT NULL
      AND btrim(t.status) <> ''
      AND t.status NOT IN ('available', 'occupied', 'reserved', 'out_of_order');

    IF v_bad IS NOT NULL THEN
      RAISE EXCEPTION 'cafe settings aborted: public.tables.status holds value(s) outside the five states: %. Reconcile them, then re-run this file. Nothing was changed.', v_bad
        USING HINT = 'The allowed values are available, occupied, reserved, out_of_order (plus NULL and the empty string, which mean "not set").';
    END IF;

    ALTER TABLE public.tables
      ADD CONSTRAINT tables_status_known
      CHECK (status IS NULL
             OR btrim(status) = ''
             OR status IN ('available', 'occupied', 'reserved', 'out_of_order'));
  END IF;

  -- SPEC 7: "Out of order - Requires a reason string".
  IF NOT EXISTS (SELECT 1 FROM pg_constraint
                 WHERE conrelid = 'public.tables'::regclass
                   AND conname = 'tables_out_of_order_reason') THEN
    IF EXISTS (
      SELECT 1 FROM public.tables t
      WHERE t.status = 'out_of_order'
        AND btrim(COALESCE(t.out_of_order_reason, '')) = ''
    ) THEN
      RAISE EXCEPTION 'cafe settings aborted: a table is already out of order with no reason. Give it one, then re-run this file. Nothing was changed.';
    END IF;

    ALTER TABLE public.tables
      ADD CONSTRAINT tables_out_of_order_reason
      CHECK (status IS DISTINCT FROM 'out_of_order'
             OR btrim(COALESCE(out_of_order_reason, '')) <> '');
  END IF;
END $$;

CREATE INDEX IF NOT EXISTS idx_tables_store_zone
  ON public.tables (store_id, zone, table_number);

COMMENT ON COLUMN public.tables.zone IS
  'The band this table sits in on the floor plan, e.g. "Window". Free text, at most 40 characters, checked against stores.table_zones by the client, not by a foreign key. '''' = unzoned.';
COMMENT ON COLUMN public.tables.out_of_order_reason IS
  'SPEC 4/7: the reason printed on an out-of-order tile ("Wobbly leg - Hany fixes it Thursday"). Required while status is out_of_order, cleared automatically when it is not.';

-- ── 5. Out of order switches the QR off with it ─────────────────────────────
-- SPEC 5B: "Switching a table out of order switches its QR off with it - one
-- action, two effects, no second confirmation." Putting the table BACK does
-- not re-enable the code: the owner may have switched it off on purpose, and
-- guessing would hand out a code they had retired.
--
-- SECURITY INVOKER on purpose: it coerces columns, never raises, and must run
-- for the owner's PATCH through PostgREST, which is the only writer `tables`
-- has (tables_write_owner, init:596-597).

CREATE OR REPLACE FUNCTION public.guard_table_out_of_order()
RETURNS trigger
LANGUAGE plpgsql
SET search_path = public, pg_temp
AS $$
BEGIN
  IF jsonb_typeof(NEW.metadata) <> 'object' THEN
    NEW.metadata := '{}'::jsonb;
  END IF;

  IF NEW.status = 'out_of_order' THEN
    NEW.out_of_order_reason := NULLIF(btrim(COALESCE(NEW.out_of_order_reason, '')), '');

    -- Only touch an existing qr object. Creating one here would invent a
    -- code block for a table that never had one.
    IF jsonb_typeof(NEW.metadata -> 'qr') = 'object' THEN
      NEW.metadata := jsonb_set(NEW.metadata, ARRAY['qr', 'disabled'], 'true'::jsonb, true);
    END IF;
  ELSE
    NEW.out_of_order_reason := NULL;
  END IF;

  RETURN NEW;
END;
$$;

COMMENT ON FUNCTION public.guard_table_out_of_order() IS
  'SPEC 5B: taking a table out of order also disables its QR code (metadata.qr.disabled = true) and keeps its reason; putting it back clears the reason and leaves the code alone. Never raises.';

DROP TRIGGER IF EXISTS tables_guard_out_of_order ON public.tables;
CREATE TRIGGER tables_guard_out_of_order
  BEFORE INSERT OR UPDATE ON public.tables
  FOR EACH ROW
  EXECUTE PROCEDURE public.guard_table_out_of_order();

-- ── 6. One open tab per table ───────────────────────────────────────────────
-- Survey first, abort with the list, never close a bill by itself.

DO $$
DECLARE
  v_dups TEXT;
BEGIN
  SELECT string_agg(d.table_id || ' (' || d.n || ' open tabs)', ', ' ORDER BY d.table_id)
    INTO v_dups
  FROM (
    SELECT COALESCE(o.metadata->>'table_id', o.metadata->>'tableId') AS table_id,
           count(*) AS n
    FROM public.orders o
    WHERE o.order_type = 'in_store'
      AND COALESCE(o.metadata->>'table_id', o.metadata->>'tableId') IS NOT NULL
      AND lower(btrim(COALESCE(o.status, ''))) NOT IN ('completed', 'cancelled', 'delivered')
    GROUP BY 1
    HAVING count(*) > 1
  ) d;

  IF v_dups IS NOT NULL THEN
    RAISE EXCEPTION 'cafe settings aborted: these tables already carry more than one open tab: %. No bill was touched.', v_dups
      USING HINT = 'Reconcile by hand with the commented block at the foot of this file, then re-run. Nothing else in this file was changed either: the whole file is one transaction.';
  END IF;
END $$;

-- The predicate is the one `pos_submit_order` attaches on, so the index and
-- the function always agree about what "open" means.
CREATE UNIQUE INDEX IF NOT EXISTS idx_orders_one_open_tab_per_table
  ON public.orders ((COALESCE(metadata->>'table_id', metadata->>'tableId')))
  WHERE order_type = 'in_store'
    AND COALESCE(metadata->>'table_id', metadata->>'tableId') IS NOT NULL
    AND lower(btrim(COALESCE(status, ''))) NOT IN ('completed', 'cancelled', 'delivered');

COMMENT ON INDEX public.idx_orders_one_open_tab_per_table IS
  'SPEC 6.1: one open tab per table. A second open in-store order on one table raises 23505. pos_submit_order joins the table''s open tab rather than opening a second one, so the only way to hit this is a direct client write.';

-- ── 7. Closing assertion ────────────────────────────────────────────────────

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_class c
    JOIN pg_namespace n ON n.oid = c.relnamespace
    WHERE n.nspname = 'public' AND c.relname = 'idx_orders_one_open_tab_per_table'
  ) THEN
    RAISE EXCEPTION 'cafe settings aborted: the one-open-tab index was not created. Nothing was changed.';
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_trigger t
    WHERE t.tgrelid = 'public.tables'::regclass
      AND t.tgname = 'tables_guard_out_of_order'
      AND t.tgenabled <> 'D'
  ) THEN
    RAISE EXCEPTION 'cafe settings aborted: trigger tables_guard_out_of_order is missing or disabled, so a table could go out of order with its QR still live. Nothing was changed.';
  END IF;

  IF (SELECT count(*) FROM public.stores WHERE late_minutes < 3 OR late_minutes > 25) > 0 THEN
    RAISE EXCEPTION 'cafe settings aborted: a store has a late_minutes outside 3..25. Nothing was changed.';
  END IF;
END $$;

COMMIT;

NOTIFY pgrst, 'reload schema';

-- ── Read-only checks, after applying ────────────────────────────────────────
-- 1. The settings landed with their defaults:
--    select id, business_name, late_minutes, show_zone_revenue, table_zones
--      from public.stores order by business_name;
--    -> late_minutes 10, show_zone_revenue false, table_zones [] everywhere.
--
-- 2. The zone validator:
--    select public.store_table_zones_are_valid('["Window","Terrace"]'::jsonb);  -- true
--    select public.store_table_zones_are_valid('["Window","window"]'::jsonb);   -- false
--    select public.store_table_zones_are_valid('["", "Terrace"]'::jsonb);       -- false
--    select public.store_table_zones_are_valid('[]'::jsonb);                    -- true
--
-- 3. Table fields and the five states:
--    select id, table_number, status, zone, out_of_order_reason
--      from public.tables order by store_id, table_number;
--
-- 4. The constraints exist:
--    select conname from pg_constraint
--     where conrelid in ('public.stores'::regclass, 'public.tables'::regclass)
--       and conname in ('stores_late_minutes_range','stores_table_zones_valid',
--                       'tables_zone_length','tables_out_of_order_reason_length',
--                       'tables_status_known','tables_out_of_order_reason')
--     order by 1;
--    -> six rows.
--
-- 5. The one-open-tab index, and that it is not indexing nothing (the count
--    should equal the number of open in-store tabs):
--    select count(*) from public.orders
--     where order_type = 'in_store'
--       and coalesce(metadata->>'table_id', metadata->>'tableId') is not null
--       and lower(btrim(coalesce(status,''))) not in ('completed','cancelled','delivered');
--
-- 6. Out of order really disables the QR (run on a scratch table, then undo):
--    -- update public.tables set status = 'out_of_order',
--    --        out_of_order_reason = 'Wobbly leg' where id = '<table>';
--    -- select status, out_of_order_reason, metadata->'qr'->>'disabled'
--    --   from public.tables where id = '<table>';   -> out_of_order, Wobbly leg, true
--    -- update public.tables set status = 'available' where id = '<table>';
--    -- select status, out_of_order_reason from public.tables where id = '<table>';
--    --   -> available, null   (the QR stays disabled on purpose)
--
-- ── Reconciliation, only if section 6 aborted ───────────────────────────────
-- Run this by hand, read the rows, and decide. Nothing here runs by itself.
--
-- a. See the surplus tabs, oldest first per table:
--    select coalesce(o.metadata->>'table_id', o.metadata->>'tableId') as table_id,
--           o.id, o.order_number, o.status, o.total_price, o.created_at,
--           jsonb_array_length(o.items) as lines
--      from public.orders o
--     where o.order_type = 'in_store'
--       and coalesce(o.metadata->>'table_id', o.metadata->>'tableId') in (
--             select coalesce(metadata->>'table_id', metadata->>'tableId')
--               from public.orders
--              where order_type = 'in_store'
--                and coalesce(metadata->>'table_id', metadata->>'tableId') is not null
--                and lower(btrim(coalesce(status,''))) not in ('completed','cancelled','delivered')
--              group by 1 having count(*) > 1)
--       and lower(btrim(coalesce(o.status,''))) not in ('completed','cancelled','delivered')
--     order by table_id, o.created_at;
--
-- b. For each table, KEEP the oldest open tab and settle the others at the
--    counter, one at a time, through the app's own path
--    (`marketplace_set_order_status` / `pos_set_order_status`) so the status
--    ladder and the notifications stay correct:
--    -- select public.pos_set_order_status('<surplus order id>', 'completed');
--
-- c. Only if a surplus tab must be merged rather than settled, do it with the
--    money in front of you: read both tabs' `items`, agree the combined total
--    with the counter, and record the decision. There is no automatic merge,
--    on purpose: two tabs on one table means two groups of people were served
--    and the database cannot know whose bill is whose.
--
-- d. Re-run this file. It is one transaction, so nothing from it is half
--    applied.
