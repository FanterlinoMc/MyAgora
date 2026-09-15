-- ============================================================
-- STORES: structured weekly opening hours (feature 11)
-- ============================================================
-- CTO-approved 2026-09-15 (docs/engineering/STATUS.md §1.8, item 11). Adds
-- `stores.opening_hours JSONB` (nullable) and a CHECK that refuses malformed
-- values. The free-text `stores.working_hours` column is untouched and keeps
-- every current reader working.
--
-- Depends on none of migrations 1-8 in STATUS §1.2 and on nothing in the
-- 20260916 checkout file. It can be applied at any time; nothing reads or
-- writes the column until the merchant / discovery / storefront releases ship.
--
-- ── The value (version 1) ───────────────────────────────────────────────────
--
--   {
--     "v": 1,
--     "tz": "Africa/Cairo",
--     "days": {
--       "sat": [["09:00", "23:00"]],
--       "sun": [["09:00", "13:00"], ["17:00", "02:00"]],
--       "mon": [["00:00", "24:00"]],
--       "tue": [],
--       "wed": [["09:00", "23:00"]],
--       "thu": [["09:00", "23:00"]],
--       "fri": []
--     }
--   }
--
-- Rules the CHECK enforces (public.store_opening_hours_is_valid):
--   * a JSON object with exactly the keys v, tz, days
--   * v is the number 1
--   * tz is the string "Africa/Cairo". Version 1 is Cairo-only: an IMMUTABLE
--     check cannot consult pg_timezone_names, and every client computes
--     "Open now" in Cairo time. Other zones would be a version 2.
--   * days is an object with exactly the seven keys sat sun mon tue wed thu fri
--   * each day is an array of 0 to 6 ranges; [] means closed all that day
--   * each range is [open, close], two strings "HH:MM" (00:00-23:59); close may
--     also be "24:00" (end of day)
--   * open <> close
--   * close earlier than open = OVERNIGHT: the range runs past midnight and
--     ends at `close` on the next day. ["18:00", "02:00"] on sun is Sunday
--     18:00 to Monday 02:00. ["18:00", "00:00"] is the same as ["18:00", "24:00"].
--   * all day is ["00:00", "24:00"]
--   * within a day, ranges are sorted by open time and do not overlap: each
--     open is later than the previous open and not earlier than the previous
--     close; an overnight range may only be the LAST range of its day.
--     An overnight range spilling over the next day's first range is not
--     checked (clients treat it as open).
--
-- Meaning for readers:
--   opening_hours IS NULL   no structured hours: never claim open or closed;
--                           show working_hours as today
--   day = []                closed that day
--   open now (Cairo local weekday D, minute M since midnight):
--     some range of D with open <= M < close (close "24:00" = 1440), or
--     some OVERNIGHT range of D with M >= open, or
--     the last range of the previous day is OVERNIGHT and M < its close
--
-- ── Who can write it ────────────────────────────────────────────────────────
--
-- No policy or RPC change. Store edits are a direct PostgREST UPDATE
-- (StoreRepository.updateStore, lib/services/supabase/database/repositories/
-- store_repository.dart, which strips only id, rating, review_count,
-- ranking_score, created_at), allowed by `stores_update_owner`
-- (20260314_init_schema.sql:497-498: FOR UPDATE USING and WITH CHECK
-- auth.uid()::text = owner_id, no column list). Store creation is allowed by
-- `stores_insert_owner` (init:495-496). Reads: `stores_select_all` (init:493-494).
-- stores is already in the realtime publication, so streams carry the column.
--
-- A malformed value is refused with SQLSTATE 23514 (check_violation, constraint
-- stores_opening_hours_valid). On a database without this migration, a write
-- that names opening_hours gets PGRST204 (unknown column).
--
-- Idempotent: ADD COLUMN IF NOT EXISTS, CREATE OR REPLACE, guarded constraint.
-- NOTE: replacing the validator later does not re-check existing rows.
-- NOTE: the CHECK is added in the same transaction as the column, when every
-- row holds NULL (which the validator accepts), so its validation scan cannot
-- fail on existing stores.
-- NOTE for a version 2: the constraint depends on
-- store_opening_hours_is_valid(jsonb). Changing that function's signature or
-- dropping it needs `ALTER TABLE public.stores DROP CONSTRAINT
-- stores_opening_hours_valid` first; widening the accepted shapes with the same
-- signature is a CREATE OR REPLACE.
-- ============================================================

BEGIN;

-- ── 1. Opening guard ────────────────────────────────────────────────────────

DO $$
DECLARE
  v_missing TEXT;
  v_type TEXT;
BEGIN
  SELECT string_agg(r.col, ', ' ORDER BY r.col)
    INTO v_missing
  FROM (VALUES ('id'), ('owner_id'), ('working_hours')) AS r(col)
  WHERE NOT EXISTS (
    SELECT 1
    FROM information_schema.columns c
    WHERE c.table_schema = 'public'
      AND c.table_name = 'stores'
      AND c.column_name = r.col
  );

  IF v_missing IS NOT NULL THEN
    RAISE EXCEPTION 'store_opening_hours aborted: public.stores is missing column(s): %. Nothing was changed.', v_missing;
  END IF;

  SELECT c.data_type
    INTO v_type
  FROM information_schema.columns c
  WHERE c.table_schema = 'public'
    AND c.table_name = 'stores'
    AND c.column_name = 'opening_hours';

  IF v_type IS NOT NULL AND v_type <> 'jsonb' THEN
    RAISE EXCEPTION 'store_opening_hours aborted: public.stores.opening_hours already exists as %, not jsonb. Nothing was changed.', v_type;
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_policies p
    WHERE p.schemaname = 'public' AND p.tablename = 'stores'
      AND p.policyname = 'stores_update_owner' AND p.cmd = 'UPDATE'
  ) THEN
    RAISE EXCEPTION 'store_opening_hours aborted: policy stores_update_owner (UPDATE) is missing on public.stores, so owners could not save their hours. Nothing was changed.';
  END IF;
END $$;

-- ── 2. The validator ────────────────────────────────────────────────────────
-- Pure and IMMUTABLE, so it can back a CHECK. Never raises: any shape it does
-- not recognise returns false. EXECUTE stays with PUBLIC (the default),
-- because a CHECK runs its function as the writing user.

CREATE OR REPLACE FUNCTION public.store_opening_hours_is_valid(p_hours JSONB)
RETURNS BOOLEAN
LANGUAGE plpgsql
IMMUTABLE
SET search_path = pg_catalog, pg_temp
AS $$
DECLARE
  v_days JSONB;
  v_day_key TEXT;
  v_day JSONB;
  v_range JSONB;
  v_count INTEGER;
  v_i INTEGER;
  v_open_txt TEXT;
  v_close_txt TEXT;
  v_open INTEGER;
  v_close INTEGER;
  v_prev_open INTEGER;
  v_prev_close INTEGER;
  v_prev_overnight BOOLEAN;
BEGIN
  IF p_hours IS NULL THEN
    RETURN TRUE;
  END IF;

  IF jsonb_typeof(p_hours) <> 'object' THEN
    RETURN FALSE;
  END IF;

  -- Exactly v, tz, days.
  IF (SELECT count(*) FROM jsonb_object_keys(p_hours)) <> 3
     OR NOT (p_hours ? 'v' AND p_hours ? 'tz' AND p_hours ? 'days') THEN
    RETURN FALSE;
  END IF;

  IF p_hours->'v' <> '1'::jsonb THEN
    RETURN FALSE;
  END IF;

  IF p_hours->'tz' <> '"Africa/Cairo"'::jsonb THEN
    RETURN FALSE;
  END IF;

  v_days := p_hours->'days';
  IF jsonb_typeof(v_days) <> 'object' THEN
    RETURN FALSE;
  END IF;

  -- Exactly the seven weekday keys.
  IF (SELECT count(*) FROM jsonb_object_keys(v_days)) <> 7 THEN
    RETURN FALSE;
  END IF;

  FOREACH v_day_key IN ARRAY ARRAY['sat', 'sun', 'mon', 'tue', 'wed', 'thu', 'fri']
  LOOP
    IF NOT (v_days ? v_day_key) THEN
      RETURN FALSE;
    END IF;

    v_day := v_days->v_day_key;
    IF jsonb_typeof(v_day) <> 'array' THEN
      RETURN FALSE;
    END IF;

    v_count := jsonb_array_length(v_day);
    IF v_count > 6 THEN
      RETURN FALSE;
    END IF;

    v_prev_open := NULL;
    v_prev_close := NULL;
    v_prev_overnight := FALSE;

    FOR v_i IN 0 .. v_count - 1
    LOOP
      v_range := v_day->v_i;

      IF jsonb_typeof(v_range) <> 'array'
         OR jsonb_array_length(v_range) <> 2
         OR jsonb_typeof(v_range->0) <> 'string'
         OR jsonb_typeof(v_range->1) <> 'string' THEN
        RETURN FALSE;
      END IF;

      v_open_txt := v_range->>0;
      v_close_txt := v_range->>1;

      IF v_open_txt !~ '^([01][0-9]|2[0-3]):[0-5][0-9]$' THEN
        RETURN FALSE;
      END IF;
      IF v_close_txt !~ '^(([01][0-9]|2[0-3]):[0-5][0-9]|24:00)$' THEN
        RETURN FALSE;
      END IF;

      v_open := substr(v_open_txt, 1, 2)::INTEGER * 60 + substr(v_open_txt, 4, 2)::INTEGER;
      v_close := substr(v_close_txt, 1, 2)::INTEGER * 60 + substr(v_close_txt, 4, 2)::INTEGER;

      IF v_open = v_close THEN
        RETURN FALSE;
      END IF;

      -- Only the last range of a day may run past midnight.
      IF v_prev_overnight THEN
        RETURN FALSE;
      END IF;

      IF v_prev_open IS NOT NULL
         AND (v_open <= v_prev_open OR v_open < v_prev_close) THEN
        RETURN FALSE;
      END IF;

      v_prev_open := v_open;
      v_prev_close := v_close;
      v_prev_overnight := v_close < v_open;
    END LOOP;
  END LOOP;

  RETURN TRUE;
END;
$$;

COMMENT ON FUNCTION public.store_opening_hours_is_valid(JSONB) IS
  'Validates stores.opening_hours version 1. Schema and meaning: supabase/migrations/20260916_store_opening_hours.sql header.';

ALTER FUNCTION public.store_opening_hours_is_valid(JSONB) OWNER TO postgres;

-- ── 3. The column and its CHECK ─────────────────────────────────────────────

ALTER TABLE public.stores
  ADD COLUMN IF NOT EXISTS opening_hours JSONB;

COMMENT ON COLUMN public.stores.opening_hours IS
  'Structured weekly hours, version 1: {"v":1,"tz":"Africa/Cairo","days":{"sat":[["09:00","23:00"]],...all seven keys}}. [] = closed that day; close earlier than open = past midnight; "24:00" = end of day. NULL = no structured hours (never claim open). working_hours stays the free text.';

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conrelid = 'public.stores'::regclass
      AND conname = 'stores_opening_hours_valid'
  ) THEN
    ALTER TABLE public.stores
      ADD CONSTRAINT stores_opening_hours_valid
      CHECK (public.store_opening_hours_is_valid(opening_hours));
  END IF;
END $$;

COMMIT;

NOTIFY pgrst, 'reload schema';

-- ── Read-only checks, after applying ────────────────────────────────────────
-- 1. select data_type from information_schema.columns
--    where table_schema = 'public' and table_name = 'stores' and column_name = 'opening_hours';
--    -> jsonb
-- 2. select conname from pg_constraint
--    where conrelid = 'public.stores'::regclass and conname = 'stores_opening_hours_valid';
--    -> 1 row
-- 3. Validator on a good and a malformed value:
--    select public.store_opening_hours_is_valid(
--      '{"v":1,"tz":"Africa/Cairo","days":{"sat":[["09:00","23:00"]],"sun":[["09:00","13:00"],["17:00","02:00"]],"mon":[["00:00","24:00"]],"tue":[],"wed":[],"thu":[],"fri":[]}}'::jsonb);
--    -> true
--    select public.store_opening_hours_is_valid(
--      '{"v":1,"tz":"Africa/Cairo","days":{"sat":[["17:00","02:00"],["09:00","13:00"]],"sun":[],"mon":[],"tue":[],"wed":[],"thu":[],"fri":[]}}'::jsonb);
--    -> false (overnight range not last, and ranges not sorted)
--    select public.store_opening_hours_is_valid('{"v":1,"tz":"Africa/Cairo","days":{"sat":[]}}'::jsonb);
--    -> false (missing days)
-- 4. select count(*) from public.stores where opening_hours is not null;
--    -> 0 until the merchant release writes it
