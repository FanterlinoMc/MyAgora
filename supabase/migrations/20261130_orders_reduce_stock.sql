-- ============================================================
-- ORDERS REDUCE STOCK: an order takes its units off the shelf, a cancel
-- puts them back
-- ============================================================
-- CTO, 2026-11-30: "the orders should reduce stock". Until now stock was only
-- CHECKED: both marketplace checkouts lock the product row and refuse
-- `out_of_stock` when GREATEST(stock_count, quantity) < the cart quantity
-- (20260916_checkout_server_fee_and_address.sql, `marketplace_checkout` and
-- `marketplace_checkout_single_product`), but nothing ever decremented it, so
-- "5 in stock" never ran out. Merchant audit item 4 (reports/merchant.md,
-- 2026-11-30).
--
-- ── Where order lines live ──────────────────────────────────────────────────
--
-- `public.order_items` (20260318_marketplace_reliability.sql), one row per
-- line, written ONLY by SECURITY DEFINER functions (clients have SELECT only):
--   * marketplace_checkout / marketplace_checkout_single_product: one INSERT
--     ... SELECT of every line, into an order created in the same call.
--   * pos_submit_order v1 (20260915, live) and v2 (20260920, pending): every
--     round DELETEs all of the tab's order_items and re-INSERTs the merged
--     bill one row at a time. A second round therefore never UPDATEs a line;
--     it deletes and rewrites the whole bill.
--   * pos_set_round_state 'cancelled' (20260920, pending): the same
--     DELETE + re-INSERT, from the surviving rounds.
-- `orders.items` jsonb is a copy for display and is not read here.
--
-- ── Design: one function, called by triggers, never by a client ─────────────
--
-- None of the checkout money functions is rewritten. Instead:
--
--   order_stock_holds (order_id, product_id, qty_held)
--     How many units each order has actually taken off each product. Closed
--     table: RLS on, no policy, every privilege revoked. No FK, on purpose: a
--     hold must outlive a deleted product (the units are simply not given
--     back) and an order delete must not cascade the ledger away silently.
--
--   order_stock_sync(order_id)
--     wanted = Σ order_items.quantity per product while the order is live;
--              when it is cancelled, the units on its SERVED café rounds,
--              capped at what it already holds (see "Which statuses give
--              stock back"); 0 when it is gone;
--     moves wanted − held for every product the order wants or holds, in
--     product_id order, and records what was actually moved. The ordering
--     holds only within one call: the checkouts lock products in cart order
--     before this runs, and a café round re-inserts one line at a time, so a
--     deadlock between two concurrent multi-product orders stays possible, as
--     it was before. It would come back as the RPC's own internal-failure
--     envelope, fully rolled back, and the order can simply be sent again.
--     Idempotent: a second call with nothing changed moves nothing.
--
--   Triggers that call it:
--     order_items: AFTER INSERT / UPDATE / DELETE, FOR EACH STATEMENT, with
--       transition tables, once per distinct order the statement touched.
--     orders: AFTER UPDATE OF status, FOR EACH ROW, only when the order moves
--       into or out of cancelled.
--
-- Because the sync works on the order's whole bill, every writer is covered
-- by the same code: a new order takes, a café round's DELETE gives the tab's
-- holds back and its re-INSERTs take the merged bill again (net: the new
-- round), a round cancel gives that round back, a quantity edit moves the
-- delta, a cancel gives back everything not served, and a repeat or a double
-- fire moves nothing. A cancel can never restore twice: after the first, the
-- hold equals the served quantity, and a cancelled order's wanted is capped
-- at its hold, so it can only fall.
--
-- The stock rule (CLAUDE.md, "Money and stock") is respected: effective stock
-- is GREATEST(COALESCE(stock_count,0), COALESCE(quantity,0)), and a move sets
-- BOTH columns to (effective − taken) or (effective + given back), so the two
-- columns agree afterwards. The product row is locked (`FOR UPDATE`) before it
-- is read. Never below 0.
--
-- ── Out of stock: no new refusal, and why the trigger never raises ──────────
--
-- The brief asked to raise the checkout's own out-of-stock code. That is not
-- reachable from a trigger, and not needed:
--   * Marketplace: both checkouts already lock each product `FOR UPDATE` and
--     refuse with the envelope code `out_of_stock` (status `stale`) BEFORE
--     inserting a line. The lock is held until commit, so when this trigger
--     runs the stock it checked is still there: a second simultaneous order
--     waits on the lock, then sees the decremented stock and gets the
--     existing `out_of_stock`. That is the race protection, and it is the
--     checkout's own, with its own message in the app
--     (checkout_data.dart, product_detail_actions.dart, product_grid.dart).
--     A RAISE here would come back as `checkout_internal_failure`, because
--     every checkout ends in `EXCEPTION WHEN OTHERS`.
--   * Café: `pos_submit_order` never checks stock (v1 header; v2 only WARNS
--     `item_off_menu`, by design, so a till with a stale grid can still take
--     the money it took). A refusal here would be a new café refusal.
-- So a take is CLAMPED: it takes min(wanted − held, effective stock). For a
-- marketplace order that is always the whole quantity (checked under the same
-- lock); for a café tab that outsells the counted stock, the shelf stops at 0
-- and the hold records only what was there.
--
-- ── Which statuses give stock back ──────────────────────────────────────────
--
-- lower(btrim(status)) IN ('cancelled', 'canceled'). Every cancel path ends
-- there: shopper or store cancel via `marketplace_set_order_status`, the till
-- via `pos_set_order_status`, a tab cancelled with a reason via
-- `pos_cancel_tab` (20260922). Completed, delivered and every other status
-- KEEP the stock: the goods left. No writer in the schema produces
-- `refunded`, `returned` or `rejected`, so they are not treated as cancels.
-- Leaving cancelled (no app path does: the ladder, pos_set_order_status and
-- pos_cancel_tab all treat cancelled as final) re-takes, clamped.
--
-- What a cancel gives back (CTO, 2026-12-01):
--   * Marketplace order (shopper or store cancel; never served): everything.
--   * Café tab (pos_cancel_tab, a walkout, the till's cancel): every unit
--     EXCEPT those on rounds that were already served. A served drink was
--     made and handed over; its stock is used whether or not it was paid.
--     Unserved rounds give their units back.
-- Served state is read from `public.cafe_rounds.served_at` (20260920_cafe_rounds,
-- stamped only by `pos_set_round_state(..., 'served')`), with the units from
-- `public.cafe_round_lines` (round_id -> cafe_rounds.id; product_id and
-- quantity per line). `order_items` has no round link (it is the merged bill),
-- so it is not used for this. Kept per product = Σ quantity of lines whose
-- round has served_at set and cancelled_at null (the two never coexist,
-- `cafe_rounds_one_outcome`), then capped at the order's current hold:
--   wanted(cancelled) = LEAST(served units, held)
-- so a cancelled order NEVER takes. Lines with no round (marketplace orders,
-- café lines from a tab opened before pos_submit_order v2, product_id null)
-- count as unserved: 0, as before. If the round tables do not exist (20260920
-- unapplied) the lookup is skipped and a café cancel gives everything back.
-- pos_cancel_tab touches neither rounds nor order_items; its status UPDATE
-- fires `orders_stock_on_cancel`, which runs the sync once.
--
-- Serving or un-serving AFTER a cancel. `pos_set_round_state 'served'` does
-- not check the tab's status, so a round on a cancelled tab can still be
-- marked served (from the wall). That is reachable but moves nothing:
-- `cafe_rounds` has no trigger into the sync, and even if a sync ran, the cap
-- at the hold forbids a take. No function clears served_at; only hand-written
-- SQL could. If it were cleared on a cancelled tab, nothing moves until the
-- next sync of that order, and on a cancelled tab nothing fires one (a round
-- cancel refuses a cancelled tab). Should a sync run, it gives back only down
-- to the new served quantity: the hold is the ledger, so nothing is counted
-- twice. Both are accepted.
--
-- ── Orders placed before this migration are never counted ──────────────────
--
-- `order_stock_settings.installed_at` is stamped once, at the first apply (a
-- re-run keeps the original time). An order whose created_at is earlier
-- never takes or gives back stock: it never took any, so cancelling it must
-- not inflate the shelf, and the next round on a café tab opened before the
-- apply must not take the whole earlier bill. That tab stays uncounted until
-- it closes; the next tab on the table is counted.
--
-- ── Interaction with the café availability trigger ──────────────────────────
--
-- `products_sync_cafe_availability` (20260920_cafe_item_options.sql, may or
-- may not be applied) forces an IN_STORE item `is_available = false` when its
-- effective stock is 0. When this file's take brings a café item to 0, that
-- trigger switches it Off ("Off since HH:MM", no reason) - SPEC 12.4's "stock
-- 0 is Off", which is the intent. A give-back does NOT switch it On again:
-- that trigger only ever forces false, and the owner puts it back from the
-- menu manager (stock and is_available in one patch). DELIVERY products are
-- untouched by it. This file needs nothing from that one, and works the same
-- whether it is applied before, after, or never.
--
-- ── What this file does NOT touch ───────────────────────────────────────────
--
-- No money: total_price, delivery_fee, subtotal, unit_price are never read or
-- written. No grant is widened. No checkout or pos function is replaced. No
-- column is added to orders, order_items or products.
--
-- ── Apply order ─────────────────────────────────────────────────────────────
--
-- Independent. It needs only columns that have existed since 20260318 and
-- works with or without every pending file (20260918_*, 20260920_*,
-- 20260921_*, 20260922_*, 20260924_*, 20261122_*). Apply it whenever the
-- CTO wants orders to start counting; the app needs no release for it. The
-- served-rounds rule uses 20260920_cafe_rounds when present and is skipped
-- (café cancels give everything back) when it is not.
--
-- While unapplied: nothing changes (stock is checked, never decremented).
--
-- Idempotent: CREATE TABLE IF NOT EXISTS, ON CONFLICT DO NOTHING, CREATE OR
-- REPLACE FUNCTION, DROP TRIGGER IF EXISTS before CREATE TRIGGER. The opening
-- guard aborts before any change if a column is missing.
--
-- Re-running over the 2026-11-30 copy (revised 2026-12-01 for served rounds):
-- it replaces the three functions and re-creates the triggers; it does not
-- touch order_stock_holds, order_stock_settings.installed_at or any product.
-- A tab cancelled under the first copy already gave back ALL its units,
-- served ones included (hold 0). This version does not correct that
-- retroactively: the cap at the hold keeps it at 0, so no stock is re-taken.
-- ============================================================

BEGIN;

-- ── 1. Opening guard ────────────────────────────────────────────────────────

DO $$
DECLARE
  v_missing TEXT;
BEGIN
  SELECT string_agg(format('%s.%s', t.tbl, t.col), ', ')
    INTO v_missing
  FROM (VALUES
      ('orders', 'id'), ('orders', 'status'), ('orders', 'created_at'),
      ('order_items', 'order_id'), ('order_items', 'product_id'),
      ('order_items', 'quantity'),
      ('products', 'id'), ('products', 'stock_count'), ('products', 'quantity')
    ) AS t(tbl, col)
  WHERE NOT EXISTS (
    SELECT 1
    FROM information_schema.columns c
    WHERE c.table_schema = 'public'
      AND c.table_name = t.tbl
      AND c.column_name = t.col
  );

  IF v_missing IS NOT NULL THEN
    RAISE EXCEPTION 'orders_reduce_stock aborted: missing column(s): %. Nothing was changed.', v_missing;
  END IF;
END $$;

-- ── 2. The start time: orders placed earlier are never counted ──────────────

CREATE TABLE IF NOT EXISTS public.order_stock_settings (
  id            BOOLEAN PRIMARY KEY DEFAULT TRUE CHECK (id),
  installed_at  TIMESTAMPTZ NOT NULL DEFAULT now()
);

COMMENT ON TABLE public.order_stock_settings IS
  'One row. installed_at = when orders began reducing stock (20261130_orders_reduce_stock.sql). Orders created earlier never move stock. Server-only: RLS on, no policy.';

INSERT INTO public.order_stock_settings (id, installed_at)
VALUES (TRUE, now())
ON CONFLICT (id) DO NOTHING;

ALTER TABLE public.order_stock_settings ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.order_stock_settings FROM PUBLIC;

-- ── 3. The holds: what each order has actually taken ────────────────────────

CREATE TABLE IF NOT EXISTS public.order_stock_holds (
  order_id    UUID NOT NULL,
  product_id  UUID NOT NULL,
  qty_held    INTEGER NOT NULL CHECK (qty_held > 0),
  updated_at  TIMESTAMPTZ NOT NULL DEFAULT now(),
  PRIMARY KEY (order_id, product_id)
);

COMMENT ON TABLE public.order_stock_holds IS
  'Units each order has taken off each product (20261130_orders_reduce_stock.sql). Written only by order_stock_sync. No FK on purpose: a hold outlives a deleted product. A row exists only while qty_held > 0. Server-only: RLS on, no policy.';

CREATE INDEX IF NOT EXISTS idx_order_stock_holds_product
  ON public.order_stock_holds (product_id);

ALTER TABLE public.order_stock_holds ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.order_stock_holds FROM PUBLIC;

DO $$
BEGIN
  EXECUTE 'REVOKE ALL ON public.order_stock_settings FROM anon, authenticated';
  EXECUTE 'REVOKE ALL ON public.order_stock_holds FROM anon, authenticated';
EXCEPTION WHEN undefined_object THEN
  RAISE NOTICE 'Roles anon/authenticated not present; skipped the REVOKE.';
END $$;

-- ── 4. order_stock_sync: move the shelf to match the order ──────────────────

CREATE OR REPLACE FUNCTION public.order_stock_sync(p_order_id UUID)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_since   TIMESTAMPTZ;
  v_status  TEXT;
  v_created TIMESTAMPTZ;
  v_live    BOOLEAN;
  v_row     RECORD;
  v_eff     INTEGER;
  v_moved   INTEGER;
  v_held    INTEGER;
  -- Served-round quantities per product, for a cancelled cafe tab only
  -- (CTO, 2026-12-01). Text keys = product_id, values = units.
  v_served  JSONB := '{}'::jsonb;
BEGIN
  IF p_order_id IS NULL THEN
    RETURN;
  END IF;

  SELECT s.installed_at INTO v_since
  FROM public.order_stock_settings s
  WHERE s.id;

  SELECT o.status, o.created_at INTO v_status, v_created
  FROM public.orders o
  WHERE o.id = p_order_id;

  IF FOUND THEN
    -- Placed before counting began: it never took stock, so it never moves any.
    IF v_since IS NOT NULL AND v_created < v_since THEN
      RETURN;
    END IF;
    v_live := lower(btrim(COALESCE(v_status, ''))) NOT IN ('cancelled', 'canceled');

    -- Cancelled: what was SERVED stays used (CTO, 2026-12-01). Only rounds
    -- with served_at keep their units; unserved, cancelled and unlinked lines
    -- give back. Read only when both round tables exist (20260920_cafe_rounds),
    -- and the statement sits inside the IF so it is never planned without
    -- them. A marketplace order has no rounds, so this finds nothing.
    IF NOT v_live
       AND to_regclass('public.cafe_rounds') IS NOT NULL
       AND to_regclass('public.cafe_round_lines') IS NOT NULL THEN
      SELECT COALESCE(jsonb_object_agg(s.product_id::text, s.qty), '{}'::jsonb)
        INTO v_served
      FROM (
        SELECT l.product_id, SUM(l.quantity)::INTEGER AS qty
        FROM public.cafe_round_lines l
        JOIN public.cafe_rounds r ON r.id = l.round_id
        WHERE l.order_id = p_order_id
          AND r.order_id = p_order_id
          AND r.served_at IS NOT NULL
          AND r.cancelled_at IS NULL
          AND l.product_id IS NOT NULL
          AND l.quantity > 0
        GROUP BY l.product_id
      ) s;
    END IF;
  ELSE
    -- The order is gone: whatever it still holds goes back.
    v_live := FALSE;
  END IF;

  FOR v_row IN
    WITH wanted AS (
      SELECT i.product_id, SUM(i.quantity)::INTEGER AS qty
      FROM public.order_items i
      WHERE v_live
        AND i.order_id = p_order_id
        AND i.product_id IS NOT NULL
        AND i.quantity > 0
      GROUP BY i.product_id
      UNION ALL
      SELECT e.key::uuid AS product_id, e.value::INTEGER AS qty
      FROM jsonb_each_text(v_served) e
      WHERE NOT v_live
    ),
    held AS (
      SELECT h.product_id, h.qty_held
      FROM public.order_stock_holds h
      WHERE h.order_id = p_order_id
    )
    -- A cancelled order never TAKES: its wanted is capped at what it already
    -- holds, so it can only give back down to the served quantity. This also
    -- keeps a tab cancelled under the first version of this file (held 0) at
    -- 0, and covers a tab whose take was clamped below its bill.
    SELECT COALESCE(w.product_id, h.product_id) AS product_id,
           CASE WHEN v_live THEN COALESCE(w.qty, 0)
                ELSE LEAST(COALESCE(w.qty, 0), COALESCE(h.qty_held, 0))
           END                                  AS wanted,
           COALESCE(h.qty_held, 0)              AS held
    FROM wanted w
    FULL JOIN held h ON h.product_id = w.product_id
    ORDER BY 1
  LOOP
    CONTINUE WHEN v_row.wanted = v_row.held;

    v_moved := 0;

    SELECT GREATEST(COALESCE(p.stock_count, 0), COALESCE(p.quantity, 0))
      INTO v_eff
    FROM public.products p
    WHERE p.id = v_row.product_id
    FOR UPDATE;

    IF FOUND THEN
      v_eff := GREATEST(v_eff, 0);

      IF v_row.wanted > v_row.held THEN
        -- Take, clamped: never below 0, never a refusal (see header).
        v_moved := LEAST(v_row.wanted - v_row.held, v_eff);
      ELSE
        -- Give back (v_moved is negative).
        v_moved := v_row.wanted - v_row.held;
      END IF;

      IF v_moved <> 0 THEN
        UPDATE public.products
        SET stock_count = v_eff - v_moved,
            quantity    = v_eff - v_moved
        WHERE id = v_row.product_id;
      END IF;
    ELSIF v_row.wanted < v_row.held THEN
      -- Product deleted: there is no shelf to give back to; drop the hold.
      v_moved := v_row.wanted - v_row.held;
    END IF;

    v_held := v_row.held + v_moved;

    IF v_held > 0 THEN
      INSERT INTO public.order_stock_holds (order_id, product_id, qty_held, updated_at)
      VALUES (p_order_id, v_row.product_id, v_held, now())
      ON CONFLICT (order_id, product_id)
      DO UPDATE SET qty_held = EXCLUDED.qty_held, updated_at = EXCLUDED.updated_at;
    ELSE
      DELETE FROM public.order_stock_holds
      WHERE order_id = p_order_id
        AND product_id = v_row.product_id;
    END IF;
  END LOOP;
END;
$$;

COMMENT ON FUNCTION public.order_stock_sync(UUID) IS
  'Makes the stock an order holds match its order_items: wanted = sum of line quantities per product while the order is not cancelled. Cancelled: wanted = units on SERVED cafe rounds (cafe_rounds.served_at, via cafe_round_lines), capped at what the order already holds, so a cancel only gives back and served drinks stay used; 0 for marketplace orders, unserved rounds and lines with no round. Gone: 0. Takes (clamped at the effective stock, never raising) or gives back the difference, sets stock_count and quantity to the same value, and records it in order_stock_holds. Idempotent. Orders created before order_stock_settings.installed_at are skipped. Called only by triggers.';

-- ── 5. Trigger functions ────────────────────────────────────────────────────

CREATE OR REPLACE FUNCTION public.order_items_sync_stock()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_order_id UUID;
BEGIN
  IF TG_OP = 'INSERT' THEN
    FOR v_order_id IN
      SELECT DISTINCT n.order_id FROM new_rows n WHERE n.order_id IS NOT NULL ORDER BY 1
    LOOP
      PERFORM public.order_stock_sync(v_order_id);
    END LOOP;
  ELSIF TG_OP = 'UPDATE' THEN
    FOR v_order_id IN
      SELECT u.order_id
      FROM (
        SELECT n.order_id FROM new_rows n
        UNION
        SELECT o.order_id FROM old_rows o
      ) u
      WHERE u.order_id IS NOT NULL
      ORDER BY 1
    LOOP
      PERFORM public.order_stock_sync(v_order_id);
    END LOOP;
  ELSIF TG_OP = 'DELETE' THEN
    FOR v_order_id IN
      SELECT DISTINCT o.order_id FROM old_rows o WHERE o.order_id IS NOT NULL ORDER BY 1
    LOOP
      PERFORM public.order_stock_sync(v_order_id);
    END LOOP;
  END IF;

  RETURN NULL;
END;
$$;

COMMENT ON FUNCTION public.order_items_sync_stock() IS
  'Statement-level AFTER trigger on order_items (INSERT, UPDATE, DELETE, each with transition tables): calls order_stock_sync once per distinct order the statement touched.';

CREATE OR REPLACE FUNCTION public.orders_sync_stock_on_status()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
BEGIN
  PERFORM public.order_stock_sync(NEW.id);
  RETURN NULL;
END;
$$;

COMMENT ON FUNCTION public.orders_sync_stock_on_status() IS
  'AFTER UPDATE OF status on orders, per row, only when the order moves into or out of cancelled: on a cancel gives back everything the order holds except the units on served cafe rounds (a replay moves nothing: the hold already equals the served quantity and a cancelled order never takes); re-takes the bill, clamped, if it ever leaves cancelled.';

-- Owner postgres, no client EXECUTE. Trigger functions need no EXECUTE grant
-- to fire; order_stock_sync must never be callable through PostgREST.
DO $$
BEGIN
  EXECUTE 'ALTER FUNCTION public.order_stock_sync(UUID) OWNER TO postgres';
  EXECUTE 'ALTER FUNCTION public.order_items_sync_stock() OWNER TO postgres';
  EXECUTE 'ALTER FUNCTION public.orders_sync_stock_on_status() OWNER TO postgres';
EXCEPTION WHEN insufficient_privilege OR undefined_object THEN
  RAISE NOTICE 'Could not set owner postgres on the stock functions; they keep the applying role as owner.';
END $$;

REVOKE ALL ON FUNCTION public.order_stock_sync(UUID) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.order_items_sync_stock() FROM PUBLIC;
REVOKE ALL ON FUNCTION public.orders_sync_stock_on_status() FROM PUBLIC;

DO $$
BEGIN
  EXECUTE 'REVOKE ALL ON FUNCTION public.order_stock_sync(UUID) FROM anon, authenticated';
  EXECUTE 'REVOKE ALL ON FUNCTION public.order_items_sync_stock() FROM anon, authenticated';
  EXECUTE 'REVOKE ALL ON FUNCTION public.orders_sync_stock_on_status() FROM anon, authenticated';
EXCEPTION WHEN undefined_object THEN
  RAISE NOTICE 'Roles anon/authenticated not present; skipped the REVOKE.';
END $$;

-- ── 6. Triggers ─────────────────────────────────────────────────────────────
-- PostgreSQL allows transition tables only on a single-event trigger with no
-- column list, hence three order_items triggers. The orders trigger's WHEN
-- uses built-ins only, so a client's direct UPDATE of orders never needs
-- EXECUTE on one of this file's functions.

DROP TRIGGER IF EXISTS order_items_stock_on_insert ON public.order_items;
CREATE TRIGGER order_items_stock_on_insert
  AFTER INSERT ON public.order_items
  REFERENCING NEW TABLE AS new_rows
  FOR EACH STATEMENT
  EXECUTE PROCEDURE public.order_items_sync_stock();

DROP TRIGGER IF EXISTS order_items_stock_on_update ON public.order_items;
CREATE TRIGGER order_items_stock_on_update
  AFTER UPDATE ON public.order_items
  REFERENCING OLD TABLE AS old_rows NEW TABLE AS new_rows
  FOR EACH STATEMENT
  EXECUTE PROCEDURE public.order_items_sync_stock();

DROP TRIGGER IF EXISTS order_items_stock_on_delete ON public.order_items;
CREATE TRIGGER order_items_stock_on_delete
  AFTER DELETE ON public.order_items
  REFERENCING OLD TABLE AS old_rows
  FOR EACH STATEMENT
  EXECUTE PROCEDURE public.order_items_sync_stock();

DROP TRIGGER IF EXISTS orders_stock_on_cancel ON public.orders;
CREATE TRIGGER orders_stock_on_cancel
  AFTER UPDATE OF status ON public.orders
  FOR EACH ROW
  WHEN (
    (lower(btrim(COALESCE(OLD.status, ''))) IN ('cancelled', 'canceled'))
    IS DISTINCT FROM
    (lower(btrim(COALESCE(NEW.status, ''))) IN ('cancelled', 'canceled'))
  )
  EXECUTE PROCEDURE public.orders_sync_stock_on_status();

-- ── 7. Closing assertion ────────────────────────────────────────────────────

DO $$
DECLARE
  v_count INTEGER;
BEGIN
  SELECT count(*) INTO v_count
  FROM pg_trigger t
  WHERE NOT t.tgisinternal
    AND t.tgenabled <> 'D'
    AND (
      (t.tgrelid = 'public.order_items'::regclass AND t.tgname IN (
        'order_items_stock_on_insert', 'order_items_stock_on_update', 'order_items_stock_on_delete'))
      OR (t.tgrelid = 'public.orders'::regclass AND t.tgname = 'orders_stock_on_cancel')
    );
  IF v_count <> 4 THEN
    RAISE EXCEPTION 'orders_reduce_stock aborted: expected 4 enabled triggers, found %.', v_count;
  END IF;

  SELECT count(*) INTO v_count
  FROM pg_proc p
  JOIN pg_namespace n ON n.oid = p.pronamespace
  WHERE n.nspname = 'public'
    AND p.proname IN ('order_stock_sync', 'order_items_sync_stock', 'orders_sync_stock_on_status')
    AND p.prosecdef;
  IF v_count <> 3 THEN
    RAISE EXCEPTION 'orders_reduce_stock aborted: expected 3 SECURITY DEFINER functions, found %.', v_count;
  END IF;

  IF EXISTS (
    SELECT 1
    FROM pg_roles r
    WHERE r.rolname IN ('anon', 'authenticated')
      AND has_function_privilege(r.oid, 'public.order_stock_sync(uuid)', 'EXECUTE')
  ) THEN
    RAISE EXCEPTION 'orders_reduce_stock aborted: a client role can EXECUTE order_stock_sync.';
  END IF;

  IF EXISTS (
    SELECT 1
    FROM pg_class c
    WHERE c.oid IN ('public.order_stock_holds'::regclass, 'public.order_stock_settings'::regclass)
      AND NOT c.relrowsecurity
  ) OR EXISTS (
    SELECT 1 FROM pg_policies
    WHERE schemaname = 'public'
      AND tablename IN ('order_stock_holds', 'order_stock_settings')
  ) THEN
    RAISE EXCEPTION 'orders_reduce_stock aborted: the stock ledger tables must have RLS on and no policy.';
  END IF;
END $$;

COMMIT;

-- ============================================================
-- READ-ONLY CHECKS after apply (run each on its own)
-- ============================================================
--
-- 1. The start time (orders created before it never move stock):
--      select installed_at from public.order_stock_settings;
--
-- 2. The four triggers, enabled:
--      select tgrelid::regclass, tgname, tgenabled
--      from pg_trigger
--      where tgname in ('order_items_stock_on_insert', 'order_items_stock_on_update',
--                       'order_items_stock_on_delete', 'orders_stock_on_cancel');
--
-- 3. No client can call the sync or read the ledger (all false):
--      select has_function_privilege('authenticated', 'public.order_stock_sync(uuid)', 'EXECUTE'),
--             has_function_privilege('anon', 'public.order_stock_sync(uuid)', 'EXECUTE'),
--             has_table_privilege('authenticated', 'public.order_stock_holds', 'SELECT'),
--             has_table_privilege('anon', 'public.order_stock_holds', 'SELECT');
--
-- 4. Holds agree with the lines (expect zero rows). A café tab that outsold
--    its stock legitimately holds less than it wants; those rows show
--    held < wanted with the product at 0, and nothing else should appear:
--      with w as (
--        select i.order_id, i.product_id, sum(i.quantity) as wanted
--        from public.order_items i
--        join public.orders o on o.id = i.order_id
--        where o.created_at >= (select installed_at from public.order_stock_settings)
--          and lower(btrim(o.status)) not in ('cancelled', 'canceled')
--        group by 1, 2
--      )
--      select coalesce(w.order_id, h.order_id) as order_id,
--             coalesce(w.product_id, h.product_id) as product_id,
--             w.wanted, h.qty_held,
--             greatest(coalesce(p.stock_count, 0), coalesce(p.quantity, 0)) as shelf
--      from w
--      full join public.order_stock_holds h
--        on h.order_id = w.order_id and h.product_id = w.product_id
--      left join public.products p on p.id = coalesce(w.product_id, h.product_id)
--      where coalesce(w.wanted, 0) <> coalesce(h.qty_held, 0)
--        and not (coalesce(h.qty_held, 0) < coalesce(w.wanted, 0)
--                 and greatest(coalesce(p.stock_count, 0), coalesce(p.quantity, 0)) = 0);
--
-- 5. A cancelled order holds no more than its served café rounds (expect zero
--    rows). Any hold on a cancelled marketplace order, or on a product with
--    no served line, shows here with served = 0. (Needs 20260920_cafe_rounds;
--    without it, run the 2026-11-30 form: any hold on a cancelled order.)
--      with s as (
--        select l.order_id, l.product_id, sum(l.quantity) as served
--        from public.cafe_round_lines l
--        join public.cafe_rounds r on r.id = l.round_id
--        where r.served_at is not null and r.cancelled_at is null
--          and l.product_id is not null
--        group by 1, 2
--      )
--      select h.order_id, h.product_id, h.qty_held, coalesce(s.served, 0) as served
--      from public.order_stock_holds h
--      join public.orders o on o.id = h.order_id
--      left join s on s.order_id = h.order_id and s.product_id = h.product_id
--      where lower(btrim(o.status)) in ('cancelled', 'canceled')
--        and h.qty_held > coalesce(s.served, 0);
--
-- 5b. Cancelled tabs that kept served stock (information, not a fault):
--      select h.order_id, h.product_id, h.qty_held
--      from public.order_stock_holds h
--      join public.orders o on o.id = h.order_id
--      where lower(btrim(o.status)) in ('cancelled', 'canceled');
--
-- 6. stock_count and quantity agree on every product an order has touched
--    (expect zero rows):
--      select p.id, p.stock_count, p.quantity
--      from public.products p
--      where p.id in (select product_id from public.order_stock_holds)
--        and p.stock_count is distinct from p.quantity;
--
-- ============================================================
-- MANUAL TEST (signed in, on a test store)
-- ============================================================
--
-- A. Marketplace. Give a DELIVERY product stock 5 (product form). Buy 2
--    (cart checkout or Buy now). Expect stock 3 in the product form and in
--      select stock_count, quantity from public.products where id = '<product>';
--    and one row qty_held = 2 in order_stock_holds for that order.
-- B. Cancel that order (shopper from My orders, or the store). Expect stock 5
--    and no hold row. Cancel again (replay): stock stays 5.
-- C. Out of stock. Set stock 1; open two sessions, Buy now 1 in both at once.
--    One order succeeds, the other gets the existing "out of stock" message;
--    stock ends at 0, never below.
-- D. Café. Give an IN_STORE item stock 3. Send a round of 2 from the till:
--    stock 1. Send a second round of 2 on the same tab: stock 0, the tab holds
--    3 (not 4), and, once 20260920_cafe_item_options is applied, the item
--    shows Off. Serve neither round. Cancel the tab with a reason: stock 3,
--    no hold row, the item stays Off until the owner turns it back on with
--    its stock.
-- E. Completing or delivering an order changes nothing.
-- F. Walkout (needs 20260920_cafe_rounds and 20260922_pos_close_tab). Give an
--    IN_STORE item stock 10. Send round 1 of 2 and round 2 of 3 on one tab:
--    stock 5, hold 5. Mark round 1 served (wall or tab), leave round 2 open.
--    Cancel the tab with a reason (walkout): stock 8, one hold row of 2 for
--    that order (check 5 returns nothing, 5b lists it). Replay the cancel:
--    "already cancelled", stock stays 8. Mark round 2 served after the
--    cancel: it is stamped, stock stays 8, hold stays 2.
-- G. Walkout with everything served: two rounds, both served, cancel: stock
--    unchanged (5), hold 5.
