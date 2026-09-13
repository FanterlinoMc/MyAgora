-- ============================================================
-- SCOPE CAFE GUEST TABLES: table_orders and table_reservations
-- ============================================================
-- !! APPLY LAST, and ONLY AFTER the pos client has shipped:              !!
-- !!   `_upsertTableOrder` (lib/systems/servicescoffee_shop_service.dart  !!
-- !!   :827-851) writes `user_id` and tolerates a denied write (42501).   !!
-- !! That write runs after the `orders` upsert (:452-474) and outside the !!
-- !! RLS swallow (:771-800). Applied first, a refused write would show    !!
-- !! the guest an error for an order that was already placed.            !!
--
-- init:598-602 shipped
--   table_orders_access       FOR ALL USING (<store owner> OR true)  -> anyone, anon included
--   table_reservations_access FOR ALL USING (true)                   -> anyone, holds contact_phone
--
-- ── Guest path assumed (pos report 2026-09-14, lines 44-65; pos to confirm) ─
--
--   * The QR guest is ALWAYS a signed-in Supabase user, never anonymous:
--     no signInAnonymously in lib/, adding an item requires a uid
--     (optimize_widgets.dart:231-235,530-535), the cart shows a sign-in frame
--     without one (In_store_cart.dart:150-171).
--   * Guest writes to table_orders: one upsert on id per send, from
--     createOrder (:482); id = the orders.id of that order; columns
--     table_id, store_id, status 'open', total_price, items, metadata,
--     created_at, updated_at. The till writes the same row from
--     updateOrderStatus (:595).
--   * Nothing reachable READS table_orders (TableRepository/MenuRepository
--     are reachable only via the unimported features_provider.dart).
--   * Nothing reachable reads or writes table_reservations.
--
-- ── New rule (lead decision, option (b)) ────────────────────────────────────
--
--   table_orders
--     + column user_id TEXT NULL (same type as orders.user_id), NO default,
--       backfilled from orders where the id matches.
--     owner of the store:  FOR ALL.
--     signed-in user:      SELECT / INSERT / UPDATE rows where
--                          user_id = auth.uid()::text. INSERT and UPDATE also
--                          require the table to belong to the row's store
--                          (tables is world-readable, so this is a cheap
--                          consistency check, not a secret).
--     guest DELETE:        none.   anon: nothing.
--   table_reservations
--     owner of the store:  FOR ALL.  Nobody else. contact_phone is no longer
--                          world-readable.
--
-- ── What a client sees when refused ─────────────────────────────────────────
--
--   PostgREST upsert = INSERT ... ON CONFLICT (id) DO UPDATE.
--   * New row failing WITH CHECK (user_id not yours, table/store mismatch):
--     42501 "new row violates row-level security policy".
--   * Existing row whose USING fails for you (another user's row, or a
--     NULL user_id the backfill could not fill): also 42501 on the
--     ON CONFLICT DO UPDATE path, not a silent no-op.
--   * A plain PATCH (.update) filtered by RLS returns 0 rows, NO error.
--
-- Why user_id has NO default: `updateOrderStatus` (:595) upserts the guest's
-- row while the TILL is signed in. A default of auth.uid() would silently
-- stamp the owner's uid on any insert there, and the guest would lose sight
-- of their own bill. With no default, an omitted user_id is NULL, a guest
-- INSERT fails WITH CHECK loudly (42501), and the owner's write still
-- succeeds under the owner policy. The pos client must send user_id = the
-- ORDER's user_id (orders.user_id), never the uid of whoever is signed in.
--
-- Rows written by MenuRepository.createTableOrder (menu_repository.dart:
-- 240-266: fresh uuid id, plus user_id/order_id columns the table did not
-- have) would not match the backfill's `o.id = t.id` join. That path is
-- unreachable (pos report 2026-09-14, line 40), so no such rows exist.
--
-- Idempotent: ADD COLUMN IF NOT EXISTS, backfill only NULLs, policies
-- dropped by name.
-- ============================================================

-- ── 1. table_orders.user_id ─────────────────────────────────────────────────
ALTER TABLE public.table_orders
  ADD COLUMN IF NOT EXISTS user_id TEXT;

UPDATE public.table_orders t
SET user_id = o.user_id
FROM public.orders o
WHERE o.id = t.id
  AND t.user_id IS NULL
  AND o.user_id IS NOT NULL;

CREATE INDEX IF NOT EXISTS idx_table_orders_user_id  ON public.table_orders (user_id);
CREATE INDEX IF NOT EXISTS idx_table_orders_store_id ON public.table_orders (store_id);

-- ── 2. table_orders policies ────────────────────────────────────────────────
ALTER TABLE public.table_orders ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "table_orders_access" ON public.table_orders;

DROP POLICY IF EXISTS "table_orders_store_owner_all" ON public.table_orders;
CREATE POLICY "table_orders_store_owner_all"
  ON public.table_orders
  FOR ALL
  TO authenticated
  USING (
    store_id IN (
      SELECT s.id FROM public.stores s WHERE s.owner_id = auth.uid()::text
    )
  )
  WITH CHECK (
    store_id IN (
      SELECT s.id FROM public.stores s WHERE s.owner_id = auth.uid()::text
    )
  );

DROP POLICY IF EXISTS "table_orders_guest_select_own" ON public.table_orders;
CREATE POLICY "table_orders_guest_select_own"
  ON public.table_orders
  FOR SELECT
  TO authenticated
  USING (user_id = auth.uid()::text);

DROP POLICY IF EXISTS "table_orders_guest_insert_own" ON public.table_orders;
CREATE POLICY "table_orders_guest_insert_own"
  ON public.table_orders
  FOR INSERT
  TO authenticated
  WITH CHECK (
    user_id = auth.uid()::text
    AND EXISTS (
      SELECT 1 FROM public.tables tb
      -- Qualified on purpose: a bare `store_id` here would bind to
      -- tb.store_id and make the check always true.
      WHERE tb.id = table_orders.table_id
        AND tb.store_id = table_orders.store_id
    )
  );

DROP POLICY IF EXISTS "table_orders_guest_update_own" ON public.table_orders;
CREATE POLICY "table_orders_guest_update_own"
  ON public.table_orders
  FOR UPDATE
  TO authenticated
  USING (user_id = auth.uid()::text)
  WITH CHECK (
    user_id = auth.uid()::text
    AND EXISTS (
      SELECT 1 FROM public.tables tb
      -- Qualified on purpose: a bare `store_id` here would bind to
      -- tb.store_id and make the check always true.
      WHERE tb.id = table_orders.table_id
        AND tb.store_id = table_orders.store_id
    )
  );

-- ── 3. table_reservations: store owner only ─────────────────────────────────
ALTER TABLE public.table_reservations ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "table_reservations_access" ON public.table_reservations;

DROP POLICY IF EXISTS "table_reservations_store_owner_all" ON public.table_reservations;
CREATE POLICY "table_reservations_store_owner_all"
  ON public.table_reservations
  FOR ALL
  TO authenticated
  USING (
    store_id IN (
      SELECT s.id FROM public.stores s WHERE s.owner_id = auth.uid()::text
    )
  )
  WITH CHECK (
    store_id IN (
      SELECT s.id FROM public.stores s WHERE s.owner_id = auth.uid()::text
    )
  );

NOTIFY pgrst, 'reload schema';
