-- ============================================================
-- CAFE ROUNDS: a round is the thing that is sent to the bar
-- ============================================================
-- Cafe suite Phase 0, file 1 of 4. APPLY ORDER:
--   1. 20260920_cafe_rounds.sql                  <- this file
--   2. 20260920_cafe_item_options.sql
--   3. 20260920_pos_submit_order_rounds.sql      (needs 1 and 2)
--   4. 20260920_cafe_shop_and_table_settings.sql (best after 3)
--
-- APPLY AFTER 20260915_pos_submit_order.sql (applied 2026-09-20). This file
-- touches no existing table, no existing policy and no existing function. It
-- only adds two tables, one IMMUTABLE validator and one read helper.
--
-- ── While this file is unapplied ────────────────────────────────────────────
--
-- Nothing changes. `pos_submit_order` keeps merging every round into one
-- `orders` row exactly as it does today, and the cafe suite cannot be built:
-- every surface in docs/design/CAFE_SUITE_SPEC.txt hangs off a round
--   * #table-detail groups the open tab BY ROUND with a timestamp per round
--   * #wall shows one ticket per round and clears it on a human tap
--   * #slip prints the round number and the round's own lines
--   * the late rule (SPEC 4) is now - round.sentAt >= lateMinutes
--   * #trade's order-to-table median is servedAt - sentAt per round
-- None of those can be derived from `orders.created_at`, which is stamped once
-- per tab.
--
-- ── Why two new tables and not `order_items.round_id` ───────────────────────
--
-- The obvious cheaper shape is a `round_id` column on `order_items`. It is
-- rejected for four reasons, in order of weight:
--
-- 1. `order_items` is the TAB's bill, and it is another team's read path.
--    `AnalyticsRepository.getStoreAnalytics` (pos) and commerce's order
--    screens read it, and `20260915_pos_submit_order.sql` gave it the unique
--    key (order_id, product_id, line_key) precisely so the tab shows ONE line
--    per drink however many rounds it was ordered over. Hanging rounds off it
--    means either breaking that uniqueness (the same drink in round 1 and
--    round 3 collides) or stopping the merge. Both are behaviour changes on
--    the money path, in a table this team does not own the readers of.
--
-- 2. A round line must carry its OPTIONS, each with its own price-on-top
--    frozen at send (SPEC 6.1: `Option {kind, name, priceOnTop}`,
--    `tab total = SUM (unitPrice + SUM priceOnTop) x qty`). `order_items` has
--    only `metadata JSONB` with no structure and no CHECK; adding a validated
--    column to the table checkout writes through is a risk with no upside.
--
-- 3. A round has its own lifecycle: sent, served, cancelled. A cancelled
--    round's lines must stay readable (the slip was printed) while leaving the
--    tab total. `order_items` has no room for a per-row lifecycle, and giving
--    it one would make every existing SUM over it wrong.
--
-- 4. Additive is reversible. Two new tables with no writer but a SECURITY
--    DEFINER function cannot change a single existing query's answer, so this
--    file is safe to apply before the client that reads it exists, and safe to
--    leave applied if the cafe work is paused.
--
-- The cost of the choice is a third representation of the same money, and it
-- is named here so it is never a surprise:
--
--   orders.total_price   the tab total          (money truth, unchanged)
--   orders.items         merged lines, JSONB    (what the current till reads)
--   order_items          merged lines, rows     (what analytics reads)
--   cafe_round_lines     per-round lines, rows  (what the cafe suite reads)
--
-- THE INVARIANT, also written into the table comment so it outlives this file:
--   for an `orders` row OPENED under `pos_submit_order` v2,
--     round(orders.total_price::numeric, 2)
--       = round(SUM(cafe_round_lines.subtotal) over non-cancelled rounds, 2)
--       = round(SUM(order_items.subtotal), 2)
--   All four are written in ONE transaction by `pos_submit_order` (file 3).
--   File 3 ships a read-only query that lists every row where they disagree.
--   A tab that was ALREADY OPEN when file 3 was applied is outside it: it
--   holds lines no round accounts for, and file 3 marks its first round
--   `metadata.tab_round_based = false` so the query skips it rather than
--   report a fault. Those tabs age out as they are closed.
--
-- ── Shapes (SPEC 6.1) ───────────────────────────────────────────────────────
--
--   Round { id, number, sentAt, source: 'till'|'qr', lines: Line[], note?,
--           servedAt?, cancelledAt? }
--   Line  { itemId, name, qty, unitPrice, options: Option[] }  // frozen at send
--   Option{ kind: 'size'|'milk'|'addon', name, priceOnTop }
--
-- Mapped here:
--   Round.number  -> cafe_rounds.round_number, 1-based per tab, UNIQUE per tab
--   Round.sentAt  -> cafe_rounds.sent_at, stamped by the server, never by a client
--   Round.source  -> cafe_rounds.source, 'till' | 'qr'
--   Line.unitPrice-> cafe_round_lines.unit_price, the product's price AT SEND
--   Line.options  -> cafe_round_lines.options, a frozen snapshot (not a FK, so
--                    renaming or repricing an option later cannot rewrite a
--                    printed slip), plus options_total = SUM price_on_top
--   subtotal      -> GENERATED ALWAYS AS ((unit_price + options_total) * quantity)
--                    so SPEC 6.1's formula cannot drift from the stored number.
--
-- `orders` stays the TAB. Nothing about it changes: same columns, same policy,
-- same `orders.items`, same `total_price` (goods only), same status ladder.
-- Tab fields the spec names that need no schema change, because
-- `orders.metadata` is already JSONB and already written by the pos client:
--   Tab.openedAt   = orders.created_at
--   Tab.closedAt   = orders.updated_at when status is completed
--   Tab.covers     = orders.metadata.covers        (integer, pos writes it)
--   Tab.guestName  = orders.metadata.customer_name (already written)
--   Tab.serverName = orders.metadata.server_name   (pos writes it)
--
-- ── Access ──────────────────────────────────────────────────────────────────
--
-- Closed by default. SELECT only, for `authenticated`:
--   * you can read a round if you can read its tab. The EXISTS subquery runs
--     with the CALLER's rights, so `orders_user_access` (shopper of the order
--     OR the store owner) decides, and this file adds no new disclosure.
--   * plus the sender's own leg: a QR guest whose round merged into a tab the
--     till opened is not that tab's `user_id`, so without this leg they could
--     not see the round they just sent. `submitted_by = auth.uid()::text`
--     gives them their own round and nothing else.
-- No INSERT, UPDATE or DELETE policy at all, and the table privileges are
-- revoked and re-granted as SELECT only, so the ONLY writer is a SECURITY
-- DEFINER function owned by postgres (file 3). anon gets nothing: a QR guest
-- is always a signed-in Supabase user (20260915 header).
--
-- Idempotent: CREATE ... IF NOT EXISTS / OR REPLACE, guarded constraints,
-- guarded publication membership, DROP POLICY IF EXISTS before CREATE POLICY.
-- ============================================================

BEGIN;

-- ── 1. Opening guard: the columns this file builds on ───────────────────────

DO $$
DECLARE
  v_missing TEXT;
BEGIN
  SELECT string_agg(r.tbl || '.' || r.col, ', ' ORDER BY r.tbl, r.col)
    INTO v_missing
  FROM (
    VALUES
      ('orders', 'id'), ('orders', 'user_id'), ('orders', 'store_id'),
      ('orders', 'status'), ('orders', 'total_price'), ('orders', 'items'),
      ('orders', 'metadata'), ('orders', 'created_at'),
      ('stores', 'id'), ('stores', 'owner_id'),
      ('tables', 'id'), ('tables', 'store_id'),
      ('order_items', 'order_id'), ('order_items', 'subtotal'),
      ('order_items', 'line_key')
  ) AS r(tbl, col)
  WHERE NOT EXISTS (
    SELECT 1
    FROM information_schema.columns c
    WHERE c.table_schema = 'public'
      AND c.table_name = r.tbl
      AND c.column_name = r.col
  );

  IF v_missing IS NOT NULL THEN
    RAISE EXCEPTION 'cafe_rounds aborted: missing column(s): %', v_missing
      USING HINT = 'order_items.line_key comes from 20260915_pos_submit_order.sql; apply it first. Nothing was changed.';
  END IF;
END $$;

-- ── 2. Opening guard: the names are free, or already ours ───────────────────

DO $$
DECLARE
  v_kind "char";
  v_name TEXT;
BEGIN
  FOREACH v_name IN ARRAY ARRAY['cafe_rounds', 'cafe_round_lines'] LOOP
    SELECT c.relkind
      INTO v_kind
    FROM pg_class c
    JOIN pg_namespace n ON n.oid = c.relnamespace
    WHERE n.nspname = 'public' AND c.relname = v_name;

    IF v_kind IS NOT NULL AND v_kind <> 'r' THEN
      RAISE EXCEPTION 'cafe_rounds aborted: public.% already exists and is not an ordinary table. Nothing was changed.', v_name;
    END IF;
  END LOOP;
END $$;

-- ── 3. The option snapshot validator ────────────────────────────────────────
-- Pure and IMMUTABLE so it can back a CHECK. Never raises: any shape it does
-- not recognise returns false. EXECUTE stays with PUBLIC (the default),
-- because a CHECK runs its function as the writing user.
--
-- Valid value: a JSON array of 0 to 12 objects, each with exactly the keys
-- kind, name, price_on_top:
--   kind         one of 'size', 'milk', 'addon'   (SPEC 6: "Nothing else fits
--                an order line")
--   name         a non-empty string, at most 60 characters
--   price_on_top a number, >= 0 and <= 100000
-- Duplicate (kind, name) pairs are refused: a line cannot carry the same
-- option twice.

CREATE OR REPLACE FUNCTION public.cafe_line_options_are_valid(p_options JSONB)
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
  v_price NUMERIC;
  v_seen  TEXT[] := ARRAY[]::TEXT[];
  v_pair  TEXT;
BEGIN
  IF p_options IS NULL THEN
    RETURN TRUE;
  END IF;

  IF jsonb_typeof(p_options) <> 'array' THEN
    RETURN FALSE;
  END IF;

  v_count := jsonb_array_length(p_options);
  IF v_count > 12 THEN
    RETURN FALSE;
  END IF;

  FOR v_i IN 0 .. v_count - 1 LOOP
    v_entry := p_options -> v_i;

    IF jsonb_typeof(v_entry) <> 'object' THEN
      RETURN FALSE;
    END IF;

    IF (SELECT count(*) FROM jsonb_object_keys(v_entry)) <> 3 THEN
      RETURN FALSE;
    END IF;

    IF NOT (v_entry ? 'kind' AND v_entry ? 'name' AND v_entry ? 'price_on_top') THEN
      RETURN FALSE;
    END IF;

    IF jsonb_typeof(v_entry -> 'kind') <> 'string'
       OR (v_entry ->> 'kind') NOT IN ('size', 'milk', 'addon') THEN
      RETURN FALSE;
    END IF;

    IF jsonb_typeof(v_entry -> 'name') <> 'string' THEN
      RETURN FALSE;
    END IF;
    v_name := v_entry ->> 'name';
    IF btrim(v_name) = '' OR length(v_name) > 60 THEN
      RETURN FALSE;
    END IF;

    IF jsonb_typeof(v_entry -> 'price_on_top') <> 'number' THEN
      RETURN FALSE;
    END IF;
    v_price := (v_entry ->> 'price_on_top')::NUMERIC;
    IF v_price < 0 OR v_price > 100000 THEN
      RETURN FALSE;
    END IF;

    v_pair := (v_entry ->> 'kind') || '|' || lower(btrim(v_name));
    IF v_pair = ANY (v_seen) THEN
      RETURN FALSE;
    END IF;
    v_seen := array_append(v_seen, v_pair);
  END LOOP;

  RETURN TRUE;
EXCEPTION WHEN OTHERS THEN
  RETURN FALSE;
END;
$$;

COMMENT ON FUNCTION public.cafe_line_options_are_valid(JSONB) IS
  'Validates cafe_round_lines.options: an array of at most 12 {kind,name,price_on_top} objects, kind in size|milk|addon, name 1-60 chars, price_on_top a number 0..100000, no repeated (kind,name). Schema and meaning: supabase/migrations/20260920_cafe_rounds.sql header.';

DO $$
BEGIN
  EXECUTE 'ALTER FUNCTION public.cafe_line_options_are_valid(JSONB) OWNER TO postgres';
EXCEPTION WHEN insufficient_privilege OR undefined_object THEN
  RAISE NOTICE 'Could not set owner on cafe_line_options_are_valid; verify manually.';
END $$;

-- ── 4. cafe_rounds ──────────────────────────────────────────────────────────

CREATE TABLE IF NOT EXISTS public.cafe_rounds (
  id            UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  -- The TAB. ON DELETE CASCADE: a deleted tab has no rounds.
  order_id      UUID NOT NULL REFERENCES public.orders(id) ON DELETE CASCADE,
  store_id      UUID NOT NULL REFERENCES public.stores(id) ON DELETE CASCADE,
  -- Nullable on purpose: "Move tab" rewrites this, and a deleted table must
  -- not delete the money that was taken on it.
  table_id      UUID REFERENCES public.tables(id) ON DELETE SET NULL,
  round_number  INTEGER NOT NULL DEFAULT 1,
  source        TEXT NOT NULL DEFAULT 'till',
  -- auth.uid() of whoever sent it, as TEXT to match orders.user_id.
  submitted_by  TEXT,
  sent_at       TIMESTAMPTZ NOT NULL DEFAULT now(),
  served_at     TIMESTAMPTZ,
  cancelled_at  TIMESTAMPTZ,
  -- The kitchen note, boxed on the slip (SPEC 5E).
  note          TEXT,
  -- Frozen sum of THIS round's lines. Not the tab total.
  total_price   DOUBLE PRECISION NOT NULL DEFAULT 0.0,
  metadata      JSONB NOT NULL DEFAULT '{}',
  created_at    TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at    TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Constraints added separately and guarded, so re-running the file on a table
-- that already exists still ends with all of them present.
DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint
                 WHERE conrelid = 'public.cafe_rounds'::regclass
                   AND conname = 'cafe_rounds_number_positive') THEN
    ALTER TABLE public.cafe_rounds
      ADD CONSTRAINT cafe_rounds_number_positive CHECK (round_number >= 1);
  END IF;

  IF NOT EXISTS (SELECT 1 FROM pg_constraint
                 WHERE conrelid = 'public.cafe_rounds'::regclass
                   AND conname = 'cafe_rounds_source_known') THEN
    ALTER TABLE public.cafe_rounds
      ADD CONSTRAINT cafe_rounds_source_known CHECK (source IN ('till', 'qr'));
  END IF;

  -- A round is served or cancelled, never both (SPEC 7).
  IF NOT EXISTS (SELECT 1 FROM pg_constraint
                 WHERE conrelid = 'public.cafe_rounds'::regclass
                   AND conname = 'cafe_rounds_one_outcome') THEN
    ALTER TABLE public.cafe_rounds
      ADD CONSTRAINT cafe_rounds_one_outcome
      CHECK (served_at IS NULL OR cancelled_at IS NULL);
  END IF;

  IF NOT EXISTS (SELECT 1 FROM pg_constraint
                 WHERE conrelid = 'public.cafe_rounds'::regclass
                   AND conname = 'cafe_rounds_note_length') THEN
    ALTER TABLE public.cafe_rounds
      ADD CONSTRAINT cafe_rounds_note_length
      CHECK (note IS NULL OR length(note) <= 500);
  END IF;

  IF NOT EXISTS (SELECT 1 FROM pg_constraint
                 WHERE conrelid = 'public.cafe_rounds'::regclass
                   AND conname = 'cafe_rounds_total_not_negative') THEN
    ALTER TABLE public.cafe_rounds
      ADD CONSTRAINT cafe_rounds_total_not_negative CHECK (total_price >= 0);
  END IF;
END $$;

-- One round number per tab. Also the backstop for the advisory lock file 3
-- takes before it computes MAX(round_number) + 1.
CREATE UNIQUE INDEX IF NOT EXISTS idx_cafe_rounds_order_number
  ON public.cafe_rounds (order_id, round_number);

-- The wall (#wall): everything still on the bar for one store, oldest first.
CREATE INDEX IF NOT EXISTS idx_cafe_rounds_store_open
  ON public.cafe_rounds (store_id, sent_at)
  WHERE served_at IS NULL AND cancelled_at IS NULL;

-- The floor plan and the table detail.
CREATE INDEX IF NOT EXISTS idx_cafe_rounds_table_sent
  ON public.cafe_rounds (table_id, sent_at DESC);

-- #guest-status: the guest's own rounds.
CREATE INDEX IF NOT EXISTS idx_cafe_rounds_submitted_by
  ON public.cafe_rounds (submitted_by, sent_at DESC);

COMMENT ON TABLE public.cafe_rounds IS
  'One row per round sent to the bar on a cafe tab (orders row). INVARIANT, held by pos_submit_order in one transaction: for a tab OPENED under pos_submit_order v2, round(orders.total_price::numeric,2) = round(sum of non-cancelled cafe_round_lines.subtotal,2) = round(sum of order_items.subtotal,2). A tab that was already open when v2 was applied carries lines no round accounts for; its first v2 round is marked metadata.tab_round_based = false and it is outside the invariant. Written ONLY by SECURITY DEFINER functions owned by postgres (pos_submit_order, pos_set_round_state); there is no INSERT/UPDATE/DELETE policy. Late is derived, never stored: now() - sent_at >= stores.late_minutes.';

COMMENT ON COLUMN public.cafe_rounds.source IS
  'till = sent from the counter (no QR token). qr = the caller proved the table''s QR token. Shown on the tab, the wall and the slip (SPEC 6).';
COMMENT ON COLUMN public.cafe_rounds.sent_at IS
  'When the round went to the bar. The late clock starts here (SPEC 4). Server-stamped; no client can set it.';
COMMENT ON COLUMN public.cafe_rounds.served_at IS
  'Stamped by a human tap (SPEC 7, "Mark served"). Nothing self-clears on a timer. served_at - sent_at is the only defensible source for #trade''s order-to-table median.';
COMMENT ON COLUMN public.cafe_rounds.total_price IS
  'Frozen sum of THIS round''s lines, goods only, options included. Not the tab total: that stays orders.total_price.';

-- ── 5. cafe_round_lines ─────────────────────────────────────────────────────

CREATE TABLE IF NOT EXISTS public.cafe_round_lines (
  id            UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  round_id      UUID NOT NULL REFERENCES public.cafe_rounds(id) ON DELETE CASCADE,
  -- Denormalised so a tab total needs no join through cafe_rounds.
  order_id      UUID NOT NULL REFERENCES public.orders(id) ON DELETE CASCADE,
  store_id      UUID NOT NULL REFERENCES public.stores(id) ON DELETE CASCADE,
  -- Nullable and NOT a foreign key: a delisted product must not take a
  -- printed slip's line with it. product_name is the frozen name.
  product_id    UUID,
  product_name  TEXT NOT NULL DEFAULT '',
  photo_url     TEXT,
  line_no       INTEGER NOT NULL DEFAULT 1,
  -- product | customisation signature | effective unit price to 2 dp. Same
  -- shape as order_items.line_key (20260915), so the two agree line for line.
  line_key      TEXT NOT NULL DEFAULT '',
  quantity      INTEGER NOT NULL DEFAULT 1,
  -- The PRODUCT price at send. Never re-read from products afterwards.
  unit_price    DOUBLE PRECISION NOT NULL DEFAULT 0.0,
  -- SUM of this line's options.price_on_top, frozen at send.
  options_total DOUBLE PRECISION NOT NULL DEFAULT 0.0,
  options       JSONB NOT NULL DEFAULT '[]',
  -- SPEC 6.1's formula, in the schema, so it cannot drift.
  subtotal      DOUBLE PRECISION
                GENERATED ALWAYS AS ((unit_price + options_total) * quantity) STORED,
  metadata      JSONB NOT NULL DEFAULT '{}',
  created_at    TIMESTAMPTZ NOT NULL DEFAULT now()
);

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint
                 WHERE conrelid = 'public.cafe_round_lines'::regclass
                   AND conname = 'cafe_round_lines_quantity_positive') THEN
    ALTER TABLE public.cafe_round_lines
      ADD CONSTRAINT cafe_round_lines_quantity_positive CHECK (quantity > 0);
  END IF;

  IF NOT EXISTS (SELECT 1 FROM pg_constraint
                 WHERE conrelid = 'public.cafe_round_lines'::regclass
                   AND conname = 'cafe_round_lines_line_no_positive') THEN
    ALTER TABLE public.cafe_round_lines
      ADD CONSTRAINT cafe_round_lines_line_no_positive CHECK (line_no >= 1);
  END IF;

  IF NOT EXISTS (SELECT 1 FROM pg_constraint
                 WHERE conrelid = 'public.cafe_round_lines'::regclass
                   AND conname = 'cafe_round_lines_prices_not_negative') THEN
    ALTER TABLE public.cafe_round_lines
      ADD CONSTRAINT cafe_round_lines_prices_not_negative
      CHECK (unit_price >= 0 AND options_total >= 0);
  END IF;

  IF NOT EXISTS (SELECT 1 FROM pg_constraint
                 WHERE conrelid = 'public.cafe_round_lines'::regclass
                   AND conname = 'cafe_round_lines_options_valid') THEN
    ALTER TABLE public.cafe_round_lines
      ADD CONSTRAINT cafe_round_lines_options_valid
      CHECK (public.cafe_line_options_are_valid(options));
  END IF;
END $$;

-- The same drink with the same options at the same price, punched twice in ONE
-- round, is one line of two. Across rounds it is two lines: that is the point.
CREATE UNIQUE INDEX IF NOT EXISTS idx_cafe_round_lines_round_key
  ON public.cafe_round_lines (round_id, line_key);

CREATE INDEX IF NOT EXISTS idx_cafe_round_lines_round
  ON public.cafe_round_lines (round_id, line_no);

CREATE INDEX IF NOT EXISTS idx_cafe_round_lines_order
  ON public.cafe_round_lines (order_id);

COMMENT ON TABLE public.cafe_round_lines IS
  'One row per line on a round, with its price frozen at send (SPEC 6.1: "Prices are frozen on the round at send time - reprinting a slip or re-reading an old tab must never pick up a menu price that changed since"). subtotal is GENERATED as (unit_price + options_total) * quantity. Written ONLY by SECURITY DEFINER functions owned by postgres; no write policy exists.';

COMMENT ON COLUMN public.cafe_round_lines.options IS
  'Frozen snapshot of the chosen options: [{"kind":"size","name":"Large","price_on_top":10}]. Deliberately NOT a foreign key to product_options: renaming or repricing an option later must not rewrite a slip that was already printed.';

-- ── 6. updated_at ───────────────────────────────────────────────────────────
-- Reuses the trigger function every other table here uses
-- (20260318_marketplace_reliability.sql:168). Guarded: if it is missing the
-- column simply keeps its default.

DO $$
BEGIN
  IF EXISTS (
    SELECT 1 FROM pg_proc p
    JOIN pg_namespace n ON n.oid = p.pronamespace
    WHERE n.nspname = 'public' AND p.proname = 'set_row_updated_at'
  ) THEN
    DROP TRIGGER IF EXISTS set_cafe_rounds_updated_at ON public.cafe_rounds;
    CREATE TRIGGER set_cafe_rounds_updated_at
      BEFORE UPDATE ON public.cafe_rounds
      FOR EACH ROW
      EXECUTE PROCEDURE public.set_row_updated_at();
  ELSE
    RAISE NOTICE 'public.set_row_updated_at() is missing; cafe_rounds.updated_at will keep its insert value.';
  END IF;
END $$;

-- ── 7. Access rules: closed, SELECT only ────────────────────────────────────

ALTER TABLE public.cafe_rounds ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.cafe_round_lines ENABLE ROW LEVEL SECURITY;

-- Supabase's default privileges grant anon and authenticated everything on a
-- new relation in `public`. Take it all back first, then grant SELECT.
REVOKE ALL ON public.cafe_rounds FROM PUBLIC;
REVOKE ALL ON public.cafe_rounds FROM anon, authenticated;
GRANT SELECT ON public.cafe_rounds TO authenticated;

REVOKE ALL ON public.cafe_round_lines FROM PUBLIC;
REVOKE ALL ON public.cafe_round_lines FROM anon, authenticated;
GRANT SELECT ON public.cafe_round_lines TO authenticated;

-- "You can read a round if you can read its tab." The subquery runs with the
-- caller's rights, so `orders_user_access` (init:523-526) decides and this
-- policy discloses nothing that PostgREST would not already show on
-- /orders. The second leg is the QR guest whose round joined a tab that the
-- till opened: they are not the tab's user_id, so only this leg lets
-- #guest-status show the round they just sent.
DROP POLICY IF EXISTS "cafe_rounds_select_tab_or_sender" ON public.cafe_rounds;
CREATE POLICY "cafe_rounds_select_tab_or_sender"
  ON public.cafe_rounds
  FOR SELECT
  TO authenticated
  USING (
    submitted_by = auth.uid()::text
    OR EXISTS (
      SELECT 1 FROM public.orders o WHERE o.id = cafe_rounds.order_id
    )
  );

DROP POLICY IF EXISTS "cafe_round_lines_select_round" ON public.cafe_round_lines;
CREATE POLICY "cafe_round_lines_select_round"
  ON public.cafe_round_lines
  FOR SELECT
  TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM public.cafe_rounds r WHERE r.id = cafe_round_lines.round_id
    )
  );

-- No INSERT, UPDATE or DELETE policy, on purpose. Every write goes through a
-- SECURITY DEFINER function owned by postgres.

-- ── 8. Realtime ─────────────────────────────────────────────────────────────
-- The wall display and the floor plan must see a round the moment it is sent.
-- Guarded: ALTER PUBLICATION raises duplicate_object on a second run.

DO $$
BEGIN
  BEGIN
    ALTER PUBLICATION supabase_realtime ADD TABLE public.cafe_rounds;
  EXCEPTION
    WHEN duplicate_object THEN NULL;
    WHEN undefined_object THEN
      RAISE NOTICE 'Publication supabase_realtime is missing; cafe_rounds will not stream.';
  END;

  BEGIN
    ALTER PUBLICATION supabase_realtime ADD TABLE public.cafe_round_lines;
  EXCEPTION
    WHEN duplicate_object THEN NULL;
    WHEN undefined_object THEN
      RAISE NOTICE 'Publication supabase_realtime is missing; cafe_round_lines will not stream.';
  END;
END $$;

-- ── 9. Read helper: the tab total, from the rounds ──────────────────────────
-- SPEC 6.1: tab total = SUM lines (unitPrice + SUM options.priceOnTop) x qty,
-- over rounds that were not cancelled. SECURITY INVOKER on purpose: the
-- caller's RLS decides which rounds they may count.

CREATE OR REPLACE FUNCTION public.cafe_tab_total(p_order_id UUID)
RETURNS DOUBLE PRECISION
LANGUAGE sql
STABLE
SECURITY INVOKER
SET search_path = public, pg_temp
AS $$
  SELECT COALESCE(SUM(l.subtotal), 0)::DOUBLE PRECISION
  FROM public.cafe_round_lines l
  JOIN public.cafe_rounds r ON r.id = l.round_id
  WHERE l.order_id = p_order_id
    AND r.cancelled_at IS NULL;
$$;

COMMENT ON FUNCTION public.cafe_tab_total(UUID) IS
  'SPEC 6.1 tab total, computed from the rounds the CALLER can see: sum of (unit_price + options_total) * quantity over non-cancelled round lines. SECURITY INVOKER, so a QR guest who can see only their own round gets THEIR subtotal, not the table''s. For the till total use orders.total_price. It equals orders.total_price to 2 dp only for the store owner, and only on a tab opened under pos_submit_order v2.';

DO $$
BEGIN
  EXECUTE 'ALTER FUNCTION public.cafe_tab_total(UUID) OWNER TO postgres';
EXCEPTION WHEN insufficient_privilege OR undefined_object THEN
  RAISE NOTICE 'Could not set owner on cafe_tab_total; verify manually.';
END $$;

REVOKE ALL ON FUNCTION public.cafe_tab_total(UUID) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.cafe_tab_total(UUID) FROM anon;
GRANT EXECUTE ON FUNCTION public.cafe_tab_total(UUID) TO authenticated;

-- ── 10. Closing assertion ───────────────────────────────────────────────────

DO $$
DECLARE
  v_write_policies TEXT;
BEGIN
  SELECT string_agg(p.tablename || '.' || p.policyname || ' (' || p.cmd || ')', ', ')
    INTO v_write_policies
  FROM pg_policies p
  WHERE p.schemaname = 'public'
    AND p.tablename IN ('cafe_rounds', 'cafe_round_lines')
    AND p.cmd <> 'SELECT';

  IF v_write_policies IS NOT NULL THEN
    RAISE EXCEPTION 'cafe_rounds aborted: a write policy exists on the round tables (%), so a client could forge a round. Nothing was changed.', v_write_policies;
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_class c
    JOIN pg_namespace n ON n.oid = c.relnamespace
    WHERE n.nspname = 'public' AND c.relname = 'cafe_rounds' AND c.relrowsecurity
  ) OR NOT EXISTS (
    SELECT 1 FROM pg_class c
    JOIN pg_namespace n ON n.oid = c.relnamespace
    WHERE n.nspname = 'public' AND c.relname = 'cafe_round_lines' AND c.relrowsecurity
  ) THEN
    RAISE EXCEPTION 'cafe_rounds aborted: row level security is not enabled on both round tables. Nothing was changed.';
  END IF;
END $$;

COMMIT;

NOTIFY pgrst, 'reload schema';

-- ── Read-only checks, after applying ────────────────────────────────────────
-- 1. The two tables exist, with RLS on and SELECT-only policies:
--    select c.relname, c.relrowsecurity,
--           (select string_agg(p.policyname || ':' || p.cmd, ', ')
--              from pg_policies p
--             where p.schemaname = 'public' and p.tablename = c.relname) as policies
--      from pg_class c join pg_namespace n on n.oid = c.relnamespace
--     where n.nspname = 'public' and c.relname in ('cafe_rounds','cafe_round_lines');
--    -> two rows, relrowsecurity = true, one SELECT policy each.
--
-- 2. Nobody but postgres may write them:
--    select table_name, grantee, privilege_type
--      from information_schema.role_table_grants
--     where table_schema = 'public'
--       and table_name in ('cafe_rounds','cafe_round_lines')
--       and grantee in ('anon','authenticated','PUBLIC')
--     order by 1, 2, 3;
--    -> only SELECT, only for authenticated.
--
-- 3. The generated column computes SPEC 6.1's formula:
--    select column_name, is_generated, generation_expression
--      from information_schema.columns
--     where table_schema = 'public' and table_name = 'cafe_round_lines'
--       and column_name = 'subtotal';
--    -> ALWAYS, ((unit_price + options_total) * (quantity)::double precision)
--
-- 4. The validator says yes to a good snapshot and no to a bad one:
--    select public.cafe_line_options_are_valid(
--      '[{"kind":"size","name":"Large","price_on_top":10}]'::jsonb);        -- true
--    select public.cafe_line_options_are_valid(
--      '[{"kind":"temperature","name":"Hot","price_on_top":0}]'::jsonb);    -- false
--    select public.cafe_line_options_are_valid(
--      '[{"kind":"milk","name":"Oat","price_on_top":"5"}]'::jsonb);         -- false
--    select public.cafe_line_options_are_valid('[]'::jsonb);                -- true
--
-- 5. Realtime membership:
--    select tablename from pg_publication_tables
--     where pubname = 'supabase_realtime' and tablename like 'cafe_%';
--    -> cafe_rounds, cafe_round_lines
--
-- 6. Nothing was written yet (no writer exists until file 3):
--    select count(*) from public.cafe_rounds;   -- 0
