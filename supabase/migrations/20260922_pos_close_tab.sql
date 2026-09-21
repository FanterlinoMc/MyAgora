-- ============================================================
-- 20260922_pos_close_tab.sql
-- ============================================================
-- Café suite: closing a tab is ONE server event with a close time and a
-- payment record. Ruling M-63 "One Cash Event, Two Lines" (the decision log
-- lives in the vault; this file encodes the sentence the brief carried): a tab
-- settles once, and its settlement may carry up to two payment lines.
--
-- NOT APPLIED. The CTO approves this file on its own.
--
-- ── Prerequisites (all applied today) ───────────────────────────────────────
--   20260920_cafe_rounds.sql              cafe_rounds, cafe_round_lines,
--                                         cafe_tab_total  (applied 2026-09-21)
--   20260918_order_status_server_only.sql orders_guard_status (applied 2026-09-20)
--   20260918_order_insert_pending.sql     orders_guard_insert_status (applied)
--   20260318_marketplace_reliability.sql  marketplace_idempotency_keys
-- Independent of café files 3, 4 and 5 (pos_submit_order v2, table settings,
-- trade read): it can go in before or after any of them.
--
-- ── What happens today (the gap this closes) ────────────────────────────────
-- CoffeeShopService.clearTable (lib/systems/servicescoffee_shop_service.dart)
-- calls pos_set_order_status(order, 'completed') on each open order of a
-- table, then writes tables.status = 'available' directly. There is no close
-- time (orders.updated_at stands in for it and moves on any later write), no
-- record of how the tab was paid, no discount, no change given.
--
-- ── What this file adds ─────────────────────────────────────────────────────
-- 1. Six columns on public.orders, all NULL for every existing row except
--    discount_total (0):
--      closed_at       timestamptz  when the tab closed (paid or cancelled)
--      paid_total      numeric      the amount SETTLED against the bill
--                                   = due - discount_total = Σ payments.amount
--      discount_total  numeric      NOT NULL DEFAULT 0
--      tendered_total  numeric      cash handed over; NULL when no cash line
--      change_given    numeric      tendered_total - cash line; 0 when no cash
--      payments        jsonb        [{method: cash|card|wallet, amount}], 0-2
--                                   lines, methods distinct, amounts > 0 with
--                                   at most 2 decimals; CHECK
--                                   cafe_payments_are_valid(payments)
--    Nothing is backfilled: a tab closed before this file has closed_at NULL,
--    and its close time is not invented from updated_at.
--
-- 2. Guard trigger orders_guard_settlement (BEFORE INSERT OR UPDATE, SECURITY
--    INVOKER): for anon/authenticated, an INSERT gets the six columns at their
--    empty values and an UPDATE keeps the stored ones. Coerce, never raise —
--    the pattern of guard_orders_status (20260918) and the 20260917 guards.
--    Only SECURITY DEFINER functions owned by postgres (pos_close_tab,
--    pos_cancel_tab) can write them.
--
--    Why a NEW trigger rather than extending guard_orders_status /
--    guard_orders_insert_status: those two bodies are applied and were
--    reviewed for one column (status); re-issuing them here would mean
--    copying live code into a second file that must stay byte-true to it.
--    The columns here do not overlap theirs, so trigger order is irrelevant,
--    and this guard can be dropped on its own.
--
--    ⚠ total_price and delivery_fee are STILL NOT GUARDED. There is no
--    existing money-column protection on orders to extend: trap 7 and Known
--    issue 6 in docs/engineering/teams/backend.md, and STATUS §2c(c), which
--    leaves guarding them a CTO decision not yet taken. This file does not
--    make that decision. The due amount below uses the round sum only when it
--    already AGREES with orders.total_price; when they disagree it settles at
--    orders.total_price, because the rounds under-cover a tab opened before
--    pos_submit_order v2 and the round sum would under-charge. (Forging
--    total_price lower gains the owner nothing p_discount does not already
--    allow, and only the owner can call this function.)
--
-- 3. public.pos_close_tab(p_order_id, p_payments, p_discount, p_tendered,
--    p_idempotency_key) -> jsonb envelope. Store owner only. See its header.
--
-- 4. public.pos_cancel_tab(p_order_id, p_reason) -> jsonb envelope. Store
--    owner only. Cancels an OPEN tab with a required reason.
--
-- 5. Private helper public.pos_release_table_after_tab (EXECUTE for no client
--    role), used by both: frees the tab's table only when no other open order
--    remains on it.
--
-- Neither function touches orders.total_price, orders.items, order_items,
-- cafe_rounds or cafe_round_lines, pos_submit_order or any checkout money
-- function.
--
-- ── How the due amount is decided (pos_close_tab) ───────────────────────────
--   order_total  = round(orders.total_price, 2)
--   rounds_total = round(cafe_tab_total(order), 2)   (only when the tab has a
--                  cafe_rounds row)
--   * rounds exist and rounds_total = order_total  -> due = rounds_total,
--                                                     due_source 'rounds'
--   * rounds exist and they disagree               -> due = order_total,
--                                                     due_source 'order_total',
--                                                     warning tab_predates_rounds
--   * no rounds                                    -> due = order_total,
--                                                     due_source 'order_total'
--   The disagreeing case is a tab that was already open when pos_submit_order
--   v2 was applied (its first round carries metadata.tab_round_based = false):
--   it holds lines no round accounts for, so settling at the round sum would
--   under-charge. This is the same arithmetic test pos_set_round_state uses,
--   derived, never read from a stored flag. It never settles at the lower of
--   the two silently: the warning and data.rounds_total / data.order_total
--   are both returned.
--
--   cafe_tab_total is SECURITY INVOKER and its own comment says it returns
--   only the rounds the CALLER can see. Called from inside this SECURITY
--   DEFINER function it runs as postgres, which bypasses RLS, so here it
--   returns the whole tab — which is what the till needs.
--
-- ── Payment rule (the client must implement the same one) ───────────────────
--   net      = due - discount              0 <= discount <= due, 2 dp
--   payments = 0..2 lines, methods distinct in {cash, card, wallet},
--              each amount > 0 with at most 2 decimals (a JSON number, or a
--              string like "12.50")
--   Σ payments.amount = net, EXACTLY (numeric, to the piastre)
--   net = 0  -> payments must be empty ([] or NULL)
--   net > 0  -> at least one line
--   tendered (p_tendered) is the CASH HANDED OVER, and only means something
--   when there is a cash line:
--     cash line present: tendered defaults to the cash line; it must be
--                        >= the cash line; change = tendered - cash line
--     no cash line:      p_tendered must be NULL or 0; tendered_total NULL,
--                        change_given 0
--   So "cash may exceed the bill" is expressed through p_tendered, never by a
--   cash line larger than its share: the lines always add up to the bill.
--
-- ── Table release (both functions) ──────────────────────────────────────────
--   Table id = COALESCE(metadata->>'table_id', metadata->>'tableId'), as
--   pos_set_order_status reads it, used only when it is a uuid.
--   Under the per-table advisory lock pos_submit_order v2 takes
--   ('cafe_tab:<store>:<table>'), so a round being sent and a tab being
--   closed on one table are serialised.
--   "Another open order" = same store, same table id, id <> this order,
--   lower(btrim(status)) NOT IN ('completed','cancelled','delivered') — the
--   predicate of idx_orders_one_open_tab_per_table, without its order_type
--   filter (any open order on the table keeps it occupied).
--     none open and tables.status in (NULL, '', 'occupied', 'available')
--        -> status 'available', metadata.active_order_id removed (what
--           clearTable/_updateTable write)
--     none open but status 'reserved' / 'out_of_order' / anything else
--        -> status kept (a reservation for the next party or an out-of-order
--           reason is not wiped), active_order_id removed if it named this tab,
--           warning table_status_kept
--     another order still open
--        -> status kept; active_order_id re-pointed to the newest open order
--           if it named this tab; warning table_still_occupied
--   The table_orders mirror row (id = order id) gets 'closed' / 'cancelled',
--   exactly as pos_set_order_status writes it.
--
-- ── While this file is unapplied ────────────────────────────────────────────
--   pos_close_tab / pos_cancel_tab answer PGRST202 (PostgREST) / 42883. The
--   client must fall back to today's path (pos_set_order_status 'completed' /
--   'cancelled' per order, then the direct tables write) and must NOT show a
--   payment, discount, change or close time it could not record.
--
-- One transaction; re-runnable (ADD COLUMN IF NOT EXISTS, guarded
-- constraints, CREATE OR REPLACE, DROP TRIGGER IF EXISTS, overload drop loop).
-- ============================================================

BEGIN;

-- ── 1. Opening checks ───────────────────────────────────────────────────────

DO $$
DECLARE
  v_missing TEXT;
  v_bad     TEXT;
BEGIN
  SELECT string_agg(req.t || '.' || req.c, ', ')
    INTO v_missing
  FROM (VALUES
    ('orders', 'id'), ('orders', 'store_id'), ('orders', 'status'),
    ('orders', 'order_number'), ('orders', 'order_type'), ('orders', 'metadata'),
    ('orders', 'total_price'), ('orders', 'updated_at'),
    ('stores', 'id'), ('stores', 'owner_id'),
    ('tables', 'id'), ('tables', 'store_id'), ('tables', 'status'),
    ('tables', 'metadata'), ('tables', 'updated_at'),
    ('table_orders', 'id'), ('table_orders', 'status'), ('table_orders', 'updated_at'),
    ('cafe_rounds', 'id'), ('cafe_rounds', 'order_id'), ('cafe_rounds', 'cancelled_at'),
    ('cafe_round_lines', 'order_id'), ('cafe_round_lines', 'round_id'),
    ('cafe_round_lines', 'subtotal'),
    ('marketplace_idempotency_keys', 'operation'),
    ('marketplace_idempotency_keys', 'idempotency_key'),
    ('marketplace_idempotency_keys', 'user_id'),
    ('marketplace_idempotency_keys', 'response')
  ) AS req (t, c)
  WHERE NOT EXISTS (
    SELECT 1 FROM information_schema.columns ic
    WHERE ic.table_schema = 'public'
      AND ic.table_name = req.t
      AND ic.column_name = req.c
  );
  IF v_missing IS NOT NULL THEN
    RAISE EXCEPTION 'pos_close_tab aborted: missing column(s): %. cafe_* columns come from 20260920_cafe_rounds.sql. Nothing was changed.', v_missing;
  END IF;

  IF to_regprocedure('public.cafe_tab_total(uuid)') IS NULL THEN
    RAISE EXCEPTION 'pos_close_tab aborted: public.cafe_tab_total(uuid) is missing (20260920_cafe_rounds.sql). Nothing was changed.';
  END IF;

  -- A column of ours that already exists with another type would make every
  -- write below fail at run time.
  SELECT string_agg(ic.column_name || ' is ' || ic.data_type, ', ')
    INTO v_bad
  FROM information_schema.columns ic
  JOIN (VALUES
    ('closed_at', 'timestamp with time zone'),
    ('paid_total', 'numeric'),
    ('discount_total', 'numeric'),
    ('tendered_total', 'numeric'),
    ('change_given', 'numeric'),
    ('payments', 'jsonb')
  ) AS want (c, t) ON want.c = ic.column_name
  WHERE ic.table_schema = 'public'
    AND ic.table_name = 'orders'
    AND ic.data_type <> want.t;
  IF v_bad IS NOT NULL THEN
    RAISE EXCEPTION 'pos_close_tab aborted: orders already has column(s) of another type: %. Nothing was changed.', v_bad;
  END IF;

  -- The status guard must be live: pos_close_tab relies on being the only
  -- way a tab reaches completed with a settlement.
  IF NOT EXISTS (
    SELECT 1 FROM pg_trigger t
    WHERE t.tgrelid = 'public.orders'::regclass
      AND t.tgname = 'orders_guard_status'
      AND NOT t.tgisinternal
  ) THEN
    RAISE NOTICE 'orders_guard_status is not present (20260918_order_status_server_only.sql). A client can still set a tab completed directly, without a settlement.';
  END IF;

  -- Other BEFORE ROW triggers on orders, for the record (this file's guard
  -- touches only its own six columns, so their order does not matter unless
  -- one of them reads those columns).
  SELECT string_agg(t.tgname, ', ' ORDER BY t.tgname)
    INTO v_bad
  FROM pg_trigger t
  WHERE t.tgrelid = 'public.orders'::regclass
    AND NOT t.tgisinternal
    AND (t.tgtype & 1) = 1          -- ROW
    AND (t.tgtype & 2) = 2          -- BEFORE
    AND t.tgname <> 'orders_guard_settlement';
  IF v_bad IS NOT NULL THEN
    RAISE NOTICE 'Other BEFORE ROW trigger(s) on orders: %. Check none reads closed_at / paid_total / discount_total / tendered_total / change_given / payments.', v_bad;
  END IF;
END $$;


-- ── 2. Validator and columns ────────────────────────────────────────────────

-- IMMUTABLE validator behind the CHECK. PUBLIC EXECUTE is kept on purpose:
-- a CHECK runs with the writer's rights (as cafe_line_options_are_valid).
CREATE OR REPLACE FUNCTION public.cafe_payments_are_valid(p_payments JSONB)
RETURNS BOOLEAN
LANGUAGE plpgsql
IMMUTABLE
SET search_path = public, pg_temp
AS $$
DECLARE
  v_line    JSONB;
  v_method  TEXT;
  v_amount  NUMERIC;
  v_seen    TEXT[] := ARRAY[]::TEXT[];
BEGIN
  IF p_payments IS NULL THEN
    RETURN TRUE;
  END IF;
  IF jsonb_typeof(p_payments) IS DISTINCT FROM 'array'
     OR jsonb_array_length(p_payments) > 2 THEN
    RETURN FALSE;
  END IF;

  FOR v_line IN SELECT value FROM jsonb_array_elements(p_payments) LOOP
    IF jsonb_typeof(v_line) IS DISTINCT FROM 'object' THEN
      RETURN FALSE;
    END IF;
    -- Exactly the two keys.
    IF (v_line - 'method' - 'amount') <> '{}'::jsonb THEN
      RETURN FALSE;
    END IF;
    v_method := v_line->>'method';
    IF v_method IS NULL
       OR v_method NOT IN ('cash', 'card', 'wallet')
       OR v_method = ANY (v_seen) THEN
      RETURN FALSE;
    END IF;
    IF jsonb_typeof(v_line->'amount') IS DISTINCT FROM 'number' THEN
      RETURN FALSE;
    END IF;
    v_amount := (v_line->>'amount')::NUMERIC;
    IF v_amount <= 0 OR v_amount <> round(v_amount, 2) THEN
      RETURN FALSE;
    END IF;
    v_seen := v_seen || v_method;
  END LOOP;

  RETURN TRUE;
END;
$$;

COMMENT ON FUNCTION public.cafe_payments_are_valid(JSONB) IS
  'CHECK validator for orders.payments: NULL, or an array of 0-2 objects {method: cash|card|wallet (distinct), amount: number > 0, at most 2 decimals}. 20260922_pos_close_tab.sql';

ALTER TABLE public.orders ADD COLUMN IF NOT EXISTS closed_at      TIMESTAMPTZ;
ALTER TABLE public.orders ADD COLUMN IF NOT EXISTS paid_total     NUMERIC;
ALTER TABLE public.orders ADD COLUMN IF NOT EXISTS discount_total NUMERIC NOT NULL DEFAULT 0;
ALTER TABLE public.orders ADD COLUMN IF NOT EXISTS tendered_total NUMERIC;
ALTER TABLE public.orders ADD COLUMN IF NOT EXISTS change_given   NUMERIC;
ALTER TABLE public.orders ADD COLUMN IF NOT EXISTS payments       JSONB;

COMMENT ON COLUMN public.orders.closed_at IS
  'When a café tab was closed (paid or cancelled). Written only by pos_close_tab / pos_cancel_tab. NULL for tabs closed before 20260922_pos_close_tab.sql and for every marketplace order.';
COMMENT ON COLUMN public.orders.paid_total IS
  'Amount settled against the bill = due - discount_total = sum of payments.amount. Written only by pos_close_tab.';
COMMENT ON COLUMN public.orders.discount_total IS
  'Discount given at close, 0 <= discount <= due. Written only by pos_close_tab.';
COMMENT ON COLUMN public.orders.tendered_total IS
  'Cash handed over at close; NULL when the settlement has no cash line. Written only by pos_close_tab.';
COMMENT ON COLUMN public.orders.change_given IS
  'tendered_total - cash line; 0 when there is no cash line. Written only by pos_close_tab.';
COMMENT ON COLUMN public.orders.payments IS
  'Settlement lines [{method: cash|card|wallet, amount}], 0-2 (M-63 One Cash Event, Two Lines). Written only by pos_close_tab.';

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conrelid = 'public.orders'::regclass
      AND conname = 'orders_payments_valid'
  ) THEN
    ALTER TABLE public.orders
      ADD CONSTRAINT orders_payments_valid
      CHECK (public.cafe_payments_are_valid(payments));
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conrelid = 'public.orders'::regclass
      AND conname = 'orders_settlement_amounts_nonnegative'
  ) THEN
    ALTER TABLE public.orders
      ADD CONSTRAINT orders_settlement_amounts_nonnegative
      CHECK (
        (paid_total IS NULL OR paid_total >= 0)
        AND discount_total >= 0
        AND (tendered_total IS NULL OR tendered_total >= 0)
        AND (change_given IS NULL OR change_given >= 0)
      );
  END IF;
END $$;


-- ── 3. The guard ────────────────────────────────────────────────────────────

CREATE OR REPLACE FUNCTION public.guard_orders_settlement()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = public, pg_temp
AS $$
BEGIN
  IF current_user::text NOT IN ('anon', 'authenticated') THEN
    RETURN NEW;
  END IF;

  IF TG_OP = 'INSERT' THEN
    NEW.closed_at      := NULL;
    NEW.paid_total     := NULL;
    NEW.discount_total := 0;
    NEW.tendered_total := NULL;
    NEW.change_given   := NULL;
    NEW.payments       := NULL;
  ELSE
    NEW.closed_at      := OLD.closed_at;
    NEW.paid_total     := OLD.paid_total;
    NEW.discount_total := OLD.discount_total;
    NEW.tendered_total := OLD.tendered_total;
    NEW.change_given   := OLD.change_given;
    NEW.payments       := OLD.payments;
  END IF;
  RETURN NEW;
END;
$$;

COMMENT ON FUNCTION public.guard_orders_settlement() IS
  'BEFORE INSERT OR UPDATE on orders: anon/authenticated cannot write closed_at, paid_total, discount_total, tendered_total, change_given, payments (insert gets empty values, update keeps stored ones). total_price / delivery_fee are NOT covered (STATUS 2c(c)). 20260922_pos_close_tab.sql';

DROP TRIGGER IF EXISTS orders_guard_settlement ON public.orders;
CREATE TRIGGER orders_guard_settlement
  BEFORE INSERT OR UPDATE ON public.orders
  FOR EACH ROW
  EXECUTE FUNCTION public.guard_orders_settlement();


-- ── 4. Drop any overload of the three functions (PGRST203) ──────────────────

DO $$
DECLARE
  v_sig TEXT;
BEGIN
  FOR v_sig IN
    SELECT p.oid::regprocedure::text
    FROM pg_proc p
    JOIN pg_namespace n ON n.oid = p.pronamespace
    WHERE n.nspname = 'public'
      AND p.proname IN ('pos_close_tab', 'pos_cancel_tab', 'pos_release_table_after_tab')
  LOOP
    EXECUTE 'DROP FUNCTION IF EXISTS ' || v_sig;
  END LOOP;
END $$;


-- ── 5. Private helper: free the tab's table ─────────────────────────────────
-- Called only from pos_close_tab / pos_cancel_tab, which run as postgres and
-- hold the per-table advisory lock. EXECUTE is closed to every client role.

CREATE OR REPLACE FUNCTION public.pos_release_table_after_tab(
  p_store_id UUID,
  p_table_id UUID,
  p_order_id UUID
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_table       public.tables%ROWTYPE;
  v_status      TEXT;
  v_active      TEXT;
  v_other_id    UUID;
  v_metadata    JSONB;
BEGIN
  IF p_table_id IS NULL THEN
    RETURN jsonb_build_object('id', NULL, 'freed', false, 'status', NULL,
                              'reason', 'no_table');
  END IF;

  SELECT t.*
    INTO v_table
  FROM public.tables t
  WHERE t.id = p_table_id
    AND t.store_id = p_store_id
  FOR UPDATE;

  IF NOT FOUND THEN
    RETURN jsonb_build_object('id', p_table_id, 'freed', false, 'status', NULL,
                              'reason', 'table_missing');
  END IF;

  v_status   := lower(btrim(COALESCE(v_table.status, '')));
  v_metadata := COALESCE(v_table.metadata, '{}'::jsonb);
  v_active   := v_metadata->>'active_order_id';

  -- Newest other open order on this table (predicate of
  -- idx_orders_one_open_tab_per_table, without its order_type filter).
  SELECT o.id
    INTO v_other_id
  FROM public.orders o
  WHERE o.store_id = p_store_id
    AND COALESCE(o.metadata->>'table_id', o.metadata->>'tableId') = p_table_id::text
    AND o.id <> p_order_id
    AND lower(btrim(COALESCE(o.status, ''))) NOT IN ('completed', 'cancelled', 'delivered')
  ORDER BY o.created_at DESC, o.id
  LIMIT 1;

  IF v_other_id IS NOT NULL THEN
    IF v_active = p_order_id::text THEN
      UPDATE public.tables
      SET metadata = v_metadata || jsonb_build_object('active_order_id', v_other_id::text),
          updated_at = now()
      WHERE id = p_table_id;
    END IF;
    RETURN jsonb_build_object('id', p_table_id, 'freed', false,
                              'status', v_table.status,
                              'reason', 'other_tab_open',
                              'open_order_id', v_other_id);
  END IF;

  IF v_status IN ('', 'occupied', 'available') THEN
    UPDATE public.tables
    SET status = 'available',
        metadata = v_metadata - 'active_order_id',
        updated_at = now()
    WHERE id = p_table_id;
    RETURN jsonb_build_object('id', p_table_id, 'freed', true,
                              'status', 'available', 'reason', NULL);
  END IF;

  -- reserved / out_of_order / anything else: keep the status.
  IF v_active = p_order_id::text THEN
    UPDATE public.tables
    SET metadata = v_metadata - 'active_order_id',
        updated_at = now()
    WHERE id = p_table_id;
  END IF;
  RETURN jsonb_build_object('id', p_table_id, 'freed', false,
                            'status', v_table.status,
                            'reason', 'table_status_kept');
END;
$$;

ALTER FUNCTION public.pos_release_table_after_tab(UUID, UUID, UUID) OWNER TO postgres;
REVOKE ALL ON FUNCTION public.pos_release_table_after_tab(UUID, UUID, UUID) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.pos_release_table_after_tab(UUID, UUID, UUID) FROM anon;
REVOKE ALL ON FUNCTION public.pos_release_table_after_tab(UUID, UUID, UUID) FROM authenticated;

COMMENT ON FUNCTION public.pos_release_table_after_tab(UUID, UUID, UUID) IS
  'Private to pos_close_tab / pos_cancel_tab: frees a table (status available, metadata.active_order_id removed) only when no other open order remains on it and its status is NULL/''''/occupied/available. No client role may execute it. 20260922_pos_close_tab.sql';


-- ── 6. pos_close_tab ────────────────────────────────────────────────────────
-- Error codes: unauthorized, order_missing, idempotency_key_conflict,
--   store_only, not_cafe_order, order_finalized, tab_total_invalid,
--   invalid_discount, invalid_payments, invalid_payment_method,
--   payments_required, payments_mismatch, invalid_tendered,
--   pos_close_tab_internal_failure.
-- Warnings ('<code>: <sentence>'): tab_already_closed,
--   tab_closed_without_settlement, tab_predates_rounds, table_still_occupied,
--   table_status_kept, table_missing.

CREATE OR REPLACE FUNCTION public.pos_close_tab(
  p_order_id        UUID,
  p_payments        JSONB,
  p_discount        NUMERIC DEFAULT 0,
  p_tendered        NUMERIC DEFAULT NULL,
  p_idempotency_key TEXT    DEFAULT NULL
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  c_operation    CONSTANT TEXT := 'pos_close_tab';
  c_uuid_re      CONSTANT TEXT := '^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$';
  v_uid          UUID := auth.uid();
  v_key          TEXT := NULLIF(btrim(COALESCE(p_idempotency_key, '')), '');
  v_response     JSONB;
  v_stored_user  TEXT;
  v_order        public.orders%ROWTYPE;
  v_peek_store   UUID;
  v_peek_meta    JSONB;
  v_table_text   TEXT;
  v_table_id     UUID;
  v_locked_table UUID;
  v_is_cafe      BOOLEAN;
  v_current      TEXT;
  v_warnings     JSONB := '[]'::jsonb;
  v_order_total  NUMERIC;
  v_has_rounds   BOOLEAN;
  v_rounds_total NUMERIC;
  v_due          NUMERIC;
  v_due_source   TEXT;
  v_discount     NUMERIC;
  v_net          NUMERIC;
  v_in           JSONB;
  v_line         JSONB;
  v_method       TEXT;
  v_amount_text  TEXT;
  v_amount       NUMERIC;
  v_seen         TEXT[] := ARRAY[]::TEXT[];
  v_payments     JSONB := '[]'::jsonb;
  v_paid         NUMERIC := 0;
  v_cash         NUMERIC := 0;
  v_has_cash     BOOLEAN := FALSE;
  v_tendered     NUMERIC;
  v_change       NUMERIC;
  v_table_result JSONB;
BEGIN
  IF v_uid IS NULL THEN
    RETURN jsonb_build_object(
      'success', false, 'status', 'error', 'data', NULL, 'warnings', '[]'::jsonb,
      'error', jsonb_build_object(
        'code', 'unauthorized',
        'message', 'You are not signed in.',
        'action', 'Sign in again before retrying.'));
  END IF;

  IF p_order_id IS NULL THEN
    RETURN jsonb_build_object(
      'success', false, 'status', 'error', 'data', NULL, 'warnings', '[]'::jsonb,
      'error', jsonb_build_object(
        'code', 'order_missing',
        'message', 'This tab no longer exists.',
        'action', 'Refresh the table.'));
  END IF;

  -- ── Idempotent replay (the pos_submit_order pattern) ──
  IF v_key IS NOT NULL THEN
    PERFORM pg_advisory_xact_lock(hashtextextended(c_operation || ':' || v_key, 0));

    SELECT k.response, k.user_id
      INTO v_response, v_stored_user
    FROM public.marketplace_idempotency_keys k
    WHERE k.operation = c_operation
      AND k.idempotency_key = v_key;

    IF FOUND THEN
      IF v_stored_user = v_uid::text AND v_response IS NOT NULL THEN
        RETURN v_response;
      END IF;
      RETURN jsonb_build_object(
        'success', false, 'status', 'error', 'data', NULL, 'warnings', '[]'::jsonb,
        'error', jsonb_build_object(
          'code', 'idempotency_key_conflict',
          'message', 'This request key was already used.',
          'action', 'Close the tab again with a new key.'));
    END IF;
  END IF;

  -- ── Peek (no lock) to learn the store and table, then lock in the same
  --    order pos_submit_order v2 does: per-table advisory lock, then the row.
  SELECT o.store_id, o.metadata
    INTO v_peek_store, v_peek_meta
  FROM public.orders o
  WHERE o.id = p_order_id;

  IF NOT FOUND THEN
    RETURN jsonb_build_object(
      'success', false, 'status', 'error', 'data', NULL, 'warnings', '[]'::jsonb,
      'error', jsonb_build_object(
        'code', 'order_missing',
        'message', 'This tab no longer exists.',
        'action', 'Refresh the table.'));
  END IF;

  -- stores.owner_id is TEXT, auth.uid() is UUID.
  IF NOT EXISTS (
    SELECT 1 FROM public.stores s
    WHERE s.id = v_peek_store
      AND s.owner_id = v_uid::text
  ) THEN
    RETURN jsonb_build_object(
      'success', false, 'status', 'error', 'data', NULL, 'warnings', '[]'::jsonb,
      'error', jsonb_build_object(
        'code', 'store_only',
        'message', 'Only the store can close this tab.',
        'action', 'Sign in with the store''s account.'));
  END IF;

  v_table_text := NULLIF(btrim(COALESCE(v_peek_meta->>'table_id',
                                        v_peek_meta->>'tableId', '')), '');
  IF v_table_text ~ c_uuid_re THEN
    v_locked_table := v_table_text::uuid;
    PERFORM pg_advisory_xact_lock(
      hashtextextended('cafe_tab:' || v_peek_store::text || ':' || v_locked_table::text, 0));
  END IF;

  SELECT o.*
    INTO v_order
  FROM public.orders o
  WHERE o.id = p_order_id
  FOR UPDATE;

  IF NOT FOUND THEN
    RETURN jsonb_build_object(
      'success', false, 'status', 'error', 'data', NULL, 'warnings', '[]'::jsonb,
      'error', jsonb_build_object(
        'code', 'order_missing',
        'message', 'This tab no longer exists.',
        'action', 'Refresh the table.'));
  END IF;

  -- Re-read the table id from the locked row; take that table's lock too if
  -- the metadata moved between the peek and the lock.
  v_table_text := NULLIF(btrim(COALESCE(v_order.metadata->>'table_id',
                                        v_order.metadata->>'tableId', '')), '');
  IF v_table_text ~ c_uuid_re THEN
    v_table_id := v_table_text::uuid;
    IF v_locked_table IS DISTINCT FROM v_table_id THEN
      PERFORM pg_advisory_xact_lock(
        hashtextextended('cafe_tab:' || v_order.store_id::text || ':' || v_table_id::text, 0));
    END IF;
  END IF;

  -- The store cannot have changed under us in practice, but the owner check
  -- is repeated against the locked row.
  IF NOT EXISTS (
    SELECT 1 FROM public.stores s
    WHERE s.id = v_order.store_id
      AND s.owner_id = v_uid::text
  ) THEN
    RETURN jsonb_build_object(
      'success', false, 'status', 'error', 'data', NULL, 'warnings', '[]'::jsonb,
      'error', jsonb_build_object(
        'code', 'store_only',
        'message', 'Only the store can close this tab.',
        'action', 'Sign in with the store''s account.'));
  END IF;

  -- Same test as pos_set_order_status / CoffeeShopService._isInStoreRow.
  v_is_cafe := lower(btrim(COALESCE(v_order.order_type, ''))) = 'in_store'
            OR COALESCE(v_order.metadata->>'source', '') = 'pos_in_store'
            OR v_table_text IS NOT NULL;
  IF NOT v_is_cafe THEN
    RETURN jsonb_build_object(
      'success', false, 'status', 'error', 'data', NULL, 'warnings', '[]'::jsonb,
      'error', jsonb_build_object(
        'code', 'not_cafe_order',
        'message', 'This is not a café or table order.',
        'action', 'Update it from the store''s orders screen.'));
  END IF;

  v_current := lower(btrim(COALESCE(v_order.status, '')));

  -- ── Already closed: settles once (M-63). ──
  IF v_current IN ('completed', 'delivered') THEN
    RETURN jsonb_build_object(
      'success', true, 'status', 'success', 'error', NULL,
      'warnings', jsonb_build_array(
        CASE WHEN v_order.closed_at IS NOT NULL
          THEN 'tab_already_closed: this tab was already closed; nothing was changed.'
          ELSE 'tab_closed_without_settlement: this tab was closed before payments were recorded; nothing was changed.'
        END),
      'data', jsonb_build_object(
        'id', v_order.id,
        'order_number', v_order.order_number,
        'store_id', v_order.store_id,
        'table_id', v_table_id,
        'status', v_order.status,
        'previous_status', v_order.status,
        'settled', v_order.closed_at IS NOT NULL,
        'closed_at', v_order.closed_at,
        'order_total', round(COALESCE(v_order.total_price, 0)::numeric, 2),
        'discount_total', v_order.discount_total,
        'paid_total', v_order.paid_total,
        'payments', COALESCE(v_order.payments, '[]'::jsonb),
        'tendered_total', v_order.tendered_total,
        'change_given', v_order.change_given,
        'table', NULL));
  END IF;

  IF v_current = 'cancelled' THEN
    RETURN jsonb_build_object(
      'success', false, 'status', 'error', 'data', NULL, 'warnings', '[]'::jsonb,
      'error', jsonb_build_object(
        'code', 'order_finalized',
        'message', 'This tab was cancelled.',
        'action', 'A cancelled tab cannot be paid. Refresh the table.'));
  END IF;

  -- ── The due amount (see the file header) ──
  v_order_total := round(COALESCE(v_order.total_price, 0)::numeric, 2);
  v_has_rounds := EXISTS (SELECT 1 FROM public.cafe_rounds r WHERE r.order_id = v_order.id);

  IF v_has_rounds THEN
    v_rounds_total := round(public.cafe_tab_total(v_order.id)::numeric, 2);
    IF v_rounds_total = v_order_total THEN
      v_due := v_rounds_total;
      v_due_source := 'rounds';
    ELSE
      v_due := v_order_total;
      v_due_source := 'order_total';
      v_warnings := v_warnings || jsonb_build_array(
        'tab_predates_rounds: the rounds on this tab do not add up to its total, so it was settled at the tab total.');
    END IF;
  ELSE
    v_due := v_order_total;
    v_due_source := 'order_total';
  END IF;

  IF v_due IS NULL OR v_due < 0 THEN
    RETURN jsonb_build_object(
      'success', false, 'status', 'error', 'data', NULL, 'warnings', '[]'::jsonb,
      'error', jsonb_build_object(
        'code', 'tab_total_invalid',
        'message', 'This tab''s total cannot be settled.',
        'action', 'Nothing was changed. Refresh the table and check the tab.'));
  END IF;

  -- ── Discount ──
  v_discount := COALESCE(p_discount, 0);
  IF v_discount < 0 OR v_discount > v_due OR v_discount <> round(v_discount, 2) THEN
    RETURN jsonb_build_object(
      'success', false, 'status', 'error', 'warnings', '[]'::jsonb,
      'data', jsonb_build_object('due', v_due, 'discount', v_discount),
      'error', jsonb_build_object(
        'code', 'invalid_discount',
        'message', 'The discount must be between 0 and the amount due, to the piastre.',
        'action', 'Nothing was changed. Correct the discount and try again.'));
  END IF;
  v_net := v_due - v_discount;

  -- ── Payment lines ──
  v_in := p_payments;
  IF v_in IS NULL OR jsonb_typeof(v_in) = 'null' THEN
    v_in := '[]'::jsonb;
  END IF;
  IF jsonb_typeof(v_in) IS DISTINCT FROM 'array' OR jsonb_array_length(v_in) > 2 THEN
    RETURN jsonb_build_object(
      'success', false, 'status', 'error', 'data', NULL, 'warnings', '[]'::jsonb,
      'error', jsonb_build_object(
        'code', 'invalid_payments',
        'message', 'A tab is paid with at most two payment lines.',
        'action', 'Nothing was changed. Send a list of up to two payments.'));
  END IF;

  FOR v_line IN SELECT value FROM jsonb_array_elements(v_in) LOOP
    IF jsonb_typeof(v_line) IS DISTINCT FROM 'object' THEN
      RETURN jsonb_build_object(
        'success', false, 'status', 'error', 'data', NULL, 'warnings', '[]'::jsonb,
        'error', jsonb_build_object(
          'code', 'invalid_payments',
          'message', 'Each payment line needs a method and an amount.',
          'action', 'Nothing was changed. Correct the payments and try again.'));
    END IF;

    v_method := lower(btrim(COALESCE(v_line->>'method', '')));
    IF v_method NOT IN ('cash', 'card', 'wallet') THEN
      RETURN jsonb_build_object(
        'success', false, 'status', 'error', 'data', NULL, 'warnings', '[]'::jsonb,
        'error', jsonb_build_object(
          'code', 'invalid_payment_method',
          'message', 'A payment method must be cash, card or wallet.',
          'action', 'Nothing was changed. Choose cash, card or wallet.'));
    END IF;
    IF v_method = ANY (v_seen) THEN
      RETURN jsonb_build_object(
        'success', false, 'status', 'error', 'data', NULL, 'warnings', '[]'::jsonb,
        'error', jsonb_build_object(
          'code', 'invalid_payments',
          'message', 'Each payment method can appear only once.',
          'action', 'Nothing was changed. Combine the lines of the same method.'));
    END IF;

    -- A JSON number, or a plain decimal string.
    v_amount_text := CASE jsonb_typeof(v_line->'amount')
                       WHEN 'number' THEN v_line->>'amount'
                       WHEN 'string' THEN btrim(v_line->>'amount')
                       ELSE NULL
                     END;
    IF v_amount_text IS NULL OR v_amount_text !~ '^[0-9]+(\.[0-9]+)?$' THEN
      RETURN jsonb_build_object(
        'success', false, 'status', 'error', 'data', NULL, 'warnings', '[]'::jsonb,
        'error', jsonb_build_object(
          'code', 'invalid_payments',
          'message', 'A payment amount must be a positive number.',
          'action', 'Nothing was changed. Correct the amount and try again.'));
    END IF;
    v_amount := v_amount_text::numeric;
    IF v_amount <= 0 OR v_amount <> round(v_amount, 2) THEN
      RETURN jsonb_build_object(
        'success', false, 'status', 'error', 'data', NULL, 'warnings', '[]'::jsonb,
        'error', jsonb_build_object(
          'code', 'invalid_payments',
          'message', 'A payment amount must be above zero, to the piastre.',
          'action', 'Nothing was changed. Correct the amount and try again.'));
    END IF;

    v_seen := v_seen || v_method;
    v_paid := v_paid + v_amount;
    IF v_method = 'cash' THEN
      v_has_cash := TRUE;
      v_cash := v_amount;
    END IF;
    v_payments := v_payments || jsonb_build_array(
      jsonb_build_object('method', v_method, 'amount', v_amount));
  END LOOP;

  IF v_net > 0 AND jsonb_array_length(v_payments) = 0 THEN
    RETURN jsonb_build_object(
      'success', false, 'status', 'error', 'warnings', '[]'::jsonb,
      'data', jsonb_build_object('due', v_due, 'discount', v_discount, 'net', v_net, 'paid', 0),
      'error', jsonb_build_object(
        'code', 'payments_required',
        'message', 'This tab has an amount to pay.',
        'action', 'Nothing was changed. Add how the tab was paid.'));
  END IF;

  IF v_paid <> v_net THEN
    RETURN jsonb_build_object(
      'success', false, 'status', 'error', 'warnings', '[]'::jsonb,
      'data', jsonb_build_object('due', v_due, 'discount', v_discount, 'net', v_net, 'paid', v_paid),
      'error', jsonb_build_object(
        'code', 'payments_mismatch',
        'message', 'The payments do not add up to the amount due.',
        'action', 'Nothing was changed. The payment lines must equal the amount due after discount; put extra cash in the amount tendered.'));
  END IF;

  -- ── Tendered and change ──
  IF v_has_cash THEN
    v_tendered := COALESCE(p_tendered, v_cash);
    IF v_tendered < v_cash OR v_tendered <> round(v_tendered, 2) THEN
      RETURN jsonb_build_object(
        'success', false, 'status', 'error', 'warnings', '[]'::jsonb,
        'data', jsonb_build_object('cash', v_cash, 'tendered', p_tendered),
        'error', jsonb_build_object(
          'code', 'invalid_tendered',
          'message', 'The cash handed over is less than the cash part of the bill.',
          'action', 'Nothing was changed. Correct the amount tendered.'));
    END IF;
    v_change := v_tendered - v_cash;
  ELSE
    IF p_tendered IS NOT NULL AND p_tendered <> 0 THEN
      RETURN jsonb_build_object(
        'success', false, 'status', 'error', 'warnings', '[]'::jsonb,
        'data', jsonb_build_object('cash', 0, 'tendered', p_tendered),
        'error', jsonb_build_object(
          'code', 'invalid_tendered',
          'message', 'Cash tendered was given, but no payment line is cash.',
          'action', 'Nothing was changed. Add a cash line or clear the amount tendered.'));
    END IF;
    v_tendered := NULL;
    v_change := 0;
  END IF;

  -- ── Write. total_price is never touched. set_row_updated_at stamps
  --    updated_at; orders_guard_status / orders_guard_settlement pass because
  --    this function runs as postgres. ──
  UPDATE public.orders
  SET status         = 'completed',
      closed_at      = now(),
      paid_total     = v_net,
      discount_total = v_discount,
      tendered_total = v_tendered,
      change_given   = v_change,
      payments       = v_payments
  WHERE id = v_order.id
  RETURNING * INTO v_order;

  -- The table_orders mirror, as pos_set_order_status writes it.
  UPDATE public.table_orders
  SET status = 'closed',
      updated_at = now()
  WHERE id = v_order.id
    AND status IS DISTINCT FROM 'closed';

  v_table_result := public.pos_release_table_after_tab(v_order.store_id, v_table_id, v_order.id);
  v_warnings := v_warnings || CASE v_table_result->>'reason'
    WHEN 'other_tab_open' THEN jsonb_build_array(
      'table_still_occupied: another tab is still open on this table, so it stays occupied.')
    WHEN 'table_status_kept' THEN jsonb_build_array(
      'table_status_kept: the table is reserved or out of order, so its status was left as it is.')
    WHEN 'table_missing' THEN jsonb_build_array(
      'table_missing: the tab''s table no longer exists in this store.')
    ELSE '[]'::jsonb
  END;

  v_response := jsonb_build_object(
    'success', true, 'status', 'success', 'error', NULL,
    'warnings', v_warnings,
    'data', jsonb_build_object(
      'id', v_order.id,
      'order_number', v_order.order_number,
      'store_id', v_order.store_id,
      'table_id', v_table_id,
      'status', v_order.status,
      'previous_status', v_current,
      'settled', true,
      'closed_at', v_order.closed_at,
      'due', v_due,
      'due_source', v_due_source,
      'order_total', v_order_total,
      'rounds_total', v_rounds_total,
      'discount_total', v_order.discount_total,
      'paid_total', v_order.paid_total,
      'payments', v_order.payments,
      'tendered_total', v_order.tendered_total,
      'change_given', v_order.change_given,
      'table', v_table_result));

  IF v_key IS NOT NULL THEN
    INSERT INTO public.marketplace_idempotency_keys (
      operation, idempotency_key, user_id, response
    )
    VALUES (c_operation, v_key, v_uid::text, v_response)
    ON CONFLICT (operation, idempotency_key) DO NOTHING;
  END IF;

  RETURN v_response;
EXCEPTION
  WHEN OTHERS THEN
    RETURN jsonb_build_object(
      'success', false, 'status', 'error', 'data', NULL, 'warnings', '[]'::jsonb,
      'error', jsonb_build_object(
        'code', 'pos_close_tab_internal_failure',
        'message', 'The tab could not be closed.',
        'action', 'Nothing was changed. Refresh the table and try again.',
        'sqlstate', SQLSTATE));
END;
$$;

-- Not inside an exception handler: if this fails the file stops.
ALTER FUNCTION public.pos_close_tab(UUID, JSONB, NUMERIC, NUMERIC, TEXT) OWNER TO postgres;
REVOKE ALL ON FUNCTION public.pos_close_tab(UUID, JSONB, NUMERIC, NUMERIC, TEXT) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.pos_close_tab(UUID, JSONB, NUMERIC, NUMERIC, TEXT) FROM anon;
GRANT EXECUTE ON FUNCTION public.pos_close_tab(UUID, JSONB, NUMERIC, NUMERIC, TEXT) TO authenticated;

COMMENT ON FUNCTION public.pos_close_tab(UUID, JSONB, NUMERIC, NUMERIC, TEXT) IS
  'Café tab close, store owner only: due from the rounds (or orders.total_price when the rounds disagree / do not exist), discount, 0-2 payment lines summing exactly to due - discount, cash tendered and change; status completed, closed_at now(); frees the table when no other open order remains. Settles once. Never touches total_price. 20260922_pos_close_tab.sql';


-- ── 7. pos_cancel_tab ───────────────────────────────────────────────────────
-- Error codes: unauthorized, order_missing, reason_required, invalid_reason,
--   store_only, not_cafe_order, order_finalized,
--   pos_cancel_tab_internal_failure.
-- Warnings: tab_already_cancelled, table_still_occupied, table_status_kept,
--   table_missing.
-- The reason goes to orders.metadata.cancel_reason (with cancelled_by). NOTE:
-- orders.metadata is still client-writable through orders_user_access, so the
-- stored reason is a record, not proof. closed_at, stamped here, is guarded.

CREATE OR REPLACE FUNCTION public.pos_cancel_tab(
  p_order_id UUID,
  p_reason   TEXT
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  c_uuid_re      CONSTANT TEXT := '^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$';
  v_uid          UUID := auth.uid();
  v_reason       TEXT := btrim(COALESCE(p_reason, ''));
  v_order        public.orders%ROWTYPE;
  v_peek_store   UUID;
  v_peek_meta    JSONB;
  v_table_text   TEXT;
  v_table_id     UUID;
  v_locked_table UUID;
  v_is_cafe      BOOLEAN;
  v_current      TEXT;
  v_warnings     JSONB := '[]'::jsonb;
  v_table_result JSONB;
BEGIN
  IF v_uid IS NULL THEN
    RETURN jsonb_build_object(
      'success', false, 'status', 'error', 'data', NULL, 'warnings', '[]'::jsonb,
      'error', jsonb_build_object(
        'code', 'unauthorized',
        'message', 'You are not signed in.',
        'action', 'Sign in again before retrying.'));
  END IF;

  IF p_order_id IS NULL THEN
    RETURN jsonb_build_object(
      'success', false, 'status', 'error', 'data', NULL, 'warnings', '[]'::jsonb,
      'error', jsonb_build_object(
        'code', 'order_missing',
        'message', 'This tab no longer exists.',
        'action', 'Refresh the table.'));
  END IF;

  IF v_reason = '' THEN
    RETURN jsonb_build_object(
      'success', false, 'status', 'error', 'data', NULL, 'warnings', '[]'::jsonb,
      'error', jsonb_build_object(
        'code', 'reason_required',
        'message', 'Say why the tab is being cancelled.',
        'action', 'Nothing was changed. Add a reason and try again.'));
  END IF;

  IF char_length(v_reason) > 200 THEN
    RETURN jsonb_build_object(
      'success', false, 'status', 'error', 'data', NULL, 'warnings', '[]'::jsonb,
      'error', jsonb_build_object(
        'code', 'invalid_reason',
        'message', 'The reason can be at most 200 characters.',
        'action', 'Nothing was changed. Shorten the reason and try again.'));
  END IF;

  SELECT o.store_id, o.metadata
    INTO v_peek_store, v_peek_meta
  FROM public.orders o
  WHERE o.id = p_order_id;

  IF NOT FOUND THEN
    RETURN jsonb_build_object(
      'success', false, 'status', 'error', 'data', NULL, 'warnings', '[]'::jsonb,
      'error', jsonb_build_object(
        'code', 'order_missing',
        'message', 'This tab no longer exists.',
        'action', 'Refresh the table.'));
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM public.stores s
    WHERE s.id = v_peek_store
      AND s.owner_id = v_uid::text
  ) THEN
    RETURN jsonb_build_object(
      'success', false, 'status', 'error', 'data', NULL, 'warnings', '[]'::jsonb,
      'error', jsonb_build_object(
        'code', 'store_only',
        'message', 'Only the store can cancel this tab.',
        'action', 'Sign in with the store''s account.'));
  END IF;

  v_table_text := NULLIF(btrim(COALESCE(v_peek_meta->>'table_id',
                                        v_peek_meta->>'tableId', '')), '');
  IF v_table_text ~ c_uuid_re THEN
    v_locked_table := v_table_text::uuid;
    PERFORM pg_advisory_xact_lock(
      hashtextextended('cafe_tab:' || v_peek_store::text || ':' || v_locked_table::text, 0));
  END IF;

  SELECT o.*
    INTO v_order
  FROM public.orders o
  WHERE o.id = p_order_id
  FOR UPDATE;

  IF NOT FOUND THEN
    RETURN jsonb_build_object(
      'success', false, 'status', 'error', 'data', NULL, 'warnings', '[]'::jsonb,
      'error', jsonb_build_object(
        'code', 'order_missing',
        'message', 'This tab no longer exists.',
        'action', 'Refresh the table.'));
  END IF;

  v_table_text := NULLIF(btrim(COALESCE(v_order.metadata->>'table_id',
                                        v_order.metadata->>'tableId', '')), '');
  IF v_table_text ~ c_uuid_re THEN
    v_table_id := v_table_text::uuid;
    IF v_locked_table IS DISTINCT FROM v_table_id THEN
      PERFORM pg_advisory_xact_lock(
        hashtextextended('cafe_tab:' || v_order.store_id::text || ':' || v_table_id::text, 0));
    END IF;
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM public.stores s
    WHERE s.id = v_order.store_id
      AND s.owner_id = v_uid::text
  ) THEN
    RETURN jsonb_build_object(
      'success', false, 'status', 'error', 'data', NULL, 'warnings', '[]'::jsonb,
      'error', jsonb_build_object(
        'code', 'store_only',
        'message', 'Only the store can cancel this tab.',
        'action', 'Sign in with the store''s account.'));
  END IF;

  v_is_cafe := lower(btrim(COALESCE(v_order.order_type, ''))) = 'in_store'
            OR COALESCE(v_order.metadata->>'source', '') = 'pos_in_store'
            OR v_table_text IS NOT NULL;
  IF NOT v_is_cafe THEN
    RETURN jsonb_build_object(
      'success', false, 'status', 'error', 'data', NULL, 'warnings', '[]'::jsonb,
      'error', jsonb_build_object(
        'code', 'not_cafe_order',
        'message', 'This is not a café or table order.',
        'action', 'Update it from the store''s orders screen.'));
  END IF;

  v_current := lower(btrim(COALESCE(v_order.status, '')));

  IF v_current = 'cancelled' THEN
    RETURN jsonb_build_object(
      'success', true, 'status', 'success', 'error', NULL,
      'warnings', jsonb_build_array('tab_already_cancelled: this tab was already cancelled; nothing was changed.'),
      'data', jsonb_build_object(
        'id', v_order.id,
        'order_number', v_order.order_number,
        'store_id', v_order.store_id,
        'table_id', v_table_id,
        'status', v_order.status,
        'previous_status', v_order.status,
        'closed_at', v_order.closed_at,
        'cancel_reason', v_order.metadata->>'cancel_reason',
        'table', NULL));
  END IF;

  IF v_current IN ('completed', 'delivered') THEN
    RETURN jsonb_build_object(
      'success', false, 'status', 'error', 'data', NULL, 'warnings', '[]'::jsonb,
      'error', jsonb_build_object(
        'code', 'order_finalized',
        'message', 'This tab is already closed and paid.',
        'action', 'A closed tab cannot be cancelled.'));
  END IF;

  UPDATE public.orders
  SET status    = 'cancelled',
      closed_at = now(),
      metadata  = COALESCE(metadata, '{}'::jsonb)
                  || jsonb_build_object('cancel_reason', v_reason,
                                        'cancelled_by', v_uid::text)
  WHERE id = v_order.id
  RETURNING * INTO v_order;

  UPDATE public.table_orders
  SET status = 'cancelled',
      updated_at = now()
  WHERE id = v_order.id
    AND status IS DISTINCT FROM 'cancelled';

  v_table_result := public.pos_release_table_after_tab(v_order.store_id, v_table_id, v_order.id);
  v_warnings := v_warnings || CASE v_table_result->>'reason'
    WHEN 'other_tab_open' THEN jsonb_build_array(
      'table_still_occupied: another tab is still open on this table, so it stays occupied.')
    WHEN 'table_status_kept' THEN jsonb_build_array(
      'table_status_kept: the table is reserved or out of order, so its status was left as it is.')
    WHEN 'table_missing' THEN jsonb_build_array(
      'table_missing: the tab''s table no longer exists in this store.')
    ELSE '[]'::jsonb
  END;

  RETURN jsonb_build_object(
    'success', true, 'status', 'success', 'error', NULL,
    'warnings', v_warnings,
    'data', jsonb_build_object(
      'id', v_order.id,
      'order_number', v_order.order_number,
      'store_id', v_order.store_id,
      'table_id', v_table_id,
      'status', v_order.status,
      'previous_status', v_current,
      'closed_at', v_order.closed_at,
      'cancel_reason', v_reason,
      'table', v_table_result));
EXCEPTION
  WHEN OTHERS THEN
    RETURN jsonb_build_object(
      'success', false, 'status', 'error', 'data', NULL, 'warnings', '[]'::jsonb,
      'error', jsonb_build_object(
        'code', 'pos_cancel_tab_internal_failure',
        'message', 'The tab could not be cancelled.',
        'action', 'Nothing was changed. Refresh the table and try again.',
        'sqlstate', SQLSTATE));
END;
$$;

ALTER FUNCTION public.pos_cancel_tab(UUID, TEXT) OWNER TO postgres;
REVOKE ALL ON FUNCTION public.pos_cancel_tab(UUID, TEXT) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.pos_cancel_tab(UUID, TEXT) FROM anon;
GRANT EXECUTE ON FUNCTION public.pos_cancel_tab(UUID, TEXT) TO authenticated;

COMMENT ON FUNCTION public.pos_cancel_tab(UUID, TEXT) IS
  'Café tab cancel, store owner only, reason required (metadata.cancel_reason, <= 200 chars); status cancelled, closed_at now(); frees the table when no other open order remains. Never touches total_price. 20260922_pos_close_tab.sql';


-- ── 8. Closing assertion ────────────────────────────────────────────────────

DO $$
DECLARE
  v_bad TEXT;
BEGIN
  SELECT string_agg(
           format('%s (security definer: %s, owner: %s)',
                  p.oid::regprocedure, p.prosecdef, pg_get_userbyid(p.proowner)),
           '; ')
    INTO v_bad
  FROM pg_proc p
  JOIN pg_namespace n ON n.oid = p.pronamespace
  WHERE n.nspname = 'public'
    AND (
      (p.proname IN ('pos_close_tab', 'pos_cancel_tab')
       AND (NOT p.prosecdef OR pg_get_userbyid(p.proowner) <> 'postgres'))
      OR (p.proname IN ('guard_orders_settlement', 'pos_release_table_after_tab')
          AND p.prosecdef)
    );
  IF v_bad IS NOT NULL THEN
    RAISE EXCEPTION 'pos_close_tab aborted: wrong rights: %', v_bad;
  END IF;

  IF (SELECT count(*) FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace
      WHERE n.nspname = 'public' AND p.proname = 'pos_close_tab') <> 1
     OR (SELECT count(*) FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace
         WHERE n.nspname = 'public' AND p.proname = 'pos_cancel_tab') <> 1 THEN
    RAISE EXCEPTION 'pos_close_tab aborted: pos_close_tab and pos_cancel_tab must each have exactly one signature (PGRST203)';
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace
    WHERE n.nspname = 'public' AND p.proname = 'pos_close_tab'
      AND oidvectortypes(p.proargtypes) = 'uuid, jsonb, numeric, numeric, text'
  ) THEN
    RAISE EXCEPTION 'pos_close_tab aborted: pos_close_tab does not have the argument types uuid, jsonb, numeric, numeric, text';
  END IF;

  IF has_function_privilege('anon', 'public.pos_close_tab(uuid, jsonb, numeric, numeric, text)', 'EXECUTE')
     OR has_function_privilege('anon', 'public.pos_cancel_tab(uuid, text)', 'EXECUTE')
     OR has_function_privilege('authenticated', 'public.pos_release_table_after_tab(uuid, uuid, uuid)', 'EXECUTE')
     OR has_function_privilege('anon', 'public.pos_release_table_after_tab(uuid, uuid, uuid)', 'EXECUTE') THEN
    RAISE EXCEPTION 'pos_close_tab aborted: a client role can execute a function it must not';
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_trigger t
    WHERE t.tgrelid = 'public.orders'::regclass
      AND t.tgname = 'orders_guard_settlement'
      AND t.tgenabled = 'O'
  ) THEN
    RAISE EXCEPTION 'pos_close_tab aborted: trigger orders_guard_settlement is missing or disabled';
  END IF;
END $$;

COMMIT;

NOTIFY pgrst, 'reload schema';


-- ============================================================
-- READ-ONLY CHECKS, after applying (run one at a time)
-- ============================================================
--
-- 1. The six columns, their types and defaults:
--      SELECT column_name, data_type, is_nullable, column_default
--      FROM information_schema.columns
--      WHERE table_schema = 'public' AND table_name = 'orders'
--        AND column_name IN ('closed_at','paid_total','discount_total',
--                            'tendered_total','change_given','payments')
--      ORDER BY column_name;
--    Expect 6 rows; discount_total NOT NULL default 0, the rest nullable.
--
-- 2. Functions: definer/invoker, owner, grants:
--      SELECT p.oid::regprocedure, p.prosecdef, pg_get_userbyid(p.proowner),
--             p.proconfig, p.proacl
--      FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace
--      WHERE n.nspname = 'public'
--        AND p.proname IN ('pos_close_tab','pos_cancel_tab',
--                          'pos_release_table_after_tab','guard_orders_settlement',
--                          'cafe_payments_are_valid');
--    Expect pos_close_tab / pos_cancel_tab: true, postgres, ACL with
--    authenticated=X and no anon and no bare =X; pos_release_table_after_tab:
--    false, postgres, ACL with postgres only.
--
-- 3. The guard trigger and every BEFORE ROW trigger on orders:
--      SELECT tgname, tgenabled, tgtype FROM pg_trigger
--      WHERE tgrelid = 'public.orders'::regclass AND NOT tgisinternal
--      ORDER BY tgname;
--    Expect orders_guard_settlement, enabled 'O', tgtype 23 (ROW + BEFORE +
--    INSERT + UPDATE), beside orders_guard_insert_status and orders_guard_status.
--
-- 4. The two CHECKs:
--      SELECT conname, pg_get_constraintdef(oid) FROM pg_constraint
--      WHERE conrelid = 'public.orders'::regclass
--        AND conname IN ('orders_payments_valid','orders_settlement_amounts_nonnegative');
--
-- 5. The validator on literals (no table touched):
--      SELECT public.cafe_payments_are_valid(NULL)                                                  AS null_ok,        -- true
--             public.cafe_payments_are_valid('[]')                                                  AS empty_ok,       -- true
--             public.cafe_payments_are_valid('[{"method":"cash","amount":50}]')                     AS cash_ok,        -- true
--             public.cafe_payments_are_valid('[{"method":"cash","amount":20},{"method":"card","amount":30.5}]') AS two_ok, -- true
--             public.cafe_payments_are_valid('[{"method":"cash","amount":1},{"method":"cash","amount":2}]')     AS dup,    -- false
--             public.cafe_payments_are_valid('[{"method":"cheque","amount":1}]')                    AS bad_method,     -- false
--             public.cafe_payments_are_valid('[{"method":"card","amount":1.005}]')                  AS three_dp,       -- false
--             public.cafe_payments_are_valid('[{"method":"card","amount":0}]')                      AS zero,           -- false
--             public.cafe_payments_are_valid('[{"method":"card","amount":"5"}]')                    AS string_amount,  -- false (stored form is a number)
--             public.cafe_payments_are_valid('[{"method":"card","amount":1},{"method":"cash","amount":1},{"method":"wallet","amount":1}]') AS three_lines; -- false
--
-- 6. Open café tabs that pos_close_tab would settle, with the due amount it
--    would pick (rounds vs total_price):
--      SELECT o.id, o.status, round(o.total_price::numeric, 2) AS order_total,
--             (SELECT round(COALESCE(SUM(l.subtotal), 0)::numeric, 2)
--                FROM public.cafe_round_lines l
--                JOIN public.cafe_rounds r ON r.id = l.round_id
--               WHERE l.order_id = o.id AND r.cancelled_at IS NULL) AS rounds_total,
--             EXISTS (SELECT 1 FROM public.cafe_rounds r WHERE r.order_id = o.id) AS has_rounds,
--             COALESCE(o.metadata->>'table_id', o.metadata->>'tableId') AS table_id
--      FROM public.orders o
--      WHERE (lower(btrim(COALESCE(o.order_type,''))) = 'in_store'
--             OR o.metadata->>'source' = 'pos_in_store'
--             OR COALESCE(o.metadata->>'table_id', o.metadata->>'tableId') IS NOT NULL)
--        AND lower(btrim(COALESCE(o.status,''))) NOT IN ('completed','cancelled','delivered')
--      ORDER BY o.created_at DESC;
--    Where has_rounds is true and the two totals differ, the close will warn
--    tab_predates_rounds and settle at order_total.
--
-- 7. Settled tabs are internally consistent (expect 0 rows):
--      SELECT id, paid_total, discount_total, tendered_total, change_given, payments
--      FROM public.orders
--      WHERE closed_at IS NOT NULL AND status = 'completed'
--        AND (paid_total IS DISTINCT FROM
--               (SELECT COALESCE(SUM((e->>'amount')::numeric), 0)
--                  FROM jsonb_array_elements(COALESCE(payments,'[]'::jsonb)) e)
--             OR change_given IS DISTINCT FROM COALESCE(tendered_total -
--                  (SELECT SUM((e->>'amount')::numeric)
--                     FROM jsonb_array_elements(COALESCE(payments,'[]'::jsonb)) e
--                    WHERE e->>'method' = 'cash'), 0));
--
-- 8. Tables marked occupied with no open order on them (what a missed release
--    would leave behind; informational):
--      SELECT t.id, t.table_number, t.status, t.metadata->>'active_order_id'
--      FROM public.tables t
--      WHERE lower(btrim(COALESCE(t.status,''))) = 'occupied'
--        AND NOT EXISTS (
--          SELECT 1 FROM public.orders o
--          WHERE o.store_id = t.store_id
--            AND COALESCE(o.metadata->>'table_id', o.metadata->>'tableId') = t.id::text
--            AND lower(btrim(COALESCE(o.status,''))) NOT IN ('completed','cancelled','delivered'));
--
-- 9. A dry run as the store owner, rolled back (no lasting write). Replace the
--    two placeholders; run the whole block at once:
--      BEGIN;
--      SELECT set_config('request.jwt.claims',
--                        json_build_object('sub', '<owner uuid>', 'role', 'authenticated')::text, true);
--      SET LOCAL ROLE authenticated;
--      SELECT public.pos_close_tab('<open tab uuid>'::uuid,
--                                  '[{"method":"cash","amount":0}]'::jsonb);
--      ROLLBACK;
--    Expect invalid_payments (amount 0) — proves the call path, grants and
--    owner check without settling anything. Then the same with the tab's due
--    amount from check 6 in place of 0: expect success, still rolled back.
--
-- SIGNED-IN TESTS (writes; not read-only), from the till:
--   a. Close a tab paid cash with tendered > due: status completed, closed_at
--      set, paid_total = due, change_given = tendered - due, table available.
--   b. Close a tab split cash + card: two payment lines, change from the cash
--      line only.
--   c. Close the same tab again: success + tab_already_closed, nothing moves.
--   d. Two tabs on one table (legacy): close one -> table_still_occupied.
--   e. Discount above the due amount -> invalid_discount; payments short by
--      0.01 -> payments_mismatch.
--   f. As a shopper: PATCH /rest/v1/orders?id=eq.<own order>
--      {"paid_total": 0, "closed_at": "2020-01-01"} -> both come back unchanged.
--   g. Cancel an open tab with no reason -> reason_required; with a reason ->
--      cancelled, metadata.cancel_reason set, table freed.
--   h. pos_close_tab on a marketplace order -> not_cafe_order.
-- ============================================================
