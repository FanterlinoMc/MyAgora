-- ============================================================
-- 20260918_order_status_server_only.sql
-- ============================================================
-- CTO-approved, Wave B (docs/engineering/STATUS.md §1.7, 2026-09-17).
--
-- ⚠ APPLY ONLY AFTER THE POS RELEASE THAT CALLS pos_set_order_status. ⚠
--
-- Goal: no client can change `orders.status` directly. Today
-- `orders_user_access` (init_schema:523-526) is FOR ALL USING (shopper OR
-- store owner) with no WITH CHECK and no column list, so a shopper can PATCH
-- their own order to any status through PostgREST, e.g. `delivered`, which
-- then makes their next review of that store `is_verified`
-- (set_review_verified_purchase, 20260907_improve_reviews.sql).
--
-- ── 1. What the café till writes (read from lib/systems/, 2026-09-17) ──────
--
-- Every till write goes through CoffeeShopService.updateOrderStatus
-- (servicescoffee_shop_service.dart) -> OrderRepository.updateOrderStatus, a
-- direct `orders` UPDATE of `status`. Callers, all signed in as the STORE
-- OWNER (the till); no guest screen writes status:
--   wall_display.dart     ticket buttons "Ready" / "Preparing" for every order
--                         on a table (`_updateAllOrdersStatus`), "Clear"
--                         (= completed), and a long-press sheet offering
--                         pending / preparing / ready / completed, any of them
--                         except the current one
--   table_management_grid.dart  per order, while not completed/cancelled:
--                         "Preparing" (unless preparing), "Ready" (unless
--                         ready), "Complete"
--   CoffeeShopService.clearTable  completed, for every open order of a table
-- The client treats completed and cancelled as closed (`_activeStatus`), maps a
-- stored `delivered` to completed, and anything unknown to pending.
--
-- These values are NOT on the marketplace ladder: `order_status_rank`
-- (20260912_order_status_ladder.sql) has no `ready` and no `completed` rung,
-- so `marketplace_set_order_status` answers `invalid_status` to almost every
-- till tap, and it is forward-only while the till moves orders back (a `ready`
-- order is sent back to `preparing` by the ticket button or the sheet). Hence
-- a separate function.
--
-- ── 2. The café ladder (derived from the UI above, not invented) ────────────
--
--   open states:   pending, confirmed, preparing, ready
--                  (plus any legacy value outside every list, which the till
--                  shows as pending)
--   closed states: completed, cancelled, delivered (the till shows delivered
--                  as completed)
--
--   targets accepted: pending, preparing, ready, completed, cancelled
--     * open  -> pending | preparing | ready   free, in either direction, as the
--                                             till does today
--     * open  -> completed | cancelled         closes the order
--     * same status as stored                 success, nothing written, a warning
--                                             (safe replay)
--     * closed -> anything else               refused, `order_finalized`
--   `confirmed` is not accepted as a target: no till button writes it (it is
--   still an open state when stored). `cancelled` is accepted although no
--   button sends it yet: it is the close the client already handles.
--
-- Who: only the owner of the order's store (`stores.owner_id =
-- auth.uid()::text`). Which orders: café or table orders only, tested exactly
-- as `CoffeeShopService._isInStoreRow` does: order_type 'in_store', or
-- metadata.source 'pos_in_store', or metadata.table_id / metadata.tableId set.
-- A marketplace order is refused with `not_cafe_order`
-- (use marketplace_set_order_status).
--
-- The `table_orders` mirror row (id = order id) gets the same status mapping
-- the client writes (open / closed / cancelled) in the same transaction. The
-- `tables` row (status, metadata.active_order_id) stays the client's job:
-- it depends on the table's other open orders, and the owner can still write
-- `tables` directly.
--
-- ── 3. The guard ────────────────────────────────────────────────────────────
--
-- BEFORE UPDATE row trigger `orders_guard_status`, SECURITY INVOKER (it must
-- see the caller's role), the pattern of 20260917_guard_derived_counts.sql:
-- when `current_user` is anon or authenticated, NEW.status := OLD.status.
-- Coerce, never raise: a stale model upsert that carries `status` still saves
-- its other columns. Every legitimate writer is a SECURITY DEFINER function
-- owned by postgres, and runs as postgres:
--   marketplace_checkout, marketplace_checkout_single_product  (INSERT, then
--     UPDATE status = 'confirmed', 20260916_checkout_server_fee_and_address)
--   marketplace_set_order_status  (20260912_order_status_ladder)
--   pos_submit_order              (20260915; never changes an existing status)
--   pos_set_order_status          (this file)
-- Block 1 verifies each of those is SECURITY DEFINER and owned by postgres
-- and stops the file otherwise: their ALTER OWNER statements ran inside
-- exception handlers that only raised a NOTICE.
--
-- UPDATE only. INSERT is not guarded here (a client inserting its own order
-- row with any status is still possible through orders_user_access; see the
-- report, proposed as a follow-up).
--
-- ── 4. Direct client writers of orders.status (grep of lib/, 2026-09-17) ───
--
--   LIVE   OrderRepository.updateOrderStatus: the till, via
--          CoffeeShopService.updateOrderStatus (wall_display.dart,
--          table_management_grid.dart, clearTable). MUST move to
--          pos_set_order_status before this file is applied.
--   FALLBACK  OrderRepository._setOrderStatusDirectly: used by setOrderStatus
--          only when marketplace_set_order_status is missing (it is applied).
--          After this file it would report success with the status unchanged.
--   FALLBACK  CoffeeShopService._createOrderDirect `orders` upsert: only when
--          pos_submit_order is missing (applied). New rows are INSERTs (not
--          guarded); on an existing row the stored status is kept, which is
--          what that code intends anyway.
--   DEAD   OrderRepository.cancelOrder (no caller); updateOrderStatusProvider
--          (order_cart_provider.dart, no consumer).
--   INSERT OrderRepository.createOrder writes status 'pending' on insert (not
--          affected).
--   `table_orders.status` is another table and is not guarded:
--          `_upsertTableOrder` keeps working.
--
-- ── 5. What breaks if this is applied BEFORE the pos release ────────────────
--
-- Every till status tap silently does nothing. OrderRepository.updateOrderStatus
-- sends the PATCH with returnData: false, PostgREST answers 204, the guard has
-- kept the old status, and no error reaches the screen: the snackbar still
-- says the order was marked. The order stays pending/preparing on the wall
-- display and the floor grid. The client then writes `table_orders` as closed
-- and, for Complete/Clear, sets the table `available` and drops
-- metadata.active_order_id, while the order itself is still open: the table
-- looks free, its orders reappear on the next read, and completed café
-- revenue never reaches the analytics (which count settled statuses).
-- Marketplace orders are unaffected (they go through marketplace_set_order_status).
--
-- One transaction; re-runnable (CREATE OR REPLACE, DROP ... IF EXISTS).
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
    ('orders', 'id'), ('orders', 'user_id'), ('orders', 'store_id'),
    ('orders', 'status'), ('orders', 'order_number'), ('orders', 'order_type'),
    ('orders', 'metadata'), ('orders', 'updated_at'),
    ('stores', 'id'), ('stores', 'owner_id'),
    ('table_orders', 'id'), ('table_orders', 'status'), ('table_orders', 'updated_at')
  ) AS req (t, c)
  WHERE NOT EXISTS (
    SELECT 1 FROM information_schema.columns ic
    WHERE ic.table_schema = 'public'
      AND ic.table_name = req.t
      AND ic.column_name = req.c
  );
  IF v_missing IS NOT NULL THEN
    RAISE EXCEPTION 'order_status_server_only aborted: missing column(s): %', v_missing;
  END IF;

  -- Each legitimate writer must exist.
  SELECT string_agg(f.name, ', ')
    INTO v_missing
  FROM (VALUES
    ('marketplace_checkout'),
    ('marketplace_checkout_single_product'),
    ('marketplace_set_order_status'),
    ('pos_submit_order')
  ) AS f (name)
  WHERE NOT EXISTS (
    SELECT 1 FROM pg_proc p
    JOIN pg_namespace n ON n.oid = p.pronamespace
    WHERE n.nspname = 'public' AND p.proname = f.name
  );
  IF v_missing IS NOT NULL THEN
    RAISE EXCEPTION 'order_status_server_only aborted: missing function(s): %', v_missing;
  END IF;

  -- ...and EVERY overload of them must run as postgres, or the guard would
  -- freeze the status it writes.
  SELECT string_agg(
           format('%s (security definer: %s, owner: %s)',
                  p.oid::regprocedure, p.prosecdef, pg_get_userbyid(p.proowner)),
           '; ')
    INTO v_bad
  FROM pg_proc p
  JOIN pg_namespace n ON n.oid = p.pronamespace
  WHERE n.nspname = 'public'
    AND p.proname IN ('marketplace_checkout',
                      'marketplace_checkout_single_product',
                      'marketplace_set_order_status',
                      'pos_submit_order')
    AND (NOT p.prosecdef OR pg_get_userbyid(p.proowner) <> 'postgres');
  IF v_bad IS NOT NULL THEN
    RAISE EXCEPTION 'order_status_server_only aborted: these writers would be frozen by the guard: %', v_bad;
  END IF;

  -- Any other function that updates orders.status with a client's rights.
  -- The regex is approximate, so this reports and does not abort.
  SELECT string_agg(p.oid::regprocedure::text, ', ')
    INTO v_bad
  FROM pg_proc p
  JOIN pg_namespace n ON n.oid = p.pronamespace
  WHERE n.nspname = 'public'
    AND (NOT p.prosecdef OR pg_get_userbyid(p.proowner) IN ('anon', 'authenticated'))
    AND p.prosrc ~* 'update\s+(public\.)?orders\M'
    AND p.prosrc ~* '\mstatus\M';
  IF v_bad IS NOT NULL THEN
    RAISE NOTICE 'Invoker-rights function(s) update orders.status; their status writes will be ignored when called by a client: %', v_bad;
  END IF;

  -- Other BEFORE UPDATE row triggers on orders (the guard sorts as
  -- orders_guard_status; one sorting earlier that reads status sees the
  -- client's value).
  SELECT string_agg(t.tgname, ', ' ORDER BY t.tgname)
    INTO v_bad
  FROM pg_trigger t
  WHERE t.tgrelid = 'public.orders'::regclass
    AND NOT t.tgisinternal
    AND (t.tgtype & 1) = 1          -- ROW
    AND (t.tgtype & 2) = 2          -- BEFORE
    AND t.tgname <> 'orders_guard_status';
  IF v_bad IS NOT NULL THEN
    RAISE NOTICE 'Other BEFORE ROW trigger(s) on orders: %. Check none derives anything from status.', v_bad;
  END IF;
END $$;


-- ── 2. pos_set_order_status ─────────────────────────────────────────────────

-- No earlier version exists; drop any overload anyway (PGRST203).
DO $$
DECLARE
  v_sig TEXT;
BEGIN
  FOR v_sig IN
    SELECT p.oid::regprocedure::text
    FROM pg_proc p
    JOIN pg_namespace n ON n.oid = p.pronamespace
    WHERE n.nspname = 'public' AND p.proname = 'pos_set_order_status'
  LOOP
    EXECUTE 'DROP FUNCTION IF EXISTS ' || v_sig;
  END LOOP;
END $$;

CREATE OR REPLACE FUNCTION public.pos_set_order_status(
  p_order_id UUID,
  p_status TEXT
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_uid       UUID := auth.uid();
  v_target    TEXT := lower(btrim(COALESCE(p_status, '')));
  v_order     public.orders%ROWTYPE;
  v_current   TEXT;
  v_is_owner  BOOLEAN := FALSE;
  v_is_cafe   BOOLEAN := FALSE;
  v_table_id  TEXT;
  v_mirror    TEXT;
BEGIN
  IF v_uid IS NULL THEN
    RETURN jsonb_build_object(
      'success', false, 'status', 'error', 'data', NULL, 'warnings', '[]'::jsonb,
      'error', jsonb_build_object(
        'code', 'unauthorized',
        'message', 'You are not signed in.',
        'action', 'Sign in again before retrying.'));
  END IF;

  IF v_target NOT IN ('pending', 'preparing', 'ready', 'completed', 'cancelled') THEN
    RETURN jsonb_build_object(
      'success', false, 'status', 'error', 'data', NULL, 'warnings', '[]'::jsonb,
      'error', jsonb_build_object(
        'code', 'invalid_status',
        'message', 'That is not a status a café order can be set to.',
        'action', 'Use pending, preparing, ready, completed or cancelled.'));
  END IF;

  IF p_order_id IS NULL THEN
    RETURN jsonb_build_object(
      'success', false, 'status', 'error', 'data', NULL, 'warnings', '[]'::jsonb,
      'error', jsonb_build_object(
        'code', 'order_missing',
        'message', 'This order no longer exists.',
        'action', 'Refresh the orders list.'));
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
        'message', 'This order no longer exists.',
        'action', 'Refresh the orders list.'));
  END IF;

  -- stores.owner_id is TEXT, auth.uid() is UUID.
  v_is_owner := EXISTS (
    SELECT 1 FROM public.stores s
    WHERE s.id = v_order.store_id
      AND s.owner_id = v_uid::text
  );

  IF NOT v_is_owner THEN
    RETURN jsonb_build_object(
      'success', false, 'status', 'error', 'data', NULL, 'warnings', '[]'::jsonb,
      'error', jsonb_build_object(
        'code', 'store_only',
        'message', 'Only the store can change this order''s status.',
        'action', 'Sign in with the store''s account.'));
  END IF;

  -- Same test as CoffeeShopService._isInStoreRow.
  v_table_id := NULLIF(btrim(COALESCE(v_order.metadata->>'table_id',
                                      v_order.metadata->>'tableId', '')), '');
  v_is_cafe := lower(btrim(COALESCE(v_order.order_type, ''))) = 'in_store'
            OR COALESCE(v_order.metadata->>'source', '') = 'pos_in_store'
            OR v_table_id IS NOT NULL;

  IF NOT v_is_cafe THEN
    RETURN jsonb_build_object(
      'success', false, 'status', 'error', 'data', NULL, 'warnings', '[]'::jsonb,
      'error', jsonb_build_object(
        'code', 'not_cafe_order',
        'message', 'This is not a café or table order.',
        'action', 'Update it from the store''s orders screen.'));
  END IF;

  v_current := lower(btrim(COALESCE(v_order.status, '')));

  -- Replay: nothing to write.
  IF v_current = v_target THEN
    RETURN jsonb_build_object(
      'success', true, 'status', 'success', 'error', NULL,
      'warnings', jsonb_build_array('The order was already in that state.'),
      'data', jsonb_build_object(
        'id', v_order.id,
        'order_number', v_order.order_number,
        'store_id', v_order.store_id,
        'table_id', v_table_id,
        'status', v_order.status,
        'previous_status', v_order.status,
        'updated_at', v_order.updated_at));
  END IF;

  IF v_current IN ('completed', 'cancelled', 'delivered') THEN
    RETURN jsonb_build_object(
      'success', false, 'status', 'error', 'data', NULL, 'warnings', '[]'::jsonb,
      'error', jsonb_build_object(
        'code', 'order_finalized',
        'message', 'This order is already closed.',
        'action', 'A closed order cannot change state again.'));
  END IF;

  -- Open -> any accepted target. set_orders_updated_at stamps updated_at.
  UPDATE public.orders
  SET status = v_target
  WHERE id = p_order_id
  RETURNING * INTO v_order;

  -- The table_orders mirror, as CoffeeShopService.updateOrderStatus writes it.
  v_mirror := CASE v_target
                WHEN 'completed' THEN 'closed'
                WHEN 'cancelled' THEN 'cancelled'
                ELSE 'open'
              END;
  UPDATE public.table_orders
  SET status = v_mirror,
      updated_at = now()
  WHERE id = p_order_id
    AND status IS DISTINCT FROM v_mirror;

  RETURN jsonb_build_object(
    'success', true, 'status', 'success', 'error', NULL, 'warnings', '[]'::jsonb,
    'data', jsonb_build_object(
      'id', v_order.id,
      'order_number', v_order.order_number,
      'store_id', v_order.store_id,
      'table_id', v_table_id,
      'status', v_order.status,
      'previous_status', v_current,
      'updated_at', v_order.updated_at));
EXCEPTION
  WHEN OTHERS THEN
    RETURN jsonb_build_object(
      'success', false, 'status', 'error', 'data', NULL, 'warnings', '[]'::jsonb,
      'error', jsonb_build_object(
        'code', 'pos_order_status_internal_failure',
        'message', 'The order status could not be changed.',
        'action', 'Nothing was changed. Refresh the order and try again.',
        'sqlstate', SQLSTATE));
END;
$$;

-- Not inside an exception handler: if this fails the file stops.
ALTER FUNCTION public.pos_set_order_status(UUID, TEXT) OWNER TO postgres;

REVOKE ALL ON FUNCTION public.pos_set_order_status(UUID, TEXT) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.pos_set_order_status(UUID, TEXT) FROM anon;
GRANT EXECUTE ON FUNCTION public.pos_set_order_status(UUID, TEXT) TO authenticated;

COMMENT ON FUNCTION public.pos_set_order_status(UUID, TEXT) IS
  'Café/table order status, store owner only. Open (pending/confirmed/preparing/ready) -> pending|preparing|ready|completed|cancelled; closed (completed/cancelled/delivered) is final. 20260918_order_status_server_only.sql';


-- ── 3. The guard ────────────────────────────────────────────────────────────

CREATE OR REPLACE FUNCTION public.guard_orders_status()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = public, pg_temp
AS $$
BEGIN
  IF current_user::text NOT IN ('anon', 'authenticated') THEN
    RETURN NEW;
  END IF;

  NEW.status := OLD.status;
  RETURN NEW;
END;
$$;

COMMENT ON FUNCTION public.guard_orders_status() IS
  'BEFORE UPDATE on orders: anon/authenticated cannot change status; server functions (SECURITY DEFINER, owner postgres) can. 20260918_order_status_server_only.sql';

DROP TRIGGER IF EXISTS orders_guard_status ON public.orders;
CREATE TRIGGER orders_guard_status
  BEFORE UPDATE ON public.orders
  FOR EACH ROW
  EXECUTE FUNCTION public.guard_orders_status();


-- ── 4. Closing assertion ────────────────────────────────────────────────────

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
      (p.proname = 'pos_set_order_status'
       AND (NOT p.prosecdef OR pg_get_userbyid(p.proowner) <> 'postgres'))
      OR (p.proname = 'guard_orders_status' AND p.prosecdef)
    );
  IF v_bad IS NOT NULL THEN
    RAISE EXCEPTION 'order_status_server_only aborted: wrong rights: %', v_bad;
  END IF;

  IF (SELECT count(*) FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace
      WHERE n.nspname = 'public' AND p.proname = 'pos_set_order_status') <> 1 THEN
    RAISE EXCEPTION 'order_status_server_only aborted: pos_set_order_status must have exactly one signature (PGRST203)';
  END IF;
END $$;

COMMIT;

NOTIFY pgrst, 'reload schema';


-- ============================================================
-- READ-ONLY CHECKS, after applying (run one at a time)
-- ============================================================
--
-- 1. One function, definer, owner postgres, EXECUTE for authenticated only:
--      SELECT p.oid::regprocedure, p.prosecdef, pg_get_userbyid(p.proowner),
--             p.proconfig, p.proacl
--      FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace
--      WHERE n.nspname = 'public' AND p.proname = 'pos_set_order_status';
--    Expect 1 row: true, postgres, {search_path=public, pg_temp}, an ACL with
--    authenticated=X and no anon / no bare =X (PUBLIC).
--
-- 2. The guard is an invoker function behind an enabled BEFORE UPDATE trigger:
--      SELECT tgname, tgenabled, tgtype FROM pg_trigger
--      WHERE tgrelid = 'public.orders'::regclass AND tgname = 'orders_guard_status';
--    Expect 1 row, tgenabled 'O', tgtype 19 (ROW + BEFORE + UPDATE).
--
-- 3. Every status writer still runs as postgres:
--      SELECT p.oid::regprocedure, p.prosecdef, pg_get_userbyid(p.proowner)
--      FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace
--      WHERE n.nspname = 'public'
--        AND p.proname IN ('marketplace_checkout', 'marketplace_checkout_single_product',
--                          'marketplace_set_order_status', 'pos_submit_order',
--                          'pos_set_order_status');
--    Expect prosecdef true and owner postgres on every row.
--
-- 4. Statuses in use by café orders (expect only the values in the header):
--      SELECT lower(btrim(status)), count(*) FROM public.orders
--      WHERE order_type = 'in_store' OR metadata ? 'table_id'
--      GROUP BY 1 ORDER BY 2 DESC;
--
-- SIGNED-IN TESTS (writes; not read-only), from the app's session:
--   a. As a shopper: PATCH /rest/v1/orders?id=eq.<own order> {"status":"delivered"}
--      -> the row comes back with its old status.
--   b. At the till (store owner): Preparing / Ready / Complete on a café order
--      -> the status moves; table_orders.status follows (open / closed).
--   c. Ready -> Preparing at the till -> allowed.
--   d. Complete, then any other status on that order -> order_finalized.
--   e. pos_set_order_status on a marketplace (delivery) order -> not_cafe_order.
--   f. A store owner marks a marketplace order Out for delivery
--      (marketplace_set_order_status) -> still works.
--   g. Checkout -> the new order is 'confirmed' (the checkout's UPDATE passes).
-- ============================================================
