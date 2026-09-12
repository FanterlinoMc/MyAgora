-- ============================================================
-- ORDERS: record the delivery fee that was actually charged
-- ============================================================
-- `public.orders` has no delivery-fee column. `marketplace_checkout` writes
-- `total_price = SUM(price * quantity)` — the goods alone — while the shopper
-- hands the courier goods PLUS carriage. Screen 2e deals with this honestly by
-- disclosing on the totals bar that the stored figure is goods-only, and
-- screen 2f shows the same caveat; but the mismatch is real and every order
-- surface has been paying for it.
--
-- ── The decision that is NOT being made here ────────────────────────────────
--
-- `total_price` KEEPS ITS CURRENT MEANING: the goods subtotal, and nothing
-- else. Changing it would silently rewrite the meaning of every order row that
-- already exists — a store's takings history would jump by the carriage it
-- never received, and there is no column recording which rows had been
-- recomputed. The fee travels in its own column; the app adds the two together
-- for display. That keeps old rows and new rows meaning the same thing.
--
-- `delivery_fee` is NOT NULL DEFAULT 0. Every row written before this
-- migration therefore reads 0, which asserts "no fee is recorded for this
-- order" — true, and the same thing those screens already assume.
-- `delivery_distance_km` is deliberately NULLABLE: an unknown distance is not
-- a zero-kilometre delivery, and rendering "0.0 km away" for an order nobody
-- measured would be exactly the kind of invented data the house rule forbids.
--
-- ── The subtle part: the function signatures ────────────────────────────────
--
-- Adding parameters does not modify a function, it creates an OVERLOAD.
-- `CREATE OR REPLACE FUNCTION marketplace_checkout(...8 args...)` would leave
-- the 6-argument version standing beside it, and PostgREST resolves an RPC by
-- the NAMES of the arguments supplied. `order_repository.dart:122` posts
-- exactly the six original names, which both candidates accept — PostgREST
-- answers PGRST203 ("Could not choose the best candidate function") and every
-- checkout in the product fails.
--
-- So each old signature is dropped explicitly before the new one is created.
-- Dropping a function also drops its GRANTs, so the GRANT EXECUTE lines are
-- re-issued at the bottom against the NEW argument-type lists. And because the
-- new parameters carry DEFAULT NULL, the currently deployed app — which sends
-- only the original six names — still resolves cleanly to the new function and
-- keeps working unchanged. The deploy order between app and database does not
-- matter for these two RPCs.
--
-- A hand-applied migration leaves PostgREST holding the old signature in its
-- schema cache, so the file ends with NOTIFY pgrst.
-- ============================================================

BEGIN;

-- ── 1. Columns ──────────────────────────────────────────────────────────────

ALTER TABLE public.orders
  ADD COLUMN IF NOT EXISTS delivery_fee DOUBLE PRECISION NOT NULL DEFAULT 0,
  ADD COLUMN IF NOT EXISTS delivery_distance_km DOUBLE PRECISION;

COMMENT ON COLUMN public.orders.delivery_fee IS
  'Carriage charged on top of total_price. total_price remains the goods subtotal; the amount the shopper pays is total_price + delivery_fee.';
COMMENT ON COLUMN public.orders.delivery_distance_km IS
  'Distance used to price the delivery. NULL means not measured - it does not mean zero.';

-- `ADD CONSTRAINT` has no IF NOT EXISTS before PostgreSQL 17, so this is
-- guarded by hand to keep the file re-runnable.
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conrelid = 'public.orders'::regclass
      AND conname = 'orders_delivery_fee_non_negative'
  ) THEN
    ALTER TABLE public.orders
      ADD CONSTRAINT orders_delivery_fee_non_negative
      -- NaN is excluded by inequality, not by `>= 0`: Postgres orders NaN
      -- ABOVE every other float, so `NaN >= 0` is TRUE. `NaN <> NaN` is FALSE,
      -- which is what catches it. Infinity needs its own clause for the same
      -- reason.
      CHECK (
        delivery_fee >= 0
        AND delivery_fee <> 'NaN'::DOUBLE PRECISION
        AND delivery_fee < 'Infinity'::DOUBLE PRECISION
      );
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conrelid = 'public.orders'::regclass
      AND conname = 'orders_delivery_distance_non_negative'
  ) THEN
    ALTER TABLE public.orders
      ADD CONSTRAINT orders_delivery_distance_non_negative
      CHECK (
        delivery_distance_km IS NULL
        OR (
          delivery_distance_km >= 0
          AND delivery_distance_km <> 'NaN'::DOUBLE PRECISION
          AND delivery_distance_km < 'Infinity'::DOUBLE PRECISION
        )
      );
  END IF;
END $$;

-- ── 2. Drop the old signatures ──────────────────────────────────────────────
-- See the header: this is what stops two overloads from coexisting.

DROP FUNCTION IF EXISTS public.marketplace_checkout(UUID, TEXT, TEXT, TEXT, TEXT, TEXT);
DROP FUNCTION IF EXISTS public.marketplace_checkout_single_product(UUID, UUID, TEXT, INTEGER, TEXT, TEXT, TEXT, TEXT);

-- ── 3. Cart checkout, with the fee ──────────────────────────────────────────
-- Body is 20260318_marketplace_reliability.sql's `marketplace_checkout`
-- verbatim, with: the two new parameters, the fee guard, the two new columns
-- on the INSERT, and the fee echoed back in `data`.

CREATE OR REPLACE FUNCTION public.marketplace_checkout(
  p_user_id UUID,
  p_order_type TEXT,
  p_delivery_address TEXT DEFAULT NULL,
  p_payment_method TEXT DEFAULT 'cash',
  p_notes TEXT DEFAULT NULL,
  p_idempotency_key TEXT DEFAULT NULL,
  p_delivery_fee DOUBLE PRECISION DEFAULT NULL,
  p_delivery_distance_km DOUBLE PRECISION DEFAULT NULL
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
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
  v_delivery_fee DOUBLE PRECISION := COALESCE(p_delivery_fee, 0);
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

  -- Guarded in the same shape as the other pre-flight checks above: a bad fee
  -- is a caller mistake, answered with a code the Dart layer can branch on,
  -- not an exception that reaches the shopper as "something went wrong".
  -- NOTE on NaN: Postgres orders NaN ABOVE every other float, so `NaN >= 0` is
  -- TRUE and a plain `< 0` test would let it through. It is tested by equality
  -- instead, which Postgres defines as true for NaN = NaN.
  IF p_delivery_fee IS NOT NULL AND (
       p_delivery_fee < 0
       OR p_delivery_fee = 'NaN'::DOUBLE PRECISION
       OR p_delivery_fee = 'Infinity'::DOUBLE PRECISION
     ) THEN
    RETURN jsonb_build_object(
      'success', false,
      'status', 'error',
      'data', NULL,
      'warnings', '[]'::jsonb,
      'error', jsonb_build_object(
        'code', 'invalid_delivery_fee',
        'message', 'The delivery fee is not a valid amount.',
        'action', 'Reload the checkout screen so the fee is recalculated.'
      )
    );
  END IF;

  IF p_delivery_distance_km IS NOT NULL AND (
       p_delivery_distance_km < 0
       OR p_delivery_distance_km = 'NaN'::DOUBLE PRECISION
       OR p_delivery_distance_km = 'Infinity'::DOUBLE PRECISION
     ) THEN
    RETURN jsonb_build_object(
      'success', false,
      'status', 'error',
      'data', NULL,
      'warnings', '[]'::jsonb,
      'error', jsonb_build_object(
        'code', 'invalid_delivery_distance',
        'message', 'The delivery distance is not a valid number.',
        'action', 'Reload the checkout screen so the distance is recalculated.'
      )
    );
  END IF;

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

  IF lower(COALESCE(p_order_type, 'delivery')) = 'delivery'
     AND COALESCE(trim(p_delivery_address), '') = '' THEN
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

  -- A pickup order carries no carriage. Recording one would put a fee on a
  -- row that screen 2f renders without a delivery track at all.
  IF lower(COALESCE(p_order_type, 'delivery')) <> 'delivery' THEN
    v_delivery_fee := 0;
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
    -- goods only, on purpose. See the header.
    v_total,
    v_delivery_fee,
    CASE
      WHEN lower(COALESCE(p_order_type, 'delivery')) = 'delivery'
      THEN p_delivery_distance_km
      ELSE NULL
    END,
    v_items,
    COALESCE(p_delivery_address, ''),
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
      -- goods subtotal, unchanged in meaning
      'total_price', v_order.total_price,
      -- additive: saves the caller a re-read to show what was actually paid
      'delivery_fee', v_order.delivery_fee,
      'delivery_distance_km', v_order.delivery_distance_km,
      'amount_due', v_order.total_price + COALESCE(v_order.delivery_fee, 0),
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

-- ── 4. Direct product checkout, with the fee ────────────────────────────────
-- Body is 20260320_add_direct_product_checkout.sql verbatim plus the same
-- four changes.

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
  p_delivery_distance_km DOUBLE PRECISION DEFAULT NULL
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_product public.products%ROWTYPE;
  v_store public.stores%ROWTYPE;
  v_order public.orders%ROWTYPE;
  v_response JSONB;
  v_quantity INTEGER := GREATEST(COALESCE(p_quantity, 1), 1);
  v_available_stock INTEGER := 0;
  v_subtotal DOUBLE PRECISION := 0.0;
  v_delivery_fee DOUBLE PRECISION := COALESCE(p_delivery_fee, 0);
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

  -- See the NaN note in marketplace_checkout.
  IF p_delivery_fee IS NOT NULL AND (
       p_delivery_fee < 0
       OR p_delivery_fee = 'NaN'::DOUBLE PRECISION
       OR p_delivery_fee = 'Infinity'::DOUBLE PRECISION
     ) THEN
    RETURN jsonb_build_object(
      'success', false,
      'status', 'error',
      'data', NULL,
      'warnings', '[]'::jsonb,
      'error', jsonb_build_object(
        'code', 'invalid_delivery_fee',
        'message', 'The delivery fee is not a valid amount.',
        'action', 'Reload the checkout screen so the fee is recalculated.'
      )
    );
  END IF;

  IF p_delivery_distance_km IS NOT NULL AND (
       p_delivery_distance_km < 0
       OR p_delivery_distance_km = 'NaN'::DOUBLE PRECISION
       OR p_delivery_distance_km = 'Infinity'::DOUBLE PRECISION
     ) THEN
    RETURN jsonb_build_object(
      'success', false,
      'status', 'error',
      'data', NULL,
      'warnings', '[]'::jsonb,
      'error', jsonb_build_object(
        'code', 'invalid_delivery_distance',
        'message', 'The delivery distance is not a valid number.',
        'action', 'Reload the checkout screen so the distance is recalculated.'
      )
    );
  END IF;

  IF lower(COALESCE(p_order_type, 'delivery')) = 'delivery'
     AND COALESCE(trim(p_delivery_address), '') = '' THEN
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

  IF lower(COALESCE(p_order_type, 'delivery')) <> 'delivery' THEN
    v_delivery_fee := 0;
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
    CASE
      WHEN lower(COALESCE(p_order_type, 'delivery')) = 'delivery'
      THEN p_delivery_distance_km
      ELSE NULL
    END,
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
    COALESCE(p_delivery_address, ''),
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

-- ── 5. Re-grant against the NEW argument lists ──────────────────────────────
-- DROP FUNCTION took the old grants with it.

GRANT EXECUTE ON FUNCTION public.marketplace_checkout(
  UUID,
  TEXT,
  TEXT,
  TEXT,
  TEXT,
  TEXT,
  DOUBLE PRECISION,
  DOUBLE PRECISION
) TO authenticated;

GRANT EXECUTE ON FUNCTION public.marketplace_checkout_single_product(
  UUID,
  UUID,
  TEXT,
  INTEGER,
  TEXT,
  TEXT,
  TEXT,
  TEXT,
  DOUBLE PRECISION,
  DOUBLE PRECISION
) TO authenticated;

COMMIT;

NOTIFY pgrst, 'reload schema';
