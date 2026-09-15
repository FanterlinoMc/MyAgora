-- ============================================================
-- POS SUBMIT ORDER: one server function for cafe (in-store / table) orders,
-- gated by the table's QR code, and the QR token taken out of public reads
-- ============================================================
-- APPLY AFTER all seven 20260914_* migrations (the opening guard in section 1
-- requires `table_orders.user_id`, added by 20260914_scope_cafe_guest_tables.sql)
-- AND AFTER the pos release that reads tables through `public_tables`
-- (section 4 makes `tables` owner-only; see "Who stops reading tables").
--
-- ── Why ─────────────────────────────────────────────────────────────────────
--
-- `CoffeeShopService.createOrder` (lib/systems/servicescoffee_shop_service.dart)
-- is the one money path for a table order. The QR guest and the till both
-- reach it from `_placeOrder` in lib/systems/In_store_cart.dart
-- (`/cloudehub/cart`). The guest is always a signed-in Supabase user. It
-- writes, in order:
--
--   orders        upsert on id. ALLOWED for both callers: `orders_user_access`
--                 (init:523-526) is FOR ALL USING (user OR store owner) with
--                 no WITH CHECK.
--   order_items   `_replaceOrderItems`: DELETE is a silent 0-row no-op, and
--                 the INSERT raises 42501. `order_items_access` is FOR SELECT
--                 only (20260318_marketplace_reliability.sql:216-230).
--                 REFUSED for the guest AND the store owner.
--   user_orders   INSERT raises 42501: SELECT-only policy (init:528-529).
--                 REFUSED for both.
--   store_orders  INSERT raises 42501: SELECT-only policy (init:530-532).
--                 REFUSED for both, the store owner included.
--   table_orders  upsert on id. Allowed today (`OR true`, init:599-600). After
--                 20260914_scope_cafe_guest_tables.sql: allowed for the owner
--                 and for the guest on rows carrying their own user_id.
--   tables        UPDATE. Owner only (init:596); a guest's write matches 0 rows.
--
-- `SupabaseDBService` rethrows the original PostgrestException, and
-- `_syncProtectedOrderArtifacts` catches 42501 (`_isRlsWriteError`) around
-- the order_items and link writes, logs it with debugPrint and carries on. So
-- every in-store order since launch has an `orders` row and no `order_items`,
-- `user_orders` or `store_orders` rows, and no caller is told.
--
-- Masked behind that refusal: UNIQUE (order_id, product_id)
-- (idx_order_items_order_product, reliability.sql:134-135) would also reject a
-- second customisation of one product on one order (23505). Section 3 widens
-- it.
--
-- ── The QR code (CTO decision 2026-09-15: cafe orders require it) ───────────
--
-- How pos stores it (lib/systems/servicestable_service.dart):
--   createTable        tables.metadata.qr = {token: uuid v4, version: 0,
--                      regenerated_at, disabled: false}
--   generateTableLink  https://myagoraz.com/cloudehub/menu?storeId=..&tableId=..&qr=<token>,
--                      which edit_table_v2.dart saves into tables.qr_code
--   regenerateTableQr  new token, version + 1, disabled = false
--                      (does NOT rewrite tables.qr_code)
--   disableTableQr     disabled = true
--   validateQr         valid iff metadata.qr exists, token is a string equal to
--                      the given one, and `disabled` is null/false
--
-- The function applies the same rule on the server. The store's owner (the
-- till) skips it. Anyone else must send `p_qr_token` equal to the CURRENT
-- token of a code that is not disabled, so a regenerated or disabled code
-- fails. The comparison is between SHA-256 digests of both strings, so the time
-- it takes says nothing about the token's characters. The token is never
-- echoed. Failure: `invalid_table_token`, status `stale`, nothing written.
--
-- The token was world-readable: `tables_select_all` (init:593-594) is
-- SELECT USING (true), and the token sits in `tables.metadata` and in
-- `tables.qr_code`. Row-level security cannot hide one JSON key, and column
-- grants would break every `select('*')` and realtime stream, the owner's
-- included. So section 4:
--   * drops `tables_select_all`. The owner keeps full read and write through
--     `tables_write_owner` (init:596-597, FOR ALL USING owner);
--   * adds view `public.public_tables` (id, store_id, table_number, capacity,
--     status, created_at, updated_at; no metadata, no qr_code), running with
--     its owner's rights, SELECT-only for anon and authenticated;
--   * re-points the two guest `table_orders` policies of
--     20260914_scope_cafe_guest_tables.sql from `tables` to `public_tables`.
--     A policy subquery runs with the caller's rights, so against an
--     owner-only `tables` every guest insert would fail.
--
-- Who stops reading tables (non-owners only):
--   * `TableService.getTableStream` (servicestable_service.dart), used by
--     `tableProvider` (providerstable_providers.dart) on `TablePageV2`
--     (table_page_v2.dart, `/table/:tableId`): the realtime stream returns no row.
--   * `CoffeeShopService._updateTable` `selectOne` for a guest: null, so it
--     returns early. Its UPDATE already matched 0 rows, so nothing changes.
--   The owner's floor grid, edit page, `generateTableLink`, stats and
--   `getTablesStream` are unaffected.
--
-- ── What the function does ──────────────────────────────────────────────────
--
-- public.pos_submit_order(p_store_id, p_table_id, p_items, p_order_id,
--                         p_customer_name, p_notes, p_idempotency_key,
--                         p_qr_token)
-- SECURITY DEFINER, owner postgres, EXECUTE for `authenticated` only. In one
-- transaction it:
--   1. checks the caller is signed in, the store exists and is active, the
--      table belongs to the store, the QR token (unless the caller owns the
--      store), and that every product belongs to the store and is not inactive;
--   2. attaches to p_order_id only if that order is this store's, this
--      table's (`metadata.table_id`), still open (status not completed,
--      cancelled or delivered) and the caller is its user or the store owner.
--      Otherwise it starts a new order and says so in `warnings`;
--   3. prices each NEW line from `products.price` x quantity. Client-sent prices
--      are ignored;
--   4. merges the new lines into the order's existing `orders.items` by
--      product + customisations + unit price to 2 dp (`_mergeOrderLines` /
--      `_orderMergeKey`). A merged line's subtotal is the recorded subtotal
--      plus the new line's, so an existing line is never repriced;
--   5. writes orders, order_items (one row per merged line), user_orders (to
--      the ORDER's user, when that is a users row), store_orders and the
--      table_orders link (user_id = the order's user_id), and stores the
--      response under the idempotency key.
--
-- Money parity with today's client, checked against the code:
--   * `CartItem.basePrice` is `MenuItem.price` = the product's price, and
--     `total` = price x quantity.
--   * Customisations carry NO money. `CustomizationOption.price` is never added
--     to basePrice, and `_toMenuItem` never fills `MenuItem.customizations`.
--   * The client charged the `cart_items.price` stored at add time; this
--     charges the product price at send time.
--   * Stock and `is_available` are NOT checked, and stock is not decremented,
--     as today.
--   * An existing order's status is left untouched. A new order is 'pending'
--     and numbered 'IN-' + the first 8 characters of its id, upper case.
--   * `tables.status` / `metadata.active_order_id` are NOT written here.
--
-- ── Rollback ────────────────────────────────────────────────────────────────
--
-- Every write happens after every check. The body's EXCEPTION clause rolls
-- back all of this call's writes (a block with an EXCEPTION clause runs as a
-- subtransaction), so a failed second round leaves the first round exactly as
-- it was. Nothing is deleted by hand.
--
-- Idempotent: guarded ADD COLUMN, CREATE ... IF NOT EXISTS / OR REPLACE,
-- DROP ... IF EXISTS, every earlier overload dropped before CREATE.
-- ============================================================

BEGIN;

-- ── 1. Opening guard: columns ───────────────────────────────────────────────

DO $$
DECLARE
  v_missing TEXT;
BEGIN
  SELECT string_agg(r.tbl || '.' || r.col, ', ' ORDER BY r.tbl, r.col)
    INTO v_missing
  FROM (
    VALUES
      ('stores', 'id'), ('stores', 'owner_id'), ('stores', 'is_active'),
      ('tables', 'id'), ('tables', 'store_id'), ('tables', 'metadata'),
      ('tables', 'table_number'), ('tables', 'capacity'), ('tables', 'status'),
      ('tables', 'created_at'), ('tables', 'updated_at'),
      ('products', 'id'), ('products', 'store_id'), ('products', 'name'),
      ('products', 'price'), ('products', 'photo_url'), ('products', 'is_active'),
      ('users', 'id'),
      ('orders', 'id'), ('orders', 'user_id'), ('orders', 'store_id'),
      ('orders', 'order_number'), ('orders', 'status'), ('orders', 'total_price'),
      ('orders', 'items'), ('orders', 'delivery_address'), ('orders', 'notes'),
      ('orders', 'order_type'), ('orders', 'payment_method'), ('orders', 'metadata'),
      ('order_items', 'order_id'), ('order_items', 'product_id'),
      ('order_items', 'store_id'), ('order_items', 'product_name'),
      ('order_items', 'unit_price'), ('order_items', 'quantity'),
      ('order_items', 'subtotal'), ('order_items', 'metadata'),
      ('user_orders', 'user_id'), ('user_orders', 'order_id'),
      ('store_orders', 'store_id'), ('store_orders', 'order_id'),
      ('table_orders', 'id'), ('table_orders', 'table_id'),
      ('table_orders', 'store_id'), ('table_orders', 'status'),
      ('table_orders', 'total_price'), ('table_orders', 'items'),
      ('table_orders', 'metadata'), ('table_orders', 'updated_at'),
      ('table_orders', 'user_id'),
      ('marketplace_idempotency_keys', 'operation'),
      ('marketplace_idempotency_keys', 'idempotency_key'),
      ('marketplace_idempotency_keys', 'user_id'),
      ('marketplace_idempotency_keys', 'response')
  ) AS r(tbl, col)
  WHERE NOT EXISTS (
    SELECT 1
    FROM information_schema.columns c
    WHERE c.table_schema = 'public'
      AND c.table_name = r.tbl
      AND c.column_name = r.col
  );

  IF v_missing IS NOT NULL THEN
    RAISE EXCEPTION 'pos_submit_order aborted: missing column(s): %', v_missing
      USING HINT = 'table_orders.user_id comes from 20260914_scope_cafe_guest_tables.sql; apply every 20260914_* migration first. Nothing was changed.';
  END IF;
END $$;

-- ── 2. Opening guard: can the QR token actually be hidden? ──────────────────
-- Dropping `tables_select_all` hides the token only if RLS is on and no other
-- policy lets non-owners read `tables`. The owner must keep a read path.

DO $$
DECLARE
  v_rls   BOOLEAN;
  v_extra TEXT;
  v_kind  "char";
BEGIN
  SELECT c.relrowsecurity
    INTO v_rls
  FROM pg_class c
  JOIN pg_namespace n ON n.oid = c.relnamespace
  WHERE n.nspname = 'public' AND c.relname = 'tables';

  IF v_rls IS NOT TRUE THEN
    RAISE EXCEPTION 'pos_submit_order aborted: row level security is not enabled on public.tables, so dropping tables_select_all would not hide the QR token. Nothing was changed.';
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_policies p
    WHERE p.schemaname = 'public' AND p.tablename = 'tables'
      AND p.policyname = 'tables_write_owner' AND p.cmd = 'ALL'
  ) THEN
    RAISE EXCEPTION 'pos_submit_order aborted: policy tables_write_owner (store owner, FOR ALL) is missing, so owners would lose read access to their own tables. Nothing was changed.';
  END IF;

  SELECT string_agg(p.policyname || ' (' || p.cmd || ')', ', ' ORDER BY p.policyname)
    INTO v_extra
  FROM pg_policies p
  WHERE p.schemaname = 'public' AND p.tablename = 'tables'
    AND p.cmd IN ('SELECT', 'ALL')
    AND p.policyname NOT IN ('tables_select_all', 'tables_write_owner');

  IF v_extra IS NOT NULL THEN
    RAISE EXCEPTION 'pos_submit_order aborted: other policies can read public.tables and could still expose the QR token: %. Nothing was changed.', v_extra;
  END IF;

  SELECT c.relkind
    INTO v_kind
  FROM pg_class c
  JOIN pg_namespace n ON n.oid = c.relnamespace
  WHERE n.nspname = 'public' AND c.relname = 'public_tables';

  IF v_kind IS NOT NULL AND v_kind <> 'v' THEN
    RAISE EXCEPTION 'pos_submit_order aborted: public.public_tables exists and is not a view. Nothing was changed.';
  END IF;
END $$;

-- ── 3. order_items: one row per line, not per product ───────────────────────
-- `line_key` is built by the function below. Rows written by
-- marketplace_checkout keep the default '', and a cart holds one row per
-- product, so they stay unique. Nothing uses the old index as an ON CONFLICT
-- target. The new index is created before the old one is dropped.

ALTER TABLE public.order_items
  ADD COLUMN IF NOT EXISTS line_key TEXT NOT NULL DEFAULT '';

CREATE UNIQUE INDEX IF NOT EXISTS idx_order_items_order_product_line
  ON public.order_items (order_id, product_id, line_key);

DROP INDEX IF EXISTS public.idx_order_items_order_product;

-- ── 4. tables: the QR token is no longer publicly readable ──────────────────

DROP POLICY IF EXISTS "tables_select_all" ON public.tables;
-- The owner's read remains through "tables_write_owner" (FOR ALL, init:596-597).

-- Token-free public columns. A view runs with its owner's rights (postgres),
-- so it reads past RLS. It exposes only what a guest page needs: no metadata
-- (QR token, active order, notes, location) and no qr_code (the link carries
-- the token).
CREATE OR REPLACE VIEW public.public_tables AS
SELECT
  t.id,
  t.store_id,
  t.table_number,
  t.capacity,
  t.status,
  t.created_at,
  t.updated_at
FROM public.tables t;

DO $$
BEGIN
  EXECUTE 'ALTER VIEW public.public_tables OWNER TO postgres';
EXCEPTION WHEN insufficient_privilege OR undefined_object THEN
  RAISE NOTICE 'Could not set owner on public_tables; verify manually.';
END $$;

-- A one-table view is automatically updatable, and an INSERT or UPDATE through
-- it would run with the owner's rights. Supabase's default privileges grant
-- anon and authenticated everything on new relations, so revoke all of it and
-- grant SELECT only.
REVOKE ALL ON public.public_tables FROM PUBLIC;
REVOKE ALL ON public.public_tables FROM anon, authenticated;
GRANT SELECT ON public.public_tables TO anon, authenticated;

-- The guest table_orders policies (20260914_scope_cafe_guest_tables.sql) check
-- table/store consistency with a subquery. That subquery runs with the guest's
-- rights, so against an owner-only `tables` it would refuse every guest
-- insert. Same rules, checked against the view.
DROP POLICY IF EXISTS "table_orders_guest_insert_own" ON public.table_orders;
CREATE POLICY "table_orders_guest_insert_own"
  ON public.table_orders
  FOR INSERT
  TO authenticated
  WITH CHECK (
    user_id = auth.uid()::text
    AND EXISTS (
      SELECT 1 FROM public.public_tables tb
      -- Qualified on purpose: a bare `store_id` would bind to tb.store_id.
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
      SELECT 1 FROM public.public_tables tb
      -- Qualified on purpose: a bare `store_id` would bind to tb.store_id.
      WHERE tb.id = table_orders.table_id
        AND tb.store_id = table_orders.store_id
    )
  );

-- ── 5. Drop every earlier signature ─────────────────────────────────────────
-- PostgREST resolves by argument name, so two overloads fail every call with
-- PGRST203. This drops the 7-argument version (written earlier the same day,
-- never applied) and any other overload.

DO $$
DECLARE
  v_sig TEXT;
BEGIN
  FOR v_sig IN
    SELECT p.oid::regprocedure::text
    FROM pg_proc p
    JOIN pg_namespace n ON n.oid = p.pronamespace
    WHERE n.nspname = 'public'
      AND p.proname = 'pos_submit_order'
  LOOP
    EXECUTE 'DROP FUNCTION IF EXISTS ' || v_sig;
  END LOOP;
END $$;

DROP FUNCTION IF EXISTS public.pos_submit_order(UUID, UUID, JSONB, UUID, TEXT, TEXT, TEXT);
DROP FUNCTION IF EXISTS public.pos_submit_order(UUID, UUID, JSONB, UUID, TEXT, TEXT, TEXT, TEXT);

-- ── 6. The function ─────────────────────────────────────────────────────────

CREATE OR REPLACE FUNCTION public.pos_submit_order(
  p_store_id UUID,
  p_table_id UUID,
  p_items JSONB,
  p_order_id UUID DEFAULT NULL,
  p_customer_name TEXT DEFAULT NULL,
  p_notes TEXT DEFAULT NULL,
  p_idempotency_key TEXT DEFAULT NULL,
  p_qr_token TEXT DEFAULT NULL
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  c_operation   CONSTANT TEXT := 'pos_submit_order';
  c_uuid_re     CONSTANT TEXT := '^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$';
  v_uid         UUID := auth.uid();
  v_key         TEXT := NULLIF(btrim(COALESCE(p_idempotency_key, '')), '');
  v_customer    TEXT := NULLIF(btrim(COALESCE(p_customer_name, '')), '');
  v_response    JSONB;
  v_stored_user TEXT;
  v_store_owner TEXT;
  v_store_active BOOLEAN;
  v_is_owner    BOOLEAN := FALSE;
  v_table_meta  JSONB;
  v_qr          JSONB;
  v_token_ok    BOOLEAN := FALSE;
  v_existing    public.orders%ROWTYPE;
  v_attached    BOOLEAN := FALSE;
  v_order_id    UUID;
  v_order_user  TEXT;
  v_order_number TEXT;
  v_status      TEXT;
  v_notes       TEXT;
  v_payment     TEXT;
  v_metadata    JSONB;
  v_lines       JSONB := '[]'::jsonb;
  v_keys        TEXT[] := ARRAY[]::TEXT[];
  v_entry       JSONB;
  v_ord         BIGINT;
  v_custom      JSONB;
  v_signature   TEXT;
  v_product_id  UUID;
  v_product_name TEXT;
  v_product_price DOUBLE PRECISION;
  v_product_photo TEXT;
  v_product_store TEXT;
  v_product_active BOOLEAN;
  v_qty         INTEGER;
  v_qty_num     NUMERIC;
  v_valid       BOOLEAN;
  v_unit        DOUBLE PRECISION;
  v_subtotal    DOUBLE PRECISION;
  v_line        JSONB;
  v_line_key    TEXT;
  v_pos         INTEGER;
  v_total       DOUBLE PRECISION := 0;
  v_unit_count  INTEGER := 0;
  v_line_count  INTEGER := 0;
  v_skipped     INTEGER := 0;
  v_warnings    JSONB := '[]'::jsonb;
BEGIN
  -- ── Caller ──
  IF v_uid IS NULL THEN
    RETURN jsonb_build_object(
      'success', false, 'status', 'error', 'data', NULL, 'warnings', '[]'::jsonb,
      'error', jsonb_build_object(
        'code', 'unauthorized',
        'message', 'You are not signed in.',
        'action', 'Sign in again before sending the order.'));
  END IF;

  -- ── Request shape ──
  IF p_store_id IS NULL OR p_table_id IS NULL
     OR p_items IS NULL OR jsonb_typeof(p_items) <> 'array' THEN
    RETURN jsonb_build_object(
      'success', false, 'status', 'error', 'data', NULL, 'warnings', '[]'::jsonb,
      'error', jsonb_build_object(
        'code', 'invalid_request',
        'message', 'The order is missing its store, table or items.',
        'action', 'Reopen the table and send the order again.'));
  END IF;

  IF jsonb_array_length(p_items) = 0 THEN
    RETURN jsonb_build_object(
      'success', false, 'status', 'error', 'data', NULL, 'warnings', '[]'::jsonb,
      'error', jsonb_build_object(
        'code', 'empty_order',
        'message', 'There is nothing in this order.',
        'action', 'Add items before sending the order.'));
  END IF;

  IF jsonb_array_length(p_items) > 200 THEN
    RETURN jsonb_build_object(
      'success', false, 'status', 'error', 'data', NULL, 'warnings', '[]'::jsonb,
      'error', jsonb_build_object(
        'code', 'invalid_request',
        'message', 'An order can hold at most 200 lines.',
        'action', 'Send the order in smaller rounds.'));
  END IF;

  -- ── Idempotent replay ──
  -- Keys are global (marketplace_idempotency_keys has no user in its primary
  -- key), so a replay is served only to the user who stored it. The advisory
  -- lock makes two concurrent sends with one key run one after the other.
  -- A replay writes nothing, so it returns the stored response even if the
  -- table's code has since changed.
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
          'action', 'Send the order again with a new key.'));
    END IF;
  END IF;

  -- ── Store ──
  -- owner_id is TEXT (20260316_fix_owner_id_type.sql); compared as text either way.
  SELECT s.owner_id::text, s.is_active
    INTO v_store_owner, v_store_active
  FROM public.stores s
  WHERE s.id = p_store_id;

  IF NOT FOUND THEN
    RETURN jsonb_build_object(
      'success', false, 'status', 'error', 'data', NULL, 'warnings', '[]'::jsonb,
      'error', jsonb_build_object(
        'code', 'store_not_found',
        'message', 'This store no longer exists.',
        'action', 'Scan the table code again.'));
  END IF;

  IF v_store_active IS FALSE THEN
    RETURN jsonb_build_object(
      'success', false, 'status', 'stale', 'data', NULL, 'warnings', '[]'::jsonb,
      'error', jsonb_build_object(
        'code', 'store_closed',
        'message', 'This store is not taking orders right now.',
        'action', 'Ask the staff for help.'));
  END IF;

  v_is_owner := (v_store_owner = v_uid::text);

  -- ── Table ──
  SELECT t.metadata
    INTO v_table_meta
  FROM public.tables t
  WHERE t.id = p_table_id
    AND t.store_id = p_store_id;

  IF NOT FOUND THEN
    RETURN jsonb_build_object(
      'success', false, 'status', 'error', 'data', NULL, 'warnings', '[]'::jsonb,
      'error', jsonb_build_object(
        'code', 'table_not_found',
        'message', 'This table does not belong to this store.',
        'action', 'Scan the table code again.'));
  END IF;

  -- ── QR code: required unless the caller owns the store (the till) ──
  -- Same rule as `TableService.validateQr`: metadata.qr is an object, its
  -- token is a non-empty string equal to the one sent, and `disabled` is
  -- absent, null or false. A regenerated code carries a new token; a disabled
  -- one has disabled = true. Both fail.
  -- The two SHA-256 digests are compared rather than the strings themselves,
  -- so how long the comparison takes reveals nothing about the token. The token
  -- is never echoed, logged or stored.
  IF NOT v_is_owner THEN
    v_token_ok := FALSE;
    IF jsonb_typeof(v_table_meta) = 'object'
       AND jsonb_typeof(v_table_meta->'qr') = 'object' THEN
      v_qr := v_table_meta->'qr';
      IF jsonb_typeof(v_qr->'token') = 'string'
         AND (v_qr->>'token') <> ''
         AND COALESCE(jsonb_typeof(v_qr->'disabled'), 'null') IN ('null', 'boolean')
         AND (v_qr->'disabled') IS DISTINCT FROM 'true'::jsonb
         AND p_qr_token IS NOT NULL
         AND length(p_qr_token) BETWEEN 1 AND 256 THEN
        v_token_ok := sha256(convert_to(v_qr->>'token', 'UTF8'))
                      = sha256(convert_to(p_qr_token, 'UTF8'));
      END IF;
    END IF;

    IF NOT COALESCE(v_token_ok, FALSE) THEN
      RETURN jsonb_build_object(
        'success', false, 'status', 'stale', 'data', NULL, 'warnings', '[]'::jsonb,
        'error', jsonb_build_object(
          'code', 'invalid_table_token',
          'message', 'This table''s code is no longer valid.',
          'action', 'Scan the code on the table again, or ask the staff.'));
    END IF;
  END IF;

  -- ── Existing order: attach only to this table's open order ──
  IF p_order_id IS NOT NULL THEN
    SELECT o.*
      INTO v_existing
    FROM public.orders o
    WHERE o.id = p_order_id
    FOR UPDATE;

    IF FOUND
       AND v_existing.store_id = p_store_id
       AND COALESCE(v_existing.metadata->>'table_id', v_existing.metadata->>'tableId') = p_table_id::text
       AND lower(btrim(COALESCE(v_existing.status, ''))) NOT IN ('completed', 'cancelled', 'delivered')
       AND (v_is_owner OR v_existing.user_id::text = v_uid::text) THEN
      v_attached := TRUE;
    ELSE
      v_warnings := v_warnings || jsonb_build_array(
        'order_not_attached: the previous order is closed, belongs to another table, or is not yours; a new order was started.');
    END IF;
  END IF;

  -- ── Lines already on the bill (orders.items), carried exactly ──
  -- Read as `_cartItemsFromOrderRow` reads them: quantity (default 1),
  -- unit_price (default 0), subtotal (default unit x quantity),
  -- metadata.customizations.
  IF v_attached AND jsonb_typeof(v_existing.items) = 'array' THEN
    FOR v_entry IN
      SELECT e.value
      FROM jsonb_array_elements(v_existing.items) WITH ORDINALITY AS e(value, ord)
      WHERE jsonb_typeof(e.value) = 'object'
      ORDER BY e.ord
    LOOP
      v_qty := CASE WHEN jsonb_typeof(v_entry->'quantity') = 'number'
                    THEN trunc((v_entry->>'quantity')::numeric)::INTEGER
                    ELSE 1 END;
      v_unit := CASE WHEN jsonb_typeof(v_entry->'unit_price') = 'number'
                     THEN (v_entry->>'unit_price')::DOUBLE PRECISION
                     ELSE 0 END;
      v_subtotal := CASE WHEN jsonb_typeof(v_entry->'subtotal') = 'number'
                         THEN (v_entry->>'subtotal')::DOUBLE PRECISION
                         ELSE v_unit * v_qty END;
      v_custom := CASE WHEN jsonb_typeof(v_entry->'metadata') = 'object'
                        AND jsonb_typeof(v_entry->'metadata'->'customizations') = 'object'
                       THEN v_entry->'metadata'->'customizations'
                       ELSE '{}'::jsonb END;

      SELECT COALESCE(jsonb_object_agg(c.k, c.v), '{}'::jsonb),
             COALESCE(string_agg(c.k || '=' || c.v, ',' ORDER BY c.k COLLATE "C"), '')
        INTO v_custom, v_signature
      FROM jsonb_each_text(v_custom) AS c(k, v)
      WHERE c.v IS NOT NULL;

      v_line := jsonb_build_object(
        'product_id', COALESCE(v_entry->>'product_id', ''),
        'store_id', COALESCE(v_entry->>'store_id', ''),
        'product_name', COALESCE(v_entry->>'product_name', ''),
        'unit_price', v_unit,
        'quantity', v_qty,
        'subtotal', v_subtotal,
        'photo_url', v_entry->>'photo_url',
        'table_id', COALESCE(v_entry->>'table_id', p_table_id::text),
        'metadata', jsonb_build_object('customizations', v_custom));

      v_line_key := COALESCE(v_entry->>'product_id', '') || '|' || v_signature || '|'
                    || to_char(round(v_unit::numeric, 2), 'FM999999999990.00');
      v_pos := array_position(v_keys, v_line_key);

      IF v_pos IS NULL THEN
        v_lines := v_lines || jsonb_build_array(v_line);
        v_keys := array_append(v_keys, v_line_key);
      ELSE
        v_lines := jsonb_set(
          v_lines,
          ARRAY[(v_pos - 1)::text],
          (v_lines->(v_pos - 1)) || jsonb_build_object(
            'quantity', ((v_lines->(v_pos - 1))->>'quantity')::INTEGER + v_qty,
            'subtotal', ((v_lines->(v_pos - 1))->>'subtotal')::DOUBLE PRECISION + v_subtotal));
      END IF;
    END LOOP;
  END IF;

  -- ── New lines, priced from products ──
  FOR v_entry, v_ord IN
    SELECT e.value, e.ord
    FROM jsonb_array_elements(p_items) WITH ORDINALITY AS e(value, ord)
    ORDER BY e.ord
  LOOP
    -- In steps: SQL does not promise to evaluate an OR list left to right, so
    -- the numeric cast runs only once the value is known to be a number.
    v_valid := jsonb_typeof(v_entry) = 'object'
               AND COALESCE(v_entry->>'product_id', '') ~ c_uuid_re
               AND jsonb_typeof(v_entry->'quantity') IS NOT DISTINCT FROM 'number';
    IF COALESCE(v_valid, FALSE) THEN
      v_qty_num := (v_entry->>'quantity')::numeric;
      v_valid := v_qty_num = trunc(v_qty_num)
                 AND v_qty_num BETWEEN 1 AND 1000
                 AND (NOT (v_entry ? 'customizations')
                      OR jsonb_typeof(v_entry->'customizations') IN ('object', 'null'));
    END IF;

    IF NOT COALESCE(v_valid, FALSE) THEN
      RETURN jsonb_build_object(
        'success', false, 'status', 'error', 'data', NULL, 'warnings', '[]'::jsonb,
        'error', jsonb_build_object(
          'code', 'invalid_item',
          'message', 'One of the order lines is not valid.',
          'action', 'Remove the line and add the item again.',
          'index', v_ord - 1));
    END IF;

    v_product_id := (v_entry->>'product_id')::UUID;
    v_qty := (v_entry->>'quantity')::INTEGER;

    -- products.store_id may be TEXT or UUID live (backend map, Known issue 14);
    -- selected as text so the comparison below cannot raise 42883.
    SELECT p.name, p.price, p.photo_url, p.store_id::text, p.is_active
      INTO v_product_name, v_product_price, v_product_photo, v_product_store, v_product_active
    FROM public.products p
    WHERE p.id = v_product_id;

    IF NOT FOUND
       OR v_product_store IS DISTINCT FROM p_store_id::text
       OR v_product_active IS FALSE THEN
      RETURN jsonb_build_object(
        'success', false, 'status', 'stale', 'data', NULL, 'warnings', '[]'::jsonb,
        'error', jsonb_build_object(
          'code', 'product_unavailable',
          'message', 'An item in this order is no longer on the menu.',
          'action', 'Remove it and send the order again.',
          'product_id', v_product_id));
    END IF;

    v_unit := COALESCE(v_product_price, 0);
    v_subtotal := v_unit * v_qty;
    v_custom := CASE WHEN jsonb_typeof(v_entry->'customizations') = 'object'
                     THEN v_entry->'customizations'
                     ELSE '{}'::jsonb END;

    SELECT COALESCE(jsonb_object_agg(c.k, c.v), '{}'::jsonb),
           COALESCE(string_agg(c.k || '=' || c.v, ',' ORDER BY c.k COLLATE "C"), '')
      INTO v_custom, v_signature
    FROM jsonb_each_text(v_custom) AS c(k, v)
    WHERE c.v IS NOT NULL;

    v_line := jsonb_build_object(
      'product_id', v_product_id::text,
      'store_id', p_store_id::text,
      'product_name', COALESCE(v_product_name, ''),
      'unit_price', v_unit,
      'quantity', v_qty,
      'subtotal', v_subtotal,
      'photo_url', v_product_photo,
      'table_id', p_table_id::text,
      'metadata', jsonb_build_object('customizations', v_custom));

    v_line_key := v_product_id::text || '|' || v_signature || '|'
                  || to_char(round(v_unit::numeric, 2), 'FM999999999990.00');
    v_pos := array_position(v_keys, v_line_key);

    IF v_pos IS NULL THEN
      v_lines := v_lines || jsonb_build_array(v_line);
      v_keys := array_append(v_keys, v_line_key);
    ELSE
      v_lines := jsonb_set(
        v_lines,
        ARRAY[(v_pos - 1)::text],
        (v_lines->(v_pos - 1)) || jsonb_build_object(
          'quantity', ((v_lines->(v_pos - 1))->>'quantity')::INTEGER + v_qty,
          'subtotal', ((v_lines->(v_pos - 1))->>'subtotal')::DOUBLE PRECISION + v_subtotal));
    END IF;
  END LOOP;

  -- ── Totals ──
  SELECT COALESCE(SUM((l.value->>'subtotal')::DOUBLE PRECISION), 0),
         COALESCE(SUM((l.value->>'quantity')::INTEGER), 0),
         COUNT(*)
    INTO v_total, v_unit_count, v_line_count
  FROM jsonb_array_elements(v_lines) AS l(value);

  -- ── orders ──
  IF v_attached THEN
    v_order_id := v_existing.id;
    v_order_user := v_existing.user_id::text;
    v_status := v_existing.status;
    v_order_number := COALESCE(NULLIF(btrim(COALESCE(v_existing.order_number, '')), ''),
                               'IN-' || upper(left(v_order_id::text, 8)));
    v_notes := CASE WHEN p_notes IS NOT NULL THEN btrim(p_notes)
                    ELSE COALESCE(v_existing.notes, '') END;
    v_payment := COALESCE(v_existing.payment_method, 'cash');
    v_metadata := CASE WHEN jsonb_typeof(v_existing.metadata) = 'object'
                       THEN v_existing.metadata ELSE '{}'::jsonb END;
  ELSE
    v_order_id := gen_random_uuid();
    v_order_user := v_uid::text;
    v_status := 'pending';
    v_order_number := 'IN-' || upper(left(v_order_id::text, 8));
    v_notes := COALESCE(btrim(p_notes), '');
    v_payment := 'cash';
    v_metadata := '{}'::jsonb;
  END IF;

  v_metadata := v_metadata
    || jsonb_build_object(
         'table_id', p_table_id::text,
         'item_count', v_line_count,
         'source', 'pos_in_store')
    || CASE WHEN v_customer IS NOT NULL
            THEN jsonb_build_object('customer_name', v_customer)
            ELSE '{}'::jsonb END;

  IF v_attached THEN
    UPDATE public.orders
    SET
      order_number = v_order_number,
      total_price = v_total,
      items = v_lines,
      delivery_address = '',
      notes = v_notes,
      order_type = 'in_store',
      payment_method = v_payment,
      metadata = v_metadata
    WHERE id = v_order_id;
  ELSE
    INSERT INTO public.orders (
      id, user_id, store_id, order_number, status, total_price, items,
      delivery_address, notes, order_type, payment_method, metadata
    )
    VALUES (
      v_order_id, v_order_user, p_store_id, v_order_number, v_status, v_total, v_lines,
      '', v_notes, 'in_store', v_payment, v_metadata
    );
  END IF;

  -- ── order_items: the merged bill, one row per line ──
  DELETE FROM public.order_items WHERE order_id = v_order_id;

  FOR v_line, v_ord IN
    SELECT l.value, l.ord
    FROM jsonb_array_elements(v_lines) WITH ORDINALITY AS l(value, ord)
    ORDER BY l.ord
  LOOP
    -- A legacy line with no usable product id or quantity stays on orders.items
    -- but cannot be an order_items row (UUID column, CHECK quantity > 0).
    IF COALESCE(v_line->>'product_id', '') !~ c_uuid_re
       OR (v_line->>'quantity')::INTEGER < 1 THEN
      v_skipped := v_skipped + 1;
      CONTINUE;
    END IF;

    INSERT INTO public.order_items (
      order_id, product_id, store_id, product_name, unit_price, quantity,
      subtotal, metadata, line_key
    )
    VALUES (
      v_order_id,
      (v_line->>'product_id')::UUID,
      p_store_id,
      COALESCE(v_line->>'product_name', ''),
      (v_line->>'unit_price')::DOUBLE PRECISION,
      (v_line->>'quantity')::INTEGER,
      (v_line->>'subtotal')::DOUBLE PRECISION,
      jsonb_build_object(
        'table_id', v_line->>'table_id',
        'customizations', COALESCE(v_line->'metadata'->'customizations', '{}'::jsonb),
        'photo_url', v_line->'photo_url'),
      v_keys[v_ord::INTEGER]
    );
  END LOOP;

  IF v_skipped > 0 THEN
    v_warnings := v_warnings || jsonb_build_array(
      'order_items_line_skipped: ' || v_skipped || ' earlier line(s) had no valid product id or quantity and are kept only on the order.');
  END IF;

  -- ── Links ──
  -- user_orders.user_id is a UUID referencing users; orders.user_id is TEXT.
  -- Linked to the ORDER's user (a till round keeps the guest's order theirs).
  IF v_order_user ~ c_uuid_re
     AND EXISTS (SELECT 1 FROM public.users u WHERE u.id = v_order_user::UUID) THEN
    INSERT INTO public.user_orders (user_id, order_id)
    VALUES (v_order_user::UUID, v_order_id)
    ON CONFLICT DO NOTHING;
  ELSE
    v_warnings := v_warnings || jsonb_build_array(
      'user_link_skipped: the order''s user has no users row.');
  END IF;

  INSERT INTO public.store_orders (store_id, order_id)
  VALUES (p_store_id, v_order_id)
  ON CONFLICT DO NOTHING;

  -- ── table_orders link (shape of `_upsertTableOrder`) ──
  -- created_at is left to its default on insert and untouched on update.
  INSERT INTO public.table_orders (
    id, table_id, store_id, status, total_price, items, metadata, user_id, updated_at
  )
  VALUES (
    v_order_id, p_table_id, p_store_id, 'open', v_total, v_lines,
    jsonb_build_object('order_id', v_order_id::text, 'source', 'pos_in_store'),
    v_order_user, now()
  )
  ON CONFLICT (id) DO UPDATE SET
    table_id = EXCLUDED.table_id,
    store_id = EXCLUDED.store_id,
    status = EXCLUDED.status,
    total_price = EXCLUDED.total_price,
    items = EXCLUDED.items,
    metadata = EXCLUDED.metadata,
    user_id = EXCLUDED.user_id,
    updated_at = EXCLUDED.updated_at;

  -- ── Response ──
  v_response := jsonb_build_object(
    'success', true,
    'status', 'success',
    'warnings', v_warnings,
    'error', NULL,
    'data', jsonb_build_object(
      'id', v_order_id,
      'order_number', v_order_number,
      'status', v_status,
      'store_id', p_store_id,
      'table_id', p_table_id,
      -- goods only, as everywhere (orders.total_price)
      'total_price', v_total,
      -- lines on the bill after the merge (= orders.metadata.item_count)
      'item_count', v_line_count,
      -- units on the bill after the merge
      'unit_count', v_unit_count,
      'attached', v_attached));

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
    -- Every write above is rolled back with this block. Nothing to undo by hand.
    RETURN jsonb_build_object(
      'success', false, 'status', 'error', 'data', NULL, 'warnings', '[]'::jsonb,
      'error', jsonb_build_object(
        'code', 'pos_order_internal_failure',
        'message', 'The order could not be saved.',
        'action', 'Nothing was changed. Try sending the order again.',
        'sqlstate', SQLSTATE));
END;
$$;

-- ── 7. Owner and grants ─────────────────────────────────────────────────────
-- Owner postgres: the table owner, not subject to RLS (FORCE is not set), so
-- the writes pass even with RLS on every table and on the idempotency table.
DO $$
BEGIN
  EXECUTE 'ALTER FUNCTION public.pos_submit_order(UUID, UUID, JSONB, UUID, TEXT, TEXT, TEXT, TEXT) OWNER TO postgres';
EXCEPTION WHEN insufficient_privilege OR undefined_object THEN
  RAISE NOTICE 'Could not set owner on pos_submit_order; verify manually.';
END $$;

-- CREATE FUNCTION grants EXECUTE to PUBLIC by default; Supabase also grants
-- anon. Signed-in callers only.
REVOKE ALL ON FUNCTION public.pos_submit_order(UUID, UUID, JSONB, UUID, TEXT, TEXT, TEXT, TEXT) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.pos_submit_order(UUID, UUID, JSONB, UUID, TEXT, TEXT, TEXT, TEXT) FROM anon;
GRANT EXECUTE ON FUNCTION public.pos_submit_order(UUID, UUID, JSONB, UUID, TEXT, TEXT, TEXT, TEXT) TO authenticated;

COMMIT;

NOTIFY pgrst, 'reload schema';
