-- ============================================================
-- CHECKOUT: the server prices the delivery fee (feature 6), and the delivery
-- address is stored in two parts (feature 7)
-- ============================================================
-- CTO-approved 2026-09-15 (docs/engineering/STATUS.md §1.8, items 6 and 7).
-- One file, because both change the signatures of the same two functions.
--
-- APPLY AFTER the commerce release that sends `p_delivery_lat` /
-- `p_delivery_lng` (see "Deploy order"). It depends on NONE of migrations 1-8
-- in STATUS §1.2: it touches only `orders` columns and the two checkout
-- functions. It is listed ninth; a stop at 7 or 8 does not block it.
--
-- ── What changes ────────────────────────────────────────────────────────────
--
-- Both `marketplace_checkout` and `marketplace_checkout_single_product` (last
-- defined in 20260912_add_order_delivery_fee.sql:113 and :506; no later file
-- redefines them) gain four parameters, all DEFAULT NULL:
--
--   p_delivery_lat    DOUBLE PRECISION  shopper's latitude  (device or geocoder)
--   p_delivery_lng    DOUBLE PRECISION  shopper's longitude
--   p_delivery_street TEXT              street / building / floor, <= 200 chars
--   p_delivery_area   TEXT              area / district, <= 100 chars
--
-- `p_delivery_fee` and `p_delivery_distance_km` STAY in the signature, accepted
-- and IGNORED. The deployed client sends them on every priced checkout
-- (order_repository.dart `checkoutCart` / `checkoutSingleProduct`); dropping
-- them would turn each such call into PGRST202 plus a retry. The server's own
-- figures are what gets written to `orders.delivery_fee` and
-- `orders.delivery_distance_km`, and are echoed in the response `data`.
--
-- ── The fee: exactly the client's formula ──────────────────────────────────
--
-- lib/providers/delivery_fee.dart:
--   calculateDistanceKm (:311-319)  haversine, earthRadius = 6371 km,
--                                   _deg2rad(d) = d * (pi / 180) (:321),
--                                   a = sin(dLat/2)*sin(dLat/2)
--                                     + cos(lat1)*cos(lat2)*sin(dLon/2)*sin(dLon/2),
--                                   c = 2 * atan2(sqrt(a), sqrt(1 - a))
--                                   lat1/lon1 = store, lat2/lon2 = customer (:264-265)
--   calculateDeliveryFee (:323-327) baseFee 0.0 + distanceKm * 5.0.
--                                   No minimum, no maximum, NO ROUNDING:
--                                   `toStringAsFixed(2)` (:272) is display only,
--                                   and checkout.dart:377/:385 pass the raw double.
-- Reproduced below in DOUBLE PRECISION, same operation order. The one
-- deviation: `a` is clamped to [0, 1] before the square roots. Dart's sqrt of
-- a rounding-negative returns NaN; Postgres raises instead. It can only
-- matter for near-antipodal points.
--
-- When the fee is NOT priced (what the client does today):
--   lib/ui/checkout/checkout_data.dart
--     `storeLatLng` (:196-201)          store unlocatable if lat == 0 OR lng == 0
--     `checkoutMoneyProvider` (:321-333) priced only when the order needs
--                                        delivery AND store lat,lng != 0 AND
--                                        customer lat,lng != 0; otherwise
--                                        deliveryFee = null, distanceKm = null
--   order_repository.dart omits the null parameters, so the 0912 function
--   recorded delivery_fee = 0 (NOT NULL DEFAULT 0, "no fee recorded",
--   0912:20-22) and delivery_distance_km = NULL.
-- So here: unpriced (fee 0, distance NULL) when the order is not a delivery,
-- or either end has a NULL or 0 latitude or longitude, or the store's stored
-- coordinates are out of range. Store coordinates are taken the way the cart
-- takes them: `store.latitude ?? product.latitude` per field
-- (cart_repository.dart:259-264), i.e. COALESCE(stores.x, products.x).
-- Shopper coordinates out of range (|lat| > 90, |lng| > 180, NaN, Infinity)
-- are a caller error: envelope code `invalid_delivery_location`.
--
-- ── The address in two parts ────────────────────────────────────────────────
--
-- New nullable columns `orders.delivery_street` (<= 200 chars) and
-- `orders.delivery_area` (<= 100 chars). Blank is stored as NULL (CHECK).
-- `orders.delivery_address` is still written, as the combined text, so every
-- current reader keeps working:
--
--   street, area trimmed; blank -> NULL
--   if either is present:  delivery_address = concat_ws(', ', street, area)
--   else:                  delivery_address = COALESCE(p_delivery_address, '')
--
-- The "delivery needs an address" guard tests that COMBINED value, so a caller
-- that sends only the parts is not refused. Parts over the limit: envelope
-- code `delivery_address_too_long`, nothing written.
--
-- ── Deploy order ────────────────────────────────────────────────────────────
--
-- New client, unmigrated database: a call carrying p_delivery_lat (or any of
--   the four new names) gets PGRST202 before anything runs. The client retries
--   with the 0912 parameter set (client-priced fee, combined address), as
--   `_isMissingFunctionSignature` already does for p_delivery_fee.
-- Old client, migrated database: resolves (every name it sends still exists),
--   but sends no coordinates, so delivery orders are recorded UNPRICED
--   (fee 0, distance NULL). That is why this file waits for the commerce release.
--
-- Also writes orders.delivery_address, not changed here (reported, not fixed):
--   pos_submit_order (20260915, unapplied) writes '' for table orders;
--   order_repository.dart `createOrder` / `updateOrderDelivery` write it
--   directly through PostgREST.
--
-- Idempotent: ADD COLUMN IF NOT EXISTS, guarded ADD CONSTRAINT, every overload
-- of both functions dropped before CREATE, CREATE OR REPLACE helpers.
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
      ('stores', 'id'), ('stores', 'is_active'),
      ('stores', 'latitude'), ('stores', 'longitude'),
      ('products', 'id'), ('products', 'store_id'), ('products', 'name'),
      ('products', 'price'), ('products', 'stock_count'), ('products', 'quantity'),
      ('products', 'is_available'), ('products', 'is_active'),
      ('products', 'latitude'), ('products', 'longitude'),
      ('cart_items', 'id'), ('cart_items', 'user_id'), ('cart_items', 'product_id'),
      ('cart_items', 'quantity'), ('cart_items', 'price'), ('cart_items', 'created_at'),
      ('orders', 'id'), ('orders', 'user_id'), ('orders', 'store_id'),
      ('orders', 'order_number'), ('orders', 'status'), ('orders', 'total_price'),
      ('orders', 'delivery_fee'), ('orders', 'delivery_distance_km'),
      ('orders', 'items'), ('orders', 'delivery_address'), ('orders', 'notes'),
      ('orders', 'order_type'), ('orders', 'payment_method'),
      ('orders', 'checkout_key'), ('orders', 'confirmed_at'),
      ('order_items', 'order_id'), ('order_items', 'product_id'),
      ('order_items', 'store_id'), ('order_items', 'product_name'),
      ('order_items', 'unit_price'), ('order_items', 'quantity'),
      ('order_items', 'subtotal'),
      ('user_orders', 'user_id'), ('user_orders', 'order_id'),
      ('store_orders', 'store_id'), ('store_orders', 'order_id'),
      ('marketplace_idempotency_keys', 'operation'),
      ('marketplace_idempotency_keys', 'idempotency_key'),
      ('marketplace_idempotency_keys', 'user_id'),
      ('marketplace_idempotency_keys', 'response'),
      ('marketplace_idempotency_keys', 'updated_at')
  ) AS r(tbl, col)
  WHERE NOT EXISTS (
    SELECT 1
    FROM information_schema.columns c
    WHERE c.table_schema = 'public'
      AND c.table_name = r.tbl
      AND c.column_name = r.col
  );

  IF v_missing IS NOT NULL THEN
    RAISE EXCEPTION 'checkout_server_fee_and_address aborted: missing column(s): %', v_missing
      USING HINT = 'orders.delivery_fee and delivery_distance_km come from 20260912_add_order_delivery_fee.sql. Nothing was changed.';
  END IF;
END $$;

-- ── 2. Address columns ──────────────────────────────────────────────────────

ALTER TABLE public.orders
  ADD COLUMN IF NOT EXISTS delivery_street TEXT,
  ADD COLUMN IF NOT EXISTS delivery_area TEXT;

COMMENT ON COLUMN public.orders.delivery_street IS
  'Street, building, floor: the first part of the delivery address. NULL when not given. delivery_address holds the combined text (street, area).';
COMMENT ON COLUMN public.orders.delivery_area IS
  'Area or district: the second part of the delivery address. NULL when not given.';

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conrelid = 'public.orders'::regclass
      AND conname = 'orders_delivery_street_length'
  ) THEN
    ALTER TABLE public.orders
      ADD CONSTRAINT orders_delivery_street_length
      CHECK (
        delivery_street IS NULL
        OR (char_length(delivery_street) <= 200 AND btrim(delivery_street) <> '')
      );
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conrelid = 'public.orders'::regclass
      AND conname = 'orders_delivery_area_length'
  ) THEN
    ALTER TABLE public.orders
      ADD CONSTRAINT orders_delivery_area_length
      CHECK (
        delivery_area IS NULL
        OR (char_length(delivery_area) <= 100 AND btrim(delivery_area) <> '')
      );
  END IF;
END $$;

-- ── 3. The distance and the fee, in one place ───────────────────────────────
-- Pure functions, called only by the two SECURITY DEFINER checkouts (which run
-- as their owner), so EXECUTE is closed to clients.

CREATE OR REPLACE FUNCTION public.marketplace_delivery_distance_km(
  p_store_lat DOUBLE PRECISION,
  p_store_lng DOUBLE PRECISION,
  p_customer_lat DOUBLE PRECISION,
  p_customer_lng DOUBLE PRECISION
)
RETURNS DOUBLE PRECISION
LANGUAGE plpgsql
IMMUTABLE
SET search_path = pg_catalog, pg_temp
AS $$
DECLARE
  v_deg2rad CONSTANT DOUBLE PRECISION := pi() / 180;
  v_dlat DOUBLE PRECISION;
  v_dlon DOUBLE PRECISION;
  v_a DOUBLE PRECISION;
  v_c DOUBLE PRECISION;
BEGIN
  -- Unlocatable ends, as the client decides them: NULL or 0 on either half.
  -- A range test also rejects NaN (Postgres sorts NaN above every number) and
  -- both infinities.
  IF p_store_lat IS NULL OR p_store_lng IS NULL
     OR p_customer_lat IS NULL OR p_customer_lng IS NULL
     OR p_store_lat = 0 OR p_store_lng = 0
     OR p_customer_lat = 0 OR p_customer_lng = 0
     OR p_store_lat < -90 OR p_store_lat > 90
     OR p_store_lng < -180 OR p_store_lng > 180
     OR p_customer_lat < -90 OR p_customer_lat > 90
     OR p_customer_lng < -180 OR p_customer_lng > 180 THEN
    RETURN NULL;
  END IF;

  -- delivery_fee.dart:311-319, lat1/lon1 = store, lat2/lon2 = customer.
  v_dlat := (p_customer_lat - p_store_lat) * v_deg2rad;
  v_dlon := (p_customer_lng - p_store_lng) * v_deg2rad;
  v_a := sin(v_dlat / 2) * sin(v_dlat / 2)
       + cos(p_store_lat * v_deg2rad) * cos(p_customer_lat * v_deg2rad)
         * sin(v_dlon / 2) * sin(v_dlon / 2);
  v_a := LEAST(1, GREATEST(0, v_a));
  v_c := 2 * atan2(sqrt(v_a), sqrt(1 - v_a));
  RETURN 6371 * v_c;
END;
$$;

COMMENT ON FUNCTION public.marketplace_delivery_distance_km(DOUBLE PRECISION, DOUBLE PRECISION, DOUBLE PRECISION, DOUBLE PRECISION) IS
  'Straight-line km, haversine R=6371, mirroring calculateDistanceKm in lib/providers/delivery_fee.dart. NULL when either end is unlocatable (NULL, 0 or out of range).';

CREATE OR REPLACE FUNCTION public.marketplace_delivery_fee_egp(
  p_distance_km DOUBLE PRECISION
)
RETURNS DOUBLE PRECISION
LANGUAGE sql
IMMUTABLE
SET search_path = pg_catalog, pg_temp
AS $$
  -- calculateDeliveryFee, delivery_fee.dart:323-327: base 0.0 + km * 5.0, unrounded.
  SELECT CASE
    WHEN p_distance_km IS NULL THEN NULL
    ELSE 0.0::DOUBLE PRECISION + (p_distance_km * 5.0::DOUBLE PRECISION)
  END;
$$;

COMMENT ON FUNCTION public.marketplace_delivery_fee_egp(DOUBLE PRECISION) IS
  'Delivery fee in EGP: 5 per straight-line km, no base, no minimum, no maximum, unrounded. Mirrors calculateDeliveryFee in lib/providers/delivery_fee.dart; change both together.';

ALTER FUNCTION public.marketplace_delivery_distance_km(DOUBLE PRECISION, DOUBLE PRECISION, DOUBLE PRECISION, DOUBLE PRECISION) OWNER TO postgres;
ALTER FUNCTION public.marketplace_delivery_fee_egp(DOUBLE PRECISION) OWNER TO postgres;

REVOKE ALL ON FUNCTION public.marketplace_delivery_distance_km(DOUBLE PRECISION, DOUBLE PRECISION, DOUBLE PRECISION, DOUBLE PRECISION) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.marketplace_delivery_fee_egp(DOUBLE PRECISION) FROM PUBLIC, anon, authenticated;

-- ── 4. Drop every existing signature of both checkouts ──────────────────────
-- PostgREST resolves by argument NAME; a surviving overload makes every call
-- PGRST203. This drops the 0912 forms, the pre-0912 forms on a database that
-- never got 0912's drops, and anything else by these names.

DO $$
DECLARE
  r RECORD;
BEGIN
  FOR r IN
    SELECT p.oid::regprocedure AS sig
    FROM pg_proc p
    JOIN pg_namespace n ON n.oid = p.pronamespace
    WHERE n.nspname = 'public'
      AND p.proname IN ('marketplace_checkout', 'marketplace_checkout_single_product')
  LOOP
    EXECUTE format('DROP FUNCTION %s', r.sig);
  END LOOP;
END $$;

-- ── 5. Cart checkout ────────────────────────────────────────────────────────
-- Body is 20260912_add_order_delivery_fee.sql's verbatim, except: the client
-- fee/distance guards are gone (those values are ignored), the address parts
-- and coordinate guard are added, the fee is computed from the store row, and
-- the two new columns are written and echoed.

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

-- ── 6. Direct product checkout ("Buy now") ──────────────────────────────────
-- Body is 0912's verbatim with the same changes. Store coordinates come from
-- the store row, falling back per field to the product row, as for the cart.
-- NOTE: today's Buy now screen prices from the PRODUCT row's coordinates only
-- (direct_checkout_provider.dart:25-26), so its displayed fee can differ from
-- this one when products.latitude/longitude drifted from the store's.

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

-- ── 7. Owner and grants, against the NEW argument lists ─────────────────────
-- DROP FUNCTION took the old grants with it. As in 0912: EXECUTE to
-- authenticated (anon keeps PUBLIC's default and is refused by the auth.uid()
-- check in the body).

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
-- 1. Exactly one of each (the PGRST203 proof):
--    select proname, pronargs, prosecdef, proconfig from pg_proc
--    where proname in ('marketplace_checkout', 'marketplace_checkout_single_product');
--    -> 2 rows: 12 and 14 args, prosecdef true, search_path=public, pg_temp
-- 2. Grants:
--    select has_function_privilege('authenticated',
--      'public.marketplace_checkout(uuid,text,text,text,text,text,float8,float8,float8,float8,text,text)', 'execute');
--    -> true
--    select has_function_privilege('authenticated',
--      'public.marketplace_delivery_distance_km(float8,float8,float8,float8)', 'execute');
--    -> false
-- 3. Formula (reference computed with the client's own formula):
--    select public.marketplace_delivery_distance_km(30.0444, 31.2357, 30.0626, 31.2197),
--           public.marketplace_delivery_fee_egp(
--             public.marketplace_delivery_distance_km(30.0444, 31.2357, 30.0626, 31.2197));
--    -> about 2.54301817533977 km and 12.7150908766988 EGP
--    select public.marketplace_delivery_distance_km(30.0444, 0, 30.0626, 31.2197);
--    -> NULL (a zero half is unlocatable)
-- 4. Columns and constraints:
--    select column_name, data_type from information_schema.columns
--    where table_schema = 'public' and table_name = 'orders'
--      and column_name in ('delivery_street', 'delivery_area');
--    select conname from pg_constraint where conrelid = 'public.orders'::regclass
--      and conname in ('orders_delivery_street_length', 'orders_delivery_area_length');
-- 5. After the first real delivery orders:
--    select id, delivery_fee, delivery_distance_km, delivery_address, delivery_street, delivery_area
--    from public.orders order by created_at desc limit 5;
