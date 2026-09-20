-- ============================================================
-- POS SUBMIT ORDER v2: every send stamps a ROUND, instead of merging
-- a second round into the first one and destroying the boundary
-- ============================================================
-- Cafe suite Phase 0, file 3 of 4. APPLY ORDER:
--   1. 20260920_cafe_rounds.sql                   REQUIRED before this file
--   2. 20260920_cafe_item_options.sql             REQUIRED before this file
--   3. 20260920_pos_submit_order_rounds.sql       <- this file
--   4. 20260920_cafe_shop_and_table_settings.sql  (best after this file)
--
-- Also requires 20260915_pos_submit_order.sql (applied 2026-09-20): this file
-- REPLACES that function's body and asserts its signature first.
--
-- ── Old client and new client, both correct ─────────────────────────────────
--
-- The signature does not change. This is a CREATE OR REPLACE of
--
--   public.pos_submit_order(p_store_id UUID, p_table_id UUID, p_items JSONB,
--                           p_order_id UUID, p_customer_name TEXT,
--                           p_notes TEXT, p_idempotency_key TEXT,
--                           p_qr_token TEXT)
--
-- with the same eight argument NAMES, the same defaults and the same JSONB
-- envelope. Nothing new is asked of the caller:
--
--   * `source` needs no parameter. SPEC 6 marks a round QR-sourced when the
--     guest ordered "against the table's code", and that is exactly
--     `p_qr_token` being non-blank. The till sends NULL (the owner is exempt
--     from the token), a guest always sends one.
--   * the round's kitchen note is `p_notes`, which the current client already
--     sends and which still also lands on `orders.notes`.
--   * the client still sends NO prices. Products are priced from
--     `products.price` and options from `public.product_options`.
--   * the idempotency key is unchanged: same operation string
--     `pos_submit_order`, same advisory lock, same per-user replay.
--
-- So there is no old/new mismatch to get a PostgREST code for. Concretely:
--   * PGRST203 (ambiguous overload) is impossible: the opening guard aborts
--     unless the live function is exactly one overload with this signature,
--     and CREATE OR REPLACE on an identical signature cannot create a second.
--   * PGRST202 would only appear if some future client sent an argument name
--     this function does not have. It does not happen from either client
--     shipped today; `CoffeeShopService.createOrder` sends these eight names.
--   * 42883 would only appear if the function were dropped. It is not dropped
--     here; CREATE OR REPLACE also keeps the existing grants.
--
-- The OLD client keeps working unchanged and still produces a correct tab,
-- because everything it reads is still written exactly as before:
--   orders.items, orders.total_price, order_items, user_orders, store_orders,
--   table_orders, and `data.id` in the response. It simply ignores the new
--   `data.round_*` keys and the new warnings (it debugPrints them).
--
-- ── What changes ────────────────────────────────────────────────────────────
--
-- 1. EVERY send writes one `cafe_rounds` row and one `cafe_round_lines` row
--    per line of THAT send, with prices frozen. The tab-level merge into
--    `orders.items` / `order_items` is kept, verbatim, so the round boundary
--    is added rather than traded for the merged view.
--
-- 2. `source` is recorded instead of discarded. v1 wrote the constant
--    `metadata.source = 'pos_in_store'` for the till and the QR alike. That
--    constant is STILL written, unchanged, because `_isInStoreRow`
--    (servicescoffee_shop_service.dart) tests it. The real marker is
--    `cafe_rounds.source`, plus `orders.metadata.last_round_source` and
--    `table_orders.metadata.last_round_source` for a client that has not been
--    taught to read rounds yet.
--
-- 3. A round with no `p_order_id`, or with an unusable one, now JOINS the
--    table's open tab instead of opening a second one. SPEC 7: "QR round
--    arrives -> Merges into the open tab (opening one if the table was
--    available)". SPEC 6.1: "one open tab per table".
--    This is a real behaviour change for the old client and is called out
--    again in the report: the returned `data.id` can now be a tab the caller
--    did not open. `_updateTable(activeOrderId: orderId)` still does the right
--    thing with it. `data.attached` is now true for that case too.
--    A per-table advisory lock serialises two simultaneous first rounds, so
--    the pair cannot open two tabs and then collide with file 4's index.
--
-- 4. Options now cost money, and only ever on the server.
--      unit charged = products.price + SUM(product_options.price_on_top)
--    for the options the line names, matched case-insensitively by
--    (kind, name) against the item's own option rows. SPEC 6.1:
--    `tab total = SUM (unitPrice + SUM priceOnTop) x qty`.
--    Before file 2 is applied there are no option rows, so every price-on-top
--    is 0 and the money is identical to today's. AFTER file 2, only options an
--    owner has actually created with a non-zero price add anything. A
--    customisation whose kind is not size / milk / addon, or whose name is not
--    one of the item's options, is carried on the line as text and costs
--    nothing - exactly as today.
--
-- 5. New, additive response keys under `data`: round_id, round_number,
--    round_source, round_total, round_sent_at. Every v1 key is unchanged.
--
-- 6. New companion RPC `pos_set_round_state(p_round_id, p_state)` for
--    SPEC 7's "Mark served" and "Cancel a round". Store owner only.
--
-- ── Error vocabulary: unchanged ─────────────────────────────────────────────
--
-- Every v1 code, message and action is reproduced verbatim: unauthorized,
-- invalid_request, empty_order, invalid_item, idempotency_key_conflict,
-- store_not_found, store_closed, table_not_found, invalid_table_token,
-- product_unavailable, pos_order_internal_failure. No code is added, renamed
-- or reworded, and no refusal is added: an item whose `is_available` is false
-- is still SENT (v1 checked only `is_active`), with a new WARNING rather than
-- a new refusal, because warnings are advisory and a new refusal would strand
-- a till whose menu data is stale.
--
-- Warnings: `order_not_attached` keeps its exact v1 text and is now emitted
-- only when it is true, i.e. when a new tab really was started. Joining the
-- table's open tab emits `tab_joined` instead. `order_items_line_skipped` and
-- `user_link_skipped` are unchanged. New: `tab_joined`, `item_off_menu`,
-- `round_lines_skipped`, `tab_predates_rounds`.
--
-- ── The money invariant applies to tabs OPENED under v2 ─────────────────────
--
-- A tab that was already open when this file was applied carries lines that no
-- round accounts for. v2 serves it correctly - the merge carries those lines
-- exactly, and nobody is charged twice - but for that tab
-- `orders.total_price` is prior lines PLUS its rounds, so it can never equal
-- the sum of its round lines. Such a tab is marked at its first v2 round with
-- `cafe_rounds.metadata.tab_round_based = false` and a `tab_predates_rounds`
-- warning, and read-only check 1 at the foot of this file skips it, so the
-- invariant query does not raise a false alarm on the first real send after
-- apply. `pos_set_round_state` refuses to cancel a round on such a tab
-- (`tab_not_round_based`), computing the same thing arithmetically. Both marks
-- age out as the tabs are closed at the counter.
--
-- ── While this file is unapplied ────────────────────────────────────────────
--
-- `pos_submit_order` v1 stays live and correct. No round is ever written, so
-- `cafe_rounds` stays empty and every cafe surface that groups by round has
-- no data: the wall, the slip's round number, the per-round timestamps, the
-- late rule and #trade's order-to-table median. A second round still merges
-- into the first and the boundary is still lost. Options still cost nothing.
--
-- ── Rollback ────────────────────────────────────────────────────────────────
--
-- Unchanged from v1: every write happens after every check, and the body's
-- EXCEPTION clause runs the whole call as a subtransaction, so a failed send
-- leaves the tab and its earlier rounds exactly as they were.
-- ============================================================

BEGIN;

-- ── 1. Opening guard: the round tables and the option table ─────────────────

DO $$
DECLARE
  v_missing TEXT;
BEGIN
  SELECT string_agg(r.tbl || '.' || r.col, ', ' ORDER BY r.tbl, r.col)
    INTO v_missing
  FROM (
    VALUES
      ('cafe_rounds', 'id'), ('cafe_rounds', 'order_id'),
      ('cafe_rounds', 'store_id'), ('cafe_rounds', 'table_id'),
      ('cafe_rounds', 'round_number'), ('cafe_rounds', 'source'),
      ('cafe_rounds', 'submitted_by'), ('cafe_rounds', 'sent_at'),
      ('cafe_rounds', 'served_at'), ('cafe_rounds', 'cancelled_at'),
      ('cafe_rounds', 'note'), ('cafe_rounds', 'total_price'),
      ('cafe_rounds', 'metadata'),
      ('cafe_round_lines', 'round_id'), ('cafe_round_lines', 'order_id'),
      ('cafe_round_lines', 'store_id'), ('cafe_round_lines', 'product_id'),
      ('cafe_round_lines', 'product_name'), ('cafe_round_lines', 'photo_url'),
      ('cafe_round_lines', 'line_no'), ('cafe_round_lines', 'line_key'),
      ('cafe_round_lines', 'quantity'), ('cafe_round_lines', 'unit_price'),
      ('cafe_round_lines', 'options_total'), ('cafe_round_lines', 'options'),
      ('cafe_round_lines', 'subtotal'), ('cafe_round_lines', 'metadata'),
      ('product_options', 'product_id'), ('product_options', 'kind'),
      ('product_options', 'name'), ('product_options', 'price_on_top'),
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
    RAISE EXCEPTION 'pos_submit_order v2 aborted: missing column(s): %', v_missing
      USING HINT = 'Apply 20260920_cafe_rounds.sql and 20260920_cafe_item_options.sql first, in that order. Nothing was changed.';
  END IF;
END $$;

-- ── 2. Opening guard: exactly one pos_submit_order, with the 0915 signature ─
-- CREATE OR REPLACE on an identical signature keeps the grants and cannot
-- create an overload. If the live shape is anything else, stop: replacing it
-- blind is how PGRST203 gets into production.

DO $$
DECLARE
  v_count INTEGER;
  v_args  TEXT;
BEGIN
  SELECT count(*) INTO v_count
  FROM pg_proc p
  JOIN pg_namespace n ON n.oid = p.pronamespace
  WHERE n.nspname = 'public' AND p.proname = 'pos_submit_order';

  IF v_count <> 1 THEN
    RAISE EXCEPTION 'pos_submit_order v2 aborted: found % overload(s) of public.pos_submit_order, expected exactly 1. Apply 20260915_pos_submit_order.sql first, or drop the extra overloads. Nothing was changed.', v_count;
  END IF;

  SELECT pg_get_function_identity_arguments(p.oid) INTO v_args
  FROM pg_proc p
  JOIN pg_namespace n ON n.oid = p.pronamespace
  WHERE n.nspname = 'public' AND p.proname = 'pos_submit_order';

  IF v_args <> 'uuid, uuid, jsonb, uuid, text, text, text, text' THEN
    RAISE EXCEPTION 'pos_submit_order v2 aborted: the live signature is (%), not the 20260915 one (uuid, uuid, jsonb, uuid, text, text, text, text). Nothing was changed.', v_args;
  END IF;
END $$;

-- ── 3. pos_submit_order v2 ──────────────────────────────────────────────────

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
  v_token       TEXT := NULLIF(btrim(COALESCE(p_qr_token, '')), '');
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
  v_requested   BOOLEAN := FALSE;
  v_joined_tab  BOOLEAN := FALSE;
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
  v_product_available BOOLEAN;
  v_qty         INTEGER;
  v_qty_num     NUMERIC;
  v_valid       BOOLEAN;
  v_unit        DOUBLE PRECISION;
  v_unit_base   DOUBLE PRECISION;
  v_opt_total   DOUBLE PRECISION;
  v_opt_json    JSONB;
  v_subtotal    DOUBLE PRECISION;
  v_line        JSONB;
  v_line_key    TEXT;
  v_pos         INTEGER;
  v_total       DOUBLE PRECISION := 0;
  v_unit_count  INTEGER := 0;
  v_line_count  INTEGER := 0;
  v_skipped     INTEGER := 0;
  v_off_menu    INTEGER := 0;
  v_warnings    JSONB := '[]'::jsonb;
  -- v2 only
  v_source      TEXT;
  v_round_id    UUID;
  v_round_number INTEGER;
  v_round_total DOUBLE PRECISION := 0;
  v_round_lines JSONB := '[]'::jsonb;
  v_round_keys  TEXT[] := ARRAY[]::TEXT[];
  v_round_line  JSONB;
  v_round_skipped INTEGER := 0;
  v_sent_at     TIMESTAMPTZ;
  v_prior_rounds_sum NUMERIC := 0;
  v_tab_round_based BOOLEAN := TRUE;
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

  -- ── Idempotent replay (unchanged from v1) ──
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
  -- Unchanged from v1, digest-compared, never echoed.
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

  -- ── Where the round came from (SPEC 6: "QR-sourced round") ──
  -- The token IS the marker. The till has none; a guest always presents one.
  v_source := CASE WHEN v_token IS NOT NULL THEN 'qr' ELSE 'till' END;

  -- ── One open tab per table (SPEC 6.1, SPEC 7) ──
  -- The lock is per (store, table), so two first rounds arriving together
  -- cannot each decide the table is free and open a tab.
  PERFORM pg_advisory_xact_lock(
    hashtextextended('cafe_tab:' || p_store_id::text || ':' || p_table_id::text, 0));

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
      v_requested := TRUE;
    END IF;
  END IF;

  IF NOT v_attached THEN
    -- The table's own open tab, oldest first. `metadata.table_id` is what both
    -- writers stamp (`_createOrderDirect` and v1); `tableId` is the legacy key
    -- `_tableIdFromOrderRow` still reads.
    SELECT o.*
      INTO v_existing
    FROM public.orders o
    WHERE o.store_id = p_store_id
      AND COALESCE(o.metadata->>'table_id', o.metadata->>'tableId') = p_table_id::text
      AND lower(btrim(COALESCE(o.status, ''))) NOT IN ('completed', 'cancelled', 'delivered')
    ORDER BY o.created_at, o.id
    LIMIT 1
    FOR UPDATE;

    IF FOUND THEN
      v_attached := TRUE;
      v_joined_tab := TRUE;
    END IF;
  END IF;

  IF v_joined_tab THEN
    v_warnings := v_warnings || jsonb_build_array(
      'tab_joined: this round was added to the open tab already on this table.');
  ELSIF p_order_id IS NOT NULL AND NOT v_requested THEN
    -- Verbatim v1 text, now emitted only when it is true.
    v_warnings := v_warnings || jsonb_build_array(
      'order_not_attached: the previous order is closed, belongs to another table, or is not yours; a new order was started.');
  END IF;

  -- ── Does this tab consist of nothing but its rounds? ──
  -- A tab opened before this migration was applied carries lines that no round
  -- accounts for. It is still served correctly - the merge below carries them
  -- exactly - but for such a tab the money invariant (orders.total_price = SUM
  -- of round lines) is FALSE by construction, and the invariant query at the
  -- foot of this file must skip it rather than report a fault. Same arithmetic
  -- as pos_set_round_state's cancel guard, and derived for the same reason:
  -- orders.metadata is client-writable, so a stored flag could be forged.
  IF v_attached THEN
    SELECT COALESCE(SUM(l.subtotal), 0)::numeric
      INTO v_prior_rounds_sum
    FROM public.cafe_round_lines l
    JOIN public.cafe_rounds r ON r.id = l.round_id
    WHERE l.order_id = v_existing.id
      AND r.cancelled_at IS NULL;

    v_tab_round_based := abs(round(v_prior_rounds_sum, 2)
                             - round(COALESCE(v_existing.total_price, 0)::numeric, 2)) < 0.005;

    IF NOT v_tab_round_based THEN
      v_warnings := v_warnings || jsonb_build_array(
        'tab_predates_rounds: this tab already held lines that were never sent as a round; the round view shows only what was sent from now on.');
    END IF;
  END IF;

  -- ── Lines already on the bill (orders.items), carried exactly ──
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

  -- ── New lines: priced from products, options priced from product_options ──
  FOR v_entry, v_ord IN
    SELECT e.value, e.ord
    FROM jsonb_array_elements(p_items) WITH ORDINALITY AS e(value, ord)
    ORDER BY e.ord
  LOOP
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

    SELECT p.name, p.price, p.photo_url, p.store_id::text, p.is_active, p.is_available
      INTO v_product_name, v_product_price, v_product_photo, v_product_store,
           v_product_active, v_product_available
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

    -- Off the menu is a warning, never a refusal: v1 did not check it, and a
    -- till with a stale grid must still be able to take the money it took.
    IF v_product_available IS FALSE THEN
      v_off_menu := v_off_menu + 1;
    END IF;

    v_custom := CASE WHEN jsonb_typeof(v_entry->'customizations') = 'object'
                     THEN v_entry->'customizations'
                     ELSE '{}'::jsonb END;

    SELECT COALESCE(jsonb_object_agg(c.k, c.v), '{}'::jsonb),
           COALESCE(string_agg(c.k || '=' || c.v, ',' ORDER BY c.k COLLATE "C"), '')
      INTO v_custom, v_signature
    FROM jsonb_each_text(v_custom) AS c(k, v)
    WHERE c.v IS NOT NULL;

    -- SPEC 6.1's Option[], priced on the server and frozen onto the line. Only
    -- customisations whose key is one of the three kinds AND whose value names
    -- one of this item's own options are priced; anything else stays as text
    -- on metadata.customizations and costs nothing, as today.
    SELECT COALESCE(
             jsonb_agg(jsonb_build_object(
               'kind', o.kind,
               'name', o.name,
               'price_on_top', o.price_on_top)
             ORDER BY o.kind, o.name),
             '[]'::jsonb),
           COALESCE(SUM(o.price_on_top), 0)
      INTO v_opt_json, v_opt_total
    FROM jsonb_each_text(v_custom) AS c(k, v)
    JOIN public.product_options o
      ON o.product_id = v_product_id
     AND o.kind = lower(btrim(c.k))
     AND lower(btrim(o.name)) = lower(btrim(c.v));

    v_unit_base := COALESCE(v_product_price, 0);
    v_opt_total := COALESCE(v_opt_total, 0);
    v_unit := v_unit_base + v_opt_total;
    v_subtotal := v_unit * v_qty;

    v_line_key := v_product_id::text || '|' || v_signature || '|'
                  || to_char(round(v_unit::numeric, 2), 'FM999999999990.00');

    -- (a) this round's own line, prices frozen
    v_round_line := jsonb_build_object(
      'product_id', v_product_id::text,
      'product_name', COALESCE(v_product_name, ''),
      'photo_url', v_product_photo,
      'line_key', v_line_key,
      'quantity', v_qty,
      'unit_price', v_unit_base,
      'options_total', v_opt_total,
      'options', COALESCE(v_opt_json, '[]'::jsonb),
      'customizations', v_custom);

    v_pos := array_position(v_round_keys, v_line_key);
    IF v_pos IS NULL THEN
      v_round_lines := v_round_lines || jsonb_build_array(v_round_line);
      v_round_keys := array_append(v_round_keys, v_line_key);
    ELSE
      v_round_lines := jsonb_set(
        v_round_lines,
        ARRAY[(v_pos - 1)::text],
        (v_round_lines->(v_pos - 1)) || jsonb_build_object(
          'quantity', ((v_round_lines->(v_pos - 1))->>'quantity')::INTEGER + v_qty));
    END IF;

    v_round_total := v_round_total + v_subtotal;

    -- (b) the tab's merged line, exactly as v1 built it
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

  IF v_off_menu > 0 THEN
    v_warnings := v_warnings || jsonb_build_array(
      'item_off_menu: ' || v_off_menu || ' line(s) are marked off the menu and were sent anyway.');
  END IF;

  -- ── Totals ──
  SELECT COALESCE(SUM((l.value->>'subtotal')::DOUBLE PRECISION), 0),
         COALESCE(SUM((l.value->>'quantity')::INTEGER), 0),
         COUNT(*)
    INTO v_total, v_unit_count, v_line_count
  FROM jsonb_array_elements(v_lines) AS l(value);

  -- ── orders (the tab) ──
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

  -- Round number, under a per-tab lock. The UNIQUE (order_id, round_number)
  -- index in 20260920_cafe_rounds.sql is the backstop.
  PERFORM pg_advisory_xact_lock(hashtextextended('cafe_round:' || v_order_id::text, 0));

  SELECT COALESCE(MAX(r.round_number), 0) + 1
    INTO v_round_number
  FROM public.cafe_rounds r
  WHERE r.order_id = v_order_id;

  -- `source` stays the constant 'pos_in_store': `_isInStoreRow` in
  -- servicescoffee_shop_service.dart tests it, and changing it would hide
  -- every cafe order from the till. The round's own source is a new key.
  v_metadata := v_metadata
    || jsonb_build_object(
         'table_id', p_table_id::text,
         'item_count', v_line_count,
         'source', 'pos_in_store',
         'last_round_source', v_source,
         'round_count', v_round_number)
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

  -- ── order_items: the merged bill, one row per line (unchanged) ──
  DELETE FROM public.order_items WHERE order_id = v_order_id;

  FOR v_line, v_ord IN
    SELECT l.value, l.ord
    FROM jsonb_array_elements(v_lines) WITH ORDINALITY AS l(value, ord)
    ORDER BY l.ord
  LOOP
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

  -- ── The round (SPEC 7, "Send to the bar": the late clock starts here) ──
  v_sent_at := now();
  v_round_id := gen_random_uuid();

  INSERT INTO public.cafe_rounds (
    id, order_id, store_id, table_id, round_number, source, submitted_by,
    sent_at, note, total_price, metadata
  )
  VALUES (
    v_round_id, v_order_id, p_store_id, p_table_id, v_round_number, v_source,
    v_uid::text, v_sent_at, NULLIF(btrim(COALESCE(p_notes, '')), ''), v_round_total,
    jsonb_build_object('tab_round_based', v_tab_round_based)
    || CASE WHEN v_customer IS NOT NULL
            THEN jsonb_build_object('customer_name', v_customer)
            ELSE '{}'::jsonb END
  );

  FOR v_round_line, v_ord IN
    SELECT l.value, l.ord
    FROM jsonb_array_elements(v_round_lines) WITH ORDINALITY AS l(value, ord)
    ORDER BY l.ord
  LOOP
    IF COALESCE(v_round_line->>'product_id', '') !~ c_uuid_re
       OR (v_round_line->>'quantity')::INTEGER < 1 THEN
      v_round_skipped := v_round_skipped + 1;
      CONTINUE;
    END IF;

    INSERT INTO public.cafe_round_lines (
      round_id, order_id, store_id, product_id, product_name, photo_url,
      line_no, line_key, quantity, unit_price, options_total, options, metadata
    )
    VALUES (
      v_round_id,
      v_order_id,
      p_store_id,
      (v_round_line->>'product_id')::UUID,
      COALESCE(v_round_line->>'product_name', ''),
      v_round_line->>'photo_url',
      v_ord::INTEGER,
      COALESCE(v_round_line->>'line_key', ''),
      (v_round_line->>'quantity')::INTEGER,
      (v_round_line->>'unit_price')::DOUBLE PRECISION,
      (v_round_line->>'options_total')::DOUBLE PRECISION,
      COALESCE(v_round_line->'options', '[]'::jsonb),
      jsonb_build_object(
        'table_id', p_table_id::text,
        'customizations', COALESCE(v_round_line->'customizations', '{}'::jsonb))
    );
  END LOOP;

  IF v_round_skipped > 0 THEN
    v_warnings := v_warnings || jsonb_build_array(
      'round_lines_skipped: ' || v_round_skipped || ' line(s) of this round had no valid product id or quantity.');
  END IF;

  -- ── Links (unchanged) ──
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

  -- ── table_orders link (unchanged shape, plus last_round_source) ──
  INSERT INTO public.table_orders (
    id, table_id, store_id, status, total_price, items, metadata, user_id, updated_at
  )
  VALUES (
    v_order_id, p_table_id, p_store_id, 'open', v_total, v_lines,
    jsonb_build_object(
      'order_id', v_order_id::text,
      'source', 'pos_in_store',
      'last_round_source', v_source),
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

  -- ── Response: every v1 key, plus the round ──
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
      'total_price', v_total,
      'item_count', v_line_count,
      'unit_count', v_unit_count,
      -- v1 meaning kept: the round landed on an existing tab. That tab is now
      -- also the table's open tab when p_order_id was null or unusable.
      'attached', v_attached,
      'round_id', v_round_id,
      'round_number', v_round_number,
      'round_source', v_source,
      'round_total', v_round_total,
      'round_sent_at', v_sent_at));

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
        'code', 'pos_order_internal_failure',
        'message', 'The order could not be saved.',
        'action', 'Nothing was changed. Try sending the order again.',
        'sqlstate', SQLSTATE));
END;
$$;

COMMENT ON FUNCTION public.pos_submit_order(UUID, UUID, JSONB, UUID, TEXT, TEXT, TEXT, TEXT) IS
  'v2 (20260920_pos_submit_order_rounds.sql): same signature and same envelope as 20260915, plus one cafe_rounds row and its cafe_round_lines per send, options priced from product_options, source derived from p_qr_token, and a round that joins the table''s open tab instead of opening a second one.';

-- ── 4. pos_set_round_state: Mark served, Cancel a round (SPEC 7) ────────────
--
-- Store owner only: SPEC 2 says "A ticket leaves the wall only when a human
-- taps it on the floor plan or the till", and both are staff surfaces. A guest
-- can never move their own round.
--
-- Cancel recomputes the tab from the surviving rounds. It refuses unless the
-- tab is ENTIRELY built from rounds, and that is DERIVED, never read from a
-- flag: `orders.metadata` is client-writable today (orders_user_access is
-- FOR ALL USING with no WITH CHECK and no column list), so a stored
-- "rounds_complete" marker could be forged onto a legacy tab and the recompute
-- would then delete lines that no round accounts for. The test is arithmetic:
-- the non-cancelled round lines must already add up to orders.total_price to
-- 2 dp. If they do not, the refusal is `tab_not_round_based` and nothing is
-- touched.

DO $$
DECLARE
  v_sig TEXT;
BEGIN
  FOR v_sig IN
    SELECT p.oid::regprocedure::text
    FROM pg_proc p
    JOIN pg_namespace n ON n.oid = p.pronamespace
    WHERE n.nspname = 'public'
      AND p.proname = 'pos_set_round_state'
  LOOP
    EXECUTE 'DROP FUNCTION IF EXISTS ' || v_sig;
  END LOOP;
END $$;

CREATE OR REPLACE FUNCTION public.pos_set_round_state(
  p_round_id UUID,
  p_state TEXT
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  c_uuid_re    CONSTANT TEXT := '^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$';
  v_uid        UUID := auth.uid();
  v_state      TEXT := lower(btrim(COALESCE(p_state, '')));
  v_round      public.cafe_rounds%ROWTYPE;
  v_order      public.orders%ROWTYPE;
  v_owner      TEXT;
  v_rounds_sum NUMERIC;
  v_lines      JSONB := '[]'::jsonb;
  v_total      DOUBLE PRECISION := 0;
  v_unit_count INTEGER := 0;
  v_line_count INTEGER := 0;
  v_skipped    INTEGER := 0;
  v_rec        RECORD;
  v_metadata   JSONB;
  v_warnings   JSONB := '[]'::jsonb;
  v_at         TIMESTAMPTZ;
BEGIN
  IF v_uid IS NULL THEN
    RETURN jsonb_build_object(
      'success', false, 'status', 'error', 'data', NULL, 'warnings', '[]'::jsonb,
      'error', jsonb_build_object(
        'code', 'unauthorized',
        'message', 'You are not signed in.',
        'action', 'Sign in again before changing the round.'));
  END IF;

  IF p_round_id IS NULL THEN
    RETURN jsonb_build_object(
      'success', false, 'status', 'error', 'data', NULL, 'warnings', '[]'::jsonb,
      'error', jsonb_build_object(
        'code', 'invalid_request',
        'message', 'The round is missing.',
        'action', 'Reopen the table and try again.'));
  END IF;

  IF v_state NOT IN ('served', 'cancelled') THEN
    RETURN jsonb_build_object(
      'success', false, 'status', 'error', 'data', NULL, 'warnings', '[]'::jsonb,
      'error', jsonb_build_object(
        'code', 'invalid_state',
        'message', 'A round can only be marked served or cancelled.',
        'action', 'Try again from the floor plan or the till.'));
  END IF;

  SELECT r.* INTO v_round
  FROM public.cafe_rounds r
  WHERE r.id = p_round_id
  FOR UPDATE;

  IF NOT FOUND THEN
    RETURN jsonb_build_object(
      'success', false, 'status', 'error', 'data', NULL, 'warnings', '[]'::jsonb,
      'error', jsonb_build_object(
        'code', 'round_missing',
        'message', 'This round no longer exists.',
        'action', 'Refresh the floor plan.'));
  END IF;

  SELECT s.owner_id::text INTO v_owner
  FROM public.stores s
  WHERE s.id = v_round.store_id;

  IF v_owner IS NULL OR v_owner IS DISTINCT FROM v_uid::text THEN
    RETURN jsonb_build_object(
      'success', false, 'status', 'error', 'data', NULL, 'warnings', '[]'::jsonb,
      'error', jsonb_build_object(
        'code', 'store_only',
        'message', 'Only the shop can change a round.',
        'action', 'Ask the staff at the counter.'));
  END IF;

  v_at := now();

  -- ── Mark served ──
  IF v_state = 'served' THEN
    IF v_round.cancelled_at IS NOT NULL THEN
      RETURN jsonb_build_object(
        'success', false, 'status', 'error', 'data', NULL, 'warnings', '[]'::jsonb,
        'error', jsonb_build_object(
          'code', 'round_finalized',
          'message', 'This round was cancelled.',
          'action', 'Send a new round instead.'));
    END IF;

    IF v_round.served_at IS NOT NULL THEN
      RETURN jsonb_build_object(
        'success', true, 'status', 'success', 'error', NULL,
        'warnings', jsonb_build_array('round_already_served: someone marked this round served already.'),
        'data', jsonb_build_object(
          'round_id', v_round.id,
          'order_id', v_round.order_id,
          'round_number', v_round.round_number,
          'state', 'served',
          'served_at', v_round.served_at,
          'cancelled_at', NULL,
          'tab_total', NULL));
    END IF;

    UPDATE public.cafe_rounds
    SET served_at = v_at
    WHERE id = p_round_id;

    RETURN jsonb_build_object(
      'success', true, 'status', 'success', 'error', NULL, 'warnings', '[]'::jsonb,
      'data', jsonb_build_object(
        'round_id', v_round.id,
        'order_id', v_round.order_id,
        'round_number', v_round.round_number,
        'state', 'served',
        'served_at', v_at,
        'cancelled_at', NULL,
        'tab_total', NULL));
  END IF;

  -- ── Cancel a round ──
  IF v_round.cancelled_at IS NOT NULL THEN
    RETURN jsonb_build_object(
      'success', true, 'status', 'success', 'error', NULL,
      'warnings', jsonb_build_array('round_already_cancelled: this round was cancelled already.'),
      'data', jsonb_build_object(
        'round_id', v_round.id,
        'order_id', v_round.order_id,
        'round_number', v_round.round_number,
        'state', 'cancelled',
        'served_at', NULL,
        'cancelled_at', v_round.cancelled_at,
        'tab_total', NULL));
  END IF;

  IF v_round.served_at IS NOT NULL THEN
    RETURN jsonb_build_object(
      'success', false, 'status', 'error', 'data', NULL, 'warnings', '[]'::jsonb,
      'error', jsonb_build_object(
        'code', 'round_finalized',
        'message', 'This round was already served.',
        'action', 'Take it off the tab at the counter instead.'));
  END IF;

  SELECT o.* INTO v_order
  FROM public.orders o
  WHERE o.id = v_round.order_id
  FOR UPDATE;

  IF NOT FOUND THEN
    RETURN jsonb_build_object(
      'success', false, 'status', 'error', 'data', NULL, 'warnings', '[]'::jsonb,
      'error', jsonb_build_object(
        'code', 'order_missing',
        'message', 'This tab no longer exists.',
        'action', 'Refresh the floor plan.'));
  END IF;

  IF lower(btrim(COALESCE(v_order.status, ''))) IN ('completed', 'cancelled', 'delivered') THEN
    RETURN jsonb_build_object(
      'success', false, 'status', 'error', 'data', NULL, 'warnings', '[]'::jsonb,
      'error', jsonb_build_object(
        'code', 'order_finalized',
        'message', 'This tab is already closed.',
        'action', 'Nothing was changed.'));
  END IF;

  -- Derived, never trusted from a stored flag: does the tab consist of
  -- nothing but its rounds?
  SELECT COALESCE(SUM(l.subtotal), 0)::numeric
    INTO v_rounds_sum
  FROM public.cafe_round_lines l
  JOIN public.cafe_rounds r ON r.id = l.round_id
  WHERE l.order_id = v_order.id
    AND r.cancelled_at IS NULL;

  IF abs(round(v_rounds_sum, 2)
         - round(COALESCE(v_order.total_price, 0)::numeric, 2)) >= 0.005 THEN
    RETURN jsonb_build_object(
      'success', false, 'status', 'error', 'data', NULL, 'warnings', '[]'::jsonb,
      'error', jsonb_build_object(
        'code', 'tab_not_round_based',
        'message', 'This tab holds lines that were not sent as a round, so a round cannot be cancelled on its own.',
        'action', 'Close the tab at the counter instead. Nothing was changed.'));
  END IF;

  UPDATE public.cafe_rounds
  SET cancelled_at = v_at
  WHERE id = p_round_id;

  -- Rebuild the tab from the rounds that survive, merged by the same line_key
  -- pos_submit_order uses, in first-sent order.
  FOR v_rec IN
    SELECT l.line_key AS line_key,
           min(r.round_number::bigint * 1000000 + l.line_no) AS sort_pos,
           (array_agg(l.product_id ORDER BY r.round_number, l.line_no))[1] AS product_id,
           (array_agg(l.product_name ORDER BY r.round_number, l.line_no))[1] AS product_name,
           (array_agg(l.photo_url ORDER BY r.round_number, l.line_no))[1] AS photo_url,
           (array_agg(l.metadata ORDER BY r.round_number, l.line_no))[1] AS line_metadata,
           (array_agg(l.unit_price + l.options_total ORDER BY r.round_number, l.line_no))[1] AS unit_price,
           SUM(l.quantity)::INTEGER AS quantity,
           SUM(l.subtotal)::DOUBLE PRECISION AS subtotal
    FROM public.cafe_round_lines l
    JOIN public.cafe_rounds r ON r.id = l.round_id
    WHERE l.order_id = v_order.id
      AND r.cancelled_at IS NULL
    GROUP BY l.line_key
    ORDER BY 2
  LOOP
    v_lines := v_lines || jsonb_build_array(jsonb_build_object(
      'product_id', COALESCE(v_rec.product_id::text, ''),
      'store_id', v_round.store_id::text,
      'product_name', COALESCE(v_rec.product_name, ''),
      'unit_price', v_rec.unit_price,
      'quantity', v_rec.quantity,
      'subtotal', v_rec.subtotal,
      'photo_url', v_rec.photo_url,
      'table_id', COALESCE(v_round.table_id::text, ''),
      'metadata', jsonb_build_object(
        'customizations',
        COALESCE(v_rec.line_metadata->'customizations', '{}'::jsonb))));

    v_total := v_total + v_rec.subtotal;
    v_unit_count := v_unit_count + v_rec.quantity;
    v_line_count := v_line_count + 1;
  END LOOP;

  v_metadata := CASE WHEN jsonb_typeof(v_order.metadata) = 'object'
                     THEN v_order.metadata ELSE '{}'::jsonb END;
  v_metadata := v_metadata || jsonb_build_object('item_count', v_line_count);

  UPDATE public.orders
  SET total_price = v_total,
      items = v_lines,
      metadata = v_metadata
  WHERE id = v_order.id;

  DELETE FROM public.order_items WHERE order_id = v_order.id;

  FOR v_rec IN
    SELECT l.line_key AS line_key,
           min(r.round_number::bigint * 1000000 + l.line_no) AS sort_pos,
           (array_agg(l.product_id ORDER BY r.round_number, l.line_no))[1] AS product_id,
           (array_agg(l.product_name ORDER BY r.round_number, l.line_no))[1] AS product_name,
           (array_agg(l.photo_url ORDER BY r.round_number, l.line_no))[1] AS photo_url,
           (array_agg(l.metadata ORDER BY r.round_number, l.line_no))[1] AS line_metadata,
           (array_agg(l.unit_price + l.options_total ORDER BY r.round_number, l.line_no))[1] AS unit_price,
           SUM(l.quantity)::INTEGER AS quantity,
           SUM(l.subtotal)::DOUBLE PRECISION AS subtotal
    FROM public.cafe_round_lines l
    JOIN public.cafe_rounds r ON r.id = l.round_id
    WHERE l.order_id = v_order.id
      AND r.cancelled_at IS NULL
    GROUP BY l.line_key
    ORDER BY 2
  LOOP
    IF v_rec.product_id IS NULL OR COALESCE(v_rec.product_id::text, '') !~ c_uuid_re
       OR v_rec.quantity < 1 THEN
      v_skipped := v_skipped + 1;
      CONTINUE;
    END IF;

    INSERT INTO public.order_items (
      order_id, product_id, store_id, product_name, unit_price, quantity,
      subtotal, metadata, line_key
    )
    VALUES (
      v_order.id,
      v_rec.product_id,
      v_round.store_id,
      COALESCE(v_rec.product_name, ''),
      v_rec.unit_price,
      v_rec.quantity,
      v_rec.subtotal,
      jsonb_build_object(
        'table_id', COALESCE(v_round.table_id::text, ''),
        'customizations', COALESCE(v_rec.line_metadata->'customizations', '{}'::jsonb),
        'photo_url', v_rec.photo_url),
      v_rec.line_key
    );
  END LOOP;

  IF v_skipped > 0 THEN
    v_warnings := v_warnings || jsonb_build_array(
      'order_items_line_skipped: ' || v_skipped || ' line(s) had no valid product id or quantity and are kept only on the order.');
  END IF;

  UPDATE public.table_orders
  SET total_price = v_total,
      items = v_lines,
      updated_at = v_at
  WHERE id = v_order.id;

  RETURN jsonb_build_object(
    'success', true, 'status', 'success', 'error', NULL, 'warnings', v_warnings,
    'data', jsonb_build_object(
      'round_id', v_round.id,
      'order_id', v_round.order_id,
      'round_number', v_round.round_number,
      'state', 'cancelled',
      'served_at', NULL,
      'cancelled_at', v_at,
      'tab_total', v_total));
EXCEPTION
  WHEN OTHERS THEN
    RETURN jsonb_build_object(
      'success', false, 'status', 'error', 'data', NULL, 'warnings', '[]'::jsonb,
      'error', jsonb_build_object(
        'code', 'pos_round_state_internal_failure',
        'message', 'The round could not be changed.',
        'action', 'Nothing was changed. Try again.',
        'sqlstate', SQLSTATE));
END;
$$;

COMMENT ON FUNCTION public.pos_set_round_state(UUID, TEXT) IS
  'SPEC 7: "Mark served" stamps cafe_rounds.served_at; "Cancel a round" stamps cancelled_at and rebuilds orders.items / orders.total_price / order_items / table_orders from the surviving rounds. Store owner only. Cancel refuses with tab_not_round_based unless the non-cancelled round lines already equal orders.total_price to 2 dp.';

-- ── 5. Owner and grants ─────────────────────────────────────────────────────
-- CREATE OR REPLACE on pos_submit_order keeps its 20260915 owner and grants;
-- they are re-asserted here so the file is correct on a database where the
-- function was created some other way.

DO $$
BEGIN
  EXECUTE 'ALTER FUNCTION public.pos_submit_order(UUID, UUID, JSONB, UUID, TEXT, TEXT, TEXT, TEXT) OWNER TO postgres';
EXCEPTION WHEN insufficient_privilege OR undefined_object THEN
  RAISE NOTICE 'Could not set owner on pos_submit_order; verify manually.';
END $$;

REVOKE ALL ON FUNCTION public.pos_submit_order(UUID, UUID, JSONB, UUID, TEXT, TEXT, TEXT, TEXT) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.pos_submit_order(UUID, UUID, JSONB, UUID, TEXT, TEXT, TEXT, TEXT) FROM anon;
GRANT EXECUTE ON FUNCTION public.pos_submit_order(UUID, UUID, JSONB, UUID, TEXT, TEXT, TEXT, TEXT) TO authenticated;

DO $$
BEGIN
  EXECUTE 'ALTER FUNCTION public.pos_set_round_state(UUID, TEXT) OWNER TO postgres';
EXCEPTION WHEN insufficient_privilege OR undefined_object THEN
  RAISE NOTICE 'Could not set owner on pos_set_round_state; verify manually.';
END $$;

REVOKE ALL ON FUNCTION public.pos_set_round_state(UUID, TEXT) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.pos_set_round_state(UUID, TEXT) FROM anon;
GRANT EXECUTE ON FUNCTION public.pos_set_round_state(UUID, TEXT) TO authenticated;

-- ── 6. Closing assertion ────────────────────────────────────────────────────

DO $$
DECLARE
  v_count INTEGER;
BEGIN
  SELECT count(*) INTO v_count
  FROM pg_proc p
  JOIN pg_namespace n ON n.oid = p.pronamespace
  WHERE n.nspname = 'public' AND p.proname = 'pos_submit_order';

  IF v_count <> 1 THEN
    RAISE EXCEPTION 'pos_submit_order v2 aborted: % overload(s) of pos_submit_order after the replace; PostgREST would answer every call with PGRST203. Nothing was changed.', v_count;
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_proc p
    JOIN pg_namespace n ON n.oid = p.pronamespace
    WHERE n.nspname = 'public'
      AND p.proname = 'pos_submit_order'
      AND p.prosecdef
      AND pg_get_userbyid(p.proowner) = 'postgres'
  ) THEN
    RAISE EXCEPTION 'pos_submit_order v2 aborted: the function is not SECURITY DEFINER owned by postgres, so its writes would be refused by RLS. Nothing was changed.';
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_proc p
    JOIN pg_namespace n ON n.oid = p.pronamespace
    WHERE n.nspname = 'public'
      AND p.proname = 'pos_set_round_state'
      AND p.prosecdef
      AND pg_get_userbyid(p.proowner) = 'postgres'
  ) THEN
    RAISE EXCEPTION 'pos_submit_order v2 aborted: pos_set_round_state is not SECURITY DEFINER owned by postgres. Nothing was changed.';
  END IF;
END $$;

COMMIT;

NOTIFY pgrst, 'reload schema';

-- ── Read-only checks, after applying ────────────────────────────────────────
--
-- 1. THE INVARIANT. One row per cafe tab whose three money representations
--    disagree. It must return 0 rows, now and after every cafe release.
--
--    It applies only to a tab that consists of NOTHING BUT its rounds. A tab
--    that was already open when this file was applied keeps lines no round
--    accounts for, and is marked at its first v2 round with
--    `cafe_rounds.metadata.tab_round_based = false`. Those tabs are excluded
--    here on purpose: they are served correctly, but their total is prior
--    lines PLUS rounds, and reporting them would be a false alarm on the
--    first real send after apply. They age out as they are closed.
--
--    select o.id,
--           round(o.total_price::numeric, 2)                    as tab_total,
--           round(coalesce(r.rounds_total, 0)::numeric, 2)      as rounds_total,
--           round(coalesce(i.items_total, 0)::numeric, 2)       as order_items_total
--      from public.orders o
--      left join (
--        select l.order_id, sum(l.subtotal) as rounds_total
--          from public.cafe_round_lines l
--          join public.cafe_rounds cr on cr.id = l.round_id
--         where cr.cancelled_at is null
--         group by 1
--      ) r on r.order_id = o.id
--      left join (
--        select order_id, sum(subtotal) as items_total
--          from public.order_items group by 1
--      ) i on i.order_id = o.id
--     where exists (select 1 from public.cafe_rounds c where c.order_id = o.id)
--       and not exists (select 1 from public.cafe_rounds c
--                        where c.order_id = o.id
--                          and c.metadata->>'tab_round_based' = 'false')
--       and (round(o.total_price::numeric,2) <> round(coalesce(r.rounds_total,0)::numeric,2)
--            or round(o.total_price::numeric,2) <> round(coalesce(i.items_total,0)::numeric,2));
--    -> 0 rows.
--
--    1b. The tabs the query above skips, and why. Expected to be only tabs
--        that were open when this file was applied:
--    select distinct o.id, o.order_number, o.status, o.total_price
--      from public.orders o
--      join public.cafe_rounds c on c.order_id = o.id
--     where c.metadata->>'tab_round_based' = 'false';
--
-- 2. Exactly one overload, SECURITY DEFINER, owned by postgres, with the
--    unchanged signature:
--    select p.proname, pg_get_function_identity_arguments(p.oid), p.prosecdef,
--           pg_get_userbyid(p.proowner)
--      from pg_proc p join pg_namespace n on n.oid = p.pronamespace
--     where n.nspname = 'public'
--       and p.proname in ('pos_submit_order','pos_set_round_state');
--    -> pos_submit_order  | uuid, uuid, jsonb, uuid, text, text, text, text | t | postgres
--       pos_set_round_state | uuid, text                                    | t | postgres
--
-- 3. Grants (authenticated only, never anon or PUBLIC):
--    select routine_name, grantee, privilege_type
--      from information_schema.routine_privileges
--     where routine_schema = 'public'
--       and routine_name in ('pos_submit_order','pos_set_round_state')
--     order by 1, 2;
--
-- 4. Rounds, once the first cafe order has been sent:
--    select r.round_number, r.source, r.sent_at, r.served_at, r.cancelled_at,
--           r.total_price, count(l.id) as lines
--      from public.cafe_rounds r
--      left join public.cafe_round_lines l on l.round_id = r.id
--     group by r.id order by r.sent_at desc limit 20;
--
-- 5. One open tab per table (must return 0 rows; file 4 turns it into an index):
--    select coalesce(metadata->>'table_id', metadata->>'tableId') as table_id,
--           count(*) as open_tabs
--      from public.orders
--     where order_type = 'in_store'
--       and coalesce(metadata->>'table_id', metadata->>'tableId') is not null
--       and lower(btrim(coalesce(status,''))) not in ('completed','cancelled','delivered')
--     group by 1 having count(*) > 1;
--
-- 6. Option money actually reached a line (after an option is defined and
--    ordered):
--    select product_name, unit_price, options_total, quantity, subtotal, options
--      from public.cafe_round_lines
--     where options_total > 0 order by created_at desc limit 10;
