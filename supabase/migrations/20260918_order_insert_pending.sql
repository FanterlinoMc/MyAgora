-- ============================================================
-- 20260918_order_insert_pending.sql
-- ============================================================
-- CTO decision, 2026-09-17: an order created by a client always starts as
-- pending.
--
-- Goal: a direct INSERT into public.orders by anon or authenticated
-- (PostgREST) cannot store any status except 'pending'. Today
-- `orders_user_access` (init_schema:523-526) is FOR ALL USING (shopper OR
-- store owner) with no WITH CHECK and no column list, so a shopper can
-- POST /rest/v1/orders {"user_id": <self>, "store_id": <any>, "status":
-- "delivered"}. Their next review of that store is then `is_verified`
-- (set_review_verified_purchase, 20260907_improve_reviews.sql, which looks for
-- a 'delivered' order of that user at that store). The UPDATE half of the hole
-- is closed by 20260918_order_status_server_only.sql; this file closes the
-- INSERT half.
--
-- ── 1. Server writers that INSERT into orders (grep of supabase/, 2026-09-17) ─
--
--   marketplace_checkout                 INSERT 'pending', then UPDATE to
--   marketplace_checkout_single_product  'confirmed' in the same call
--                                        (0912 add_order_delivery_fee, 0916
--                                        checkout_server_fee_and_address,
--                                        0918 checkout_rounding_location)
--   pos_submit_order                     INSERT 'pending' for a new order; an
--                                        attached order is not re-inserted
--                                        (20260915_pos_submit_order.sql)
-- Older bodies (20260318_marketplace_reliability, 20260320_add_direct_product_
-- checkout) were replaced by the 0912 DROP + CREATE. All are SECURITY DEFINER
-- and owned by postgres, so they run as postgres and the guard below lets
-- them through. None of them inserts anything but 'pending' anyway. Block 1
-- stops the file if any overload of those three is not SECURITY DEFINER owned
-- by postgres (their ALTER OWNER statements ran inside exception handlers that
-- only raised a NOTICE), and reports any other function whose body inserts
-- into orders with a client's rights.
--
-- ── 2. Direct client INSERT paths into orders (grep of lib/, 2026-09-17) ────
--
--   DORMANT  CoffeeShopService._createOrderDirect (servicescoffee_shop_service
--            .dart): an `orders` UPSERT (onConflict id), reached only when
--            pos_submit_order answers PGRST202/PGRST203/42883. It is applied,
--            so this path does not run. It sends status 'pending' for a new
--            order, and the stored (open) status for a round added to an open
--            order.
--   DEAD     OrderRepository.createOrder: INSERT with the caller's `status`.
--            Callers: `createOrderProvider` (order_cart_provider.dart, sends
--            'pending', no consumer) and `placeOrder` (change_notifiiers.dart,
--            sends `_orderStatus`, default 'pending'; neither `placeOrder` nor
--            `changeOrderStatus` has a caller).
--   LIVE     checkout.dart `_placeOrder` -> OrderRepository.checkoutCart /
--            checkoutSingleProduct -> the checkout RPCs above (not affected).
-- Coercing to 'pending' changes nothing any live path sends.
--
-- ── 3. The guard, and the upsert case ───────────────────────────────────────
--
-- BEFORE INSERT row trigger `orders_guard_insert_status`, SECURITY INVOKER (it
-- must see the caller's role), the pattern of 20260917_guard_derived_counts.sql
-- and 20260918_order_status_server_only.sql: coerce, never raise. When
-- `current_user` is anon or authenticated:
--   * no visible row has NEW.id   -> NEW.status := 'pending'
--   * a visible row has NEW.id    -> NEW.status := that row's stored status
-- Why the second rule: a PostgREST upsert is INSERT ... ON CONFLICT (id) DO
-- UPDATE SET status = EXCLUDED.status, and EXCLUDED is the row AFTER the
-- BEFORE INSERT triggers. Forcing 'pending' there would push 'pending' into the
-- UPDATE branch and send an open café order (preparing, ready) back to pending
-- whenever the dormant pos upsert added a round, if the 0918 status guard were
-- not applied. Using the stored status makes the upsert write the status it
-- already has, so this file does not depend on the 0918 status guard.
-- The lookup reads with the caller's rights (orders_user_access): a row the
-- caller cannot see gets 'pending', and its INSERT then fails anyway (unique
-- violation, or RLS on the ON CONFLICT update). A plain INSERT reusing an
-- existing id fails on the primary key whatever status it carries. So the
-- lookup never lets a client store a status other than 'pending' on a new row.
--
-- NULL and the default: `status` is TEXT NOT NULL DEFAULT 'pending'
-- (init_schema:177). A column left out of the POST gets the default before the
-- trigger runs; an explicit null arrives as NULL and NOT NULL is checked after
-- the trigger. The assignment is unconditional for client inserts, so omitted,
-- null and forged values all become 'pending' (a client's explicit null no
-- longer fails with 23502). Do not narrow it to `IF NEW.status IS DISTINCT
-- FROM ...`. Server writers are untouched.
--
-- Not changed here: total_price, delivery_fee and the other money columns are
-- still client-settable on a direct insert (open CTO decision).
--
-- ── 4. Apply order ──────────────────────────────────────────────────────────
--
-- Independent. It needs no app release (no live client inserts orders
-- directly) and may be applied before or after
-- 20260918_order_status_server_only.sql. Both together close the verified-
-- review hole; either alone leaves the other half open.
--
-- One transaction; re-runnable (CREATE OR REPLACE, DROP TRIGGER IF EXISTS).
-- No NOTIFY: no table, column or function PostgREST exposes changes.
-- ============================================================

BEGIN;

-- ── 1. Opening checks ───────────────────────────────────────────────────────

DO $$
DECLARE
  v_missing TEXT;
  v_bad     TEXT;
  v_default TEXT;
  v_notnull TEXT;
BEGIN
  SELECT string_agg(req.c, ', ')
    INTO v_missing
  FROM (VALUES ('id'), ('status'), ('user_id'), ('store_id')) AS req (c)
  WHERE NOT EXISTS (
    SELECT 1 FROM information_schema.columns ic
    WHERE ic.table_schema = 'public'
      AND ic.table_name = 'orders'
      AND ic.column_name = req.c
  );
  IF v_missing IS NOT NULL THEN
    RAISE EXCEPTION 'order_insert_pending aborted: missing orders column(s): %', v_missing;
  END IF;

  SELECT ic.column_default, ic.is_nullable
    INTO v_default, v_notnull
  FROM information_schema.columns ic
  WHERE ic.table_schema = 'public'
    AND ic.table_name = 'orders'
    AND ic.column_name = 'status';
  IF v_default IS NULL OR v_default NOT LIKE '''pending''%' OR v_notnull <> 'NO' THEN
    RAISE NOTICE 'orders.status default is % and nullable is % (expected ''pending''::text, NO). The guard still stores pending for client inserts.',
      COALESCE(v_default, 'none'), v_notnull;
  END IF;

  -- Each server writer that inserts orders must exist...
  SELECT string_agg(f.name, ', ')
    INTO v_missing
  FROM (VALUES
    ('marketplace_checkout'),
    ('marketplace_checkout_single_product'),
    ('pos_submit_order')
  ) AS f (name)
  WHERE NOT EXISTS (
    SELECT 1 FROM pg_proc p
    JOIN pg_namespace n ON n.oid = p.pronamespace
    WHERE n.nspname = 'public' AND p.proname = f.name
  );
  IF v_missing IS NOT NULL THEN
    RAISE EXCEPTION 'order_insert_pending aborted: missing function(s): %', v_missing;
  END IF;

  -- ...and EVERY overload of them must run as postgres, or the guard would
  -- rewrite the status it inserts.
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
                      'pos_submit_order')
    AND (NOT p.prosecdef OR pg_get_userbyid(p.proowner) <> 'postgres');
  IF v_bad IS NOT NULL THEN
    RAISE EXCEPTION 'order_insert_pending aborted: these order writers would be coerced by the guard: %', v_bad;
  END IF;

  -- Any other function that inserts into orders with a client's rights
  -- (invoker, or a definer owned by anon/authenticated). The regex is
  -- approximate (it does not match store_orders, user_orders, table_orders),
  -- so this reports and does not abort.
  SELECT string_agg(
           format('%s (security definer: %s, owner: %s)',
                  p.oid::regprocedure, p.prosecdef, pg_get_userbyid(p.proowner)),
           '; ')
    INTO v_bad
  FROM pg_proc p
  JOIN pg_namespace n ON n.oid = p.pronamespace
  WHERE n.nspname NOT IN ('pg_catalog', 'information_schema')
    AND p.prosrc ~* 'insert\s+into\s+(public\.)?"?orders"?\M'
    AND (NOT p.prosecdef OR pg_get_userbyid(p.proowner) IN ('anon', 'authenticated'));
  IF v_bad IS NOT NULL THEN
    RAISE NOTICE 'Function(s) insert into orders with client rights; when a client calls them, the status they insert becomes pending: %', v_bad;
  END IF;

  -- Other BEFORE INSERT row triggers on orders. Triggers fire in name order;
  -- one sorting after orders_guard_insert_status that sets status would undo it.
  SELECT string_agg(t.tgname, ', ' ORDER BY t.tgname)
    INTO v_bad
  FROM pg_trigger t
  WHERE t.tgrelid = 'public.orders'::regclass
    AND NOT t.tgisinternal
    AND (t.tgtype & 1) = 1          -- ROW
    AND (t.tgtype & 2) = 2          -- BEFORE
    AND (t.tgtype & 4) = 4          -- INSERT
    AND t.tgname <> 'orders_guard_insert_status';
  IF v_bad IS NOT NULL THEN
    RAISE NOTICE 'Other BEFORE INSERT row trigger(s) on orders: %. Check none writes status.', v_bad;
  END IF;
END $$;


-- ── 2. The guard ────────────────────────────────────────────────────────────

CREATE OR REPLACE FUNCTION public.guard_orders_insert_status()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_stored TEXT;
BEGIN
  IF current_user::text NOT IN ('anon', 'authenticated') THEN
    RETURN NEW;
  END IF;

  -- An upsert onto a row the caller can already see keeps that row's status
  -- (EXCLUDED carries this value into ON CONFLICT DO UPDATE). Read with the
  -- caller's rights.
  IF NEW.id IS NOT NULL THEN
    SELECT o.status
      INTO v_stored
    FROM public.orders o
    WHERE o.id = NEW.id;
  END IF;

  -- Unconditional: covers an omitted, NULL or forged status.
  NEW.status := COALESCE(v_stored, 'pending');
  RETURN NEW;
END;
$$;

COMMENT ON FUNCTION public.guard_orders_insert_status() IS
  'BEFORE INSERT on orders: anon/authenticated inserts get status pending (an upsert onto a visible existing row keeps its stored status); server functions (SECURITY DEFINER, owner postgres) are untouched. 20260918_order_insert_pending.sql';

DROP TRIGGER IF EXISTS orders_guard_insert_status ON public.orders;
CREATE TRIGGER orders_guard_insert_status
  BEFORE INSERT ON public.orders
  FOR EACH ROW
  EXECUTE FUNCTION public.guard_orders_insert_status();


-- ── 3. Closing assertion ────────────────────────────────────────────────────

DO $$
BEGIN
  IF EXISTS (
    SELECT 1 FROM pg_proc p
    JOIN pg_namespace n ON n.oid = p.pronamespace
    WHERE n.nspname = 'public'
      AND p.proname = 'guard_orders_insert_status'
      AND p.prosecdef
  ) THEN
    RAISE EXCEPTION 'order_insert_pending aborted: guard_orders_insert_status must be SECURITY INVOKER';
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_trigger t
    WHERE t.tgrelid = 'public.orders'::regclass
      AND t.tgname = 'orders_guard_insert_status'
      AND t.tgenabled = 'O'
      AND (t.tgtype & 7) = 7        -- ROW + BEFORE + INSERT
  ) THEN
    RAISE EXCEPTION 'order_insert_pending aborted: trigger orders_guard_insert_status is missing or disabled';
  END IF;
END $$;

COMMIT;


-- ============================================================
-- READ-ONLY CHECKS, after applying (run one at a time)
-- ============================================================
--
-- 1. The guard is an invoker function behind an enabled BEFORE INSERT trigger:
--      SELECT p.oid::regprocedure, p.prosecdef, pg_get_userbyid(p.proowner), p.proconfig
--      FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace
--      WHERE n.nspname = 'public' AND p.proname = 'guard_orders_insert_status';
--    Expect 1 row: prosecdef false, {search_path=public, pg_temp}.
--      SELECT tgname, tgenabled, tgtype FROM pg_trigger
--      WHERE tgrelid = 'public.orders'::regclass AND NOT tgisinternal
--      ORDER BY tgname;
--    Expect orders_guard_insert_status, tgenabled 'O', tgtype 7 (ROW + BEFORE
--    + INSERT); set_orders_updated_at; and orders_guard_status (tgtype 19) if
--    20260918_order_status_server_only.sql is applied.
--
-- 2. Every order-inserting server writer still runs as postgres:
--      SELECT p.oid::regprocedure, p.prosecdef, pg_get_userbyid(p.proowner)
--      FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace
--      WHERE n.nspname = 'public'
--        AND p.proname IN ('marketplace_checkout', 'marketplace_checkout_single_product',
--                          'pos_submit_order');
--    Expect prosecdef true and owner postgres on every row.
--
-- 3. The column default is still pending:
--      SELECT column_default, is_nullable FROM information_schema.columns
--      WHERE table_schema = 'public' AND table_name = 'orders' AND column_name = 'status';
--    Expect 'pending'::text, NO.
--
-- 4. Orders that may have been inserted directly by a client before this file
--    (no order_items, not a café order, no checkout key) with a status past
--    pending. Review by hand; this file repairs nothing:
--      SELECT o.id, o.user_id, o.store_id, o.status, o.total_price, o.created_at
--      FROM public.orders o
--      WHERE lower(btrim(o.status)) <> 'pending'
--        AND COALESCE(o.order_type, '') <> 'in_store'
--        AND COALESCE(o.metadata->>'source', '') <> 'pos_in_store'
--        AND o.checkout_key IS NULL
--        AND NOT EXISTS (SELECT 1 FROM public.order_items i WHERE i.order_id = o.id)
--      ORDER BY o.created_at DESC;
--
-- SIGNED-IN TESTS (writes; not read-only), from the app's session (anon key +
-- the user's JWT, header Prefer: return=representation):
--   a. As a shopper: POST /rest/v1/orders
--      {"user_id":"<own uid>","store_id":"<any store>","status":"delivered"}
--      -> 201, the row comes back with status 'pending'. Then write a review of
--      that store -> is_verified false. Delete the test order afterwards
--      (orders_user_access allows the shopper).
--   b. Same POST with "status": null, and with no status key -> 201, 'pending'.
--   c. As a shopper, POST /rest/v1/orders?on_conflict=id with header
--      Prefer: resolution=merge-duplicates, the id of an own order whose status
--      is 'confirmed', body {"id":"<that id>","status":"delivered", ...}
--      -> the row keeps 'confirmed'.
--   d. Checkout (cart and Buy now) -> the new order is 'confirmed'.
--   e. A guest at a café table sends an order (pos_submit_order) -> 'pending';
--      the till moves it to preparing; the guest adds a second round -> the
--      order stays 'preparing'.
-- ============================================================
