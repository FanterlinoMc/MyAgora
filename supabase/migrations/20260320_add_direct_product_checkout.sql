BEGIN;

CREATE OR REPLACE FUNCTION public.marketplace_checkout_single_product(
  p_user_id UUID,
  p_product_id UUID,
  p_order_type TEXT,
  p_quantity INTEGER DEFAULT 1,
  p_delivery_address TEXT DEFAULT NULL,
  p_payment_method TEXT DEFAULT 'cash',
  p_notes TEXT DEFAULT NULL,
  p_idempotency_key TEXT DEFAULT NULL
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

GRANT EXECUTE ON FUNCTION public.marketplace_checkout_single_product(
  UUID,
  UUID,
  TEXT,
  INTEGER,
  TEXT,
  TEXT,
  TEXT,
  TEXT
) TO authenticated;

COMMIT;
