-- ============================================================
-- CHECKOUT: the delivery fee is rounded to whole pounds, a delivery order
-- needs the shopper's location, and that location is saved on the order
-- ============================================================
-- CTO-approved 2026-09-17 (docs/engineering/STATUS.md §1.7, Wave B). Closes
-- backend known issue 20 ("delivery fee unpriced when a delivery order carries
-- no shopper coordinates").
--
-- REQUIRES 20260916_checkout_server_fee_and_address.sql (applied 2026-09-15).
-- Independent of the three 20260917_* files: it touches only `orders` columns,
-- the two checkout functions and the fee helpers. The opening guard aborts,
-- changing nothing, unless the 0916 forms of the functions are the ones in
-- the database.
--
-- ── Signatures: UNCHANGED ───────────────────────────────────────────────────
--
-- Both functions keep 0916's argument names, order, types and defaults
-- exactly (12 and 14 arguments), so this file uses CREATE OR REPLACE with no
-- DROP. No overload can appear (no PGRST203), the owner and the grants are
-- kept, and the deployed client's calls resolve as before. Owner and EXECUTE
-- are re-asserted at the end anyway, identical to 0916.
--
-- ── 1. The fee is rounded to the nearest 1 EGP ─────────────────────────────
--
--   fee = round((distance_km * 5.0)::numeric)::double precision
--
-- Postgres `round(numeric)` breaks ties AWAY FROM ZERO, which for a fee (never
-- negative) is half-up: 12.72 -> 13, 12.50 -> 13, 12.49 -> 12, 0.4 -> 0.
-- NOT `round(double precision)`: that one breaks ties to even (12.5 -> 12),
-- and 5 EGP/km makes an exact .5 reachable (2.5 km).
-- Dart equivalent: `(distanceKm * 5.0).roundToDouble()` (Dart's round is also
-- half away from zero). The float8 -> numeric cast keeps 15 significant
-- digits, so the two can differ only for a product within ~1e-14 of x.5.
--
-- The rounding is inside public.marketplace_delivery_fee_egp, the one place
-- the formula lives. orders.delivery_fee stores the ROUNDED fee;
-- orders.delivery_distance_km stays UNROUNDED. The response `data` echoes both.
--
-- ── 2. A delivery order needs the shopper's location ───────────────────────
--
-- New envelope error, same shape as delivery_address_required:
--   success false, status 'error', data NULL, error.code 'delivery_location_required'
-- Returned when ALL of:
--   * the order is a delivery (lower(COALESCE(p_order_type,'delivery')) = 'delivery')
--   * the store is locatable: COALESCE(stores.latitude, products.latitude) and
--     COALESCE(stores.longitude, products.longitude) are both non-NULL,
--     non-zero and in range (the same per-field fallback the fee uses)
--   * the shopper's location is missing: p_delivery_lat or p_delivery_lng is
--     NULL or 0 (0 is the repository-wide "no location")
-- Nothing is written when it is returned. Unchanged:
--   * pickup (any non-delivery order type): no location needed, fee 0
--   * a store that is not locatable: the order is placed with fee 0 and
--     distance NULL, as today
--   * out-of-range shopper coordinates: still invalid_delivery_location,
--     checked first, before any row is read
-- Where it sits: after the cart / product, store, stock and price checks (the
-- store's coordinates are only known then) and before the order row is
-- inserted. An idempotent replay is answered from the stored response first.
-- A delivery order still needs an address as well (delivery_address_required,
-- checked earlier, unchanged).
--
-- ── 3. The shopper's coordinates are saved on the order ────────────────────
--
-- New nullable columns orders.delivery_lat / orders.delivery_lng (double
-- precision), CHECKed: each NULL or in range (lat -90..90, lng -180..180; NaN
-- and infinities refused), and both NULL or both set. Both checkouts write
-- them for a DELIVERY order whose shopper location was given (both halves
-- non-NULL and non-zero), including one to an unlocatable store; otherwise
-- both NULL (a pickup order never stores the shopper's position). The
-- response `data` gains `delivery_lat` and `delivery_lng`.
-- These are NOT the `latitude`/`longitude` that OrderRepository.createOrder
-- writes (backend known issue 19): orders still has no columns by those names.
-- Like delivery_fee, the columns are writable by the order's shopper and store
-- owner through `orders_user_access` (known issue 6); no policy changes here.
--
-- ── Deploy: what this changes for the live client ──────────────────────────
--
-- The live build (db64da33) sends p_delivery_lat/p_delivery_lng whenever it
-- has a non-zero point, so a located delivery checkout works unchanged, with a
-- whole-pound fee that can differ from the screen's by up to 0.50 EGP.
-- A delivery checkout WITHOUT a point, to a store with coordinates, used to be
-- placed with fee 0 and is now refused with delivery_location_required, a code
-- the live client does not know by name. That includes a TYPED address on the
-- web while the Geocoding API is disabled on the web Maps key (CLAUDE.md
-- §Pending): until it is enabled, web shoppers must use "Use my location".
--
-- Idempotent: ADD COLUMN IF NOT EXISTS, guarded ADD CONSTRAINT, CREATE OR
-- REPLACE with identical signatures.
-- ============================================================

BEGIN;

-- ── 1. Opening guard ────────────────────────────────────────────────────────

DO $$
DECLARE
  v_missing TEXT;
BEGIN
  SELECT string_agg(r.tbl || '.' || r.col, ', ' ORDER BY r.tbl, r.col)
    INTO v_missing
  FROM (
    VALUES
      ('stores', 'latitude'), ('stores', 'longitude'),
      ('products', 'latitude'), ('products', 'longitude'),
      ('orders', 'delivery_fee'), ('orders', 'delivery_distance_km'),
      ('orders', 'delivery_street'), ('orders', 'delivery_area')
  ) AS r(tbl, col)
  WHERE NOT EXISTS (
    SELECT 1
    FROM information_schema.columns c
    WHERE c.table_schema = 'public'
      AND c.table_name = r.tbl
      AND c.column_name = r.col
  );

  IF v_missing IS NOT NULL THEN
    RAISE EXCEPTION 'checkout_rounding_location aborted: missing column(s): %', v_missing
      USING HINT = 'Apply 20260916_checkout_server_fee_and_address.sql first. Nothing was changed.';
  END IF;

  -- Exactly the 0916 forms, and nothing else by these names. Otherwise the
  -- CREATE OR REPLACE below would add an overload and every call would fail
  -- with PGRST203.
  IF (SELECT count(*) FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace
      WHERE n.nspname = 'public' AND p.proname = 'marketplace_checkout') <> 1
     OR to_regprocedure('public.marketplace_checkout(uuid, text, text, text, text, text, double precision, double precision, double precision, double precision, text, text)') IS NULL
     OR (SELECT count(*) FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace
         WHERE n.nspname = 'public' AND p.proname = 'marketplace_checkout_single_product') <> 1
     OR to_regprocedure('public.marketplace_checkout_single_product(uuid, uuid, text, integer, text, text, text, text, double precision, double precision, double precision, double precision, text, text)') IS NULL
     OR to_regprocedure('public.marketplace_delivery_distance_km(double precision, double precision, double precision, double precision)') IS NULL
     OR to_regprocedure('public.marketplace_delivery_fee_egp(double precision)') IS NULL THEN
    RAISE EXCEPTION 'checkout_rounding_location aborted: the checkout functions are not exactly the 20260916 forms (12 / 14 arguments, one of each), or the fee helpers are missing'
      USING HINT = 'Apply 20260916_checkout_server_fee_and_address.sql first, or look in pg_proc for extra overloads. Nothing was changed.';
  END IF;
END $$;

-- ── 2. The shopper's coordinates on the order ───────────────────────────────

ALTER TABLE public.orders
  ADD COLUMN IF NOT EXISTS delivery_lat DOUBLE PRECISION,
  ADD COLUMN IF NOT EXISTS delivery_lng DOUBLE PRECISION;

COMMENT ON COLUMN public.orders.delivery_lat IS
  'Shopper latitude sent to checkout for a delivery order (what the fee was priced from). NULL for pickup orders and orders placed without a location.';
COMMENT ON COLUMN public.orders.delivery_lng IS
  'Shopper longitude sent to checkout for a delivery order (what the fee was priced from). NULL for pickup orders and orders placed without a location.';

-- Added while every row holds NULL, so the validation scans cannot fail.
-- NaN sorts above every number in Postgres, so the upper bound refuses it; the
-- bounds refuse both infinities.
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conrelid = 'public.orders'::regclass
      AND conname = 'orders_delivery_lat_range'
  ) THEN
    ALTER TABLE public.orders
      ADD CONSTRAINT orders_delivery_lat_range
      CHECK (delivery_lat IS NULL OR (delivery_lat >= -90 AND delivery_lat <= 90));
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conrelid = 'public.orders'::regclass
      AND conname = 'orders_delivery_lng_range'
  ) THEN
    ALTER TABLE public.orders
      ADD CONSTRAINT orders_delivery_lng_range
      CHECK (delivery_lng IS NULL OR (delivery_lng >= -180 AND delivery_lng <= 180));
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conrelid = 'public.orders'::regclass
      AND conname = 'orders_delivery_point_pair'
  ) THEN
    ALTER TABLE public.orders
      ADD CONSTRAINT orders_delivery_point_pair
      CHECK ((delivery_lat IS NULL) = (delivery_lng IS NULL));
  END IF;
END $$;

-- ── 3. The fee, rounded; and one locatable test ─────────────────────────────
-- Same signature and return type as 0916, so CREATE OR REPLACE keeps the owner
-- and the closed EXECUTE; both are re-asserted below.

CREATE OR REPLACE FUNCTION public.marketplace_delivery_fee_egp(
  p_distance_km DOUBLE PRECISION
)
RETURNS DOUBLE PRECISION
LANGUAGE sql
IMMUTABLE
SET search_path = pg_catalog, pg_temp
AS $$
  -- base 0 + km * 5, rounded to the nearest whole EGP, ties up (numeric round).
  SELECT CASE
    WHEN p_distance_km IS NULL THEN NULL
    ELSE round((p_distance_km * 5.0::DOUBLE PRECISION)::NUMERIC)::DOUBLE PRECISION
  END;
$$;

COMMENT ON FUNCTION public.marketplace_delivery_fee_egp(DOUBLE PRECISION) IS
  'Delivery fee in EGP: 5 per straight-line km, no base, no minimum, no maximum, rounded to the nearest 1 EGP with ties up: round((km * 5.0)::numeric). Dart equivalent: (distanceKm * 5.0).roundToDouble(). Change calculateDeliveryFee in lib/providers/delivery_fee.dart together with this.';

-- Whether one end of a delivery can be located, exactly as
-- marketplace_delivery_distance_km decides it for each end.
CREATE OR REPLACE FUNCTION public.marketplace_delivery_point_is_locatable(
  p_lat DOUBLE PRECISION,
  p_lng DOUBLE PRECISION
)
RETURNS BOOLEAN
LANGUAGE sql
IMMUTABLE
SET search_path = pg_catalog, pg_temp
AS $$
  SELECT p_lat IS NOT NULL AND p_lng IS NOT NULL
     AND p_lat <> 0 AND p_lng <> 0
     AND p_lat >= -90 AND p_lat <= 90
     AND p_lng >= -180 AND p_lng <= 180;
$$;

COMMENT ON FUNCTION public.marketplace_delivery_point_is_locatable(DOUBLE PRECISION, DOUBLE PRECISION) IS
  'True when a point can price a delivery: both halves non-NULL, non-zero and in range. The same test marketplace_delivery_distance_km applies to each end.';

ALTER FUNCTION public.marketplace_delivery_fee_egp(DOUBLE PRECISION) OWNER TO postgres;
ALTER FUNCTION public.marketplace_delivery_point_is_locatable(DOUBLE PRECISION, DOUBLE PRECISION) OWNER TO postgres;

REVOKE ALL ON FUNCTION public.marketplace_delivery_fee_egp(DOUBLE PRECISION) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.marketplace_delivery_point_is_locatable(DOUBLE PRECISION, DOUBLE PRECISION) FROM PUBLIC, anon, authenticated;

-- ── 4. Cart checkout ────────────────────────────────────────────────────────
-- 0916's body verbatim, except: delivery_location_required before the fee, and
-- delivery_lat / delivery_lng written and echoed. The rounding comes from the
-- helper.

CREATE OR REPLACE FUNCTION public.marketplace_checkout(
  p_user_id UUID,
  p_order_type TEXT,
  p_delivery_address TEXT DEFAULT NULL,
  p_payment_method TEXT DEFAULT 'cash',
  p_notes TEXT DEFAULT NULL,
  p_idempotency_key TEXT DEFAULT NULL,
  p_delivery_fee DOUBLE PRECISION DEFAULT NULL,
  p_delivery_distance_km DOUBLE PRECISION DEFAULT NULL,
  p_delivery_lat DOUBLE PRECISION DEFAULT NULL,
  p_delivery_lng DOUBLE PRECISION DEFAULT NULL,
  p_delivery_street TEXT DEFAULT NULL,
  p_delivery_area TEXT DEFAULT NULL
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_cart_item public.cart_items%ROWTYPE;
  v_product public.products%ROWTYPE;
  v_store public.stores%ROWTYPE;
  v_order public.orders%ROWTYPE;
  v_response JSONB;
  v_items JSONB := '[]'::jsonb;
  v_total DOUBLE PRECISION := 0.0;
  v_store_id UUID;
  v_item_count INTEGER := 0;
  v_available_stock INTEGER := 0;
  -- p_delivery_fee and p_delivery_distance_km are deliberately never read.
  v_is_delivery BOOLEAN := lower(COALESCE(p_order_type, 'delivery')) = 'delivery';
  v_delivery_fee DOUBLE PRECISION := 0;
  v_distance_km DOUBLE PRECISION;
  v_street TEXT := NULLIF(btrim(p_delivery_street, E' \t\r\n'), '');
  v_area TEXT := NULLIF(btrim(p_delivery_area, E' \t\r\n'), '');
  v_address TEXT;
  -- 20260918: the shopper's point counts as given only when both halves are
  -- non-NULL and non-zero (out-of-range values are refused below).
  v_point_given BOOLEAN := p_delivery_lat IS NOT NULL AND p_delivery_lng IS NOT NULL
                           AND p_delivery_lat <> 0 AND p_delivery_lng <> 0;
  v_delivery_lat DOUBLE PRECISION;
  v_delivery_lng DOUBLE PRECISION;
BEGIN
  IF auth.uid() IS NULL OR auth.uid() <> p_user_id THEN
    RETURN jsonb_build_object(
      'success', false,
      'status', 'error',
      'data', NULL,
      'warnings', '[]'::jsonb,
      'error', jsonb_build_object(
        'code', 'unauthorized',
        'message', 'You are not allowed to checkout this cart.',
        'action', 'Sign in again before retrying.'
      )
    );
  END IF;

  IF (p_delivery_lat IS NOT NULL AND (p_delivery_lat < -90 OR p_delivery_lat > 90))
     OR (p_delivery_lng IS NOT NULL AND (p_delivery_lng < -180 OR p_delivery_lng > 180)) THEN
    RETURN jsonb_build_object(
      'success', false,
      'status', 'error',
      'data', NULL,
      'warnings', '[]'::jsonb,
      'error', jsonb_build_object(
        'code', 'invalid_delivery_location',
        'message', 'The delivery location is not a valid position.',
        'action', 'Locate the delivery address again before checking out.'
      )
    );
  END IF;

  IF COALESCE(char_length(v_street), 0) > 200
     OR COALESCE(char_length(v_area), 0) > 100 THEN
    RETURN jsonb_build_object(
      'success', false,
      'status', 'error',
      'data', NULL,
      'warnings', '[]'::jsonb,
      'error', jsonb_build_object(
        'code', 'delivery_address_too_long',
        'message', 'The street may be up to 200 characters and the area up to 100.',
        'action', 'Shorten the address and try again.'
      )
    );
  END IF;

  v_address := CASE
    WHEN v_street IS NOT NULL OR v_area IS NOT NULL
      THEN concat_ws(', ', v_street, v_area)
    ELSE COALESCE(p_delivery_address, '')
  END;

  IF p_idempotency_key IS NOT NULL THEN
    SELECT response
      INTO v_response
    FROM public.marketplace_idempotency_keys
    WHERE operation = 'checkout'
      AND idempotency_key = p_idempotency_key;

    IF v_response IS NOT NULL THEN
      RETURN v_response;
    END IF;
  END IF;

  IF v_is_delivery AND btrim(v_address, E' \t\r\n') = '' THEN
    RETURN jsonb_build_object(
      'success', false,
      'status', 'error',
      'data', NULL,
      'warnings', '[]'::jsonb,
      'error', jsonb_build_object(
        'code', 'delivery_address_required',
        'message', 'Delivery orders need a confirmed address.',
        'action', 'Add your delivery address before checking out.'
      )
    );
  END IF;

  FOR v_cart_item IN
    SELECT *
    FROM public.cart_items
    WHERE user_id = p_user_id
    ORDER BY created_at
    FOR UPDATE
  LOOP
    v_item_count := v_item_count + 1;

    SELECT *
      INTO v_product
    FROM public.products
    WHERE id = v_cart_item.product_id
    FOR UPDATE;

    IF NOT FOUND OR v_product.is_active = FALSE THEN
      DELETE FROM public.cart_items WHERE id = v_cart_item.id;
      RETURN jsonb_build_object(
        'success', false,
        'status', 'stale',
        'data', NULL,
        'warnings', jsonb_build_array('A deleted product was removed from your cart.'),
        'error', jsonb_build_object(
          'code', 'product_removed_from_cart',
          'message', 'A product in your cart no longer exists.',
          'action', 'Review the updated cart and retry checkout.'
        )
      );
    END IF;

    SELECT *
      INTO v_store
    FROM public.stores
    WHERE id = v_product.store_id
    FOR UPDATE;

    IF NOT FOUND OR v_store.is_active = FALSE THEN
      RETURN jsonb_build_object(
        'success', false,
        'status', 'stale',
        'data', NULL,
        'warnings', '[]'::jsonb,
        'error', jsonb_build_object(
          'code', 'store_closed',
          'message', 'The store closed before checkout completed.',
          'action', 'Try again later or choose a different store.'
        )
      );
    END IF;

    IF v_store_id IS NULL THEN
      v_store_id := v_product.store_id;
    ELSIF v_store_id <> v_product.store_id THEN
      RETURN jsonb_build_object(
        'success', false,
        'status', 'error',
        'data', NULL,
        'warnings', '[]'::jsonb,
        'error', jsonb_build_object(
          'code', 'mixed_store_cart',
          'message', 'Items from different stores cannot be checked out together.',
          'action', 'Split the cart by store and retry.'
        )
      );
    END IF;

    v_available_stock := GREATEST(
      COALESCE(v_product.stock_count, 0),
      COALESCE(v_product.quantity, 0)
    );

    IF v_product.is_available = FALSE OR v_available_stock < v_cart_item.quantity THEN
      RETURN jsonb_build_object(
        'success', false,
        'status', 'stale',
        'data', NULL,
        'warnings', '[]'::jsonb,
        'error', jsonb_build_object(
          'code', 'out_of_stock',
          'message', 'One of the products in your cart is out of stock.',
          'action', 'Adjust the cart quantity and try again.'
        )
      );
    END IF;

    IF v_cart_item.price <> v_product.price THEN
      UPDATE public.cart_items
      SET price = v_product.price
      WHERE id = v_cart_item.id;

      RETURN jsonb_build_object(
        'success', false,
        'status', 'stale',
        'data', NULL,
        'warnings', jsonb_build_array('Cart prices were refreshed from the store.'),
        'error', jsonb_build_object(
          'code', 'price_changed',
          'message', 'One or more product prices changed before checkout.',
          'action', 'Review the updated total and confirm the order again.'
        )
      );
    END IF;

    v_total := v_total + (v_product.price * v_cart_item.quantity);
    v_items := v_items || jsonb_build_array(
      jsonb_build_object(
        'product_id', v_product.id,
        'store_id', v_product.store_id,
        'product_name', v_product.name,
        'unit_price', v_product.price,
        'quantity', v_cart_item.quantity,
        'subtotal', v_product.price * v_cart_item.quantity
      )
    );
  END LOOP;

  IF v_item_count = 0 THEN
    RETURN jsonb_build_object(
      'success', false,
      'status', 'error',
      'data', NULL,
      'warnings', '[]'::jsonb,
      'error', jsonb_build_object(
        'code', 'empty_cart',
        'message', 'Your cart is empty.',
        'action', 'Add products before trying to checkout.'
      )
    );
  END IF;

  -- The server's fee. Every line is from one store (mixed carts were refused
  -- above), so the last store and product rows read are the order's. A pickup
  -- order carries no carriage; an unlocatable end leaves the order unpriced.
  IF v_is_delivery THEN
    -- 20260918: a store that can be located needs the shopper's location.
    -- Refused before anything is written. A store that cannot be located
    -- keeps the unpriced order (fee 0, distance NULL).
    IF NOT v_point_given
       AND public.marketplace_delivery_point_is_locatable(
         COALESCE(v_store.latitude, v_product.latitude),
         COALESCE(v_store.longitude, v_product.longitude)
       ) THEN
      RETURN jsonb_build_object(
        'success', false,
        'status', 'error',
        'data', NULL,
        'warnings', '[]'::jsonb,
        'error', jsonb_build_object(
          'code', 'delivery_location_required',
          'message', 'Delivery orders need the location of the delivery address.',
          'action', 'Locate the delivery address or use your current location, then try again.'
        )
      );
    END IF;

    IF v_point_given THEN
      v_delivery_lat := p_delivery_lat;
      v_delivery_lng := p_delivery_lng;
    END IF;

    v_distance_km := public.marketplace_delivery_distance_km(
      COALESCE(v_store.latitude, v_product.latitude),
      COALESCE(v_store.longitude, v_product.longitude),
      p_delivery_lat,
      p_delivery_lng
    );
    IF v_distance_km IS NOT NULL THEN
      v_delivery_fee := public.marketplace_delivery_fee_egp(v_distance_km);
    END IF;
  END IF;

  INSERT INTO public.orders (
    user_id,
    store_id,
    order_number,
    status,
    total_price,
    delivery_fee,
    delivery_distance_km,
    items,
    delivery_address,
    delivery_street,
    delivery_area,
    delivery_lat,
    delivery_lng,
    notes,
    order_type,
    payment_method,
    checkout_key
  )
  VALUES (
    p_user_id::text,
    v_store_id,
    CONCAT('ORD-', FLOOR(EXTRACT(EPOCH FROM timezone('utc', now())) * 1000)::BIGINT),
    'pending',
    -- goods only, as in 0912.
    v_total,
    v_delivery_fee,
    v_distance_km,
    v_items,
    v_address,
    v_street,
    v_area,
    v_delivery_lat,
    v_delivery_lng,
    COALESCE(p_notes, ''),
    lower(COALESCE(p_order_type, 'delivery')),
    COALESCE(p_payment_method, 'cash'),
    p_idempotency_key
  )
  RETURNING *
    INTO v_order;

  INSERT INTO public.order_items (
    order_id,
    product_id,
    store_id,
    product_name,
    unit_price,
    quantity,
    subtotal
  )
  SELECT
    v_order.id,
    (item->>'product_id')::UUID,
    (item->>'store_id')::UUID,
    item->>'product_name',
    (item->>'unit_price')::DOUBLE PRECISION,
    (item->>'quantity')::INTEGER,
    (item->>'subtotal')::DOUBLE PRECISION
  FROM jsonb_array_elements(v_items) AS item;

  IF (SELECT COUNT(*) FROM public.order_items WHERE order_id = v_order.id) <> v_item_count THEN
    RAISE EXCEPTION 'order_items_incomplete';
  END IF;

  INSERT INTO public.user_orders (user_id, order_id)
  VALUES (p_user_id, v_order.id)
  ON CONFLICT DO NOTHING;

  INSERT INTO public.store_orders (store_id, order_id)
  VALUES (v_store_id, v_order.id)
  ON CONFLICT DO NOTHING;

  UPDATE public.orders
  SET
    status = 'confirmed',
    confirmed_at = timezone('utc', now())
  WHERE id = v_order.id
  RETURNING *
    INTO v_order;

  DELETE FROM public.cart_items WHERE user_id = p_user_id;

  v_response := jsonb_build_object(
    'success', true,
    'status', 'success',
    'warnings', '[]'::jsonb,
    'error', NULL,
    'data', jsonb_build_object(
      'id', v_order.id,
      'order_number', v_order.order_number,
      'status', v_order.status,
      'store_id', v_order.store_id,
      'total_price', v_order.total_price,
      -- The server's figures. They are what was recorded, and they can differ
      -- from what the screen showed.
      'delivery_fee', v_order.delivery_fee,
      'delivery_distance_km', v_order.delivery_distance_km,
      'amount_due', v_order.total_price + COALESCE(v_order.delivery_fee, 0),
      'delivery_address', v_order.delivery_address,
      'delivery_street', v_order.delivery_street,
      'delivery_area', v_order.delivery_area,
      'delivery_lat', v_order.delivery_lat,
      'delivery_lng', v_order.delivery_lng,
      'item_count', v_item_count
    )
  );

  IF p_idempotency_key IS NOT NULL THEN
    INSERT INTO public.marketplace_idempotency_keys (
      operation,
      idempotency_key,
      user_id,
      response
    )
    VALUES (
      'checkout',
      p_idempotency_key,
      p_user_id::text,
      v_response
    )
    ON CONFLICT (operation, idempotency_key)
    DO UPDATE SET
      response = EXCLUDED.response,
      updated_at = timezone('utc', now());
  END IF;

  RETURN v_response;
EXCEPTION
  WHEN OTHERS THEN
    IF v_order.id IS NOT NULL THEN
      DELETE FROM public.order_items WHERE order_id = v_order.id;
      DELETE FROM public.user_orders WHERE order_id = v_order.id;
      DELETE FROM public.store_orders WHERE order_id = v_order.id;
      DELETE FROM public.orders WHERE id = v_order.id;
    END IF;

    RETURN jsonb_build_object(
      'success', false,
      'status', 'error',
      'data', NULL,
      'warnings', '[]'::jsonb,
      'error', jsonb_build_object(
        'code', 'checkout_internal_failure',
        'message', 'The order could not be finalized safely.',
        'action', 'Review your cart and try checkout again.'
      )
    );
END;
$$;

-- ── 5. Direct product checkout ("Buy now") ──────────────────────────────────
-- 0916's body verbatim with the same changes. As in 0916, the store's
-- coordinates come from the store row, falling back per field to the product.

CREATE OR REPLACE FUNCTION public.marketplace_checkout_single_product(
  p_user_id UUID,
  p_product_id UUID,
  p_order_type TEXT,
  p_quantity INTEGER DEFAULT 1,
  p_delivery_address TEXT DEFAULT NULL,
  p_payment_method TEXT DEFAULT 'cash',
  p_notes TEXT DEFAULT NULL,
  p_idempotency_key TEXT DEFAULT NULL,
  p_delivery_fee DOUBLE PRECISION DEFAULT NULL,
  p_delivery_distance_km DOUBLE PRECISION DEFAULT NULL,
  p_delivery_lat DOUBLE PRECISION DEFAULT NULL,
  p_delivery_lng DOUBLE PRECISION DEFAULT NULL,
  p_delivery_street TEXT DEFAULT NULL,
  p_delivery_area TEXT DEFAULT NULL
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_product public.products%ROWTYPE;
  v_store public.stores%ROWTYPE;
  v_order public.orders%ROWTYPE;
  v_response JSONB;
  v_quantity INTEGER := GREATEST(COALESCE(p_quantity, 1), 1);
  v_available_stock INTEGER := 0;
  v_subtotal DOUBLE PRECISION := 0.0;
  -- p_delivery_fee and p_delivery_distance_km are deliberately never read.
  v_is_delivery BOOLEAN := lower(COALESCE(p_order_type, 'delivery')) = 'delivery';
  v_delivery_fee DOUBLE PRECISION := 0;
  v_distance_km DOUBLE PRECISION;
  v_street TEXT := NULLIF(btrim(p_delivery_street, E' \t\r\n'), '');
  v_area TEXT := NULLIF(btrim(p_delivery_area, E' \t\r\n'), '');
  v_address TEXT;
  -- 20260918: the shopper's point counts as given only when both halves are
  -- non-NULL and non-zero (out-of-range values are refused below).
  v_point_given BOOLEAN := p_delivery_lat IS NOT NULL AND p_delivery_lng IS NOT NULL
                           AND p_delivery_lat <> 0 AND p_delivery_lng <> 0;
  v_delivery_lat DOUBLE PRECISION;
  v_delivery_lng DOUBLE PRECISION;
BEGIN
  IF auth.uid() IS NULL OR auth.uid() <> p_user_id THEN
    RETURN jsonb_build_object(
      'success', false,
      'status', 'error',
      'data', NULL,
      'warnings', '[]'::jsonb,
      'error', jsonb_build_object(
        'code', 'unauthorized',
        'message', 'You are not allowed to checkout this product.',
        'action', 'Sign in again before retrying.'
      )
    );
  END IF;

  IF (p_delivery_lat IS NOT NULL AND (p_delivery_lat < -90 OR p_delivery_lat > 90))
     OR (p_delivery_lng IS NOT NULL AND (p_delivery_lng < -180 OR p_delivery_lng > 180)) THEN
    RETURN jsonb_build_object(
      'success', false,
      'status', 'error',
      'data', NULL,
      'warnings', '[]'::jsonb,
      'error', jsonb_build_object(
        'code', 'invalid_delivery_location',
        'message', 'The delivery location is not a valid position.',
        'action', 'Locate the delivery address again before checking out.'
      )
    );
  END IF;

  IF COALESCE(char_length(v_street), 0) > 200
     OR COALESCE(char_length(v_area), 0) > 100 THEN
    RETURN jsonb_build_object(
      'success', false,
      'status', 'error',
      'data', NULL,
      'warnings', '[]'::jsonb,
      'error', jsonb_build_object(
        'code', 'delivery_address_too_long',
        'message', 'The street may be up to 200 characters and the area up to 100.',
        'action', 'Shorten the address and try again.'
      )
    );
  END IF;

  v_address := CASE
    WHEN v_street IS NOT NULL OR v_area IS NOT NULL
      THEN concat_ws(', ', v_street, v_area)
    ELSE COALESCE(p_delivery_address, '')
  END;

  IF v_is_delivery AND btrim(v_address, E' \t\r\n') = '' THEN
    RETURN jsonb_build_object(
      'success', false,
      'status', 'error',
      'data', NULL,
      'warnings', '[]'::jsonb,
      'error', jsonb_build_object(
        'code', 'delivery_address_required',
        'message', 'Delivery orders need a confirmed address.',
        'action', 'Add your delivery address before checking out.'
      )
    );
  END IF;

  IF p_idempotency_key IS NOT NULL THEN
    SELECT response
      INTO v_response
    FROM public.marketplace_idempotency_keys
    WHERE operation = 'checkout_single_product'
      AND idempotency_key = p_idempotency_key;

    IF v_response IS NOT NULL THEN
      RETURN v_response;
    END IF;
  END IF;

  SELECT *
    INTO v_product
  FROM public.products
  WHERE id = p_product_id
  FOR UPDATE;

  IF NOT FOUND OR v_product.is_active = FALSE THEN
    RETURN jsonb_build_object(
      'success', false,
      'status', 'error',
      'data', NULL,
      'warnings', '[]'::jsonb,
      'error', jsonb_build_object(
        'code', 'product_missing',
        'message', 'This product is no longer available.',
        'action', 'Refresh the product details and try again.'
      )
    );
  END IF;

  SELECT *
    INTO v_store
  FROM public.stores
  WHERE id = v_product.store_id
  FOR UPDATE;

  IF NOT FOUND OR v_store.is_active = FALSE THEN
    RETURN jsonb_build_object(
      'success', false,
      'status', 'error',
      'data', NULL,
      'warnings', '[]'::jsonb,
      'error', jsonb_build_object(
        'code', 'store_unavailable',
        'message', 'This store is not accepting orders right now.',
        'action', 'Try again later or choose a different store.'
      )
    );
  END IF;

  v_available_stock := GREATEST(
    COALESCE(v_product.stock_count, 0),
    COALESCE(v_product.quantity, 0)
  );

  IF v_product.is_available = FALSE OR v_available_stock < v_quantity THEN
    RETURN jsonb_build_object(
      'success', false,
      'status', 'stale',
      'data', NULL,
      'warnings', '[]'::jsonb,
      'error', jsonb_build_object(
        'code', 'out_of_stock',
        'message', 'This product does not have enough stock for checkout.',
        'action', 'Reduce the quantity or try again later.'
      )
    );
  END IF;

  v_subtotal := v_product.price * v_quantity;

  IF v_is_delivery THEN
    -- 20260918: a store that can be located needs the shopper's location.
    -- Refused before anything is written. A store that cannot be located
    -- keeps the unpriced order (fee 0, distance NULL).
    IF NOT v_point_given
       AND public.marketplace_delivery_point_is_locatable(
         COALESCE(v_store.latitude, v_product.latitude),
         COALESCE(v_store.longitude, v_product.longitude)
       ) THEN
      RETURN jsonb_build_object(
        'success', false,
        'status', 'error',
        'data', NULL,
        'warnings', '[]'::jsonb,
        'error', jsonb_build_object(
          'code', 'delivery_location_required',
          'message', 'Delivery orders need the location of the delivery address.',
          'action', 'Locate the delivery address or use your current location, then try again.'
        )
      );
    END IF;

    IF v_point_given THEN
      v_delivery_lat := p_delivery_lat;
      v_delivery_lng := p_delivery_lng;
    END IF;

    v_distance_km := public.marketplace_delivery_distance_km(
      COALESCE(v_store.latitude, v_product.latitude),
      COALESCE(v_store.longitude, v_product.longitude),
      p_delivery_lat,
      p_delivery_lng
    );
    IF v_distance_km IS NOT NULL THEN
      v_delivery_fee := public.marketplace_delivery_fee_egp(v_distance_km);
    END IF;
  END IF;

  INSERT INTO public.orders (
    user_id,
    store_id,
    order_number,
    status,
    total_price,
    delivery_fee,
    delivery_distance_km,
    items,
    delivery_address,
    delivery_street,
    delivery_area,
    delivery_lat,
    delivery_lng,
    notes,
    order_type,
    payment_method,
    checkout_key
  )
  VALUES (
    p_user_id::text,
    v_product.store_id,
    CONCAT('ORD-', FLOOR(EXTRACT(EPOCH FROM timezone('utc', now())) * 1000)::BIGINT),
    'pending',
    v_subtotal,
    v_delivery_fee,
    v_distance_km,
    jsonb_build_array(
      jsonb_build_object(
        'product_id', v_product.id,
        'store_id', v_product.store_id,
        'product_name', v_product.name,
        'unit_price', v_product.price,
        'quantity', v_quantity,
        'subtotal', v_subtotal
      )
    ),
    v_address,
    v_street,
    v_area,
    v_delivery_lat,
    v_delivery_lng,
    COALESCE(p_notes, ''),
    lower(COALESCE(p_order_type, 'delivery')),
    COALESCE(p_payment_method, 'cash'),
    p_idempotency_key
  )
  RETURNING *
    INTO v_order;

  INSERT INTO public.order_items (
    order_id,
    product_id,
    store_id,
    product_name,
    unit_price,
    quantity,
    subtotal
  )
  VALUES (
    v_order.id,
    v_product.id,
    v_product.store_id,
    v_product.name,
    v_product.price,
    v_quantity,
    v_subtotal
  );

  INSERT INTO public.user_orders (user_id, order_id)
  VALUES (p_user_id, v_order.id)
  ON CONFLICT DO NOTHING;

  INSERT INTO public.store_orders (store_id, order_id)
  VALUES (v_product.store_id, v_order.id)
  ON CONFLICT DO NOTHING;

  UPDATE public.orders
  SET
    status = 'confirmed',
    confirmed_at = timezone('utc', now())
  WHERE id = v_order.id
  RETURNING *
    INTO v_order;

  v_response := jsonb_build_object(
    'success', true,
    'status', 'success',
    'warnings', '[]'::jsonb,
    'error', NULL,
    'data', jsonb_build_object(
      'id', v_order.id,
      'order_number', v_order.order_number,
      'status', v_order.status,
      'store_id', v_order.store_id,
      'total_price', v_order.total_price,
      'delivery_fee', v_order.delivery_fee,
      'delivery_distance_km', v_order.delivery_distance_km,
      'amount_due', v_order.total_price + COALESCE(v_order.delivery_fee, 0),
      'delivery_address', v_order.delivery_address,
      'delivery_street', v_order.delivery_street,
      'delivery_area', v_order.delivery_area,
      'delivery_lat', v_order.delivery_lat,
      'delivery_lng', v_order.delivery_lng,
      'item_count', v_quantity
    )
  );

  IF p_idempotency_key IS NOT NULL THEN
    INSERT INTO public.marketplace_idempotency_keys (
      operation,
      idempotency_key,
      user_id,
      response
    )
    VALUES (
      'checkout_single_product',
      p_idempotency_key,
      p_user_id::text,
      v_response
    )
    ON CONFLICT (operation, idempotency_key)
    DO UPDATE SET
      response = EXCLUDED.response,
      updated_at = timezone('utc', now());
  END IF;

  RETURN v_response;
EXCEPTION
  WHEN OTHERS THEN
    IF v_order.id IS NOT NULL THEN
      DELETE FROM public.order_items WHERE order_id = v_order.id;
      DELETE FROM public.user_orders WHERE order_id = v_order.id;
      DELETE FROM public.store_orders WHERE order_id = v_order.id;
      DELETE FROM public.orders WHERE id = v_order.id;
    END IF;

    RETURN jsonb_build_object(
      'success', false,
      'status', 'error',
      'data', NULL,
      'warnings', '[]'::jsonb,
      'error', jsonb_build_object(
        'code', 'checkout_internal_failure',
        'message', 'The order could not be finalized safely.',
        'action', 'Refresh the product and try checkout again.'
      )
    );
END;
$$;

-- ── 6. Owner and grants, exactly as 0916 ────────────────────────────────────
-- CREATE OR REPLACE with an unchanged signature kept both; re-asserted so the
-- result is the same whoever runs the file. EXECUTE to authenticated; anon
-- keeps PUBLIC's default and is refused by the auth.uid() check in the body.

ALTER FUNCTION public.marketplace_checkout(
  UUID, TEXT, TEXT, TEXT, TEXT, TEXT,
  DOUBLE PRECISION, DOUBLE PRECISION, DOUBLE PRECISION, DOUBLE PRECISION,
  TEXT, TEXT
) OWNER TO postgres;

ALTER FUNCTION public.marketplace_checkout_single_product(
  UUID, UUID, TEXT, INTEGER, TEXT, TEXT, TEXT, TEXT,
  DOUBLE PRECISION, DOUBLE PRECISION, DOUBLE PRECISION, DOUBLE PRECISION,
  TEXT, TEXT
) OWNER TO postgres;

GRANT EXECUTE ON FUNCTION public.marketplace_checkout(
  UUID, TEXT, TEXT, TEXT, TEXT, TEXT,
  DOUBLE PRECISION, DOUBLE PRECISION, DOUBLE PRECISION, DOUBLE PRECISION,
  TEXT, TEXT
) TO authenticated;

GRANT EXECUTE ON FUNCTION public.marketplace_checkout_single_product(
  UUID, UUID, TEXT, INTEGER, TEXT, TEXT, TEXT, TEXT,
  DOUBLE PRECISION, DOUBLE PRECISION, DOUBLE PRECISION, DOUBLE PRECISION,
  TEXT, TEXT
) TO authenticated;

COMMIT;

NOTIFY pgrst, 'reload schema';

-- ── Read-only checks, after applying ────────────────────────────────────────
-- 1. Still exactly one of each, same argument counts (the PGRST203 proof):
--    select proname, pronargs, prosecdef, proconfig from pg_proc
--    where proname in ('marketplace_checkout', 'marketplace_checkout_single_product');
--    -> 2 rows: 12 and 14 args, prosecdef true, search_path=public, pg_temp
-- 2. Grants unchanged:
--    select has_function_privilege('authenticated',
--      'public.marketplace_checkout(uuid,text,text,text,text,text,float8,float8,float8,float8,text,text)', 'execute'),
--           has_function_privilege('authenticated',
--      'public.marketplace_checkout_single_product(uuid,uuid,text,int4,text,text,text,text,float8,float8,float8,float8,text,text)', 'execute');
--    -> true, true
--    select has_function_privilege('authenticated', 'public.marketplace_delivery_fee_egp(float8)', 'execute'),
--           has_function_privilege('anon', 'public.marketplace_delivery_point_is_locatable(float8,float8)', 'execute');
--    -> false, false
-- 3. Rounding (0916's reference point was 12.7150908766988 EGP):
--    select public.marketplace_delivery_fee_egp(
--             public.marketplace_delivery_distance_km(30.0444, 31.2357, 30.0626, 31.2197)),
--           public.marketplace_delivery_fee_egp(2.5),     -- 12.5  -> 13 (tie goes up)
--           public.marketplace_delivery_fee_egp(2.498),   -- 12.49 -> 12
--           public.marketplace_delivery_fee_egp(0.09),    -- 0.45  -> 0
--           public.marketplace_delivery_fee_egp(0),
--           public.marketplace_delivery_fee_egp(NULL);
--    -> 13, 13, 12, 0, 0, NULL
-- 4. Locatable test:
--    select public.marketplace_delivery_point_is_locatable(30.06, 31.22),
--           public.marketplace_delivery_point_is_locatable(30.06, 0),
--           public.marketplace_delivery_point_is_locatable(NULL, 31.22),
--           public.marketplace_delivery_point_is_locatable(91, 31.22);
--    -> true, false, false, false
-- 5. Columns and constraints:
--    select column_name, data_type, is_nullable from information_schema.columns
--    where table_schema = 'public' and table_name = 'orders'
--      and column_name in ('delivery_lat', 'delivery_lng');
--    -> 2 rows: double precision, YES
--    select conname from pg_constraint where conrelid = 'public.orders'::regclass
--      and conname in ('orders_delivery_lat_range', 'orders_delivery_lng_range', 'orders_delivery_point_pair');
--    -> 3 rows
-- 6. The bodies carry the new refusal and the new columns (no order is placed):
--    select proname,
--           prosrc like '%delivery_location_required%' as refuses,
--           prosrc like '%delivery_lat,%' as writes_point
--    from pg_proc where proname in ('marketplace_checkout', 'marketplace_checkout_single_product');
--    -> true, true on both rows
-- 7. After the first real delivery orders (fee a whole number, distance not):
--    select id, order_type, delivery_fee, delivery_distance_km, delivery_lat, delivery_lng
--    from public.orders order by created_at desc limit 5;
--    select count(*) from public.orders
--    where delivery_fee <> round(delivery_fee::numeric)::float8
--      and created_at > '<apply time>';
--    -> 0
